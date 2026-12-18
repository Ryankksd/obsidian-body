// Edge Function: vulkan-chat
// Proxy seguro para o provedor de IA (Google Gemini ou Anthropic Claude).
// A chave da IA existe SOMENTE aqui, como secret do Supabase. O app nunca a vê.
//
// Variáveis (supabase secrets set ...):
//   AI_PROVIDER         "gemini" | "anthropic"       (padrão: gemini)
//   GEMINI_API_KEY      chave do Google AI Studio      (se provider = gemini)
//   GEMINI_MODEL        padrão: gemini-flash-latest (com descoberta automática se sumir); produção usa gemini-3.5-flash
//   GEMINI_THINKING     nível de raciocínio do Gemini 3 (padrão: low; respostas em ~6 s)
//   ANTHROPIC_API_KEY   chave da Anthropic             (se provider = anthropic)
//   ANTHROPIC_MODEL     padrão: claude-sonnet-5-5
//   VULKAN_DAILY_LIMIT  mensagens por usuário por dia  (padrão: 50)
//
// Protocolo de saída (Server-Sent Events normalizado, igual para os dois provedores):
//   data: {"delta":"texto parcial"}
//   data: {"error":"mensagem"}
//   data: [DONE]

import { createClient } from "jsr:@supabase/supabase-js@2";
import { buildSystemPrompt } from "./persona.ts";

type ChatMessage = { role: "user" | "assistant"; content: string };

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const MAX_MESSAGES = 30;
const MAX_CHARS_PER_MESSAGE = 6000;
// Resumo do usuário (histórico, PRs, medidas) montado pelo app; limitado para evitar abuso de custo.
const MAX_CONTEXT_CHARS = 12000;

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function sanitizeMessages(raw: unknown): ChatMessage[] | null {
  if (!Array.isArray(raw) || raw.length === 0) return null;
  const out: ChatMessage[] = [];
  for (const m of raw.slice(-MAX_MESSAGES)) {
    if (!m || typeof m !== "object") return null;
    const role = (m as Record<string, unknown>).role;
    const content = (m as Record<string, unknown>).content;
    if ((role !== "user" && role !== "assistant") || typeof content !== "string") return null;
    const trimmed = content.slice(0, MAX_CHARS_PER_MESSAGE);
    if (trimmed.trim().length === 0) continue;
    out.push({ role, content: trimmed });
  }
  // Os provedores exigem que a conversa comece pelo usuário.
  while (out.length > 0 && out[0].role !== "user") out.shift();
  return out.length > 0 ? out : null;
}

/** Lê um stream SSE e chama onEvent para cada linha `data:`. */
async function readSse(body: ReadableStream<Uint8Array>, onData: (data: string) => void) {
  const reader = body.getReader();
  const decoder = new TextDecoder();
  let buffer = "";
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    buffer += decoder.decode(value, { stream: true });
    let idx: number;
    while ((idx = buffer.indexOf("\n")) >= 0) {
      const line = buffer.slice(0, idx).replace(/\r$/, "");
      buffer = buffer.slice(idx + 1);
      if (line.startsWith("data:")) onData(line.slice(5).trim());
    }
  }
  if (buffer.startsWith("data:")) onData(buffer.slice(5).trim());
}

async function streamGemini(
  system: string,
  messages: ChatMessage[],
  emit: (delta: string) => void,
): Promise<void> {
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) throw new Error("GEMINI_API_KEY não configurada na Edge Function.");
  const body = JSON.stringify({
    systemInstruction: { parts: [{ text: system }] },
    contents: messages.map((m) => ({
      role: m.role === "assistant" ? "model" : "user",
      parts: [{ text: m.content }],
    })),
    generationConfig: {
      temperature: 0.8,
      maxOutputTokens: 4096,
      // Raciocínio curto: o Vulkan responde em segundos, não em meio minuto.
      thinkingConfig: { thinkingLevel: Deno.env.get("GEMINI_THINKING") ?? "low" },
    },
  });
  const call = (model: string) =>
    fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:streamGenerateContent?alt=sse`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": key },
        body,
        signal: AbortSignal.timeout(60_000),
      },
    );

  // O Google aposenta modelos com o tempo. Usamos o apelido "flash-latest"
  // (sempre o Flash atual) e, se um modelo sumir (404), descobrimos um Flash
  // disponível pela lista de modelos da própria chave.
  let model = Deno.env.get("GEMINI_MODEL") ?? cachedGeminiModel ?? "gemini-flash-latest";
  const t0 = Date.now();
  let res = await call(model);
  console.log(`gemini ${model} -> ${res.status} em ${Date.now() - t0}ms`);
  if (res.status === 404) {
    await res.body?.cancel();
    const fallback = await discoverGeminiModel(key);
    if (fallback && fallback !== model) {
      console.warn(`Modelo ${model} indisponível; usando ${fallback}.`);
      model = fallback;
      cachedGeminiModel = fallback;
      res = await call(model);
    }
  }
  if (!res.ok || !res.body) {
    const text = await res.text().catch(() => "");
    console.error("Gemini error", model, res.status, text);
    throw new Error(`O provedor de IA respondeu com erro (${res.status}).`);
  }
  await readSse(res.body, (data) => {
    try {
      const parsed = JSON.parse(data);
      const parts = parsed?.candidates?.[0]?.content?.parts ?? [];
      for (const p of parts) if (typeof p?.text === "string" && !p.thought) emit(p.text);
    } catch (_) {
      // linha incompleta ou keep-alive
    }
  });
}

let cachedGeminiModel: string | undefined;

/** Escolhe o melhor modelo "flash" de texto disponível para a chave. */
async function discoverGeminiModel(key: string): Promise<string | undefined> {
  try {
    const res = await fetch("https://generativelanguage.googleapis.com/v1beta/models?pageSize=200", {
      headers: { "x-goog-api-key": key },
    });
    if (!res.ok) return undefined;
    const data = await res.json();
    const names: string[] = (data?.models ?? [])
      .filter((m: { supportedGenerationMethods?: string[] }) =>
        m.supportedGenerationMethods?.includes("generateContent")
      )
      .map((m: { name: string }) => m.name.replace(/^models\//, ""))
      .filter((n: string) =>
        n.includes("flash") && !/(image|tts|audio|live|thinking|exp|embedding|preview)/.test(n)
      );
    if (names.includes("gemini-flash-latest")) return "gemini-flash-latest";
    const version = (n: string) => parseFloat(n.match(/gemini-(\d+(?:\.\d+)?)/)?.[1] ?? "0");
    const lite = (n: string) => (n.includes("lite") ? 1 : 0);
    return names.sort((a, b) => lite(a) - lite(b) || version(b) - version(a) || a.length - b.length)[0];
  } catch (_) {
    return undefined;
  }
}

async function streamAnthropic(
  system: string,
  messages: ChatMessage[],
  emit: (delta: string) => void,
): Promise<void> {
  const key = Deno.env.get("ANTHROPIC_API_KEY");
  if (!key) throw new Error("ANTHROPIC_API_KEY não configurada na Edge Function.");
  const model = Deno.env.get("ANTHROPIC_MODEL") ?? "claude-sonnet-5-5";
  const res = await fetch("https://api.anthropic.com/v1/messages", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "x-api-key": key,
      "anthropic-version": "2023-06-01",
    },
    body: JSON.stringify({
      model,
      max_tokens: 4096,
      system,
      messages,
      stream: true,
    }),
  });
  if (!res.ok || !res.body) {
    const text = await res.text().catch(() => "");
    console.error("Anthropic error", res.status, text);
    throw new Error(`O provedor de IA respondeu com erro (${res.status}).`);
  }
  await readSse(res.body, (data) => {
    try {
      const parsed = JSON.parse(data);
      if (parsed?.type === "content_block_delta" && parsed?.delta?.type === "text_delta") {
        emit(parsed.delta.text as string);
      } else if (parsed?.type === "error") {
        throw new Error(parsed?.error?.message ?? "Erro no provedor de IA.");
      }
    } catch (e) {
      if (e instanceof SyntaxError) return;
      throw e;
    }
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { error: "Método não permitido." });

  // 1) Autenticação: só usuários logados.
  const authHeader = req.headers.get("Authorization") ?? "";
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData?.user) return json(401, { error: "Sessão inválida. Entre novamente." });
  const user = userData.user;

  // 2) Validação do corpo.
  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch (_) {
    return json(400, { error: "JSON inválido." });
  }
  const messages = sanitizeMessages(body.messages);
  if (!messages) return json(400, { error: "Envie ao menos uma mensagem do usuário." });
  const context = typeof body.context === "string" ? body.context.slice(0, MAX_CONTEXT_CHARS) : null;
  const userName = typeof body.userName === "string" ? body.userName.slice(0, 60) : "";

  // 3) Rate limit por usuário (atômico, no banco).
  const limit = Number(Deno.env.get("VULKAN_DAILY_LIMIT") ?? "50");
  const admin = createClient(supabaseUrl, serviceKey);
  const { data: usage, error: usageError } = await admin.rpc("increment_ai_usage", {
    p_user: user.id,
    p_limit: limit,
  });
  if (usageError) {
    console.error("rate limit error", usageError);
    return json(500, { error: "Não foi possível verificar seu limite de uso." });
  }
  if (usage === -1) {
    return json(429, {
      error: `Limite diário de ${limit} mensagens atingido. O vulcão descansa — volte amanhã.`,
    });
  }

  // 4) Streaming da resposta.
  const provider = (Deno.env.get("AI_PROVIDER") ?? "gemini").toLowerCase();
  const system = buildSystemPrompt(userName, context);
  const encoder = new TextEncoder();

  const stream = new ReadableStream<Uint8Array>({
    async start(controller) {
      const send = (payload: unknown) =>
        controller.enqueue(encoder.encode(`data: ${JSON.stringify(payload)}\n\n`));
      // Comentário SSE imediato: faz o gateway enviar os cabeçalhos já, sem
      // esperar o primeiro token da IA.
      controller.enqueue(encoder.encode(": forja acesa\n\n"));
      try {
        const emit = (delta: string) => send({ delta });
        if (provider === "anthropic" || provider === "claude") {
          await streamAnthropic(system, messages, emit);
        } else {
          await streamGemini(system, messages, emit);
        }
      } catch (e) {
        send({ error: e instanceof Error ? e.message : "Erro inesperado." });
      } finally {
        controller.enqueue(encoder.encode("data: [DONE]\n\n"));
        controller.close();
      }
    },
  });

  return new Response(stream, {
    headers: {
      ...corsHeaders,
      "Content-Type": "text/event-stream; charset=utf-8",
      "Cache-Control": "no-cache",
      "Connection": "keep-alive",
      "X-Vulkan-Usage": String(usage),
      "X-Vulkan-Limit": String(limit),
    },
  });
});

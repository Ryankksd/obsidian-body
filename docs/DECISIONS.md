# Decisões técnicas

Registro das decisões tomadas durante a construção (formato ADR resumido).

| # | Decisão | Motivo |
|---|---|---|
| 1 | **Flutter 3.50 (stable)**, um único código para Android e Windows | Requisito; desempenho nativo nas duas plataformas. Nesta versão o Material é distribuído como pacote (`material_ui`), então o app importa `package:material_ui/material_ui.dart`. |
| 2 | **Arquitetura por feature** (`data` / `domain` / `presentation`) | Domínio puro e testável; features isoladas. |
| 3 | **Riverpod 3** (`Notifier`, `StreamProvider`) + **go_router** | Estado reativo com dependências explícitas; redirecionamento central por estado de autenticação (splash sem "piscar" o login). |
| 4 | **Drift (SQLite) offline-first** | O app funciona 100% offline; a nuvem é sincronização, não dependência. Código gerado (`*.g.dart`) é **commitado** para builds reproduzíveis — o CI verifica se está atualizado. |
| 5 | **Sincronização própria** (push de linhas `dirty`, pull por marca d'água de `updated_at` do servidor, exclusão lógica) | Simples, previsível e sem serviços extras. O servidor define `updated_at = clock_timestamp()` por trigger; conflitos resolvidos por "última escrita vence", e alterações locais pendentes nunca são sobrescritas pelo pull. Ao entrar com outra conta, os dados locais da anterior são apagados. |
| 6 | **Fotos de progresso só locais** | Privacidade por padrão; não vão para a nuvem nem para o Vulkan. |
| 7 | **Supabase** (Auth + Postgres com **RLS em todas as tabelas** + Edge Functions) | Requisito. Políticas usam `(select auth.uid()) = user_id` (forma otimizada). |
| 8 | **Sessão em `flutter_secure_storage`** via `LocalStorage` customizado do supabase | Keystore no Android, DPAPI no Windows; nada em texto puro. "Manter conectado" desmarcado mantém a sessão só em memória e apaga qualquer resto em disco. |
| 9 | **Erros de refresh**: só códigos fatais (`refresh_token_not_found`, `session_not_found`…) derrubam a sessão | Falha de rede/offline **não** desloga; o usuário continua com os dados locais. |
| 10 | **Google no Android: Google Sign-In nativo + `signInWithIdToken`**; **no Windows: OAuth no navegador com PKCE e retorno por servidor loopback** (`http://127.0.0.1:53682/auth/callback`) | Loopback é o padrão recomendado para apps desktop (RFC 8252) e dispensa registro de esquema de URL no Windows. |
| 11 | **Recuperação de senha por link (deep link no Android) e por código de 6 dígitos** | O código funciona em qualquer plataforma, inclusive Windows sem deep link. Exige `{{ .Token }}` no template de e-mail (docs/SETUP.md). |
| 12 | **Modo Demonstração** quando `SUPABASE_URL`/`SUPABASE_ANON_KEY` não são definidos | O app é utilizável e demonstrável sem backend; o release público é compilado assim se os secrets não existirem. |
| 13 | **Configuração via `--dart-define` / `--dart-define-from-file=.env`** | Nenhuma chave no repositório; `.env.example` documentado. |
| 14 | **Vulkan via Edge Function com SSE normalizado** (`{"delta"}`, `{"error"}`, `[DONE]`) | O app não depende do formato do provedor; trocar Gemini ↔ Claude é só variável de ambiente. Chave da IA nunca sai do servidor. |
| 15 | **Gemini como provedor padrão** (`gemini-flash-latest`), Claude opcional (`claude-sonnet-5-5`) | Gemini tem camada gratuita generosa para começar; Claude disponível para qualidade máxima. |
| 16 | **Rate limit por usuário/dia** em tabela `ai_usage` com função `security definer` só para service role | Usuário não consegue zerar o próprio contador. |
| 17 | **Fichas do Vulkan em bloco ```ficha``` com JSON** | Fácil de o modelo gerar, de validar e de esconder da conversa; casamento aproximado com a biblioteca. |
| 18 | **Fórmulas**: 1RM = média de Epley e Brzycki até 10 reps, Epley acima; PR não é marcado na primeira vez que um exercício é feito; volume ignora aquecimento; músculos secundários contam meia série | Estimativas mais estáveis e menos "PRs falsos". |
| 19 | **Progressão por dupla progressão** (faixa de reps → sobe carga) com deload de ~10% em RPE ≥ 9,5 abaixo da faixa | Método consagrado e explicável ao usuário. |
| 20 | **Semana começa na segunda-feira** | Padrão brasileiro para rotinas de treino. |
| 21 | **Ícone, splash e screenshots gerados a partir do próprio código** (`tool/`) | O logo é um `CustomPainter` (placa hexagonal de obsidiana com fenda de lava); screenshots do README são renderizações reais dos widgets com dados do Modo Demonstração. |
| 22 | **Keystore Android PKCS12 gerado com OpenSSL**, guardado fora do repositório e enviado como GitHub Secrets | Sem JDK/Android SDK locais; builds de release acontecem só no CI. |
| 23 | **Instalador Windows com Inno Setup** + zip portátil | Instalação por usuário (sem admin), atalhos e desinstalador; o zip atende quem não quer instalar. |
| 24 | **Notificações**: timer de descanso agendado (dispara mesmo com app em segundo plano) e lembretes semanais | `flutter_local_notifications` nas duas plataformas. |
| 25 | **Commits** com a identidade local `Ryan Martins <…@users.noreply.github.com>` | Não havia `git config` global; usado o e-mail noreply da conta GitHub autenticada para manter a autoria no seu nome sem expor e-mail pessoal. |
| 26 | **`_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS`** no CMake do Windows | O plugin `local_auth_windows` 2.0.2 compila com `/await`, que o MSVC 14.5x (VS 2026 dos runners do GitHub) transformou em erro. Remover quando o plugin migrar para corrotinas C++20. |

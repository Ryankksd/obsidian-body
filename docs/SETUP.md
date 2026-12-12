# Guia de configuração (backend, login e IA)

Sem nada disto o app já funciona em **Modo Demonstração** (offline, dados de exemplo). Siga este guia para ativar contas, sincronização na nuvem, login com Google e o Vulkan com IA real.

> **Regra de ouro:** nenhuma chave vai para o repositório. Valores do app ficam no `.env` (local) ou em **GitHub Secrets** (release). Chaves de servidor ficam em **Supabase Secrets**.

## Onde fica cada chave

| Chave | Onde colocar | Usada por |
|---|---|---|
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | `.env` local **e** GitHub Secrets | App (público, protegido por RLS) |
| `GOOGLE_WEB_CLIENT_ID` | `.env` local **e** GitHub Secrets | App Android (login nativo) |
| Client secret do Google (Web) | Painel do Supabase → Auth → Google | Supabase |
| `GEMINI_API_KEY` ou `ANTHROPIC_API_KEY` | `supabase secrets set` | Edge Function `vulkan-chat` |
| `AI_PROVIDER`, `GEMINI_MODEL`, `ANTHROPIC_MODEL`, `VULKAN_DAILY_LIMIT` | `supabase secrets set` (opcionais) | Edge Function |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | GitHub Secrets | Assinatura do APK no CI |

`SUPABASE_SERVICE_ROLE_KEY` **nunca** vai para o app — ela já existe automaticamente dentro das Edge Functions.

---

## 1. Projeto Supabase
1. Crie um projeto em <https://supabase.com/dashboard>.
2. Em **Project Settings → API**, copie a **Project URL** e a **anon/publishable key**.
3. Crie o `.env` a partir do exemplo:
   ```bash
   cp .env.example .env   # e preencha SUPABASE_URL e SUPABASE_ANON_KEY
   ```

## 2. Banco de dados (migrações + RLS)
Instale a [Supabase CLI](https://supabase.com/docs/guides/cli) e, na raiz do projeto:
```bash
supabase login
supabase link --project-ref SEU_PROJECT_REF
supabase db push
```
Isso cria todas as tabelas com **Row Level Security** ativada, os triggers de `updated_at`, o perfil automático do usuário e o contador de uso da IA (`supabase/migrations/`).

## 3. Autenticação por e-mail
Em **Authentication → Providers → Email**: deixe **Enable Email provider** e **Confirm email** ativos.

Em **Authentication → URL Configuration**:
- **Site URL:** `io.obsidianbody.app://login-callback`
- **Redirect URLs** (adicione todas):
  - `io.obsidianbody.app://login-callback` (Android: confirmação de e-mail e recuperação de senha)
  - `http://127.0.0.1:53682/auth/callback` (Windows: login com Google)
  - `http://localhost:53682/auth/callback`

Em **Authentication → Email Templates → Reset Password**, inclua o código de 6 dígitos para quem está no Windows (onde não há deep link):
```html
<h2>Redefinir senha — Obsidian Body</h2>
<p><a href="{{ .ConfirmationURL }}">Toque aqui para redefinir sua senha</a></p>
<p>Ou digite este código no app: <strong>{{ .Token }}</strong></p>
```
(Opcional: faça o mesmo em **Confirm signup**.)

## 4. Login com Google
### 4.1 Google Cloud
1. Em <https://console.cloud.google.com/apis/credentials>, configure a **tela de consentimento OAuth** (tipo Externo, escopos `email`, `profile`, `openid`).
2. Crie um **OAuth client ID → Web application**:
   - **Authorized redirect URIs:** `https://SEU_PROJECT_REF.supabase.co/auth/v1/callback`
   - Guarde o **Client ID** e o **Client secret**.
3. Crie um **OAuth client ID → Android** (necessário para o login nativo):
   - **Package name:** `io.obsidianbody.obsidian_body`
   - **SHA-1:** o certificado do keystore de release. Ele aparece no log do workflow *Release*, passo "Verificar assinatura" (`Signer #1 certificate SHA-1 digest`), ou localmente:
     ```bash
     keytool -list -v -storetype pkcs12 -keystore release.p12 -alias obsidianbody
     ```
     Para builds de debug, adicione também o SHA-1 de `~/.android/debug.keystore` (senha `android`).

### 4.2 Supabase
Em **Authentication → Providers → Google**: ative, cole o **Client ID** e o **Client secret** do cliente *Web*, e em **Authorized Client IDs** adicione o mesmo Client ID Web (permite o `signInWithIdToken` do Android). Se o login no Android falhar com erro de *nonce*, ative **Skip nonce checks** no mesmo painel.

### 4.3 App
No `.env`: `GOOGLE_WEB_CLIENT_ID=<Client ID do cliente Web>`.

**Como funciona em cada plataforma**
- **Android:** seletor de contas nativo do Google → ID token → `signInWithIdToken` no Supabase.
- **Windows:** o app abre o navegador padrão no fluxo OAuth (PKCE) do Supabase e escuta o retorno em `http://127.0.0.1:53682/auth/callback`; ao concluir, a aba mostra "pode voltar ao app" e a sessão é criada. Para mudar a porta, use `OAUTH_LOOPBACK_PORT` e atualize a Redirect URL.

## 5. Vulkan (IA) — Edge Functions
```bash
# Gemini (padrão) — chave em https://aistudio.google.com/apikey
supabase secrets set AI_PROVIDER=gemini GEMINI_API_KEY=sua-chave

# ou Claude (Anthropic) — chave em https://console.anthropic.com
supabase secrets set AI_PROVIDER=anthropic ANTHROPIC_API_KEY=sua-chave

# opcionais
supabase secrets set VULKAN_DAILY_LIMIT=50 GEMINI_MODEL=gemini-flash-latest ANTHROPIC_MODEL=claude-sonnet-5-5

supabase functions deploy vulkan-chat
supabase functions deploy delete-account
```
As duas funções exigem JWT do usuário (`verify_jwt = true`). O limite diário é aplicado por usuário na tabela `ai_usage`.

## 6. Rodando o app com o backend
```bash
flutter run --dart-define-from-file=.env               # Android (dispositivo/emulador)
flutter run -d windows --dart-define-from-file=.env    # Windows
```

## 7. Release no GitHub (CI)
Cadastre os secrets do repositório (Settings → Secrets and variables → Actions, ou via `gh`):
```bash
gh secret set SUPABASE_URL --body "https://SEU_PROJECT_REF.supabase.co"
gh secret set SUPABASE_ANON_KEY --body "sua-anon-key"
gh secret set GOOGLE_WEB_CLIENT_ID --body "xxxx.apps.googleusercontent.com"
```
Sem eles, o release é compilado em Modo Demonstração.

### Keystore Android (assinatura)
O APK de release é assinado no CI com um keystore guardado **apenas** em GitHub Secrets. Para gerar um novo (sem JDK, só OpenSSL):
```bash
openssl req -x509 -newkey rsa:4096 -sha256 -days 10000 -nodes \
  -keyout key.pem -out cert.pem -subj "/CN=Obsidian Body/O=Obsidian Body/C=BR"
openssl pkcs12 -export -inkey key.pem -in cert.pem -name obsidianbody \
  -out release.p12 -passout pass:SUA_SENHA
gh secret set ANDROID_KEYSTORE_BASE64 < <(base64 -w0 release.p12)
gh secret set ANDROID_KEYSTORE_PASSWORD --body "SUA_SENHA"
gh secret set ANDROID_KEY_PASSWORD --body "SUA_SENHA"
gh secret set ANDROID_KEY_ALIAS --body "obsidianbody"
rm key.pem cert.pem   # guarde release.p12 em local seguro, FORA do repositório
```
> ⚠️ Perder o keystore impede atualizar o app instalado com a mesma assinatura. Faça backup seguro.

Para assinar localmente, crie `android/key.properties` (ignorado pelo git):
```properties
storeFile=C:/caminho/seguro/release.p12
storePassword=SUA_SENHA
keyAlias=obsidianbody
keyPassword=SUA_SENHA
```

Para publicar uma versão: atualize `version:` no `pubspec.yaml` e o `CHANGELOG.md`, depois
```bash
git tag v1.1.0 && git push origin v1.1.0
```

## 8. Exclusão de conta (LGPD)
Em **Configurações → Excluir conta**, o app chama a função `delete-account`, que remove o usuário do Auth; as tabelas usam `on delete cascade`, então todos os dados na nuvem são apagados. Os dados locais também são removidos.

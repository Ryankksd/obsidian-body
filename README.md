<div align="center">

<img src="docs/images/logo.png" width="128" alt="Logo do Obsidian Body: placa hexagonal de obsidiana com uma fenda de lava" />

# OBSIDIAN BODY

### Forje seu corpo.

[![CI](https://github.com/Ryankksd/obsidian-body/actions/workflows/ci.yml/badge.svg)](https://github.com/Ryankksd/obsidian-body/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Ryankksd/obsidian-body?color=FF5F1F&label=release)](https://github.com/Ryankksd/obsidian-body/releases/latest)
[![Licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-8B83A8)](LICENSE)
![Plataformas](https://img.shields.io/badge/plataformas-Android%20%7C%20Windows-1C1C21)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter)

**App nativo de treino para Android e Windows**, com registro rápido de séries, PRs automáticos, gráficos de evolução, mapa muscular, nutrição básica e o **Vulkan** — um treinador de IA com alma de vulcão.

[**⬇️ Baixar para Android (APK)**](https://github.com/Ryankksd/obsidian-body/releases/latest/download/ObsidianBody-Android.apk) &nbsp;·&nbsp;
[**⬇️ Baixar para Windows (instalador)**](https://github.com/Ryankksd/obsidian-body/releases/latest/download/ObsidianBody-Windows-Setup.exe)

</div>

---

<p align="center">
  <img src="docs/screenshots/home_desktop.png" width="100%" alt="Tela inicial no Windows: próximo treino, sequência, volume semanal, recordes e recado do Vulkan" />
</p>

<p align="center">
  <img src="docs/screenshots/home_phone.png" width="19%" alt="Início no celular" />
  <img src="docs/screenshots/session_phone.png" width="19%" alt="Treino ativo" />
  <img src="docs/screenshots/progress_phone.png" width="19%" alt="Progresso com mapa muscular" />
  <img src="docs/screenshots/vulkan_phone.png" width="19%" alt="Vulkan montando uma ficha" />
  <img src="docs/screenshots/login_phone.png" width="19%" alt="Login" />
</p>

> As imagens são renderizações reais dos widgets do app (Modo Demonstração), geradas por [`tool/screenshots_test.dart`](tool/screenshots_test.dart).

## Sobre

Obsidiana nasce quando a lava esfria sob pressão: vidro vulcânico, escuro, afiado. O **Obsidian Body** leva essa ideia para o treino — **pressão constante e calor no lugar certo**. Interface escura com brilho frio arroxeado, acentos de lava usados com parcimônia, microanimações e um brilho de brasa quando você bate um recorde.

Funciona **100% offline** e sincroniza com a nuvem quando há internet. Sem configurar nada, abre em **Modo Demonstração** com dados de exemplo.

## Funcionalidades

**Treino**
- 📚 Biblioteca com **167 exercícios** em PT-BR (músculo, secundários, equipamento, instruções), busca sem acentos, filtros e exercícios próprios
- 📋 Fichas (ABC, PPL, Upper/Lower…) com séries, reps, carga, **RPE/RIR** e tipos de série: aquecimento, normal, drop set, falha
- ⏱️ **Modo treino ativo**: registro em um toque, "última vez", sugestão de **sobrecarga progressiva**, timer de descanso automático com notificação, cronômetro e notas
- 🔥 **Detecção automática de PRs** (carga, 1RM estimado, volume, reps) com celebração de brasas
- 🧮 Calculadoras de **anilhas**, **aquecimento** e **1RM** (Epley e Brzycki)

**Progresso**
- 📈 Gráficos por exercício: carga, 1RM estimado e volume
- 🗺️ Volume semanal por músculo e **mapa de calor muscular** (frente/costas)
- 🗓️ Histórico com calendário e sequências (dias e semanas)
- 📏 Medidas corporais com gráficos e **fotos de progresso privadas** lado a lado
- 🥩 Metas de calorias/macros e água
- 🏆 Conquistas temáticas — *Rocha Bruta*, *Lapidado*, *Obsidiana Pura* — e resumo semanal/mensal

**Conta e dados**
- 🔐 Login com **Google** ou **e-mail/senha** (verificação de e-mail, recuperação por link ou código)
- 💾 **"Manter conectado"** com sessão no cofre seguro do sistema (Keystore / DPAPI) e refresh automático; "Sair de todos os dispositivos"
- 👆 Desbloqueio por **digital** (Android) ou **Windows Hello**
- ☁️ Sincronização offline-first com Supabase (RLS em todas as tabelas)
- 📤 Exportação/importação **JSON** e **CSV**, exclusão de conta (**LGPD**)
- ⚙️ kg/lb, descanso padrão, objetivo (hipertrofia, força, emagrecimento), lembretes, tema escuro/claro

**No Windows**: barra lateral, mais colunas e atalhos — `Ctrl+1…9` navega, `Ctrl+N` treino livre, `Ctrl+K` exercícios, `Ctrl+J` Vulkan, `Ctrl+,` configurações, `Ctrl+Enter` finaliza o treino, `Esc` minimiza.

## 🌋 Conheça o Vulkan

<img src="docs/screenshots/vulkan_desktop.png" width="100%" alt="Vulkan respondendo sobre estagnação no supino no Windows" />

O **Vulkan** é o espírito do vulcão que forja a obsidiana — e seu treinador. Direto, exigente, de humor seco, fala por metáforas de fogo e pressão e **não bajula**: se você está fugindo do treino, ele diz; se você evoluiu, ele reconhece com números.

- Monta fichas completas e salva no app com **um toque**
- Lê seu histórico (com sua permissão) e aponta **estagnação**, desequilíbrios e quedas de frequência
- Sugere progressão de carga, substitui exercícios ("tô sem barra hoje"), tira dúvidas de técnica e nutrição
- Respostas em **streaming**, histórico de conversas e sugestões rápidas
- **Só fala de treino**: trabalhos, textos, código e outros assuntos são recusados
- **Nunca** dá diagnóstico médico

A chave da IA fica **só no servidor** (Supabase Edge Function), com limite diário por usuário; o provedor é configurável entre **Gemini** e **Claude**. Persona completa em [docs/VULKAN.md](docs/VULKAN.md).

> *"Pedra bruta não vira obsidiana sem calor."*

## Download

| Plataforma | Arquivo |
|---|---|
| **Android** 5.0+ | [ObsidianBody-Android.apk](https://github.com/Ryankksd/obsidian-body/releases/latest/download/ObsidianBody-Android.apk) — APK assinado |
| **Windows** 10/11 (64 bits) | [ObsidianBody-Windows-Setup.exe](https://github.com/Ryankksd/obsidian-body/releases/latest/download/ObsidianBody-Windows-Setup.exe) — instalador |
| **Windows** portátil | [ObsidianBody-Windows-portable.zip](https://github.com/Ryankksd/obsidian-body/releases/latest/download/ObsidianBody-Windows-portable.zip) — sem instalar |

Todas as versões em [Releases](https://github.com/Ryankksd/obsidian-body/releases).

## Stack e arquitetura

| Camada | Tecnologia |
|---|---|
| App | Flutter 3.50 (Dart 3.14), Material 3 com tema próprio |
| Estado / rotas | Riverpod 3, go_router |
| Banco local | Drift (SQLite), offline-first |
| Nuvem | Supabase — Auth, Postgres com RLS, Edge Functions (Deno) |
| IA | Gemini ou Claude via Edge Function (SSE) |
| Gráficos | fl_chart + `CustomPainter` (mapa muscular, anilhas, logo) |
| Segurança | flutter_secure_storage, local_auth |
| Notificações | flutter_local_notifications |
| CI/CD | GitHub Actions, Inno Setup |

```mermaid
flowchart LR
  subgraph App["App Flutter (Android / Windows)"]
    UI["presentation<br/>widgets + Riverpod"] --> DOM["domain<br/>regras puras: 1RM, PRs,<br/>progressão, sessão"]
    UI --> DATA["data<br/>repositórios"]
    DATA --> DB[("Drift / SQLite<br/>offline-first")]
    DATA --> SEC[["Cofre seguro<br/>Keystore / DPAPI"]]
    SYNC["SyncService<br/>push dirty · pull por updated_at"] --> DB
  end
  subgraph Supabase
    AUTH["Auth<br/>Google + e-mail"]
    PG[("Postgres + RLS")]
    EF["Edge Functions<br/>vulkan-chat · delete-account"]
  end
  IA["Gemini / Claude"]
  DATA -- "login / refresh" --> AUTH
  SYNC <--> PG
  UI -- "chat SSE" --> EF
  EF --> IA
  EF --> PG
```

Detalhes e justificativas em [docs/DECISIONS.md](docs/DECISIONS.md).

## Como rodar

Pré-requisitos: [Flutter 3.50+](https://docs.flutter.dev/get-started/install); para Android, o Android SDK; para Windows, o Visual Studio 2022 com "Desenvolvimento para desktop com C++".

```bash
git clone https://github.com/Ryankksd/obsidian-body.git
cd obsidian-body
flutter pub get

# Modo Demonstração (sem backend)
flutter run -d windows        # ou: flutter run  (Android)

# Com backend: copie e preencha o .env (veja docs/SETUP.md)
cp .env.example .env
flutter run --dart-define-from-file=.env
```

Qualidade:
```bash
flutter analyze --fatal-infos
flutter test                                  # 117 testes: unidade, dados (SQLite em memória) e widgets
dart run build_runner build                   # após alterar tabelas do Drift
flutter test tool/screenshots_test.dart       # regera as screenshots do README
```

Configuração completa do Supabase, login com Google (Android e Windows), Edge Functions, chave da IA e assinatura do APK: **[docs/SETUP.md](docs/SETUP.md)**.

## Estrutura

```
lib/
├── core/            # tema, widgets, roteador, serviços (notificações, biometria), utilitários
├── data/            # banco Drift, seeds (exercícios, demo) e sincronização
└── features/
    ├── auth/        # login, cadastro, recuperação, sessão persistente, bloqueio
    ├── workouts/    # fichas, treino ativo, histórico, regras de treino (domain)
    ├── exercises/   # biblioteca e exercícios personalizados
    ├── progress/    # estatísticas, gráficos, mapa muscular
    ├── body/        # medidas e fotos
    ├── nutrition/   # calorias, macros e água
    ├── achievements/# conquistas e resumos
    ├── vulkan/      # agente de IA
    ├── tools/       # anilhas, aquecimento, 1RM
    ├── settings/    # configurações, exportação/importação
    └── home/        # início e menu
supabase/
├── migrations/      # schema versionado com RLS
└── functions/       # vulkan-chat (persona + proxy de IA), delete-account
test/                # unit/, data/, widget/
tool/                # geradores de ícone e screenshots
installer/           # script do Inno Setup
```

## Roadmap

- [ ] Superséries e circuitos
- [ ] Widget de tela inicial no Android e bandeja do sistema no Windows
- [ ] Integração com Health Connect / Google Fit
- [ ] Vulkan com análise de vídeo da execução
- [ ] Planos periodizados (blocos de força/hipertrofia) gerados pelo Vulkan
- [ ] Compartilhamento de fichas entre usuários
- [ ] Versões iOS e macOS

## Contribuindo

Veja [CONTRIBUTING.md](CONTRIBUTING.md). Histórico de versões em [CHANGELOG.md](CHANGELOG.md).

## Licença

[MIT](LICENSE) © 2026 Ryan Martins

<p align="center"><sub>Feito com pressão constante. 🔥</sub></p>

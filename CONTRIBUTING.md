# Contribuindo com o Obsidian Body

Valeu por querer forjar junto! 🔥

## Rodando localmente
Veja a seção **Como rodar** do [README](README.md). Sem chaves, o app abre em Modo Demonstração — ótimo para trabalhar na interface.

## Fluxo
1. Abra uma issue descrevendo o bug ou a ideia.
2. Crie um branch a partir de `main` (`feat/minha-ideia`, `fix/bug-x`).
3. Garanta que tudo passa:
   ```bash
   dart run build_runner build --delete-conflicting-outputs   # se mexer nas tabelas do Drift
   flutter analyze --fatal-infos
   flutter test
   ```
4. Abra um Pull Request.

## Commits
Usamos [Conventional Commits](https://www.conventionalcommits.org/pt-br/) em português:
`feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `chore:`, `ci:` — ex.: `feat(treino): adiciona superséries`.

## Arquitetura
- Organização **por feature** em `lib/features/<feature>/{data,domain,presentation}`.
- `domain` é Dart puro (sem Flutter/plugins) e deve ter testes.
- Estado com **Riverpod**, rotas com **go_router**, banco local com **Drift**.
- Toda tabela nova precisa de: coluna de sincronização (`SyncColumns`), migração em `supabase/migrations` com **RLS** e entrada em `kSyncedTables`.

## Segurança
- **Nunca** commite chaves, `.env`, keystores ou `key.properties`.
- Chaves de IA ficam só nas Edge Functions do Supabase.

## Estilo visual
Obsidiana escura, acentos de lava usados com parcimônia. Reutilize os componentes de `lib/core/widgets`.

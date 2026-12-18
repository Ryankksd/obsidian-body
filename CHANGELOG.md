# Changelog

Todas as mudanças relevantes deste projeto são documentadas aqui.
O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o projeto usa [Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [1.6.3] - 2026-12-18

### Celular
- Nada mais cortado na tela inicial: os nomes dos cartões (Sequência, Semana, Volume semanal, Recordes) ganharam a linha inteira, e o cartão "Próximo treino" põe o Vulkan no canto de cima para o título e o botão usarem a largura toda.
- Layout mais compacto: títulos, números, espaços e gráficos um pouco menores, para caber mais na tela com menos rolagem. Botões e áreas de toque continuam no tamanho confortável para o dedo.
- A barra de baixo não quebra mais "Progresso" em duas linhas, e as datas dos gráficos não se sobrepõem.
- A fonte grande do sistema é respeitada até um limite, para não cortar títulos e botões.

### Desempenho
- No Android, o app pede a taxa de atualização máxima da tela (90/120 Hz), em vez de ficar em 60 Hz.
- O Vulkan pausa a animação enquanto a tela rola.
- O fundo do app é desenhado uma vez e reaproveitado, e a barra de baixo não tem mais sombra desfocada.

## [1.6.2] - 2026-12-18

### Corrigido
- Troca de abas instantânea no celular e no Windows. Com a animação de fade, a tela anterior continuava embaixo até a nova terminar de aparecer, e a aba antiga ficava visível por um instante.

### Desempenho
- O Vulkan pesa bem menos para desenhar: o corpo e as lascas são desenhados uma vez e reaproveitados como imagem, os desfoques do brilho dos olhos e da sombra viraram degradês, e a animação roda a 30 quadros por segundo.
- Os cartões não têm mais a sombra escura desfocada, que quase não aparecia no tema escuro e deixava a rolagem mais pesada, principalmente na lista de exercícios.

## [1.6.1] - 2026-12-18

### Corrigido
- Ao trocar de aba, a tela anterior não fica mais aparecendo por um instante por cima da nova: ela sai na hora e a nova entra mais rápido.

## [1.6.0] - 2026-12-18

### Visual
- Logo e ícone novos: uma pedra de obsidiana lapidada em facetas, grafite com o reflexo lilás do app. Usado no ícone do Android e do Windows, nas telas de abertura, no login e na barra lateral.
- Vulkan redesenhado no mesmo estilo do logo: uma pedra de obsidiana com olhos de brasa e lascas de obsidiana girando em volta. Ele flutua, balança, inclina para onde olha e pisca; quando está pensando, as lascas aceleram.

## [1.5.2] - 2026-12-17

### Segurança
- O servidor agora exige senha de no mínimo 8 caracteres com letras e números (a mesma regra do app), inclusive para contas criadas por fora do app.
- O resumo de dados enviado ao Vulkan tem tamanho máximo no servidor, para evitar abuso de custo da IA.
- Backup automático do Android desligado: os dados do app não vão para o backup do Google nem para transferência entre aparelhos (eles voltam pela sincronização da conta).

## [1.5.1] - 2026-12-17

### Alterado
- **Tutorial opcional:** saiu o "Primeiros passos" do Início e a dica fixa no treino. Agora o app pergunta uma única vez se você quer um tour rápido; ele também fica em Configurações → Ajuda → Como usar o app.
- **Fichas prontas** saíram do fim da tela Treinos e ficam num botão no topo (só aparecem sozinhas quando você ainda não tem nenhuma ficha).
- **Ícone mais visível:** o cubo de obsidiana ficou mais claro e brilhante no Windows e no Android.

## [1.5.0] - 2026-12-17

### Adicionado
- **Fichas prontas:** 4 fichas para escolher com um toque (Iniciante corpo inteiro, Em casa sem equipamento, ABC e Superior/Inferior), com prévia dos exercícios antes de usar.
- **Botão "?"** que explica em palavras simples Sequência, Volume, Recordes, 1RM, anilhas e aquecimento.

### Alterado
- Telas vazias (Progresso, Histórico, Corpo, Nutrição) agora têm o Vulkan e dizem exatamente o próximo passo.
- Quem ainda não tem ficha vê "Ver fichas" no Início em vez de um treino vazio.
- Descrições longas de ficha ficam recolhidas, com "Ver mais".

## [1.4.0] - 2026-12-16

### Alterado
- **Visual renovado:** fundo com brilhos de lava e violeta, cards de vidro com borda em gradiente, estatísticas com cores próprias, gráficos coloridos, barra de navegação flutuante no celular e saudação com o seu nome em destaque.
- **Novo Vulkan:** mascote com chifrinhos de cristal, cabelo de fogo, faixa de suor e munhequeiras de atleta, olhos com pupilas que olham em volta e sorriso com brilho de lava. Ele aparece no card do próximo treino e fala com você num balão na tela Início.

### Corrigido
- O botão "Iniciar treino" não estica mais na largura toda no Windows.

## [1.3.0] - 2026-12-12

### Adicionado
- **Novo visual do Vulkan:** um mascote de obsidiana nascido do vulcão, com rachaduras de lava, olhos de brasa e uma chaminha na cabeça. Ele respira, pisca e se anima enquanto pensa.

### Alterado
- O Vulkan conversa de forma mais humana: parágrafos curtos, sem títulos nem listas (a não ser quando você pede uma ficha), e pergunta de volta quando precisa de mais informação.
- Respostas bem mais rápidas (a primeira palavra chega em cerca de 1 segundo).

## [1.2.2] - 2026-12-12

### Adicionado
- Login com Google ativado no Android e no Windows.
- Site do app com política de privacidade e termos de uso: https://ryankksd.github.io/obsidian-body/

## [1.2.1] - 2026-12-12

### Corrigido
- Os treinos de exemplo do Modo Demonstração não são mais enviados para a sua conta no primeiro login: ao abrir com o backend ligado, os dados do demo são descartados.

## [1.2.0] - 2026-12-12

### Adicionado
- **Backend real ativado:** contas com e-mail e senha, sincronização na nuvem entre Android e Windows e o Vulkan com IA de verdade (Gemini).
- Recuperação de senha pelo link do e-mail também no Windows (o app recebe o retorno do navegador).

### Segurança
- Permissões explícitas da Data API: só usuários autenticados acessam as próprias linhas; visitantes não acessam nada.

## [1.1.0] - 2026-12-12

### Alterado
- **Vulkan agora é exclusivamente um assistente de treino.** Ele só responde sobre treino, academia, exercícios, técnica, nutrição para treino e recuperação. Trabalhos, textos, código, traduções e outros assuntos são recusados.
- O limite vale em duas camadas: um filtro no app (que responde na hora, sem gastar a cota da IA) e regras reforçadas no servidor contra pedidos fora do escopo e tentativas de tirar o Vulkan do papel.
- Cumprimentos ("oi", "tudo bem?") recebem uma resposta curta em vez da apresentação completa.
- Modo Demonstração: perguntas de treino sem roteiro pronto agora mostram os assuntos disponíveis.

## [1.0.1] - 2026-12-12

### Corrigido
- Windows: o banco de dados local agora fica na pasta de dados do app (AppData), e não em "Documentos".
- Build de release: compatibilidade com o compilador MSVC mais novo (Windows Hello) e com a API 37 do Android.

## [1.0.0] - 2026-12-12

Primeira versão pública do **Obsidian Body — Forje seu corpo.** 🔥

### Adicionado
- App nativo para **Android** e **Windows** a partir de um único código Flutter.
- **Login** com Google (nativo no Android; navegador + retorno por loopback no Windows) e e-mail/senha com verificação de e-mail e recuperação de senha por link ou código.
- **Sessão persistente** ("Manter conectado", marcado por padrão) guardada no armazenamento seguro do sistema (Keystore / DPAPI), com refresh automático, "Sair" e "Sair de todos os dispositivos".
- **Desbloqueio por biometria/PIN** opcional (digital no Android, Windows Hello).
- **Modo Demonstração** offline com dados de exemplo quando o app é compilado sem chaves do Supabase.
- **Biblioteca com 167 exercícios** em PT-BR (músculo, equipamento, secundários, instruções), busca, filtros e exercícios personalizados.
- **Fichas** (ABC, PPL, Upper/Lower…) com séries, reps, carga, RPE/RIR e tipos de série (aquecimento, normal, drop set, falha).
- **Treino ativo**: registro rápido, "última vez", timer de descanso automático com notificação, cronômetro, notas e sugestão de sobrecarga progressiva.
- **Ferramentas**: calculadora de anilhas, aquecimento e 1RM (Epley/Brzycki).
- **Histórico** com calendário e sequências; **detecção automática de PRs** com celebração de brasas.
- **Progresso**: gráficos por exercício (carga, 1RM estimado, volume), volume semanal por músculo e mapa muscular de calor (frente/costas).
- **Corpo**: medidas com gráficos e fotos de progresso privadas com comparação lado a lado.
- **Nutrição** básica: metas de kcal/macros e água.
- **Conquistas** temáticas ("Rocha Bruta", "Lapidado", "Obsidiana Pura"…) e resumo semanal/mensal.
- **Vulkan**, o agente de IA: chat com streaming, histórico, sugestões rápidas, leitura do seu contexto (com permissão) e criação de fichas salvas com um toque. Chave da IA apenas na Edge Function (Gemini ou Claude).
- **Sincronização offline-first** com Supabase (Postgres + RLS em todas as tabelas).
- Exportação/importação **JSON** e **CSV**, exclusão de conta (LGPD).
- Lembretes de treino configuráveis, kg/lb, descanso padrão, tema escuro/claro.
- CI (analyze + testes) e release automatizado (APK assinado, instalador e zip para Windows).

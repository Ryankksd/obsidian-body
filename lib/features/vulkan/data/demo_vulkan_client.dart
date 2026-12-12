import 'dart:async';

import '../../../core/utils/text_utils.dart';
import 'vulkan_client.dart';

/// Vulkan offline para o Modo Demonstração: respostas roteirizadas na voz
/// do personagem, para que o app seja explorável sem chaves de IA.
class DemoVulkanClient implements VulkanClient {
  const DemoVulkanClient({this.delay = const Duration(milliseconds: 18)});

  final Duration delay;

  @override
  Stream<String> stream({required List<ChatTurn> messages, required String userName, String? context}) async* {
    final last = messages.lastWhere((m) => m.role == 'user', orElse: () => const ChatTurn('user', '')).content;
    final reply = respond(last, userName.isEmpty ? 'atleta' : userName);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final tokens = RegExp(r'\S+\s*|\s+').allMatches(reply).map((m) => m.group(0)!);
    for (final t in tokens) {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      yield t;
    }
  }

  static String respond(String input, String name) {
    final q = normalizeText(input);
    bool has(List<String> words) => words.any(q.contains);

    if (has(['dor', 'lesao', 'machuc', 'formig', 'estal', 'inflam', 'tendin'])) {
      return '$name, para. Dor não é medalha, é sinal.\n\n'
          '**Eu não faço diagnóstico** — quem avalia lesão é médico ou fisioterapeuta. Procure um profissional antes de voltar a carregar essa região.\n\n'
          'Enquanto isso:\n'
          '- Interrompa qualquer exercício que reproduza a dor.\n'
          '- Treine o que não dói, com carga moderada.\n'
          '- Se houver inchaço, perda de força ou dor que piora em repouso, procure atendimento logo.\n\n'
          'Obsidiana trinca quando esfria rápido demais. Respeite o tempo de recuperação.';
    }

    if (has(['ficha', 'rotina', 'monte', 'montar', 'treino novo', 'divisao', 'push pull', 'abc', 'upper'])) {
      return 'Vamos acender a forja, $name. Seis dias, Push Pull Legs, foco em hipertrofia. '
          'Sem treino de enfeite: cada exercício aqui tem função.\n\n'
          '**Como progredir:** dupla progressão. Quando todas as séries baterem o topo da faixa, sobe a carga e volta pro início.\n\n'
          '```ficha\n'
          '{"name":"Push Pull Legs — Forja","description":"Hipertrofia, 6x por semana (PPL x2)","workouts":['
          '{"name":"Push — Peito, Ombro e Tríceps","exercises":['
          '{"name":"Supino reto com barra","sets":4,"reps":8,"rest":150,"rpe":8},'
          '{"name":"Supino inclinado com halteres","sets":3,"reps":10,"rest":120,"rpe":8},'
          '{"name":"Desenvolvimento com halteres","sets":3,"reps":10,"rest":120,"rpe":8},'
          '{"name":"Elevação lateral","sets":4,"reps":15,"rest":60,"rpe":9},'
          '{"name":"Tríceps na polia com corda","sets":3,"reps":12,"rest":60,"rpe":9}]},'
          '{"name":"Pull — Costas e Bíceps","exercises":['
          '{"name":"Barra fixa (pegada pronada)","sets":4,"reps":8,"rest":150,"rpe":8},'
          '{"name":"Remada curvada com barra","sets":3,"reps":10,"rest":120,"rpe":8},'
          '{"name":"Puxada com triângulo","sets":3,"reps":12,"rest":90,"rpe":8},'
          '{"name":"Face pull","sets":3,"reps":15,"rest":60,"rpe":8},'
          '{"name":"Rosca direta com barra","sets":3,"reps":10,"rest":60,"rpe":9}]},'
          '{"name":"Legs — Pernas completas","exercises":['
          '{"name":"Agachamento livre","sets":4,"reps":6,"rest":180,"rpe":8},'
          '{"name":"Levantamento terra romeno","sets":3,"reps":8,"rest":150,"rpe":8},'
          '{"name":"Leg press 45°","sets":3,"reps":12,"rest":120,"rpe":8},'
          '{"name":"Mesa flexora","sets":3,"reps":12,"rest":90,"rpe":9},'
          '{"name":"Panturrilha em pé","sets":4,"reps":12,"rest":60,"rpe":9}]}]}\n'
          '```\n\n'
          'Toque em **Salvar ficha** e ela vai direto pra sua biblioteca. Agora é calor e repetição.';
    }

    if (has(['sem barra', 'substitu', 'trocar', 'nao tenho', 'sem halter', 'em casa', 'alternativa'])) {
      return 'Falta de equipamento não é desculpa, $name — é só outra rota até a mesma cratera.\n\n'
          '**Sem barra hoje:**\n'
          '- Supino reto com barra → **Supino reto com halteres** ou **Flexão de braço** com pés elevados\n'
          '- Remada curvada → **Remada unilateral com halter (serrote)**\n'
          '- Agachamento livre → **Agachamento búlgaro** ou **Agachamento goblet**\n'
          '- Levantamento terra → **Stiff com halteres** + **Elevação pélvica**\n\n'
          'Mantenha o mesmo padrão de movimento e o mesmo esforço (RPE 8). O músculo não sabe o nome do equipamento; ele sente a tensão.';
    }

    if (has(['estagn', 'parado', 'nao evolu', 'travado', 'plato', 'platô'])) {
      return 'Estagnação é magma parado, $name. Vira pedra-pomes: leve e oca.\n\n'
          'Plano de três semanas pra quebrar o platô:\n'
          '1. **Semana 1:** mesma carga, +1 rep por série. Registre o RPE com honestidade.\n'
          '2. **Semana 2:** mude a faixa — se treinava 8–10, vá para 5–6 com +5% de carga.\n'
          '3. **Semana 3:** volte à faixa original. Você vai encontrar força nova.\n\n'
          'E confira o básico: sono, proteína (1,6–2,2 g/kg) e frequência. Sem isso, não existe técnica que salve.';
    }

    if (has(['progress', 'subir carga', 'aumentar', 'quando subir', 'sobrecarga'])) {
      return 'Regra simples, $name, e funciona há décadas: **dupla progressão**.\n\n'
          '- Escolha uma faixa (ex.: 8–12 reps).\n'
          '- Quando **todas** as séries baterem 12 com técnica limpa, suba a menor carga possível (+2,5 kg em compostos, +1–2 kg em isolados).\n'
          '- Volte para 8 reps e recomece a escalada.\n\n'
          'O app já mostra essa sugestão no treino em andamento. Pressão constante, não explosão de um dia.';
    }

    if (has(['proteina', 'caloria', 'dieta', 'comer', 'nutri', 'agua', 'creatina', 'carbo'])) {
      return 'Forja sem combustível só produz fumaça, $name.\n\n'
          '**Orientação geral** (não substitui nutricionista):\n'
          '- **Proteína:** 1,6 a 2,2 g por kg de peso por dia, dividida em 3–5 refeições.\n'
          '- **Calorias:** para ganhar massa, superávit leve (+250 a 400 kcal). Para secar, déficit moderado (−300 a −500 kcal).\n'
          '- **Água:** cerca de 35 ml/kg, mais nos dias de treino.\n'
          '- **Creatina monoidratada:** 3–5 g/dia é o suplemento mais estudado que existe.\n\n'
          'Configure suas metas na aba Nutrição. Se tiver alguma condição de saúde, procure um nutricionista.';
    }

    if (has(['evolu', 'como estou', 'analis', 'progresso', 'resultado'])) {
      return 'Olhei seus números, $name.\n\n'
          '- **Constância:** você vem mantendo a sequência semanal. É isso que transforma rocha em vidro.\n'
          '- **Recordes:** o supino e o agachamento subiram nas últimas semanas. Reconheço — foi conquistado.\n'
          '- **Ponto de atenção:** o volume de costas está abaixo do de peito. Equilibre com mais 3–4 séries de remada por semana, ou seus ombros vão cobrar a conta.\n\n'
          'Continue. Pedra bruta não vira obsidiana sem calor.';
    }

    return 'Boa pergunta de treino, $name — mas no **Modo Demonstração** eu respondo só com roteiros prontos, '
        'sem a IA de verdade.\n\n'
        'Teste um destes assuntos:\n'
        '- **Montar uma ficha** (ex.: "monte uma ficha PPL")\n'
        '- **Analisar minha evolução**\n'
        '- **Quando subir a carga**\n'
        '- **Substituir exercício** (ex.: "tô sem barra hoje")\n'
        '- **Proteína e calorias**\n'
        '- **Estagnação**\n\n'
        '_Para respostas completas a qualquer dúvida de treino, configure o Supabase e a chave de IA (docs/SETUP.md)._';
  }
}

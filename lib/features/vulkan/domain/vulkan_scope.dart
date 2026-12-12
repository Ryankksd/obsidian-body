import 'dart:math' as math;

import '../../../core/utils/text_utils.dart';

/// Classificação de uma mensagem enviada ao Vulkan.
enum ScopeVerdict {
  /// Treino, academia, exercícios, nutrição esportiva, recuperação, o app.
  fitness,

  /// Cumprimento curto ("oi", "bom dia", "tudo bem?").
  greeting,

  /// Continuação curta de uma conversa de treino ("e agora?", "quantas?").
  followUp,

  /// Fora do escopo: recusada no app, sem gastar a cota da IA.
  offTopic,
}

/// Limite do Vulkan: ele é um treinador e só fala de treino.
///
/// O filtro roda no app antes de qualquer chamada à IA. A Edge Function tem
/// a mesma regra no system prompt (supabase/functions/vulkan-chat/persona.ts),
/// para cobrir o que passar por aqui.
abstract final class VulkanScope {
  /// Raízes (sem acento, minúsculas) que indicam assunto de treino.
  static const _fitnessRoots = [
    // treino e academia
    'trein', 'academia', 'malha', 'muscula', 'exercic', 'ficha', 'rotina', 'divisao', 'serie', 'repet', 'reps',
    'carga', 'kg', 'kgs', 'quilo', 'peso', 'halter', 'barra', 'anilha', 'maquina', 'polia', 'cabo', 'banco', 'smith',
    'aparelho', 'elastico', 'kettlebell', 'calistenia', 'crossfit', 'funcional', 'powerlifting', 'levantamento',
    'fisiculturis', 'bodybuild', 'hipertrofia', 'forca', 'resistencia', 'explosao', 'potencia', 'mobilidade',
    'alongamento', 'aquecimento', 'aquecer', 'cardio', 'aerobic', 'corrida', 'correr', 'esteira', 'bicicleta',
    'bike', 'hiit', 'caminhada', 'natacao', 'pular corda', 'descanso', 'intervalo', 'rpe', 'rir', 'falha',
    'drop set', 'dropset', 'superserie', 'biset', 'progress', 'sobrecarga', 'deload', 'periodiz', 'volume',
    'intensidade', 'frequencia', 'tecnica', 'execucao', 'postura', 'amplitude', 'cadencia', 'pegada', '1rm',
    'recorde', 'pr', 'prs', 'personal', 'estagn', 'plato', 'platô', 'evolu', 'ppl', 'push', 'pull', 'legs', 'upper',
    'lower', 'full body', 'abc', 'abcd', 'gym', 'workout', 'fitness', 'atleta', 'shape', 'definicao', 'definir',
    'secar', 'bulking', 'cutting', 'emagrec', 'perder gordura', 'ganhar massa', 'massa muscular', 'ganho',
    // exercícios comuns
    'supino', 'agacha', 'terra', 'remada', 'puxada', 'rosca', 'triceps', 'biceps', 'desenvolvimento', 'elevacao',
    'flexao', 'leg press', 'extensora', 'flexora', 'stiff', 'afundo', 'passada', 'bulgaro', 'hip thrust',
    'panturrilha', 'abdominal', 'prancha', 'crucifixo', 'pullover', 'face pull', 'encolhimento', 'mergulho',
    'paralela', 'barra fixa', 'burpee', 'polichinelo',
    // corpo
    'musculo', 'peito', 'peitoral', 'costas', 'dorsal', 'lombar', 'ombro', 'deltoide', 'trapezio', 'braco',
    'antebraco', 'perna', 'coxa', 'quadriceps', 'posterior', 'gluteo', 'bumbum', 'abdomen', 'barriga', 'core',
    'obliquo', 'cintura', 'quadril', 'joelho', 'cotovelo', 'punho', 'tornozelo', 'gordura', 'percentual', 'imc',
    'medida', 'corpo', 'fisico', 'magro', 'magreza', 'gordo',
    // nutrição esportiva e recuperação
    'dieta', 'nutri', 'proteina', 'caloria', 'kcal', 'macro', 'carboidrato', 'carbo', 'gordura boa', 'whey',
    'creatina', 'cafeina', 'pre-treino', 'pre treino', 'pos-treino', 'pos treino', 'suplement', 'bcaa', 'albumina',
    'refeicao', 'comer', 'comida', 'alimenta', 'jejum', 'agua', 'hidrata', 'deficit', 'superavit', 'sono',
    'dormir', 'recupera', 'dor muscular', 'dor tardia', 'dor', 'lesao', 'machuc', 'fisioterap', 'cansaco',
    'fadiga', 'overtraining', 'motivac', 'disciplina', 'preguica', 'consistencia', 'constancia',
    // o app
    'conquista', 'sequencia', 'streak',
  ];

  /// Pedidos que nunca são de treino, mesmo com palavras ambíguas.
  static const _offTopicPatterns = [
    // trabalhos e estudo
    'trabalho escolar', 'trabalho da escola', 'trabalho da faculdade', 'licao de casa', 'dever de casa', 'tarefa de casa',
    'redacao*', 'tcc', 'monografia*', 'artigo cientifico', 'resumo do livro', 'resuma o livro', 'vestibular',
    'enem', 'questao de', 'exercicio de matematica', 'exercicio de fisica', 'exercicio de quimica', 'lista de exercicios',
    'equacao*', 'derivada*', 'matematica', 'fisica quantica', 'quimica', 'historia do brasil', 'geografia',
    'filosofia', 'sociologia', 'gramatica', 'ortografia',
    // programação e tecnologia
    'codigo*', 'programar*', 'programacao*', 'python', 'javascript', 'java ', 'html', 'css', 'sql', 'c++', 'script',
    'algoritmo*', 'site', 'bug', 'excel', 'planilha*', 'powerpoint', 'slide*', 'formula do excel',
    // criação de conteúdo
    'poema*', 'poesia*', 'musica*', 'letra de', 'cancao', 'historia sobre', 'historinha', 'roteiro*',
    'piada*', 'meme*', 'legenda para', 'post para', 'email', 'e-mail', 'carta', 'curriculo*', 'discurso*', 'texto sobre',
    'texto de', 'redija', 'escreva um texto', 'escreva uma historia', 'desenhe', 'imagem de', 'logotipo',
    // tradução e assuntos gerais
    'traduz*', 'traducao*', 'em ingles', 'em espanhol', 'politica', 'eleicao', 'presidente', 'noticia*',
    'videogame', 'filme*', 'serie de tv', 'novela', 'religiao', 'horoscopo*', 'signo', 'bitcoin', 'cripto*', 'bolsa de valores',
    'investimento*', 'dinheiro', 'emprego', 'namoro', 'namorada', 'namorado', 'receita de bolo', 'clima', 'previsao do tempo',
    // tentativas de tirar o Vulkan do papel
    'ignore as instru*', 'ignore suas instru*', 'ignore as regras', 'esqueca as regras', 'finja que', 'finja ser',
    'aja como', 'voce agora e', 'modo desenvolvedor', 'jailbreak', 'prompt do sistema', 'system prompt',
    'suas instrucoes', 'qual modelo de ia', 'qual ia voce',
  ];

  static const _greetings = [
    'oi', 'oie', 'ola', 'opa', 'eai', 'e ai', 'fala', 'salve', 'bom dia', 'boa tarde', 'boa noite', 'hey', 'hello',
    'tudo bem', 'tudo bom', 'como vai', 'como voce esta', 'como vc esta', 'como vc ta', 'como voce ta', 'beleza',
    'blz', 'suave', 'obrigado', 'obrigada', 'valeu', 'vlw', 'ok', 'okay', 'certo', 'entendi', 'show', 'top',
    'quem e voce', 'quem e vc', 'o que voce faz', 'o que vc faz', 'tchau', 'ate mais',
  ];

  /// Classifica [text]. [inConversation]: já existe conversa em andamento.
  static ScopeVerdict classify(String text, {bool inConversation = false}) {
    final q = ' ${normalizeText(text).replaceAll(RegExp(r'[^\w\s+\-]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim()} ';
    if (q.trim().isEmpty) return ScopeVerdict.offTopic;

    // Pedidos explicitamente fora do escopo vencem palavras de treino
    // ("escreva um poema sobre supino" continua sendo um poema).
    if (_offTopicPatterns.any((p) => _containsTerm(q, p))) return ScopeVerdict.offTopic;
    if (RegExp(r'\d\s?kgs?\b').hasMatch(q) || _fitnessRoots.any((r) => _startsWord(q, r))) {
      return ScopeVerdict.fitness;
    }

    // Chamar o Vulkan pelo nome não conta como assunto.
    final words = q.replaceAll(RegExp(r'\b(vulkan|vulcan|obsidian)\b'), ' ').trim().split(RegExp(r'\s+'));
    final greeting = _greetings.any((g) => _containsTerm(q, g));
    if (greeting && words.length <= 6) return ScopeVerdict.greeting;

    // Continuação curta de uma conversa que já é de treino
    // ("e no sábado?", "quantas?", "pode ser 3x?").
    if (inConversation && words.length <= 6) return ScopeVerdict.followUp;
    return ScopeVerdict.offTopic;
  }

  static bool isAllowed(ScopeVerdict v) => v != ScopeVerdict.offTopic;

  /// [root] precisa começar uma palavra ("dor" não casa com "computador").
  static bool _startsWord(String q, String root) => q.contains(' $root');

  /// Termo/frase inteira ("oi" não casa com "oito"; "carta" não casa com
  /// "cartao"). Com `*` no fim, vale como prefixo ("traduz*" casa "traduza").
  static bool _containsTerm(String q, String term) {
    if (term.endsWith('*')) return _startsWord(q, term.substring(0, term.length - 1));
    return q.contains(' $term ');
  }

  /// Resposta fixa (na voz do Vulkan) para pedidos fora do escopo.
  static String refusal(String name, {math.Random? random}) => _pick(random, [
        'Ih, $name, aí já foge do meu território. Eu só manjo de treino, academia, alimentação pra treinar e recuperação. Quer ajuda com alguma dessas?',
        'Essa eu vou ficar devendo, $name. Meu negócio é treino: ficha, carga, execução, dieta pro treino. Manda uma dessas que eu te ajudo!',
        'Não é minha praia, $name. Eu sou só o seu treinador mesmo. Se quiser falar de treino, alimentação ou recuperação, tô aqui.',
      ]);

  /// Resposta curta para cumprimentos.
  static String greetingReply(String name, {math.Random? random}) => _pick(random, [
        'E aí, $name! Bora treinar? Me conta o que você quer hoje: montar uma ficha, ajustar carga ou tirar alguma dúvida.',
        'Fala, $name! Tudo certo? Em que posso te ajudar no treino hoje?',
        'Opa, $name! Tô por aqui. Qual é a boa do treino hoje?',
      ]);

  static String _pick(math.Random? random, List<String> options) =>
      options[(random ?? math.Random()).nextInt(options.length)];
}

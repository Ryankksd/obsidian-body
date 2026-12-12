/// Rótulos PT-BR para grupos musculares e equipamentos.
abstract final class Labels {
  static const muscles = <String, String>{
    'chest': 'Peito',
    'back': 'Costas',
    'shoulders': 'Ombros',
    'biceps': 'Bíceps',
    'triceps': 'Tríceps',
    'forearms': 'Antebraço',
    'quads': 'Quadríceps',
    'hamstrings': 'Posteriores',
    'glutes': 'Glúteos',
    'calves': 'Panturrilhas',
    'abs': 'Abdômen',
    'traps': 'Trapézio',
    'lowerBack': 'Lombar',
    'adductors': 'Adutores',
    'cardio': 'Cardio / Corpo todo',
  };

  static const equipment = <String, String>{
    'barbell': 'Barra',
    'dumbbell': 'Halteres',
    'machine': 'Máquina',
    'cable': 'Polia / Cabo',
    'bodyweight': 'Peso corporal',
    'kettlebell': 'Kettlebell',
    'band': 'Elástico',
    'smith': 'Smith',
    'ezbar': 'Barra W',
    'other': 'Outro',
  };

  static String muscle(String key) => muscles[key] ?? key;
  static String equip(String key) => equipment[key] ?? key;

  static List<String> splitMuscles(String csv) =>
      csv.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
}

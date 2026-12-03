class FallbackDilemma {
  static const Map<String, dynamic> defaultQuestion = {
    'titles': {
      'tr': 'Sosyal bir ikilem:',
      'en': 'A social dilemma:',
    },
    'options': {
      'tr': {
        'a': 'Herkesin yalan söylediğini anında anlamak',
        'b': 'Kendi söylediğin hiçbir yalanın anlaşılmaması',
      },
      'en': {
        'a': 'Instantly know whenever anyone lies to you',
        'b': 'Never get caught in any lie you ever tell',
      },
    },
    'title': 'Sosyal bir ikilem:',
    'option_a': 'Herkesin yalan söylediğini anında anlamak',
    'option_b': 'Kendi söylediğin hiçbir yalanın anlaşılmaması',
    'traits': {
      'pragmatism': 0.5,
      'risk': 0.2,
      'individualism': 0.4,
    },
  };
}

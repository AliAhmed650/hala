/// Offline, rule-based helper: no model and nothing leaves the phone.
library;

String normalizeText(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[ً-ْـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'[^a-z0-9ء-ي]+'), ' ')
    .trim();

/// Words without the Arabic article and joined prepositions.
List<String> _tokens(String normalized) => [
      for (final w in normalized.split(' '))
        w.replaceFirst(RegExp(r'^(وال|بال|فال|لل|ال)(?=.{3,})'), '')
    ];

/// Short keywords must match a whole word; longer ones may be a prefix.
bool _has(String text, List<String> tokens, String keyword) {
  final k = normalizeText(keyword);
  if (k.contains(' ')) return text.contains(k);
  final bare = _tokens(k).first;
  return tokens.any((t) => bare.length <= 3 ? t == bare : t.startsWith(bare));
}

const _keywords = <String, List<String>>{
  'cycle-basics': ['الدورة', 'البريود', 'العادة', 'طول الدورة', 'period', 'cycle'],
  'phases': ['مراحل', 'مرحلة', 'الجريبية', 'الأصفرية', 'phase', 'luteal', 'follicular'],
  'hormones': ['هرمونات', 'استروجين', 'بروجسترون', 'hormone', 'estrogen', 'progesterone'],
  'ovulation': ['تبويض', 'اباضة', 'بويضة', 'خصوبة', 'ovulation', 'fertile', 'egg'],
  'discharge': ['افرازات', 'افراز', 'حكة', 'حرقان', 'ريحة', 'رائحة', 'discharge', 'itch', 'odor', 'smell'],
  'pms': ['قبل الدورة', 'قبل البريود', 'انتفاخ', 'منتفخة', 'الثدي', 'صدري', 'pms', 'premenstrual', 'bloating', 'before my period'],
  'late': ['تأخر', 'تأخرت', 'اتأخرت', 'متأخرة', 'منزلتش', 'مجتش', 'late', 'missed', 'delayed'],
  'irregular': ['منتظمة', 'انتظام', 'ملخبطة', 'لخبطة', 'irregular', 'irregularity'],
  'pain': ['مغص', 'وجع', 'الم', 'تقلصات', 'بطني', 'ضهري', 'cramp', 'pain', 'hurt'],
  'heavy': ['غزير', 'نزيف', 'جلطات', 'تكتلات', 'heavy', 'bleeding', 'clot'],
  'pcos': ['تكيس', 'تكيسات', 'المبايض', 'pcos', 'polycystic'],
  'endometriosis': ['المهاجرة', 'بطانة الرحم المهاجرة', 'endometriosis'],
  'hormone-disorders': ['الغدة', 'درقية', 'هرمون الحليب', 'اضطراب الهرمونات', 'thyroid', 'prolactin'],
  'anemia': ['انيميا', 'فقر الدم', 'حديد', 'دوخة', 'anemia', 'anaemia', 'iron', 'dizzy'],
  'hygiene': ['نظافة', 'فوطة', 'تامبون', 'كأس', 'استحمام', 'hygiene', 'pad', 'tampon', 'cup', 'shower'],
  'nutrition': ['أكل', 'اكل', 'تغذية', 'مشروبات', 'food', 'eat', 'diet', 'nutrition'],
  'exercise': ['رياضة', 'تمارين', 'تمرين', 'جيم', 'exercise', 'sport', 'gym', 'workout'],
  'sleep-mood': ['نوم', 'انام', 'ارق', 'مزاج', 'عصبية', 'sleep', 'insomnia', 'mood'],
  'mental': ['اكتئاب', 'قلق', 'توتر', 'حزينة', 'نفسية', 'بعيط', 'anxiety', 'depressed', 'stress', 'sad'],
  'red-flags': ['دكتورة', 'دكتور', 'طبيبة', 'الطبيب', 'طوارئ', 'خطر', 'doctor', 'emergency', 'gynecologist'],
};

/// Up to [max] article ids, best match first.
List<String> matchArticles(String question, {int max = 2}) {
  final text = normalizeText(question);
  final tokens = _tokens(text);
  final scores = <String, int>{};
  _keywords.forEach((id, words) {
    var score = 0;
    for (final w in words) {
      // Generic words about periods should lose to a specific topic.
      if (_has(text, tokens, w)) score += id == 'cycle-basics' ? 1 : 2;
    }
    if (score > 0) scores[id] = score;
  });
  final ids = scores.keys.toList()
    ..sort((a, b) => scores[b]!.compareTo(scores[a]!));
  return ids.take(max).toList();
}

bool _any(String text, List<String> tokens, List<String> words) =>
    words.any((w) => _has(text, tokens, w));

bool isSelfHarm(String question) {
  final text = normalizeText(question);
  return _any(text, _tokens(text), const [
    'انتحر', 'انتحار', 'اموت نفسي', 'عايزة اموت', 'نفسي اموت', 'اذي نفسي', //
    'أأذي نفسي', 'suicide', 'kill myself', 'want to die', 'hurt myself'
  ]);
}

/// Errs on the side of showing the emergency note.
bool isUrgent(String question) {
  final text = normalizeText(question);
  final t = _tokens(text);
  bool any(List<String> w) => _any(text, t, w);
  final bleeding = any(const ['نزيف', 'بنزف', 'دم', 'bleeding', 'bleed']);
  final pain = any(const ['وجع', 'الم', 'مغص', 'pain', 'cramp']);
  final strong = any(const [
    'غزير', 'جامد', 'شديد', 'كتير', 'مش بيقف', 'مفاجئ', 'فجأة', 'مش قادرة', //
    'heavy', 'severe', 'sudden', 'unbearable', 'soaking', 'won t stop'
  ]);
  return any(const [
        'اغماء', 'اغمي', 'هيغمي', 'بيغمي', 'faint', 'passed out', //
        'سخونية', 'حمى', 'حرارة عالية', 'fever'
      ]) ||
      (strong && (bleeding || pain)) ||
      (any(const ['حامل', 'حمل', 'pregnant', 'pregnancy']) && (bleeding || pain));
}

bool asksAboutMedicine(String question) {
  final text = normalizeText(question);
  return _any(text, _tokens(text), const [
    'دواء', 'ادوية', 'مسكن', 'جرعة', 'برشام', 'حبوب', 'علاج', //
    'medicine', 'medication', 'painkiller', 'dose', 'pill'
  ]);
}

enum RecordQuestion { nextPeriod, cycleDay }

RecordQuestion? recordQuestion(String question) {
  final text = normalizeText(question);
  final t = _tokens(text);
  bool any(List<String> w) => _any(text, t, w);
  if (any(const ['يوم كام', 'انهي يوم', 'what day'])) {
    return RecordQuestion.cycleDay;
  }
  if (any(const ['امتى', 'متى', 'معاد', 'ميعاد', 'موعد', 'when']) &&
      any(const ['دورتي', 'الدورة', 'البريود', 'period'])) {
    return RecordQuestion.nextPeriod;
  }
  return null;
}

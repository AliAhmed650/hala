/// All dates are stored as UTC midnight so DST changes never shift a day.
DateTime dayOf(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime today() => dayOf(DateTime.now());
String dayKey(DateTime d) => dayOf(d).toIso8601String().substring(0, 10);
DateTime parseDay(String s) => dayOf(DateTime.parse(s));
int daysBetween(DateTime a, DateTime b) => dayOf(b).difference(dayOf(a)).inDays;
DateTime addDays(DateTime d, int n) => dayOf(d).add(Duration(days: n));

class Period {
  Period({
    required this.id,
    required this.start,
    this.end,
    this.spottingBefore = false,
    this.spottingAfter = false,
    this.clots = false,
    this.notes = '',
  });

  final String id;
  DateTime start;
  DateTime? end;
  bool spottingBefore, spottingAfter, clots;
  String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'start': dayKey(start),
        'end': end == null ? null : dayKey(end!),
        'spottingBefore': spottingBefore,
        'spottingAfter': spottingAfter,
        'clots': clots,
        'notes': notes,
      };

  factory Period.fromJson(Map<String, dynamic> j) => Period(
        id: j['id'] as String,
        start: parseDay(j['start'] as String),
        end: j['end'] == null ? null : parseDay(j['end'] as String),
        spottingBefore: j['spottingBefore'] == true,
        spottingAfter: j['spottingAfter'] == true,
        clots: j['clots'] == true,
        notes: (j['notes'] ?? '') as String,
      );
}

class DayLog {
  /// 0 none, 1 spotting, 2 light, 3 medium, 4 heavy. null = not recorded.
  int? flow;
  Set<String> physical = {};
  Set<String> mood = {};
  Set<String> discharge = {};
  Set<String> painAt = {};
  int? pain; // 0..10
  double? sleepHours;
  int? waterCups;
  int? activity; // 0..3
  bool exercised = false;
  int? appetite; // 0 low, 1 normal, 2 high
  String notes = '';
  int? pregnancyTest; // 0 negative, 1 positive, 2 unclear

  bool get isEmpty =>
      flow == null &&
      physical.isEmpty &&
      mood.isEmpty &&
      discharge.isEmpty &&
      painAt.isEmpty &&
      pain == null &&
      sleepHours == null &&
      waterCups == null &&
      activity == null &&
      !exercised &&
      appetite == null &&
      pregnancyTest == null &&
      notes.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'flow': flow,
        'physical': physical.toList(),
        'mood': mood.toList(),
        'discharge': discharge.toList(),
        'painAt': painAt.toList(),
        'pain': pain,
        'sleep': sleepHours,
        'water': waterCups,
        'activity': activity,
        'exercised': exercised,
        'appetite': appetite,
        'notes': notes,
        'pregnancyTest': pregnancyTest,
      };

  static DayLog fromJson(Map<String, dynamic> j) {
    Set<String> set(String k) => Set<String>.from((j[k] ?? const []) as List);
    return DayLog()
      ..flow = j['flow'] as int?
      ..physical = set('physical')
      ..mood = set('mood')
      ..discharge = set('discharge')
      ..painAt = set('painAt')
      ..pain = j['pain'] as int?
      ..sleepHours = (j['sleep'] as num?)?.toDouble()
      ..waterCups = j['water'] as int?
      ..activity = j['activity'] as int?
      ..exercised = j['exercised'] == true
      ..appetite = j['appetite'] as int?
      ..notes = (j['notes'] ?? '') as String
      ..pregnancyTest = j['pregnancyTest'] as int?;
  }

  DayLog copy() => DayLog.fromJson(toJson());
}

class Medication {
  Medication({
    required this.id,
    this.name = '',
    this.dose = '',
    Set<int>? times,
    required this.start,
    this.end,
    this.notes = '',
    this.remind = true,
  }) : times = times ?? {};

  final String id;
  String name, dose, notes;

  /// Minutes after midnight; one entry per daily use.
  Set<int> times;
  DateTime start;
  DateTime? end;
  bool remind;

  bool activeOn(DateTime d) =>
      !d.isBefore(start) && (end == null || !d.isAfter(end!));

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dose': dose,
        'times': times.toList(),
        'start': dayKey(start),
        'end': end == null ? null : dayKey(end!),
        'notes': notes,
        'remind': remind,
      };

  factory Medication.fromJson(Map<String, dynamic> j) => Medication(
        id: j['id'] as String,
        name: j['name'] as String,
        dose: (j['dose'] ?? '') as String,
        times: Set<int>.from(j['times'] as List),
        start: parseDay(j['start'] as String),
        end: j['end'] == null ? null : parseDay(j['end'] as String),
        notes: (j['notes'] ?? '') as String,
        remind: j['remind'] != false,
      );
}

class Appointment {
  Appointment({required this.id, required this.title, required this.at});
  final String id;
  String title;

  /// Local wall-clock time.
  DateTime at;

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'at': at.toIso8601String()};

  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
      id: j['id'] as String,
      title: j['title'] as String,
      at: DateTime.parse(j['at'] as String));
}

/// Every reminder is off until the user turns it on.
class ReminderSettings {
  Set<String> enabled = {};
  Map<String, int> times = {};
  int daysBefore = 3;
  bool hideContent = true;

  int timeOf(String kind) => times[kind] ?? (kind == 'daily' ? 21 * 60 : 10 * 60);

  Map<String, dynamic> toJson() => {
        'enabled': enabled.toList(),
        'times': times,
        'daysBefore': daysBefore,
        'hideContent': hideContent,
      };

  static ReminderSettings fromJson(Map<String, dynamic> j) => ReminderSettings()
    ..enabled = Set<String>.from((j['enabled'] ?? const []) as List)
    ..times = Map<String, int>.from((j['times'] ?? const {}) as Map)
    ..daysBefore = (j['daysBefore'] ?? 3) as int
    ..hideContent = j['hideContent'] != false;
}

enum Regularity { regular, irregular, unknown }

class Profile {
  String name = '';
  DateTime? birth;
  String lang = 'ar';
  String theme = 'pink';
  bool dark = false;
  double fontScale = 1;
  int? typicalCycle;
  int? typicalPeriod;
  Regularity regularity = Regularity.unknown;
  Set<String> pms = {};
  bool onboarded = false;

  int? accent; // custom colour, overrides the theme seed
  bool squareDays = false;
  bool gradient = true;
  Set<String> favorites = {};
  ReminderSettings reminders = ReminderSettings();
  bool aiShareData = false;

  Map<String, dynamic> toJson() => {
        'name': name,
        'birth': birth == null ? null : dayKey(birth!),
        'lang': lang,
        'theme': theme,
        'dark': dark,
        'fontScale': fontScale,
        'typicalCycle': typicalCycle,
        'typicalPeriod': typicalPeriod,
        'regularity': regularity.name,
        'pms': pms.toList(),
        'onboarded': onboarded,
        'accent': accent,
        'squareDays': squareDays,
        'gradient': gradient,
        'favorites': favorites.toList(),
        'reminders': reminders.toJson(),
        'aiShareData': aiShareData,
      };

  static Profile fromJson(Map<String, dynamic> j) => Profile()
    ..name = (j['name'] ?? '') as String
    ..birth = j['birth'] == null ? null : parseDay(j['birth'] as String)
    ..lang = (j['lang'] ?? 'ar') as String
    ..theme = (j['theme'] ?? 'pink') as String
    ..dark = j['dark'] == true
    ..fontScale = (j['fontScale'] as num?)?.toDouble() ?? 1
    ..typicalCycle = j['typicalCycle'] as int?
    ..typicalPeriod = j['typicalPeriod'] as int?
    ..regularity = Regularity.values.firstWhere(
        (r) => r.name == j['regularity'],
        orElse: () => Regularity.unknown)
    ..pms = Set<String>.from((j['pms'] ?? const []) as List)
    ..onboarded = j['onboarded'] == true
    ..accent = j['accent'] as int?
    ..squareDays = j['squareDays'] == true
    ..gradient = j['gradient'] != false
    ..favorites = Set<String>.from((j['favorites'] ?? const []) as List)
    ..reminders = ReminderSettings.fromJson(
        (j['reminders'] ?? const <String, dynamic>{}) as Map<String, dynamic>)
    ..aiShareData = j['aiShareData'] == true;
}

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

extension L10n on BuildContext {
  bool get isAr => Localizations.localeOf(this).languageCode == 'ar';
  String t(String ar, String en) => isAr ? ar : en;
  String fmt(DateTime d, [String pattern = 'd MMMM yyyy']) =>
      DateFormat(pattern, isAr ? 'ar' : 'en').format(d);
}

/// id -> (Arabic, English). Ids are what gets stored.
typedef Options = Map<String, (String, String)>;

const Options physicalSymptoms = {
  'cramps': ('مغص', 'Cramps'),
  'abdomen': ('ألم أسفل البطن', 'Lower abdominal pain'),
  'back': ('ألم أسفل الظهر', 'Lower back pain'),
  'breast': ('ألم الثدي', 'Breast tenderness'),
  'headache': ('صداع', 'Headache'),
  'dizzy': ('دوخة', 'Dizziness'),
  'nausea': ('غثيان', 'Nausea'),
  'bloating': ('انتفاخ', 'Bloating'),
  'gas': ('غازات', 'Gas'),
  'constipation': ('إمساك', 'Constipation'),
  'diarrhea': ('إسهال', 'Diarrhea'),
  'fatigue': ('تعب وإرهاق', 'Fatigue'),
  'muscle': ('آلام العضلات', 'Muscle aches'),
  'acne': ('حب الشباب', 'Acne'),
  'appetiteChange': ('تغير الشهية', 'Appetite change'),
  'weight': ('تغير الوزن', 'Weight change'),
  'sleep': ('اضطراب النوم', 'Sleep trouble'),
  'hotFlash': ('هبات ساخنة', 'Hot flashes'),
  'sweating': ('تعرق', 'Sweating'),
  'nightSweat': ('تعرق ليلي', 'Night sweats'),
  'dryness': ('جفاف مهبلي', 'Vaginal dryness'),
  'sugar': ('رغبة في السكريات', 'Sugar cravings'),
};

const Options moods = {
  'happy': ('سعادة', 'Happy'),
  'sad': ('حزن', 'Sad'),
  'anxious': ('قلق', 'Anxious'),
  'stressed': ('توتر', 'Stressed'),
  'irritable': ('عصبية', 'Irritable'),
  'swings': ('تقلب المزاج', 'Mood swings'),
  'sensitive': ('حساسية زائدة', 'Sensitive'),
  'crying': ('رغبة في البكاء', 'Tearful'),
  'alone': ('رغبة في العزلة', 'Want to be alone'),
  'focus': ('صعوبة التركيز', 'Poor focus'),
  'lowEnergy': ('طاقة منخفضة', 'Low energy'),
  'calm': ('راحة وهدوء', 'Calm'),
};

const Options discharges = {
  'none': ('لا يوجد', 'None'),
  'clear': ('شفافة', 'Clear'),
  'white': ('بيضاء', 'White'),
  'creamy': ('كريمية', 'Creamy'),
  'watery': ('مائية', 'Watery'),
  'stretchy': ('مخاطية ومطاطية', 'Stretchy'),
  'brown': ('بنية', 'Brown'),
  'pink': ('وردية', 'Pink'),
  'odor': ('رائحة غير معتادة', 'Unusual odor'),
  'itch': ('حكة', 'Itching'),
  'burn': ('حرقان', 'Burning'),
};

const Options painPlaces = {
  'abdomen': ('أسفل البطن', 'Lower abdomen'),
  'right': ('الجانب الأيمن', 'Right side'),
  'left': ('الجانب الأيسر', 'Left side'),
  'back': ('أسفل الظهر', 'Lower back'),
  'breast': ('الثدي', 'Breast'),
  'head': ('الرأس', 'Head'),
  'other': ('أماكن أخرى', 'Other'),
};

const flowNames = [
  ('لا يوجد', 'None'),
  ('تنقيط', 'Spotting'),
  ('خفيف', 'Light'),
  ('متوسط', 'Medium'),
  ('غزير', 'Heavy'),
];

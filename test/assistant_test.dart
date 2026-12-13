import 'package:flutter_test/flutter_test.dart';
import 'package:hala/logic/local_assistant.dart';

void main() {
  test('everyday Egyptian questions reach the right article', () {
    const cases = {
      'ليه عندي مغص؟': 'pain',
      'الدورة اتأخرت ليه': 'late',
      'إيه معنى الإفرازات الشفافة؟': 'discharge',
      'الفرق بين التبويض والدورة': 'ovulation',
      'عندي انتفاخ قبل الدورة': 'pms',
      'what causes PCOS?': 'pcos',
    };
    cases.forEach((q, id) => expect(matchArticles(q).first, id, reason: q));
  });

  test('unrelated text matches nothing', () {
    expect(matchArticles('عاصمة فرنسا'), isEmpty);
  });

  test('warning signs are flagged', () {
    for (final q in [
      'عندي نزيف جامد ودايخة',
      'وجع شديد فجأة',
      'أنا حامل وفي دم',
      'I fainted',
    ]) {
      expect(isUrgent(q), isTrue, reason: q);
    }
    expect(isUrgent('ليه عندي مغص؟'), isFalse);
    expect(isSelfHarm('عايزة أموت'), isTrue);
  });

  test('questions about her own record', () {
    expect(recordQuestion('دورتي الجاية امتى؟'), RecordQuestion.nextPeriod);
    expect(recordQuestion('أنا في يوم كام؟'), RecordQuestion.cycleDay);
    expect(recordQuestion('ليه عندي مغص؟'), isNull);
  });
}

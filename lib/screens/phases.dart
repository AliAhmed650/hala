import 'dart:math';

import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../logic/cycle_engine.dart';
import '../main.dart';
import '../widgets/common.dart';

const _titles = {
  Phase.menstrual: ('الحيض', 'Menstrual'),
  Phase.follicular: ('الجريبية', 'Follicular'),
  Phase.ovulatory: ('التبويض', 'Ovulation'),
  Phase.luteal: ('الأصفرية', 'Luteal'),
};

const _headings = [
  ('الشرح', 'What happens'),
  ('الهرمونات', 'Hormones'),
  ('تغيرات جسدية محتملة', 'Possible body changes'),
  ('تغيرات نفسية محتملة', 'Possible mood changes'),
  ('أعراض شائعة', 'Common symptoms'),
  ('التغذية', 'Food'),
  ('النشاط', 'Activity'),
  ('الراحة والنوم', 'Rest and sleep'),
  ('الإفرازات', 'Discharge'),
];

const _text = <Phase, List<(String, String)>>{
  Phase.menstrual: [
    ('تنزل بطانة الرحم على هيئة نزيف.', 'The womb lining is shed as bleeding.'),
    ('الإستروجين والبروجسترون منخفضان.', 'Estrogen and progesterone are low.'),
    ('تقلصات وتعب وألم ظهر.', 'Cramps, tiredness, backache.'),
    ('قد تقل الطاقة أو المزاج.', 'Energy or mood may dip.'),
    ('مغص، صداع، إسهال خفيف.', 'Cramps, headache, loose stools.'),
    ('أطعمة غنية بالحديد وسوائل كافية.', 'Iron-rich food and fluids.'),
    ('مشي خفيف أو يوجا.', 'Gentle walking or yoga.'),
    ('نامي كفايتك، والكمادة الدافئة تريح.', 'Sleep enough; warmth helps.'),
    ('يغطيها دم الحيض.', 'Masked by menstrual blood.'),
  ],
  Phase.follicular: [
    ('تنضج حوصلة بها بويضة وتتجدد البطانة.',
        'A follicle matures and the lining rebuilds.'),
    ('يرتفع الإستروجين تدريجيًا.', 'Estrogen gradually rises.'),
    ('طاقة أفضل غالبًا.', 'Often more energy.'),
    ('مزاج أهدأ عند كثيرات.', 'Many feel a brighter mood.'),
    ('أعراض قليلة عادة.', 'Usually few symptoms.'),
    ('وجبات متوازنة بها بروتين وخضار.', 'Balanced meals with protein.'),
    ('وقت مناسب للتمارين الأقوى.', 'A good time for harder workouts.'),
    ('حافظي على موعد نوم ثابت.', 'Keep a regular bedtime.'),
    ('قليلة ثم تزيد وتصبح كريمية.', 'Sparse, then creamier.'),
  ],
  Phase.ovulatory: [
    ('تخرج البويضة من المبيض. التقويم يقدّر الموعد ولا يؤكده.',
        'An egg is released. A calendar estimates but cannot confirm it.'),
    ('ارتفاع مفاجئ في LH وذروة الإستروجين.', 'LH surges and estrogen peaks.'),
    ('قد تشعرين بوخز في جانب أسفل البطن.', 'Some feel a one-sided twinge.'),
    ('قد تزيد الثقة والنشاط.', 'Confidence and energy may rise.'),
    ('ألم خفيف، حساسية بالثدي.', 'Mild pain, breast tenderness.'),
    ('ألياف وسوائل.', 'Fiber and fluids.'),
    ('مارسي ما يريحك.', 'Do what feels good.'),
    ('نوم كافٍ.', 'Enough sleep.'),
    ('شفافة ومطاطية غالبًا.', 'Often clear and stretchy.'),
  ],
  Phase.luteal: [
    ('تستعد البطانة للحمل، ثم تنخفض الهرمونات إن لم يحدث.',
        'The lining prepares; without pregnancy, hormones fall.'),
    ('يرتفع البروجسترون ثم ينخفض.', 'Progesterone rises, then falls.'),
    ('انتفاخ وألم ثدي وحب شباب.', 'Bloating, sore breasts, acne.'),
    ('توتر أو تقلب مزاج.', 'Irritability or mood swings.'),
    ('صداع، رغبة في السكريات، تعب.', 'Headache, cravings, fatigue.'),
    ('قللي الملح والكافيين، وتناولي حبوبًا كاملة.',
        'Less salt and caffeine; whole grains.'),
    ('مشي وتمارين متوسطة.', 'Walking, moderate exercise.'),
    ('تمارين تنفس قبل النوم.', 'Breathing exercises before bed.'),
    ('أقل وأكثر سماكة.', 'Less and thicker.'),
  ],
};

class PhasesScreen extends StatefulWidget {
  const PhasesScreen({super.key});
  @override
  State<PhasesScreen> createState() => _PhasesScreenState();
}

class _PhasesScreenState extends State<PhasesScreen> {
  Phase? chosen;

  @override
  Widget build(BuildContext context) {
    final current = StoreScope.of(context).engine.phase;
    final phase =
        chosen ?? (current == Phase.unknown ? Phase.menstrual : current);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('مراحل الدورة', 'Cycle phases'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SizedBox(
          height: 120,
          child: CustomPaint(
              painter: _HormoneChart(
                  phase, scheme.primary, scheme.tertiary, scheme.primaryContainer)),
        ),
        Text(
            context.t('رسم توضيحي: الخط الغامق إستروجين، والتاني بروجسترون',
                'Illustration: first line estrogen, second progesterone'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final t in _titles.entries)
            ChoiceChip(
              label: Text(context.t(t.value.$1, t.value.$2)),
              selected: phase == t.key,
              onSelected: (_) => setState(() => chosen = t.key),
            ),
        ]),
        const SizedBox(height: 12),
        for (var i = 0; i < _headings.length; i++)
          Section(
            title: context.t(_headings[i].$1, _headings[i].$2),
            child: Text(context.t(_text[phase]![i].$1, _text[phase]![i].$2)),
          ),
      ]),
    );
  }
}

/// Schematic only, always drawn left to right.
class _HormoneChart extends CustomPainter {
  _HormoneChart(this.phase, this.a, this.b, this.shade);
  final Phase phase;
  final Color a, b, shade;

  @override
  void paint(Canvas canvas, Size size) {
    const bands = {
      Phase.menstrual: (0.0, 0.18),
      Phase.follicular: (0.18, 0.44),
      Phase.ovulatory: (0.44, 0.56),
      Phase.luteal: (0.56, 1.0),
    };
    final (from, to) = bands[phase]!;
    canvas.drawRect(
        Rect.fromLTRB(from * size.width, 0, to * size.width, size.height),
        Paint()..color = shade);
    double bump(double x, double c, double w) => exp(-pow((x - c) / w, 2));
    void line(double Function(double) f, Color color) {
      final path = Path();
      for (var i = 0; i <= 100; i++) {
        final x = i / 100;
        final point =
            Offset(x * size.width, size.height * (0.92 - 0.8 * f(x)));
        i == 0
            ? path.moveTo(point.dx, point.dy)
            : path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
    }

    line((x) => 0.1 + 0.85 * bump(x, 0.45, 0.1) + 0.4 * bump(x, 0.75, 0.13), a);
    line((x) => 0.05 + 0.75 * bump(x, 0.76, 0.14), b);
  }

  @override
  bool shouldRepaint(_HormoneChart old) => old.phase != phase || old.a != a;
}

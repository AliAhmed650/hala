import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/content.dart';
import '../widgets/common.dart';

const _tips = [
  ('المغص', 'Cramps', 'كمادة دافئة، تدليك خفيف، ومشي قصير.',
      'Warmth, gentle massage and a short walk.'),
  ('الانتفاخ', 'Bloating', 'قللي الملح والمشروبات الغازية، وتحركي بعد الأكل.',
      'Less salt and fizzy drinks; move after meals.'),
  ('التغذية', 'Food', 'وجبات صغيرة منتظمة فيها حديد وألياف.',
      'Regular small meals with iron and fiber.'),
  ('المياه', 'Water', 'خلي زجاجة قريبة منك واشربي على مدار اليوم.',
      'Keep a bottle near and sip through the day.'),
  ('النوم', 'Sleep', 'موعد ثابت، وشاشات أقل قبل النوم.',
      'A fixed bedtime and fewer screens.'),
  ('النشاط', 'Activity', 'أي حركة تحبينها أفضل من لا شيء.',
      'Any movement you enjoy counts.'),
  ('الإرهاق', 'Exhaustion', 'اسمحي لنفسك بالراحة. لو التعب مستمر افحصي الحديد.',
      'Allow rest. Persistent fatigue is worth an iron check.'),
  ('المزاج', 'Mood', 'اكتبي اللي مضايقك، وكلمي حد بتثقي فيه.',
      'Write it down and talk to someone you trust.'),
  ('تمرين استرخاء', 'Relaxation', 'ارقدي، وشدي كل عضلة 5 ثوانٍ ثم أرخيها، من القدم للوجه.',
      'Lie down; tense each muscle for 5 seconds and release, feet to face.'),
  ('وضعية الطفل', 'Child’s pose', 'اجلسي على الكعبين ومدي الذراعين للأمام وتنفسي دقيقة.',
      'Sit back on your heels, reach forward and breathe for a minute.'),
];

class SelfCareScreen extends StatelessWidget {
  const SelfCareScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('العناية بالنفس', 'Self-care'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Section(child: Breathing()),
          for (final t in Content.ofKind('tip'))
            Section(
              title: context.t((t['title_ar'] ?? '') as String,
                  (t['title_en'] ?? '') as String),
              child: Text(context.t((t['body_ar'] ?? '') as String,
                  (t['body_en'] ?? '') as String)),
            ),
          for (final (ar, en, bodyAr, bodyEn) in _tips)
            Section(
                title: context.t(ar, en),
                child: Text(context.t(bodyAr, bodyEn))),
        ]),
      );
}

/// Animated 4 s in, 6 s out.
class Breathing extends StatefulWidget {
  const Breathing({super.key});
  @override
  State<Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<Breathing>
    with SingleTickerProviderStateMixin {
  late final AnimationController c =
      AnimationController(vsync: this, duration: const Duration(seconds: 10));

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primaryContainer;
    return Column(children: [
      SizedBox(
        height: 190,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) {
            final inhale = c.value < 0.4;
            final size =
                80 + 100 * (inhale ? c.value / 0.4 : (1 - c.value) / 0.6);
            return Center(
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Text(!c.isAnimating
                    ? context.t('تنفسي', 'Breathe')
                    : inhale
                        ? context.t('شهيق', 'In')
                        : context.t('زفير', 'Out')),
              ),
            );
          },
        ),
      ),
      FilledButton.tonal(
        onPressed: () => setState(() {
          if (c.isAnimating) {
            c.stop();
            c.value = 0;
          } else {
            c.repeat();
          }
        }),
        child: Text(c.isAnimating
            ? context.t('إيقاف', 'Stop')
            : context.t('ابدئي تمرين التنفس', 'Start breathing')),
      ),
    ]);
  }
}

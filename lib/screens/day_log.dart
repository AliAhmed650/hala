import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/models.dart';
import '../main.dart';
import '../widgets/common.dart';
import '../widgets/voice_button.dart';

class DayLogScreen extends StatefulWidget {
  const DayLogScreen({super.key, required this.day});
  final DateTime day;
  @override
  State<DayLogScreen> createState() => _DayLogScreenState();
}

class _DayLogScreenState extends State<DayLogScreen> {
  DayLog? log;
  final notes = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (log == null) {
      log = StoreScope.of(context).logFor(widget.day);
      notes.text = log!.notes;
    }
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  void refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final l = log!;
    return Scaffold(
      appBar: AppBar(title: Text(context.fmt(widget.day, 'd MMMM'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        VoiceButton(onWords: (words) {
          setState(() {
            l.physical.addAll(matchSpoken(words, physicalSymptoms));
            l.mood.addAll(matchSpoken(words, moods));
            notes.text = '${notes.text} $words'.trim();
          });
        }),
        const SizedBox(height: 12),
        Section(
          title: context.t('النزيف', 'Flow'),
          child: OneOf(
            labels: [for (final f in flowNames) context.t(f.$1, f.$2)],
            value: l.flow,
            onChanged: (v) => setState(() => l.flow = v),
          ),
        ),
        Section(
          title: context.t('أعراض جسدية', 'Physical'),
          child: MultiChips(
              options: physicalSymptoms,
              selected: l.physical,
              onChanged: refresh),
        ),
        Section(
          title: context.t('المزاج والحالة النفسية', 'Mood'),
          child:
              MultiChips(options: moods, selected: l.mood, onChanged: refresh),
        ),
        Section(
          title: context.t('الإفرازات (اختياري)', 'Discharge (optional)'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            MultiChips(
                options: discharges,
                selected: l.discharge,
                onChanged: refresh),
            const SizedBox(height: 8),
            Text(
              context.t(
                  'شكل الإفرازات وحده لا يعني وجود مرض. لو فيه رائحة أو حكة أو حرقان مستمر، استشيري طبيبة.',
                  'Appearance alone does not indicate illness. See a doctor about persistent odor, itching or burning.'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ]),
        ),
        Section(
          title: context.t('شدة الألم من 0 إلى 10', 'Pain, 0 to 10'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            OptionalNumber(
                value: l.pain,
                min: 0,
                max: 10,
                initial: 3,
                onChanged: (v) => setState(() => l.pain = v?.toInt())),
            MultiChips(
                options: painPlaces, selected: l.painAt, onChanged: refresh),
          ]),
        ),
        Section(
          title: context.t('نمط الحياة', 'Lifestyle'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.t('ساعات النوم', 'Sleep hours')),
            OptionalNumber(
                value: l.sleepHours,
                min: 0,
                max: 24,
                initial: 7,
                step: 0.5,
                onChanged: (v) => setState(() => l.sleepHours = v?.toDouble())),
            Text(context.t('أكواب المياه', 'Cups of water')),
            OptionalNumber(
                value: l.waterCups,
                min: 0,
                max: 30,
                initial: 4,
                onChanged: (v) => setState(() => l.waterCups = v?.toInt())),
            Text(context.t('النشاط البدني', 'Activity level')),
            OneOf(
              labels: [
                context.t('لا يوجد', 'None'),
                context.t('خفيف', 'Light'),
                context.t('متوسط', 'Moderate'),
                context.t('عالي', 'High'),
              ],
              value: l.activity,
              onChanged: (v) => setState(() => l.activity = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.t('مارست رياضة', 'Exercised')),
              value: l.exercised,
              onChanged: (v) => setState(() => l.exercised = v),
            ),
            Text(context.t('الشهية', 'Appetite')),
            OneOf(
              labels: [
                context.t('قليلة', 'Low'),
                context.t('عادية', 'Normal'),
                context.t('زيادة', 'High'),
              ],
              value: l.appetite,
              onChanged: (v) => setState(() => l.appetite = v),
            ),
          ]),
        ),
        Section(
          title: context.t('اختبار حمل (اختياري)', 'Pregnancy test (optional)'),
          child: OneOf(
            labels: [
              context.t('سلبي', 'Negative'),
              context.t('إيجابي', 'Positive'),
              context.t('غير واضح', 'Unclear'),
            ],
            value: l.pregnancyTest,
            onChanged: (v) => setState(() => l.pregnancyTest = v),
          ),
        ),
        TextField(
          controller: notes,
          maxLines: 3,
          decoration: InputDecoration(
              labelText: context.t('ملاحظات', 'Notes'),
              border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            final navigator = Navigator.of(context);
            await StoreScope.of(context)
                .setLog(widget.day, l..notes = notes.text);
            navigator.pop();
          },
          child: Text(context.t('حفظ', 'Save')),
        ),
      ]),
    );
  }
}

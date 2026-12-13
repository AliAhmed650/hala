import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../data/cloud.dart';
import '../data/models.dart';
import '../main.dart';
import '../widgets/common.dart';
import 'account.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int step = 0;
  final name = TextEditingController();
  DateTime? birth, start, end;
  int? cycle, period;
  Regularity regularity = Regularity.unknown;
  final pms = <String>{};
  bool consent = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> finish() async {
    final store = StoreScope.of(context);
    store.profile
      ..name = name.text.trim()
      ..birth = birth
      ..typicalCycle = cycle
      ..typicalPeriod = period
      ..regularity = regularity
      ..pms = pms
      ..onboarded = true;
    if (start != null) {
      await store.upsertPeriod(Period(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          start: start!,
          end: end));
    } else {
      await store.save();
    }
  }

  Future<DateTime?> pick(DateTime? current, DateTime first) => showDatePicker(
        context: context,
        initialDate: current ?? today(),
        firstDate: first,
        lastDate: today(),
      ).then((d) => d == null ? null : dayOf(d));

  Widget dateTile(String label, DateTime? value, VoidCallback onTap) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: Text(value == null
            ? context.t('اختياري', 'Optional')
            : context.fmt(value)),
        trailing: const Icon(Icons.calendar_month),
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = store.profile;
    final pages = <Widget>[
      // Welcome
      Column(children: [
        const SizedBox(height: 24),
        Image.asset('assets/brand/logo.png', width: 150),
        Text(context.t('هالة', 'Hala'),
            style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800)),
        Text(context.t('افهمي إيقاع جسمك', 'Know your rhythm')),
        const SizedBox(height: 24),
        for (final (icon, ar, en) in const [
          (Icons.calendar_month, 'تقويم وتوقعات من سجلك أنتِ',
              'A calendar and estimates from your own history'),
          (Icons.favorite_outline, 'تسجيل يومي سريع للأعراض',
              'Quick daily symptom logging'),
          (Icons.lock_outline, 'بياناتك مشفرة على موبايلك',
              'Your data is encrypted on your phone'),
        ])
          ListTile(leading: Icon(icon), title: Text(context.t(ar, en))),
        if (Cloud.available)
          TextButton(
            onPressed: () => openAccount(context),
            child: Text(context.t('عندي حساب', 'I have an account')),
          ),
      ]),
      // Profile
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: name,
          decoration: InputDecoration(labelText: context.t('الاسم', 'Name')),
        ),
        dateTile(context.t('تاريخ الميلاد', 'Date of birth'), birth, () async {
          final d = await pick(birth ?? DateTime.utc(2000), DateTime.utc(1940));
          if (d != null) setState(() => birth = d);
        }),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'ar', label: Text('العربية')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {p.lang},
          onSelectionChanged: (s) {
            p.lang = s.first;
            store.save();
          },
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, children: [
          for (final t in themes.entries)
            ChoiceChip(
              avatar: CircleAvatar(backgroundColor: t.value.$3),
              label: Text(context.t(t.value.$1, t.value.$2)),
              selected: p.theme == t.key,
              onSelected: (_) {
                p.theme = t.key;
                store.save();
              },
            ),
        ]),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: consent,
          onChanged: (v) => setState(() => consent = v ?? false),
          title: Text(context.t('أوافق على سياسة الخصوصية وشروط الاستخدام',
              'I accept the privacy policy and terms')),
        ),
        TextButton(
          onPressed: () => showPrivacy(context),
          child: Text(context.t('قراءة السياسة', 'Read the policy')),
        ),
      ]),
      // Cycle questions, all skippable
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(context.t('كل الأسئلة اختيارية، سيبي اللي متعرفيهوش.',
            'Everything is optional. Skip what you do not know.')),
        dateTile(context.t('أول يوم في آخر دورة', 'First day of last period'),
            start, () async {
          final d = await pick(start, DateTime.utc(2020));
          if (d != null) {
            setState(() {
              start = d;
              end = null;
            });
          }
        }),
        if (start != null)
          dateTile(context.t('آخر يوم فيها', 'Last day of it'), end, () async {
            final d = await pick(end ?? start, start!);
            if (d != null) setState(() => end = d);
          }),
        Text(context.t('متوسط طول الدورة (يوم)', 'Usual cycle length (days)')),
        OptionalNumber(
            value: cycle,
            min: 15,
            max: 90,
            initial: 30,
            onChanged: (v) => setState(() => cycle = v?.toInt())),
        Text(context.t('متوسط أيام النزيف', 'Usual bleeding days')),
        OptionalNumber(
            value: period,
            min: 1,
            max: 15,
            initial: 5,
            onChanged: (v) => setState(() => period = v?.toInt())),
        const SizedBox(height: 8),
        Text(context.t('هل دورتك منتظمة؟', 'Is your cycle regular?')),
        OneOf(
          labels: [
            context.t('منتظمة', 'Regular'),
            context.t('غير منتظمة', 'Irregular'),
            context.t('مش عارفة', 'Not sure'),
          ],
          value: regularity.index,
          onChanged: (i) => setState(() => regularity =
              i == null ? Regularity.unknown : Regularity.values[i]),
        ),
        const SizedBox(height: 8),
        Text(context.t('أعراض بتتكرر قبل الدورة', 'Usual symptoms before it')),
        MultiChips(
            options: const {...physicalSymptoms, ...moods},
            selected: pms,
            onChanged: () => setState(() {})),
      ]),
    ];

    final isLast = step == pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          LinearProgressIndicator(value: (step + 1) / pages.length),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey(step),
              padding: const EdgeInsets.all(20),
              child: pages[step],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              if (step > 0)
                TextButton(
                    onPressed: () => setState(() => step--),
                    child: Text(context.t('رجوع', 'Back'))),
              const Spacer(),
              FilledButton(
                onPressed: step == 1 && !consent
                    ? null
                    : () => isLast ? finish() : setState(() => step++),
                child: Text(isLast
                    ? context.t('ابدئي', 'Start')
                    : context.t('التالي', 'Next')),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

void showPrivacy(BuildContext context) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(context.t('الخصوصية', 'Privacy')),
        content: SingleChildScrollView(
          child: Text(context.t(
              'بياناتك محفوظة مشفرة على هذا الجهاز. لو أنشأتِ حسابًا (اختياري) يُحفظ بريدك على خادم Supabase، ولا تُرفع بياناتك الصحية إلا لو طلبتِ نسخة احتياطية، وتكون مشفرة بكلمة سر لا نعرفها. المساعد الذكي (اختياري) يرسل أسئلتك، وسجلك لو وافقتِ، إلى Anthropic للرد. لا نشارك شيئًا مع المعلنين. يمكنك حذف البيانات والحساب من الإعدادات.\n\nالتطبيق للمتابعة والتثقيف وليس بديلًا عن الطبيبة، وتوقعاته تقديرية ولا تصلح لمنع الحمل.',
              'Your data is stored encrypted on this device. If you create an account (optional), your email is stored on a Supabase server; health data is uploaded only when you ask for a backup, encrypted with a passphrase we never see. The optional assistant sends your questions, and your record only if you allow it, to Anthropic to reply. Nothing is shared with advertisers. You can delete data and account in Settings.\n\nThe app is for tracking and education, not a substitute for a doctor. Estimates must not be used as contraception.')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(context.t('تمام', 'OK')))
        ],
      ),
    );

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../core/strings.dart';
import '../logic/local_assistant.dart';
import '../main.dart';
import 'learn.dart';

class _Message {
  _Message(this.text, {this.mine = false, this.ar = true, this.article});
  final String text;
  final bool mine, ar;
  final Article? article;
}

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final input = TextEditingController();
  final messages = <_Message>[];
  final articles = loadArticles();

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> ask(String question) async {
    final q = question.trim();
    if (q.isEmpty) return;
    input.clear();
    final engine = StoreScope.of(context).engine;
    // Answer in the language of the question.
    final ar = RegExp(r'[ء-ي]').hasMatch(q);
    String t(String a, String e) => ar ? a : e;
    String date(DateTime d) =>
        DateFormat('d MMMM', ar ? 'ar' : 'en').format(d);
    final all = await articles;
    if (!mounted) return;
    final out = <_Message>[_Message(q, mine: true, ar: ar)];
    void say(String text, [Article? article]) =>
        out.add(_Message(text, ar: ar, article: article));

    if (isSelfHarm(q)) {
      say(t(
          'أنا آسفة إنك حاسة بكده، وإنتِ مش لوحدك. لو في خطر دلوقتي اتصلي بالإسعاف 123، وكلمي حد بتثقي فيه يقعد معاكي حالًا. متفضليش لوحدك.',
          'I am sorry you feel this way, and you are not alone. If you are in danger now, call emergency services (123 in Egypt) and ask someone you trust to stay with you.'));
    } else {
      final urgent = isUrgent(q);
      if (urgent) {
        say(t(
            '⚠️ لو عندك دلوقتي ألم شديد مفاجئ، أو نزيف بيملا فوطة كل ساعة، أو إغماء، أو سخونية عالية، أو نزيف مع احتمال حمل: روحي الطوارئ فورًا أو اتصلي 123.',
            '⚠️ If you have sudden severe pain, are soaking a pad every hour, have fainted, have a high fever, or are bleeding and may be pregnant: get emergency care now (123 in Egypt).'));
      }
      switch (recordQuestion(q)) {
        case RecordQuestion.nextPeriod:
          final next = engine.nextStart;
          say(next == null
              ? t('سجلي دورتين علشان أقدر أقدّر الموعد.',
                  'Log two periods so I can estimate it.')
              : engine.daysUntilNext! < 0
                  ? t('كانت متوقعة يوم ${date(next)}، يعني متأخرة ${-engine.daysUntilNext!} يوم. لو الحمل محتمل اعملي اختبار.',
                      'It was expected on ${date(next)}, ${-engine.daysUntilNext!} days ago. Take a test if pregnancy is possible.')
                  : t('المتوقعة حوالي ${date(next)}. ده تقدير من سجلك.',
                      'Expected around ${date(next)}. This is an estimate from your log.'));
        case RecordQuestion.cycleDay:
          say(engine.cycleDay == null
              ? t('لسه مفيش دورة مسجلة.', 'No period logged yet.')
              : t('النهارده اليوم ${engine.cycleDay} من دورتك.',
                  'Today is day ${engine.cycleDay} of your cycle.'));
        case null:
          if (asksAboutMedicine(q)) {
            say(t(
                'مقدرش أرشح دواء أو جرعة. اسألي الصيدلي أو الطبيبة، وقوليلهم على أي مرض أو دواء بتاخديه.',
                'I cannot recommend a medicine or dose. Ask a pharmacist or doctor and tell them about your conditions and medicines.'));
          }
          final ids = matchArticles(q);
          for (final id in ids) {
            for (final a in all.where((a) => a.id == id)) {
              say(
                  '${ar ? a.title.$1 : a.title.$2}\n\n${ar ? a.body.$1 : a.body.$2}',
                  a);
            }
          }
          if (ids.isEmpty && !urgent && !asksAboutMedicine(q)) {
            say(t(
                'ملقيتش إجابة لده في الموسوعة. جربي بكلمات تانية زي "مغص" أو "تأخر الدورة"، أو اسألي طبيبة النساء.',
                'I found nothing on that. Try words like “cramps” or “late period”, or ask a gynecologist.'));
          }
      }
    }
    setState(() => messages.addAll(out));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('اسألي هالة', 'Ask Hala'))),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            // Newest at the bottom, and visible without scrolling.
            child: ListView(
                reverse: true,
                padding: const EdgeInsets.all(12),
                children: [
                  for (final m in messages.reversed)
                    Align(
                      alignment: m.mine
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: m.mine
                              ? scheme.primaryContainer
                              : scheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.text,
                                  textDirection: m.ar
                                      ? TextDirection.rtl
                                      : TextDirection.ltr),
                              if (m.article != null)
                                TextButton(
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                          builder: (_) => ArticleScreen(
                                              article: m.article!))),
                                  child: Text(context.t('المقال والمصادر',
                                      'Article and sources')),
                                ),
                            ]),
                      ),
                    ),
                  Text(
                    context.t(
                        'مساعد بسيط بيدور في الموسوعة وسجلك، ومش ذكاء اصطناعي ولا بديل عن الطبيبة. أسئلتك مبتخرجش من الموبايل.',
                        'A simple helper that searches the library and your log. It is not AI or a doctor. Your questions stay on this phone.'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ]),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              for (final (ar, en) in const [
                ('دورتي الجاية امتى؟', 'When is my next period?'),
                ('ليه عندي مغص؟', 'Why do I have cramps?'),
                ('ليه الدورة اتأخرت؟', 'Why is my period late?'),
                ('إيه معنى الإفرازات الشفافة؟', 'What is clear discharge?'),
              ])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ActionChip(
                      label: Text(context.t(ar, en)),
                      onPressed: () => ask(context.t(ar, en))),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: input,
                  textInputAction: TextInputAction.send,
                  onSubmitted: ask,
                  decoration: InputDecoration(
                      hintText: context.t('اسألي…', 'Ask…'),
                      border: const OutlineInputBorder()),
                ),
              ),
              IconButton(
                  onPressed: () => ask(input.text),
                  icon: const Icon(Icons.send)),
            ]),
          ),
        ]),
      ),
    );
  }
}

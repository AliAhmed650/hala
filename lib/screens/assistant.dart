import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/strings.dart';
import '../data/cloud.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../main.dart';
import 'account.dart';

/// Recent dates and symptoms only: no name, birth date, email or notes.
String shareableRecord(Store store) {
  final e = store.engine;
  final since = addDays(today(), -30);
  String names(Set<String> ids) => ids.join(',');
  final keys = store.logs.keys
      .where((k) => !parseDay(k).isBefore(since))
      .toList()
    ..sort();
  return [
    'today: ${dayKey(today())}',
    'average cycle: ${e.averageCycle ?? 'unknown'}',
    'average bleeding days: ${e.averagePeriod ?? 'unknown'}',
    for (final p in e.periods.reversed.take(6))
      'period: ${dayKey(p.start)} to ${p.end == null ? 'open' : dayKey(p.end!)}',
    for (final k in keys)
      '$k: flow=${store.logs[k]!.flow ?? '-'} pain=${store.logs[k]!.pain ?? '-'} '
          'symptoms=${names(store.logs[k]!.physical)} mood=${names(store.logs[k]!.mood)}',
  ].join('\n');
}

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final input = TextEditingController();
  final messages = <Map<String, String>>[];
  bool busy = false;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || busy) return;
    final store = StoreScope.of(context);
    final errors = {
      429: context.t('وصلتِ للحد اليومي، جربي بكرة.', 'Daily limit reached.'),
      503: context.t('المساعد لسه متفعلش.', 'The assistant is not set up yet.'),
    };
    final failed =
        context.t('تعذّر الرد. حاولي تاني.', 'No reply. Please try again.');
    setState(() {
      messages.add({'role': 'user', 'text': text});
      input.clear();
      busy = true;
    });
    String? error;
    try {
      final reply = await Cloud.ask(messages,
          store.profile.aiShareData ? shareableRecord(store) : null);
      messages.add({'role': 'assistant', 'text': reply});
    } on FunctionException catch (e) {
      error = errors[e.status] ?? failed;
    } catch (_) {
      error = failed;
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      if (error != null) {
        input.text = messages.removeLast()['text']!;
      }
    });
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('المساعد الذكي', 'Assistant'))),
      body: !Cloud.signedIn
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(context.t('المساعد محتاج حساب.',
                    'The assistant needs an account.')),
                if (Cloud.available)
                  FilledButton(
                    onPressed: () async {
                      await Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                              builder: (_) => const AccountScreen()));
                      if (mounted) setState(() {});
                    },
                    child: Text(context.t('تسجيل الدخول', 'Sign in')),
                  ),
              ]),
            )
          : SafeArea(
              child: Column(children: [
                SwitchListTile(
                  dense: true,
                  title: Text(context.t('شاركي سجلي مع المساعد',
                      'Share my record with the assistant')),
                  subtitle: Text(context.t(
                      'تواريخ وأعراض آخر فترة، من غير اسمك.',
                      'Recent dates and symptoms, without your name.')),
                  value: store.profile.aiShareData,
                  onChanged: (v) {
                    store.profile.aiShareData = v;
                    store.save();
                  },
                ),
                Expanded(
                  child: ListView(padding: const EdgeInsets.all(12), children: [
                    Text(
                      context.t(
                          'أسئلتك بتتبعت لخدمة ذكاء اصطناعي خارجية (Anthropic). المساعد مش بديل عن الطبيبة ومش بيشخص. ألم شديد مفاجئ أو نزيف غزير مع دوخة: اتصلي بالإسعاف 123.',
                          'Questions are sent to an external AI service (Anthropic). It does not diagnose or replace a doctor. Sudden severe pain or heavy bleeding with dizziness: call emergency services.'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    for (final m in messages)
                      Align(
                        alignment: m['role'] == 'user'
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: m['role'] == 'user'
                                ? scheme.primaryContainer
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: SelectableText(m['text']!),
                        ),
                      ),
                    if (busy) const LinearProgressIndicator(),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(children: [
                    Expanded(
                      child: TextField(
                        controller: input,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 1000,
                        decoration: InputDecoration(
                            counterText: '',
                            hintText: context.t('اسألي…', 'Ask…'),
                            border: const OutlineInputBorder()),
                      ),
                    ),
                    IconButton(
                        onPressed: busy ? null : send,
                        icon: const Icon(Icons.send)),
                  ]),
                ),
              ]),
            ),
    );
  }
}

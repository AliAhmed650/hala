import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/cloud.dart';
import '../widgets/common.dart';
import 'assistant.dart';
import 'learn.dart';
import 'phases.dart';
import 'reminders.dart';
import 'search.dart';
import 'self_care.dart';
import 'settings.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String ar, String en, Widget screen) => Section(
          child: ListTile(
            leading: Icon(icon),
            title: Text(context.t(ar, en)),
            onTap: () => Navigator.push(
                context, MaterialPageRoute<void>(builder: (_) => screen)),
          ),
        );
    return ListView(padding: const EdgeInsets.all(16), children: [
      item(Icons.auto_awesome_outlined, 'المساعد الذكي', 'Assistant',
          const AssistantScreen()),
      item(Icons.menu_book_outlined, 'الموسوعة', 'Library', const LearnScreen()),
      item(Icons.donut_large_outlined, 'مراحل الدورة', 'Cycle phases',
          const PhasesScreen()),
      item(Icons.spa_outlined, 'العناية بالنفس', 'Self-care',
          const SelfCareScreen()),
      item(Icons.notifications_outlined, 'التذكيرات', 'Reminders',
          const RemindersScreen()),
      item(Icons.medication_outlined, 'الأدوية والمواعيد', 'Medicines & visits',
          const CareScheduleScreen()),
      item(Icons.search, 'البحث في السجل', 'Search history',
          const SearchScreen()),
      if (Cloud.available)
        item(Icons.flag_outlined, 'بلاغ أو اقتراح', 'Report or suggest',
            const FeedbackScreen()),
      item(Icons.settings_outlined, 'الإعدادات', 'Settings',
          Scaffold(appBar: AppBar(), body: const SettingsScreen())),
    ]);
  }
}

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});
  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final message = TextEditingController();
  String kind = 'problem';

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final done = context.t('وصلنا، شكرًا.', 'Sent, thank you.');
    final failed = context.t('تعذّر الإرسال.', 'Could not send.');
    if (message.text.trim().isEmpty) return;
    try {
      await Cloud.sendFeedback(kind, message.text.trim());
      messenger.showSnackBar(SnackBar(content: Text(done)));
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(context.t('بلاغ أو اقتراح', 'Report or suggest'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (!Cloud.signedIn)
            Text(context.t('سجلي الدخول الأول من الإعدادات.',
                'Sign in from Settings first.'))
          else ...[
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                    value: 'problem',
                    label: Text(context.t('مشكلة', 'Problem'))),
                ButtonSegment(
                    value: 'idea', label: Text(context.t('اقتراح', 'Idea'))),
                ButtonSegment(
                    value: 'content',
                    label: Text(context.t('محتوى', 'Content'))),
              ],
              selected: {kind},
              onSelectionChanged: (v) => setState(() => kind = v.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: message,
              maxLines: 6,
              maxLength: 2000,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            FilledButton(
                onPressed: send, child: Text(context.t('إرسال', 'Send'))),
          ],
        ]),
      );
}

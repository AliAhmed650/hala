import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/models.dart';
import '../data/notifications.dart';
import '../main.dart';
import '../widgets/common.dart';

const _kinds = {
  'before': ('قبل الدورة بأيام', 'A few days before'),
  'expected': ('يوم الموعد المتوقع', 'On the expected day'),
  'late': ('عند تأخر الدورة', 'When it is late'),
  'logStart': ('تسجيل بداية الدورة', 'Log the start'),
  'logEnd': ('تسجيل انتهاء الدورة', 'Log the end'),
  'pms': ('أعراض ما قبل الدورة المتكررة', 'Recurring premenstrual symptoms'),
  'daily': ('تسجيل الأعراض يوميًا', 'Daily symptom log'),
  'water': ('شرب المياه', 'Drink water'),
  'selfCare': ('العناية بالنفس', 'Self-care'),
};

String clock(BuildContext context, int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);

Future<int?> pickMinutes(BuildContext context, int current) async {
  final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60));
  return t == null ? null : t.hour * 60 + t.minute;
}

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final r = store.profile.reminders;

    Future<void> toggle(String kind, bool on) async {
      if (on && !await Notifications.requestPermission()) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(context.t('فعّلي إذن الإشعارات من إعدادات الموبايل.',
                  'Allow notifications in your phone settings.'))));
        }
        return;
      }
      on ? r.enabled.add(kind) : r.enabled.remove(kind);
      await store.save();
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t('التذكيرات', 'Reminders'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(
          child: SwitchListTile(
            title: Text(context.t(
                'إخفاء التفاصيل من الإشعارات', 'Hide details in notifications')),
            value: r.hideContent,
            onChanged: (v) {
              r.hideContent = v;
              store.save();
            },
          ),
        ),
        for (final k in _kinds.entries)
          Section(
            child: Column(children: [
              SwitchListTile(
                title: Text(context.t(k.value.$1, k.value.$2)),
                value: r.enabled.contains(k.key),
                onChanged: (v) => toggle(k.key, v),
              ),
              if (r.enabled.contains(k.key))
                ListTile(
                  title: Text(context.t('الوقت', 'Time')),
                  trailing: Text(clock(context, r.timeOf(k.key))),
                  onTap: () async {
                    final m = await pickMinutes(context, r.timeOf(k.key));
                    if (m == null) return;
                    r.times[k.key] = m;
                    await store.save();
                  },
                ),
              if (k.key == 'before' && r.enabled.contains(k.key))
                OptionalNumber(
                  value: r.daysBefore,
                  min: 1,
                  max: 10,
                  initial: 3,
                  onChanged: (v) {
                    r.daysBefore = v?.toInt() ?? 3;
                    store.save();
                  },
                ),
            ]),
          ),
        Text(
          context.t('توقيت الإشعارات تقريبي حسب توفير البطارية في موبايلك.',
              'Delivery time is approximate, depending on battery saving.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ]),
    );
  }
}

class CareScheduleScreen extends StatelessWidget {
  const CareScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(
          title: Text(context.t('الأدوية والمواعيد', 'Medicines & visits'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(context.t(
            'سجلي ما وصفته طبيبتك. التطبيق لا يصف أدوية ولا يحدد جرعات.',
            'Record what your doctor prescribed. The app never prescribes.')),
        const SizedBox(height: 8),
        for (final m in store.medications)
          Section(
            child: ListTile(
              leading: const Icon(Icons.medication_outlined),
              title: Text(m.name),
              subtitle: Text(
                  '${m.dose}\n${(m.times.toList()..sort()).map((t) => clock(context, t)).join(' · ')}'),
              onTap: () => _editMedication(context, m),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => store.deleteMedication(m.id),
              ),
            ),
          ),
        FilledButton.icon(
          onPressed: () => _editMedication(context, null),
          icon: const Icon(Icons.add),
          label: Text(context.t('دواء أو مكمل', 'Medicine or supplement')),
        ),
        const SizedBox(height: 24),
        for (final a in store.appointments)
          Section(
            child: ListTile(
              leading: const Icon(Icons.event_outlined),
              title: Text(a.title),
              subtitle: Text(
                  '${context.fmt(a.at)} · ${clock(context, a.at.hour * 60 + a.at.minute)}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => store.deleteAppointment(a.id),
              ),
            ),
          ),
        FilledButton.tonalIcon(
          onPressed: () => _addAppointment(context),
          icon: const Icon(Icons.add),
          label: Text(context.t('موعد طبي', 'Appointment')),
        ),
      ]),
    );
  }

  Future<void> _addAppointment(BuildContext context) async {
    final store = StoreScope.of(context);
    final date = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 730)));
    if (date == null || !context.mounted) return;
    final minutes = await pickMinutes(context, 10 * 60);
    if (minutes == null || !context.mounted) return;
    var title = context.t('زيارة طبيبة', 'Doctor visit');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: TextFormField(
            initialValue: title, onChanged: (v) => title = v, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(context.t('حفظ', 'Save'))),
        ],
      ),
    );
    if (ok != true) return;
    await Notifications.requestPermission();
    await store.upsertAppointment(Appointment(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        at: DateTime(date.year, date.month, date.day, minutes ~/ 60,
            minutes % 60)));
  }

  void _editMedication(BuildContext context, Medication? m) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => MedicationEditor(medication: m)));
}

class MedicationEditor extends StatefulWidget {
  const MedicationEditor({super.key, this.medication});
  final Medication? medication;
  @override
  State<MedicationEditor> createState() => _MedicationEditorState();
}

class _MedicationEditorState extends State<MedicationEditor> {
  late final Medication m = widget.medication == null
      ? Medication(
          id: DateTime.now().microsecondsSinceEpoch.toString(), start: today())
      : Medication.fromJson(widget.medication!.toJson());

  Future<void> pickDate(bool isStart) async {
    final d = await showDatePicker(
        context: context,
        initialDate: isStart ? m.start : m.end ?? m.start,
        firstDate: isStart ? DateTime.utc(2020) : m.start,
        lastDate: DateTime.utc(2040));
    if (d == null) return;
    setState(() {
      if (isStart) {
        m.start = dayOf(d);
        if (m.end != null && m.end!.isBefore(m.start)) m.end = null;
      } else {
        m.end = dayOf(d);
      }
    });
  }

  Widget field(String label, String value, ValueChanged<String> set) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          initialValue: value,
          onChanged: set,
          decoration: InputDecoration(
              labelText: label, border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('دواء', 'Medicine'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          field(context.t('الاسم', 'Name'), m.name, (v) => m.name = v),
          field(context.t('الجرعة كما وصفها الطبيب', 'Dose as prescribed'),
              m.dose, (v) => m.dose = v),
          Wrap(spacing: 8, children: [
            for (final t in m.times.toList()..sort())
              InputChip(
                  label: Text(clock(context, t)),
                  onDeleted: () => setState(() => m.times.remove(t))),
            ActionChip(
              avatar: const Icon(Icons.add),
              label: Text(context.t('موعد', 'Time')),
              onPressed: () async {
                final t = await pickMinutes(context, 9 * 60);
                if (t != null) setState(() => m.times.add(t));
              },
            ),
          ]),
          ListTile(
              title: Text(context.t('بداية العلاج', 'Start date')),
              subtitle: Text(context.fmt(m.start)),
              onTap: () => pickDate(true)),
          ListTile(
              title: Text(context.t('نهاية العلاج', 'End date')),
              subtitle: Text(m.end == null
                  ? context.t('غير محددة', 'Not set')
                  : context.fmt(m.end!)),
              onTap: () => pickDate(false)),
          SwitchListTile(
              title: Text(context.t('ذكّريني', 'Remind me')),
              value: m.remind,
              onChanged: (v) => setState(() => m.remind = v)),
          field(context.t('ملاحظات', 'Notes'), m.notes, (v) => m.notes = v),
          FilledButton(
            onPressed: () async {
              if (m.name.trim().isEmpty) return;
              final navigator = Navigator.of(context);
              final store = StoreScope.of(context);
              if (m.remind) await Notifications.requestPermission();
              await store.upsertMedication(m);
              navigator.pop();
            },
            child: Text(context.t('حفظ', 'Save')),
          ),
        ]),
      );
}

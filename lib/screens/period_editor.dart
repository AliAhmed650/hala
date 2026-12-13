import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/models.dart';
import '../main.dart';
import '../widgets/common.dart';

class PeriodEditor extends StatefulWidget {
  const PeriodEditor({super.key, this.period, this.start});
  final Period? period;
  final DateTime? start;
  @override
  State<PeriodEditor> createState() => _PeriodEditorState();
}

class _PeriodEditorState extends State<PeriodEditor> {
  late Period draft;
  final notes = TextEditingController();
  final flows = <String, int?>{};

  @override
  void initState() {
    super.initState();
    final p = widget.period;
    draft = p == null
        ? Period(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            start: widget.start ?? today())
        : Period.fromJson(p.toJson());
    notes.text = draft.notes;
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> pickDate(bool isStart) async {
    final d = await showDatePicker(
      context: context,
      initialDate: isStart ? draft.start : draft.end ?? draft.start,
      firstDate: isStart ? DateTime.utc(2015) : draft.start,
      lastDate: today(),
    );
    if (d == null) return;
    setState(() {
      if (isStart) {
        draft.start = dayOf(d);
        if (draft.end != null && draft.end!.isBefore(draft.start)) {
          draft.end = null;
        }
      } else {
        draft.end = dayOf(d);
      }
    });
  }

  void message(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> save() async {
    final store = StoreScope.of(context);
    final navigator = Navigator.of(context);
    if (draft.end != null && daysBetween(draft.start, draft.end!) >= 30) {
      return message(context.t(
          'راجعي التاريخ: المدة 30 يوم أو أكثر.',
          'Check the dates: that is 30 days or more.'));
    }
    if (store.overlaps(draft)) {
      return message(context.t(
          'التاريخ متداخل مع دورة مسجلة.', 'Overlaps another logged period.'));
    }
    draft.notes = notes.text;
    for (final e in flows.entries) {
      final day = parseDay(e.key);
      await store.setLog(day, store.logFor(day)..flow = e.value);
    }
    await store.upsertPeriod(draft);
    navigator.pop();
  }

  Future<void> delete() async {
    final store = StoreScope.of(context);
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(context.t('حذف الدورة؟', 'Delete this period?')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(context.t('إلغاء', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(context.t('حذف', 'Delete'))),
        ],
      ),
    );
    if (ok != true) return;
    await store.deletePeriod(draft.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final end = store.engine.endOf(draft);
    final count = daysBetween(draft.start, end) + 1;

    Widget toggle(String label, bool value, void Function(bool) set) =>
        SwitchListTile(
            title: Text(label),
            value: value,
            onChanged: (v) => setState(() => set(v)));

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('تسجيل الدورة', 'Period')),
        actions: [
          if (widget.period != null)
            IconButton(
                onPressed: delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Section(
          child: Column(children: [
            ListTile(
              title: Text(context.t('البداية', 'Start')),
              subtitle: Text(context.fmt(draft.start)),
              onTap: () => pickDate(true),
            ),
            ListTile(
              title: Text(context.t('النهاية', 'End')),
              subtitle: Text(draft.end == null
                  ? context.t('لسه مستمرة', 'Still ongoing')
                  : context.fmt(draft.end!)),
              trailing: draft.end == null
                  ? null
                  : IconButton(
                      onPressed: () => setState(() => draft.end = null),
                      icon: const Icon(Icons.close)),
              onTap: () => pickDate(false),
            ),
            Text(context.t('عدد الأيام: $count', 'Days: $count')),
          ]),
        ),
        Section(
          title: context.t('شدة النزيف لكل يوم', 'Flow for each day'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < count && i < 30; i++)
              Builder(builder: (context) {
                final day = addDays(draft.start, i);
                final key = dayKey(day);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.fmt(day, 'd MMMM')),
                      OneOf(
                        labels: [
                          for (final f in flowNames) context.t(f.$1, f.$2)
                        ],
                        value: flows.containsKey(key)
                            ? flows[key]
                            : store.logFor(day).flow,
                        onChanged: (v) => setState(() => flows[key] = v),
                      ),
                    ],
                  ),
                );
              }),
          ]),
        ),
        Section(
          child: Column(children: [
            toggle(context.t('تنقيط قبل الدورة', 'Spotting before'),
                draft.spottingBefore, (v) => draft.spottingBefore = v),
            toggle(context.t('تنقيط بعد الدورة', 'Spotting after'),
                draft.spottingAfter, (v) => draft.spottingAfter = v),
            toggle(context.t('جلطات دموية', 'Clots'), draft.clots,
                (v) => draft.clots = v),
          ]),
        ),
        TextField(
          controller: notes,
          maxLines: 3,
          decoration: InputDecoration(
              labelText: context.t('ملاحظات', 'Notes'),
              border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: save, child: Text(context.t('حفظ', 'Save'))),
      ]),
    );
  }
}

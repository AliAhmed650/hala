import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../data/app_lock.dart';
import '../data/cloud.dart';
import '../main.dart';
import '../widgets/common.dart';
import 'account.dart';
import 'onboarding.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = store.profile;
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (Cloud.available)
        Section(
          child: ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(context.t('الحساب والنسخ الاحتياطي', 'Account & backup')),
            onTap: () => openAccount(context),
          ),
        ),
      Section(
        title: context.t('اللغة', 'Language'),
        child: SegmentedButton<String>(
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
      ),
      Section(
        title: context.t('المظهر', 'Appearance'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
          SwitchListTile(
            title: Text(context.t('الوضع الداكن', 'Dark mode')),
            value: p.dark || p.theme == 'night',
            onChanged: p.theme == 'night'
                ? null
                : (v) {
                    p.dark = v;
                    store.save();
                  },
          ),
          Text(context.t('لون مخصص', 'Custom colour')),
          Wrap(spacing: 10, children: [
            ChoiceChip(
              label: Text(context.t('لون الثيم', 'Theme colour')),
              selected: p.accent == null,
              onSelected: (_) {
                p.accent = null;
                store.save();
              },
            ),
            for (final c in accents)
              IconButton(
                onPressed: () {
                  p.accent = c.toARGB32();
                  store.save();
                },
                icon: Icon(
                    p.accent == c.toARGB32()
                        ? Icons.check_circle
                        : Icons.circle,
                    color: c),
              ),
          ]),
          SwitchListTile(
            title: Text(
                context.t('أيام التقويم مربعة', 'Square calendar days')),
            value: p.squareDays,
            onChanged: (v) {
              p.squareDays = v;
              store.save();
            },
          ),
          SwitchListTile(
            title: Text(context.t('خلفية متدرجة', 'Gradient background')),
            value: p.gradient,
            onChanged: (v) {
              p.gradient = v;
              store.save();
            },
          ),
          Text(context.t('حجم الخط', 'Font size')),
          Slider(
            value: p.fontScale,
            min: 0.9,
            max: 1.4,
            divisions: 5,
            onChanged: (v) {
              p.fontScale = v;
              store.save();
            },
          ),
        ]),
      ),
      const Section(child: LockTile()),
      Section(
        title: context.t('بياناتك', 'Your data'),
        child: Column(children: [
          ListTile(
            leading: const Icon(Icons.copy),
            title: Text(context.t('نسخ نسخة من بياناتي', 'Copy my data')),
            subtitle: Text(context.t(
                'تتنسخ كنص غير مشفر، احفظيها في مكان آمن.',
                'Copied as unencrypted text; keep it somewhere safe.')),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              final done = context.t('تم النسخ', 'Copied');
              await Clipboard.setData(ClipboardData(text: store.export()));
              messenger.showSnackBar(SnackBar(content: Text(done)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(context.t('سياسة الخصوصية', 'Privacy policy')),
            onTap: () => showPrivacy(context),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: Text(context.t('حذف كل البيانات', 'Delete all data')),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(context.t('متأكدة؟ مفيش رجوع.',
                      'Are you sure? This cannot be undone.')),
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
              if (ok == true) {
                await AppLock.clear();
                await store.wipe();
              }
            },
          ),
        ]),
      ),
    ]);
  }
}

class LockTile extends StatefulWidget {
  const LockTile({super.key});
  @override
  State<LockTile> createState() => _LockTileState();
}

class _LockTileState extends State<LockTile> {
  Future<void> change(bool on) async {
    if (!on) {
      await AppLock.clear();
    } else {
      var pin = '';
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(context.t('رمز من 4 أرقام', 'Choose a 4-digit PIN')),
          content: TextField(
            autofocus: true,
            obscureText: true,
            maxLength: 4,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) => pin = v,
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(context.t('حفظ', 'Save'))),
          ],
        ),
      );
      if (ok != true || !RegExp(r'^\d{4}$').hasMatch(pin)) return;
      await AppLock.set(pin);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
        secondary: const Icon(Icons.lock_outline),
        title: Text(context.t('قفل التطبيق برمز أو بصمة', 'App lock (PIN or fingerprint)')),
        subtitle: Text(context.t(
            'لو نسيتي الرمز هتحتاجي تمسحي بيانات التطبيق.',
            'If you forget the PIN you must clear the app data.')),
        value: AppLock.enabled,
        onChanged: change,
      );
}

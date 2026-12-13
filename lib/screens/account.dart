import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/strings.dart';
import '../data/cloud.dart';
import '../main.dart';
import '../widgets/common.dart';
import 'onboarding.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final passphrase = TextEditingController();
  final code = TextEditingController();
  bool creating = false, resetting = false, consent = false, busy = false;

  @override
  void dispose() {
    for (final c in [email, password, passphrase, code]) {
      c.dispose();
    }
    super.dispose();
  }

  void say(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    final wrongPass = context.t(
        'كلمة سر النسخة غير صحيحة.', 'Wrong backup passphrase.');
    final failed = context.t(
        'تعذّر التنفيذ. راجعي الإنترنت وحاولي تاني.',
        'Something went wrong. Check your connection and retry.');
    setState(() => busy = true);
    try {
      await action();
    } on AuthException catch (e) {
      say(e.message);
    } on SecretBoxAuthenticationError {
      say(wrongPass);
    } catch (_) {
      say(failed);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<bool> confirm(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(context.t('إلغاء', 'Cancel'))),
            TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(context.t('متابعة', 'Continue'))),
          ],
        ),
      ) ??
      false;

  bool validCredentials() {
    if (!email.text.contains('@') || password.text.length < 8) {
      say(context.t('اكتبي إيميل صحيح وكلمة مرور 8 حروف على الأقل.',
          'Enter a valid email and a password of 8+ characters.'));
      return false;
    }
    return true;
  }

  Widget field(TextEditingController c, String label,
          {bool secret = false, TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: secret,
          keyboardType: type,
          autocorrect: false,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
              labelText: label, border: const OutlineInputBorder()),
        ),
      );

  Future<void> submit() async {
    if (!validCredentials()) return;
    final checkMail = context.t('افتحي رابط التأكيد في إيميلك ثم سجلي الدخول.',
        'Open the confirmation link in your email, then sign in.');
    await run(() async {
      final address = email.text.trim();
      if (creating) {
        if (!await Cloud.signUp(address, password.text)) {
          creating = false;
          say(checkMail);
        }
      } else {
        await Cloud.signIn(address, password.text);
      }
    });
  }

  Future<void> reset() async {
    if (!validCredentials()) return;
    final done = context.t('تم تغيير كلمة المرور.', 'Password changed.');
    await run(() async {
      await Cloud.resetPassword(
          email.text.trim(), code.text.trim(), password.text);
      resetting = false;
      say(done);
    });
  }

  List<Widget> signedOut() => [
        field(email, context.t('البريد الإلكتروني', 'Email'),
            type: TextInputType.emailAddress),
        if (resetting)
          field(code, context.t('الكود اللي وصلك', 'Emailed code'),
              type: TextInputType.number),
        field(
            password,
            resetting
                ? context.t('كلمة المرور الجديدة', 'New password')
                : context.t('كلمة المرور', 'Password'),
            secret: true),
        if (creating) ...[
          CheckboxListTile(
            value: consent,
            onChanged: (v) => setState(() => consent = v ?? false),
            title: Text(context.t('أوافق على سياسة الخصوصية وشروط الاستخدام',
                'I accept the privacy policy and terms')),
          ),
          TextButton(
              onPressed: () => showPrivacy(context),
              child: Text(context.t('قراءة السياسة', 'Read the policy'))),
        ],
        FilledButton(
          onPressed: busy || (creating && !consent)
              ? null
              : (resetting ? reset : submit),
          child: Text(resetting
              ? context.t('غيّري كلمة المرور', 'Change password')
              : creating
                  ? context.t('إنشاء حساب', 'Create account')
                  : context.t('تسجيل الدخول', 'Sign in')),
        ),
        TextButton(
          onPressed: () => setState(() {
            creating = !creating && !resetting;
            resetting = false;
          }),
          child: Text(creating || resetting
              ? context.t('رجوع لتسجيل الدخول', 'Back to sign in')
              : context.t('حساب جديد', 'New account')),
        ),
        if (resetEnabled && !creating && !resetting)
          TextButton(
            onPressed: busy
                ? null
                : () {
                    if (!email.text.contains('@')) {
                      say(context.t('اكتبي إيميلك الأول.', 'Enter your email.'));
                      return;
                    }
                    run(() async {
                      await Cloud.sendResetCode(email.text.trim());
                      resetting = true;
                      password.clear();
                    });
                  },
            child: Text(context.t('نسيت كلمة المرور', 'Forgot password')),
          ),
      ];

  List<Widget> signedIn() {
    final store = StoreScope.of(context);
    bool hasPass() {
      if (passphrase.text.length >= 8) return true;
      say(context.t('كلمة سر النسخة 8 حروف على الأقل.',
          'The backup passphrase needs 8+ characters.'));
      return false;
    }

    return [
      Text(Cloud.email ?? '', textAlign: TextAlign.center),
      const SizedBox(height: 16),
      Section(
        title: context.t('نسخة احتياطية مشفرة', 'Encrypted backup'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.t(
              'بتتشفر على موبايلك بكلمة سر خاصة بيها. محدش يقدر يقرأها، ولو نسيتيها مش هينفع نسترجعها.',
              'Encrypted on your phone with its own passphrase. Nobody else can read it, and it cannot be recovered if you forget it.')),
          const SizedBox(height: 12),
          field(passphrase, context.t('كلمة سر النسخة', 'Backup passphrase'),
              secret: true),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    if (!hasPass()) return;
                    // A fresh phone must not overwrite a good backup.
                    if (!await confirm(context.t(
                        'رفع بيانات الموبايل ده بدل أي نسخة قديمة؟',
                        'Replace any older backup with this phone’s data?'))) {
                      return;
                    }
                    if (!mounted) return;
                    final done = context.t('تم الحفظ.', 'Backed up.');
                    await run(() async {
                      await Cloud.backup(store.export(), passphrase.text);
                      say(done);
                    });
                  },
            child: Text(context.t('احفظي نسخة', 'Back up now')),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () async {
                    if (!hasPass()) return;
                    if (!await confirm(context.t(
                        'استرجاع النسخة هيستبدل بيانات الموبايل ده.',
                        'Restoring replaces the data on this phone.'))) {
                      return;
                    }
                    if (!mounted) return;
                    final none =
                        context.t('مفيش نسخة محفوظة.', 'No backup found.');
                    final navigator = Navigator.of(context);
                    await run(() async {
                      final data = await Cloud.restore(passphrase.text);
                      if (data == null) return say(none);
                      await store.restoreFrom(data);
                      navigator.popUntil((r) => r.isFirst);
                    });
                  },
            child: Text(context.t('استرجعي النسخة', 'Restore backup')),
          ),
        ]),
      ),
      TextButton(
        onPressed: busy ? null : () => run(Cloud.signOut),
        child: Text(context.t('تسجيل الخروج', 'Sign out')),
      ),
      TextButton(
        onPressed: busy
            ? null
            : () async {
                if (await confirm(context.t(
                    'حذف الحساب والنسخة المحفوظة نهائيًا؟ بيانات الموبايل هتفضل.',
                    'Permanently delete the account and its backup? Data on this phone stays.'))) {
                  await run(Cloud.deleteAccount);
                }
              },
        child: Text(context.t('حذف الحساب', 'Delete account')),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('الحساب', 'Account'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (busy) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          ...(Cloud.email == null ? signedOut() : signedIn()),
        ]),
      );
}

void openAccount(BuildContext context) => Navigator.push(
    context, MaterialPageRoute<void>(builder: (_) => const AccountScreen()));

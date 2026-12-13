import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'data/app_lock.dart';
import 'data/cloud.dart';
import 'data/content.dart';
import 'data/notifications.dart';
import 'data/store.dart';
import 'screens/lock.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store(SecureVault());
  Object? loadError;
  try {
    await store.load();
  } catch (e) {
    // Never fall through to onboarding here: saving would overwrite the data.
    loadError = e;
  }
  await Cloud.init();
  await Content.load();
  try {
    await AppLock.load();
  } catch (e) {
    loadError = e;
  }
  await Notifications.init();
  // Every change to the data refreshes the scheduled reminders.
  if (loadError == null) {
    store.addListener(() => Notifications.reschedule(store));
    Notifications.reschedule(store);
  }
  Content.refresh();
  runApp(HalaApp(store: store, loadError: loadError));
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child})
      : super(notifier: store);

  static Store of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class HalaApp extends StatelessWidget {
  const HalaApp({super.key, required this.store, this.loadError});
  final Store store;
  final Object? loadError;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: Builder(builder: (context) {
          final profile = StoreScope.of(context).profile;
          return MaterialApp(
            title: 'Hala',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(profile.theme, profile.dark, profile.accent),
            locale: Locale(profile.lang),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final system = media.textScaler.scale(1);
              return MediaQuery(
                data: media.copyWith(
                    textScaler:
                        TextScaler.linear(system * profile.fontScale)),
                child: LockGate(child: child!),
              );
            },
            home: loadError != null
                ? const Scaffold(
                    body: Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'تعذّر فتح بياناتك. أعيدي تشغيل التطبيق.\n'
                          'Could not open your data. Please restart the app.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  )
                : profile.onboarded
                    ? const Shell()
                    : const Onboarding(),
          );
        }),
      );
}

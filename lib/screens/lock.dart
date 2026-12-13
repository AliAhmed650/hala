import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/app_lock.dart';

/// Covers the whole app after start and after returning from the background.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});
  final Widget child;
  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  bool locked = AppLock.enabled;
  bool wrong = false;
  int failures = 0;
  DateTime? retryAt;
  String pin = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && AppLock.enabled) {
      setState(() {
        locked = true;
        pin = '';
      });
    }
  }

  Future<void> press(String digit) async {
    if (retryAt != null && DateTime.now().isBefore(retryAt!)) return;
    setState(() {
      pin += digit;
      wrong = false;
    });
    if (pin.length < 4) return;
    final ok = await AppLock.check(pin);
    if (!mounted) return;
    setState(() {
      pin = '';
      locked = !ok;
      wrong = !ok;
      failures = ok ? 0 : failures + 1;
      if (failures >= 5) {
        retryAt = DateTime.now().add(const Duration(seconds: 30));
      }
    });
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        // Kept alive underneath so an open form is not lost.
        ExcludeSemantics(
            excluding: locked,
            child: Offstage(offstage: locked, child: widget.child)),
        if (locked)
          Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(children: [
                    Image.asset('assets/brand/logo.png', width: 90),
                    const SizedBox(height: 16),
                    Text(wrong
                        ? context.t('رمز غير صحيح', 'Wrong PIN')
                        : context.t('اكتبي الرمز', 'Enter PIN')),
                    Text('●' * pin.length + '○' * (4 - pin.length),
                        style: const TextStyle(fontSize: 28, letterSpacing: 8)),
                    SizedBox(
                      width: 260,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        textDirection: TextDirection.ltr,
                        children: [
                          for (final d in '1234567890'.split(''))
                            SizedBox(
                              width: 86,
                              height: 64,
                              child: TextButton(
                                  onPressed: () => press(d),
                                  child: Text(d,
                                      style: const TextStyle(fontSize: 26))),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      iconSize: 36,
                      icon: const Icon(Icons.fingerprint),
                      onPressed: () async {
                        final ok = await AppLock.biometric(
                            context.t('افتحي هالة', 'Unlock Hala'));
                        if (ok && mounted) setState(() => locked = false);
                      },
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]);
}

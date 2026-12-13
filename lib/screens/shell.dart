import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/models.dart';
import '../data/notifications.dart';
import '../main.dart';
import 'calendar.dart';
import 'day_log.dart';
import 'home.dart';
import 'more.dart';
import 'period_editor.dart';
import 'stats.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0;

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

  // Refresh "today" when the app comes back after midnight.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      Notifications.reschedule(StoreScope.of(context));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: StoreScope.of(context).profile.gradient
              ? BoxDecoration(
                  gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [
                    Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.45),
                    Theme.of(context).scaffoldBackgroundColor,
                  ],
                ))
              : null,
          child: SafeArea(
          child: switch (tab) {
            0 => HomeScreen(openCalendar: () => setState(() => tab = 1)),
            1 => CalendarScreen(),
            2 => StatsScreen(),
            _ => MoreScreen(),
          },
          ),
        ),
        floatingActionButton: tab >= 2
            ? null
            : FloatingActionButton.extended(
                onPressed: () => openPeriodEditor(context),
                icon: const Icon(Icons.water_drop_outlined),
                label: Text(context.t('سجلي دورة', 'Log period')),
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                label: context.t('الرئيسية', 'Home')),
            NavigationDestination(
                icon: const Icon(Icons.calendar_month_outlined),
                label: context.t('التقويم', 'Calendar')),
            NavigationDestination(
                icon: const Icon(Icons.bar_chart),
                label: context.t('الإحصائيات', 'Insights')),
            NavigationDestination(
                icon: const Icon(Icons.apps),
                label: context.t('المزيد', 'More')),
          ],
        ),
      );
}

void openDayLog(BuildContext context, [DateTime? day]) => Navigator.push(context,
    MaterialPageRoute<void>(builder: (_) => DayLogScreen(day: day ?? today())));

void openPeriodEditor(BuildContext context,
        {Period? period, DateTime? start}) =>
    Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => PeriodEditor(period: period, start: start)));

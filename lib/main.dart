import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/i18n/strings.dart';
import 'core/notify/reminders.dart';
import 'core/state/app_state.dart';
import 'core/storage/backup.dart';
import 'core/storage/store.dart';
import 'core/theme/app_scope.dart';
import 'core/theme/palette.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final data = await Store.load();
  await Reminders.init();
  Reminders.syncSoon(data);
  unawaited(Backup.autoIfDue(data)); // نسخة تلقائية أسبوعية لو متفعّلة
  runApp(ProviderScope(
    overrides: [
      appProvider.overrideWith((ref) {
        final n = AppNotifier(data);
        n.runRecurring(); // تسجيل العمليات المتكررة المستحقة
        return n;
      }),
    ],
    child: const MyCashApp(),
  ));
}

class MyCashApp extends ConsumerWidget {
  const MyCashApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider.select((d) => d.settings));
    final tr = Tr(s.lang);
    final mode = switch (s.theme) {
      'auto' => ThemeMode.system,
      'dark' || 'glass' => ThemeMode.dark,
      _ => ThemeMode.light,
    };

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: tr.t('app_name'),
      locale: Locale(s.lang),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: mode,
      theme: ThemeData(brightness: Brightness.light, useMaterial3: true),
      darkTheme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      builder: (context, child) {
        final pal = Pal.resolve(s.theme, Theme.of(context).brightness);
        return AppScope(
          pal: pal,
          tr: tr,
          perf: s.perf,
          acc: accentPair(s),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: pal.text),
            child: child!,
          ),
        );
      },
      home: const Shell(),
    );
  }
}

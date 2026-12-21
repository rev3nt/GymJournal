import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/database.dart';
import 'providers/app_providers.dart';
import 'theme/app_theme.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru');
  final db = AppDatabase();
  await db.ensureSeeded();
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) {
          ref.onDispose(db.close);
          return db;
        }),
      ],
      child: const LiftLogApp(),
    ),
  );
}

class LiftLogApp extends ConsumerStatefulWidget {
  const LiftLogApp({super.key});

  @override
  ConsumerState<LiftLogApp> createState() => _LiftLogAppState();
}

class _LiftLogAppState extends ConsumerState<LiftLogApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = ref.read(appControllerProvider.notifier);
      controller.loadTheme();
      controller.loadNavPrefs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final light = ref.watch(appControllerProvider).lightTheme;
    return MaterialApp(
      title: 'Lift Log',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(light: light),
      scrollBehavior: const AppScrollBehavior(),
      home: const AppShell(),
    );
  }
}

/// Mouse / trackpad can drag PageView and ListWheel on desktop.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

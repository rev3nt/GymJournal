import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/backup_actions.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final light = ref.watch(appControllerProvider).lightTheme;
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Назад',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.arrow_back, color: colors.fg),
                ),
                const Expanded(child: PageTitle('Настройки', fontSize: 24)),
              ],
            ),
            const SectionLabel('Оформление'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Светлая тема',
                style: TextStyle(color: colors.fg),
              ),
              subtitle: Text(
                'Переключить оформление приложения',
                style: TextStyle(color: colors.muted, fontSize: 13),
              ),
              value: light,
              activeThumbColor: colors.accentOn,
              activeTrackColor: colors.accent,
              onChanged: (v) =>
                  ref.read(appControllerProvider.notifier).setLightTheme(v),
            ),
            const SectionLabel('Справка'),
            SecondaryButton(
              label: 'Показать гайд',
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SectionLabel('Данные'),
            SecondaryButton(
              label: 'Скачать резервную копию',
              onPressed: () => exportBackup(context, ref),
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Импорт из файла',
              onPressed: () => importBackup(context, ref),
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Удалить все данные',
              onPressed: () => clearAllAppData(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

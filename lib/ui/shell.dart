import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';

import '../domain/diet.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import 'diet/diet_screen.dart';
import 'guide/user_guide.dart';
import 'templates/templates_screen.dart';
import 'widgets/common.dart';
import 'widgets/diet_icon.dart';
import 'workout/workout_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  bool _bootstrapped = false;
  late final ShowcaseView _showcaseView;

  @override
  void initState() {
    super.initState();
    _showcaseView = registerGuideShowcaseView();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _showcaseView.unregister();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    if (_bootstrapped || !mounted) return;
    _bootstrapped = true;
    final controller = ref.read(appControllerProvider.notifier);
    await controller.restoreUiDraft();
    await controller.loadNavPrefs();
    if (!mounted) return;

    final active = await ref.read(activeWorkoutProvider.future);
    if (!mounted) return;

    if (active != null && !ref.read(appControllerProvider).resumeBannerShown) {
      controller.setTab(kTabWorkout);
      controller.markResumeBannerShown();
      showAppToast(context, 'Есть незавершённая тренировка');
    }

    await maybeShowGuideOnLaunch(context, ref);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      ref.read(appControllerProvider.notifier).persistUiDraft();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = ref.watch(appControllerProvider);
    AppColors.of(context);
    final tab = ui.tabIndex;
    final viewingPast = ui.viewingPastId != null;
    final loggingActive = ui.loggingActive;
    final canPop = !viewingPast && !loggingActive && tab == kTabTemplates;
    final topInset = MediaQuery.paddingOf(context).top;

    return ListenableBuilder(
      listenable: guideSkipController,
      builder: (context, _) {
        return PopScope(
          canPop: canPop,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            final controller = ref.read(appControllerProvider.notifier);
            final current = ref.read(appControllerProvider);
            if (current.viewingPastId != null) {
              controller.closePastWorkout();
              return;
            }
            if (current.loggingActive) {
              controller.closeActiveWorkout();
              return;
            }
            if (current.tabIndex != kTabTemplates) {
              controller.setTab(kTabTemplates);
            }
          },
          child: Stack(
            children: [
              Scaffold(
                backgroundColor: AppColors.bg,
                body: IndexedStack(
                  index: tab.clamp(0, 2),
                  children: [TemplatesScreen(), WorkoutScreen(), DietScreen()],
                ),
                bottomNavigationBar: _ProtoTabBar(
                  index: tab,
                  dietMode: ui.dietMode,
                  workoutSection: ui.workoutHomeSection,
                  onChanged: (i) =>
                      ref.read(appControllerProvider.notifier).setTab(i),
                  onDietMode: (mode) {
                    ref.read(appControllerProvider.notifier).setDietMode(mode);
                  },
                  onWorkoutSection: (section) {
                    final controller = ref.read(appControllerProvider.notifier);
                    controller.setTab(kTabWorkout);
                    controller.setWorkoutHomeSection(section);
                  },
                ),
              ),
              if (guideSkipController.visible)
                Positioned(
                  top: topInset + 6,
                  right: 10,
                  child: Material(
                    color: AppColors.surface.withValues(alpha: 0.96),
                    elevation: 2,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: guideSkipController.trigger,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          'Пропустить',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ProtoTabBar extends StatelessWidget {
  const _ProtoTabBar({
    required this.index,
    required this.dietMode,
    required this.workoutSection,
    required this.onChanged,
    required this.onDietMode,
    required this.onWorkoutSection,
  });

  final int index;
  final DietMode dietMode;
  final WorkoutHomeSection workoutSection;
  final ValueChanged<int> onChanged;
  final ValueChanged<DietMode> onDietMode;
  final ValueChanged<WorkoutHomeSection> onWorkoutSection;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg.withValues(alpha: 0.92),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.only(bottom: bottom > 0 ? bottom : 8, top: 6),
      child: Row(
        children: [
          _tab(
            context,
            index: 0,
            label: 'Шаблоны',
            icon: (color) =>
                Icon(Icons.list_alt_outlined, size: 22, color: color),
          ),
          _tab(
            context,
            index: 1,
            label: 'Тренировка',
            icon: (color) =>
                Icon(Icons.fitness_center_outlined, size: 22, color: color),
            onLongPress: () => _showWorkoutMenu(context),
          ),
          _tab(
            context,
            index: 2,
            label: 'Диета',
            icon: (color) => DietTabIcon(color: color),
            onLongPress: () => _showDietMenu(context),
          ),
        ],
      ),
    );
  }

  Widget _tab(
    BuildContext context, {
    required int index,
    required String label,
    required Widget Function(Color color) icon,
    VoidCallback? onLongPress,
  }) {
    final on = index == this.index;
    final color = on ? AppColors.accent : AppColors.muted;
    return Expanded(
      child: InkWell(
        onTap: () => onChanged(index),
        onLongPress: onLongPress,
        onSecondaryTap: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon(color),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDietMenu(BuildContext context) async {
    final picked = await _showTabMenu<DietMode>(
      context,
      alignEnd: true,
      items: [
        for (final mode in DietMode.values)
          (mode, mode.label, mode == dietMode),
      ],
    );
    if (picked != null) onDietMode(picked);
  }

  Future<void> _showWorkoutMenu(BuildContext context) async {
    final picked = await _showTabMenu<WorkoutHomeSection>(
      context,
      alignEnd: false,
      items: [
        (
          WorkoutHomeSection.history,
          'История',
          workoutSection == WorkoutHomeSection.history,
        ),
        (
          WorkoutHomeSection.stats,
          'Статистика',
          workoutSection == WorkoutHomeSection.stats,
        ),
      ],
    );
    if (picked != null) onWorkoutSection(picked);
  }
}

Future<T?> _showTabMenu<T>(
  BuildContext context, {
  required bool alignEnd,
  required List<(T, String, bool)> items,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Закрыть',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    pageBuilder: (ctx, anim, secondary) {
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      return SafeArea(
        child: Align(
          alignment: alignEnd ? Alignment.bottomRight : Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              alignEnd ? 16 : 16,
              72 + (bottom > 0 ? bottom : 8),
            ),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 168,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in items)
                      InkWell(
                        onTap: () => Navigator.pop(ctx, item.$1),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: item.$3
                                ? AppColors.accentSoft
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            item.$2,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: item.$3
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: item.$3 ? AppColors.accent : AppColors.fg,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

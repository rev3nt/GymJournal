import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/app_providers.dart';
import '../ui/widgets/common.dart';

Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
  try {
    final json = await ref
        .read(appControllerProvider.notifier)
        .exportBackupJson();
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final fileName = 'lift_log_backup_$stamp.json';
    final bytes = Uint8List.fromList(utf8.encode(json));

    final useShare = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (useShare) {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'Lift Log — резервная копия',
          text: 'Резервная копия Lift Log',
        ),
      );
      if (!context.mounted) return;
      if (result.status == ShareResultStatus.dismissed) return;
      showAppToast(context, 'Копия готова к сохранению');
      return;
    }

    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Сохранить резервную копию',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: bytes,
      mimeType: 'application/json',
    );
    if (!context.mounted) return;
    if (savedUri == null) return;
    showAppToast(context, 'Резервная копия сохранена');
  } catch (_) {
    if (context.mounted) showAppToast(context, 'Не удалось сохранить копию');
  }
}

Future<void> importBackup(BuildContext context, WidgetRef ref) async {
  final ok = await confirmDialog(
    context,
    title: 'Импортировать данные?',
    message:
        'Текущие шаблоны, история и активная тренировка будут заменены данными из файла.',
    confirmLabel: 'Импортировать',
    destructive: true,
  );
  if (!ok) return;

  try {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Выберите резервную копию',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked.isEmpty) return;

    final raw = utf8.decode(await picked.first.readAsBytes());
    await ref.read(appControllerProvider.notifier).importBackupJson(raw);
    if (context.mounted) showAppToast(context, 'Данные импортированы');
  } on FormatException catch (e) {
    if (context.mounted) showAppToast(context, e.message);
  } catch (_) {
    if (context.mounted) showAppToast(context, 'Не удалось импортировать файл');
  }
}

Future<void> clearAllAppData(BuildContext context, WidgetRef ref) async {
  final ok = await confirmDialog(
    context,
    title: 'Удалить все данные?',
    message:
        'Будут удалены шаблоны, история и активная тренировка. Это действие нельзя отменить.',
    confirmLabel: 'Удалить',
    destructive: true,
  );
  if (!ok) return;
  await ref.read(appControllerProvider.notifier).clearAllData();
  if (context.mounted) showAppToast(context, 'Все данные удалены');
}

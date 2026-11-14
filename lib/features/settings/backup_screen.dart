import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/backup/backup_service.dart';
import '../../core/constants.dart';
import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// More > Backup: export everything to one file, restore from one, or reset the app.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;
  String? _message;
  bool _isError = false;

  void _show(String text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = text;
      _isError = error;
    });
  }

  String _problemText(AppLocalizations l, BackupProblem p) => switch (p) {
        BackupProblem.notABackup => l.backupNotABackup,
        BackupProblem.damaged => l.backupDamaged,
        BackupProblem.tooNew => l.backupTooNew,
        BackupProblem.tooLarge => l.backupTooLarge,
      };

  Future<T?> _run<T>(Future<T> Function() body) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      return await body();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export(BuildContext buttonContext) async {
    final l = AppLocalizations.of(context)!;
    final box = buttonContext.findRenderObject();
    final origin = box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      await _run(() async {
        final bytes = await ref.read(backupServiceProvider).createBackup();
        final d = DateTime.now();
        final stamp = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        await ref.read(fileSharerProvider).shareFile(
              fileName: '${kAppName.toLowerCase()}-backup-$stamp.zip', bytes: bytes, mimeType: 'application/zip', origin: origin);
        await ref.putSetting(SettingKeys.lastBackup, stamp); // lets the getting-started checklist tick "Make a backup"
      });
    } catch (_) {
      _show(l.backupShareFailed, error: true);
    }
  }

  Future<void> _import() async {
    final l = AppLocalizations.of(context)!;
    final service = ref.read(backupServiceProvider);
    try {
      final bytes = await ref.read(backupPickerProvider).pickBackup();
      if (bytes == null) return;
      final info = await _run(() => service.inspect(bytes));
      if (info == null || !mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.importConfirmTitle),
          content: Text(l.importConfirmBody(DateFormat.yMMMd(Localizations.localeOf(ctx).toString()).add_jm().format(info.createdAt), info.photoCount)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.replaceAction, style: const TextStyle(color: AppColors.expenseRed))),
          ],
        ),
      );
      if (ok != true) return;
      await _run(() => service.restore(bytes));
      _show(l.backupRestored);
    } on BackupException catch (e) {
      _show(_problemText(l, e.problem), error: true);
    } catch (_) {
      _show(l.backupFailed, error: true);
    }
  }

  Future<void> _reset() async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(context: context, builder: (_) => const _ResetDialog());
    if (ok != true) return;
    try {
      await _run(() async {
        await ref.read(backupServiceProvider).reset();
        await ref.read(lockServiceProvider).clear(); // a complete reset removes the passcode too
        await ref.read(reminderSchedulerProvider).cancel(); // and the daily reminder
      });
      _show(l.resetDone);
    } catch (_) {
      _show(l.backupFailed, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    Widget action(IconData icon, String title, String hint, VoidCallback? onTap, {Color? color}) => ListTile(
          leading: Icon(icon, color: color),
          title: Text(title, style: TextStyle(color: color)),
          subtitle: Text(hint),
          onTap: _busy ? null : onTap,
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.backupTitle)),
      body: ListView(children: [
        if (_busy) const LinearProgressIndicator(),
        Builder(builder: (btn) => action(Icons.ios_share, l.backupExport, l.backupExportHint, () => _export(btn))),
        action(Icons.file_open_outlined, l.backupImport, l.backupImportHint, _import),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline, size: 18, color: AppColors.muted),
            const SizedBox(width: 8),
            Expanded(child: Text(l.backupNotEncrypted, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
          ]),
        ),
        const Divider(),
        action(Icons.delete_forever_outlined, l.backupReset, l.backupResetHint, _reset, color: AppColors.expenseRed),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_message!, style: TextStyle(color: _isError ? AppColors.expenseRed : AppColors.incomeBlue)),
          ),
      ]),
    );
  }
}

/// Asks for the word RESET before wiping everything. Owns its controller.
class _ResetDialog extends StatefulWidget {
  const _ResetDialog();

  @override
  State<_ResetDialog> createState() => _ResetDialogState();
}

class _ResetDialogState extends State<_ResetDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final matches = _ctrl.text.trim() == l.resetWord;
    return AlertDialog(
      title: Text(l.resetConfirmTitle),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(l.resetConfirmBody),
        const SizedBox(height: 12),
        TextField(controller: _ctrl, autofocus: true, textCapitalization: TextCapitalization.characters, onChanged: (_) => setState(() {})),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        TextButton(onPressed: matches ? () => Navigator.pop(context, true) : null, child: Text(l.backupReset, style: TextStyle(color: matches ? AppColors.expenseRed : null))),
      ],
    );
  }
}

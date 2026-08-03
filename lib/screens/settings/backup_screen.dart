import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

/// Save a copy of everything, restore it on a new phone, or wipe it all.
///
/// Vyayam stores your data only on this device, so this is the escape hatch if
/// the phone is lost or the app is reinstalled. (Android's automatic cloud
/// backup also covers most reinstalls, but this puts the user in control.)
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _pasteCtrl = TextEditingController();

  @override
  void dispose() {
    _pasteCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _export() async {
    final json = context.read<AppState>().exportData();
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    _toast('Backup copied — paste it somewhere safe ✓');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your backup'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              json,
              style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _import() async {
    final raw = _pasteCtrl.text.trim();
    if (raw.isEmpty) {
      _toast('Paste a backup first');
      return;
    }
    final confirmed = await _confirm(
      title: 'Restore this backup?',
      body:
          'This replaces everything currently in the app — your profile, '
          'history, logs and reminders — with the backup.',
      action: 'Restore',
    );
    if (!confirmed || !mounted) return;
    final ok = await context.read<AppState>().importData(raw);
    if (!mounted) return;
    if (ok) {
      _pasteCtrl.clear();
      _toast('Restored ✓ Your data is back.');
    } else {
      _toast('That doesn’t look like a Vyayam backup.');
    }
  }

  Future<void> _wipe() async {
    final confirmed = await _confirm(
      title: 'Delete all data?',
      body:
          'Everything — profile, history, weight log, medicines and '
          'reminders — is permanently erased from this phone. This cannot be '
          'undone. Export a backup first if you might want it later.',
      action: 'Delete everything',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await context.read<AppState>().clearAllData();
    if (!mounted) return;
    // Wiping the profile sends the app back to onboarding.
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String action,
    bool destructive = false,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: Colors.red.shade600)
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & restore')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.rhythm.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppTheme.rhythm),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Vyayam keeps your data on this phone only. Save a backup '
                    'so you can move it to a new phone.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          Gap.l,
          const Text(
            'Save a backup',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          Gap.xs,
          Text(
            'Copies everything as text. Paste it into your notes, email or '
            'a message to yourself.',
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          Gap.s,
          FilledButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.copy_all_rounded),
            label: const Text('Copy my backup'),
          ),
          Gap.l,
          const Divider(),
          Gap.m,
          const Text(
            'Restore a backup',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          Gap.xs,
          Text(
            'Paste a backup you saved earlier.',
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          Gap.s,
          TextField(
            controller: _pasteCtrl,
            maxLines: 5,
            minLines: 3,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Paste your backup text here…',
            ),
          ),
          Gap.s,
          OutlinedButton.icon(
            onPressed: _import,
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Restore'),
          ),
          Gap.l,
          const Divider(),
          Gap.m,
          const Text(
            'Danger zone',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          Gap.xs,
          Text(
            'Erase everything stored on this phone.',
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          Gap.s,
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red.shade600,
              side: BorderSide(color: Colors.red.shade200),
            ),
            onPressed: _wipe,
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text('Delete all data'),
          ),
        ],
      ),
    );
  }
}

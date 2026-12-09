part of 'backup_section.dart';

class _PreviewDialog extends StatelessWidget {
  const _PreviewDialog({
    required this.summary,
    required this.onCancel,
    required this.onMerge,
  });

  final BackupSummary summary;
  final VoidCallback onCancel;
  final VoidCallback onMerge;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final lines = <String>[
      if (summary.newBookmarks > 0)
        loc.backupPreviewBookmarks(loc.number(summary.newBookmarks)),
      if (summary.newSavedFeelingVerses > 0)
        loc.backupPreviewFeelings(
          loc.number(summary.newSavedFeelingVerses),
        ),
      if (summary.lastReadChanged) loc.backupPreviewLastRead,
      if (summary.mergedPrayerDays > 0)
        loc.backupPreviewPrayerDays(loc.number(summary.mergedPrayerDays)),
      if (summary.planReplaced) loc.backupPreviewPlan,
      if (summary.tasbihChanged) loc.backupPreviewTasbih,
      if (summary.settingsKeysApplied > 0)
        loc.backupPreviewSettings(loc.number(summary.settingsKeysApplied)),
      if (summary.skippedSettingsDocuments > 0)
        loc.backupPreviewSkippedDocuments(
          loc.number(summary.skippedSettingsDocuments),
        ),
      if (summary.rejectedEntries > 0)
        loc.backupPreviewRejected(loc.number(summary.rejectedEntries)),
    ];
    if (lines.isEmpty) lines.add(loc.backupPreviewNothing);
    return AlertDialog(
      title: Text(loc.backupPreviewTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.backupMergeKeepsExisting,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(line),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            onCancel();
          },
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: summary.isEmpty
              ? null
              : () {
                  Navigator.of(context).pop();
                  onMerge();
                },
          child: Text(loc.backupMerge),
        ),
      ],
    );
  }
}

/// Export-with-passphrase dialog: collects the secret twice, blocks empty
/// and mismatched entries with an inline message.
class _ExportPassphraseDialog extends StatefulWidget {
  const _ExportPassphraseDialog({required this.onConfirmed});

  final void Function(String passphrase) onConfirmed;

  @override
  State<_ExportPassphraseDialog> createState() =>
      _ExportPassphraseDialogState();
}

class _ExportPassphraseDialogState extends State<_ExportPassphraseDialog> {
  final _passphrase = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _passphrase.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final loc = AppLocalizations.of(context);
    final first = _passphrase.text;
    final second = _confirm.text;
    if (first.isEmpty) {
      setState(() => _error = loc.backupPassphraseEmpty);
      return;
    }
    // Creation-time floor only: the import prompt accepts any length, so a
    // backup made by an older build with a short passphrase still opens.
    if (first.length < kBackupMinPassphraseLength) {
      setState(() => _error = loc.backupPassphraseTooShort);
      return;
    }
    if (first != second) {
      setState(() => _error = loc.backupPassphraseMismatch);
      return;
    }
    widget.onConfirmed(first);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(loc.backupExportEncrypted),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _passphrase,
            autofocus: true,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: loc.backupEncryptedPassphrase,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          TextField(
            controller: _confirm,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: loc.backupEncryptedConfirmPassphrase,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.backupPassphraseCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(loc.backupPassphraseConfirm),
        ),
      ],
    );
  }
}

/// Import passphrase prompt: single field; wrong entries land in the normal
/// import-failure strip via the cubit.
class _ImportPassphraseDialog extends StatefulWidget {
  const _ImportPassphraseDialog({
    required this.onSubmit,
    required this.onCancel,
  });

  final void Function(String passphrase) onSubmit;
  final VoidCallback onCancel;

  @override
  State<_ImportPassphraseDialog> createState() =>
      _ImportPassphraseDialogState();
}

class _ImportPassphraseDialogState extends State<_ImportPassphraseDialog> {
  final _passphrase = TextEditingController();

  @override
  void dispose() {
    _passphrase.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _passphrase.text;
    if (text.isEmpty) return;
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(loc.backupImportPassphraseTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(loc.backupImportPassphraseBody),
          TextField(
            controller: _passphrase,
            autofocus: true,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            widget.onCancel();
          },
          child: Text(loc.backupPassphraseCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(loc.backupPassphraseConfirm),
        ),
      ],
    );
  }
}

/// Confirms before the unencrypted export: the file leaves the app through
/// the share sheet, so the warning must be acknowledged, not just displayed.
Future<void> _confirmPlaintextExport(
  BuildContext context,
  BackupCubit cubit,
) async {
  final loc = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(loc.backupPlaintextExportTitle),
      content: Text(loc.backupUnencryptedWarning),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(loc.backupExportAnyway),
        ),
      ],
    ),
  );
  if (confirmed == true) await cubit.export();
}

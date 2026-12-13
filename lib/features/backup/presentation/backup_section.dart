import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations_digits.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/error_strip.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/app_localizations.dart';
import '../data/backup_crypto.dart' show kBackupMinPassphraseLength;
import '../data/backup_merger.dart';
import 'backup_cubit.dart';
import 'backup_state.dart';

part 'backup_section_dialogs.dart';

/// The «النسخ الاحتياطي والاستعادة» settings section: an export row (share
/// sheet) and an import row (document picker → preview dialog → merge).
/// Composed into the settings screen by the app shell, so this feature keeps
/// zero imports from other features.
class BackupSection extends StatelessWidget {
  const BackupSection({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final cubit = context.read<BackupCubit>();
    return BlocConsumer<BackupCubit, BackupState>(
      listener: (context, state) {
        switch (state) {
          case BackupExported():
            AppToast.show(
              context,
              loc.backupExportSuccess,
              tone: ToastTone.success,
            );
            cubit.acknowledge();
          case BackupImported():
            AppToast.show(
              context,
              loc.backupImportSuccess,
              tone: ToastTone.success,
            );
            cubit.acknowledge();
          case BackupPreviewReady(:final summary):
            unawaited(
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => _PreviewDialog(
                  summary: summary,
                  onCancel: cubit.cancelPreview,
                  onMerge: cubit.confirmImport,
                ),
              ).then((_) {
                if (!cubit.isClosed && cubit.state is BackupPreviewReady) {
                  cubit.cancelPreview();
                }
              }),
            );
          case BackupPassphraseRequired():
            unawaited(
              showDialog<void>(
                context: context,
                // Back/outside-tap must not leave the section stuck in
                // passphraseRequired with every action disabled.
                barrierDismissible: false,
                builder: (dialogContext) => _ImportPassphraseDialog(
                  onSubmit: (passphrase) {
                    Navigator.of(dialogContext).pop();
                    cubit.submitImportPassphrase(passphrase);
                  },
                  onCancel: cubit.cancelEncryptedImport,
                ),
              ).then((_) {
                if (!cubit.isClosed &&
                    cubit.state is BackupPassphraseRequired) {
                  cubit.cancelEncryptedImport();
                }
              }),
            );
          case BackupIdle() || BackupFailed() || BackupInvalidFile():
            break;
        }
      },
      builder: (context, state) {
        final canAct = switch (state) {
          BackupIdle(:final busy) => !busy,
          BackupFailed() || BackupInvalidFile() => true,
          _ => false,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: loc.backupSectionTitle),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(loc.backupExportEncrypted),
              enabled: canAct,
              onTap: canAct
                  ? () => unawaited(
                      showDialog<void>(
                        context: context,
                        builder: (dialogContext) => _ExportPassphraseDialog(
                          onConfirmed: (passphrase) {
                            Navigator.of(dialogContext).pop();
                            cubit.exportEncrypted(passphrase);
                          },
                        ),
                      ),
                    )
                  : null,
              subtitle: Text(
                loc.backupEncryptedExportHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: Text(loc.backupExport),
              enabled: canAct,
              onTap: canAct
                  ? () => unawaited(_confirmPlaintextExport(context, cubit))
                  : null,
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: AppIconSize.sm,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      loc.backupUnencryptedWarning,
                      // A permanent caveat, not an error: real failures below
                      // keep the error styling via ErrorStrip.
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: Text(loc.backupImport),
              enabled: canAct,
              onTap: canAct ? cubit.importFromFile : null,
            ),
            if (state is BackupFailed)
              ErrorStrip(
                state.duringExport
                    ? (state.tooLarge
                          ? loc.backupExportTooLarge
                          : loc.backupExportFailure)
                    : loc.backupImportFailure,
                icon: Icons.error_outline,
                onDismiss: cubit.acknowledge,
              ),
            if (state is BackupInvalidFile)
              ErrorStrip(
                loc.backupInvalidFile,
                icon: Icons.error_outline,
                onDismiss: cubit.acknowledge,
              ),
          ],
        );
      },
    );
  }
}

/// Per-entity preview: only the lines that will actually change, merge/cancel.

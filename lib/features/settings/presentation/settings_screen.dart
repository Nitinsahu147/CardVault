import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/backup/backup_service.dart';
import '../../../../core/cloud/google_drive_backup_service.dart';
import '../../../../core/storage/hive_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/biometrics_helper.dart';
import '../../../../core/widgets/crimson_atmosphere.dart';
import '../../banks/presentation/bank_accounts_screen.dart';
import '../../cards/presentation/card_stack_screen.dart';
import '../../ledger/presentation/providers/ledger_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cloud = ref.watch(cloudSyncProvider);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: const Color(0xFF1A080E),
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
      ),
      body: CrimsonBackdrop(
        glowColor: const Color(0xFF4A0E1C),
        glowHeight: 280,
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 36),
          children: [
            // --- ZERO-KNOWLEDGE GOOGLE DRIVE AUTO-BACKUP ---
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'CLOUD AUTO-BACKUP (E2EE)',
                style: TextStyle(
                  color: AppTheme.primaryBright,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            _buildCloudCard(context, ref, cloud),

            const Padding(
              padding: EdgeInsets.fromLTRB(16, 22, 16, 8),
              child: Text(
                'MANUAL BACKUP',
                style: TextStyle(
                  color: AppTheme.primaryBright,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.download, color: Colors.white),
              title: const Text('Backup Data',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text(
                'Export encrypted .cvbackup (Cards, Banks, Ledger, Earnings)',
                style: TextStyle(color: Colors.white54),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.white54),
              onTap: () => _showPasswordDialog(context, isExport: true),
            ),
            ListTile(
              leading: const Icon(Icons.upload, color: Colors.white),
              title: const Text('Restore Data',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text(
                'Import from .cvbackup file (supports v1, v2 & v3)',
                style: TextStyle(color: Colors.white54),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.white54),
              onTap: () => _showPasswordDialog(context, isExport: false),
            ),

            const Divider(color: Colors.white10),

            const Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Text(
                'SECURITY',
                style: TextStyle(
                  color: AppTheme.primaryBright,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            StatefulBuilder(
              builder: (context, setState) {
                final isEnabled = HiveStorage.settingsBox
                    .get('app_lock_enabled', defaultValue: false);
                return SwitchListTile(
                  secondary: const Icon(Icons.fingerprint, color: Colors.white),
                  title: const Text('App Lock',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Secure with biometrics/device lock',
                      style: TextStyle(color: Colors.white54)),
                  value: isEnabled,
                  activeThumbColor: AppTheme.primaryColor,
                  onChanged: (value) async {
                    if (value) {
                      final available = await BiometricsHelper.isAvailable();
                      if (!available) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Biometrics not available on this device'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                        return;
                      }
                      final success = await BiometricsHelper.authenticate();
                      if (success) {
                        await HiveStorage.settingsBox
                            .put('app_lock_enabled', true);
                        setState(() {});
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Authentication failed. Cannot enable App Lock.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    } else {
                      final success = await BiometricsHelper.authenticate();
                      if (success) {
                        await HiveStorage.settingsBox
                            .put('app_lock_enabled', false);
                        setState(() {});
                      }
                    }
                  },
                );
              },
            ),

            const Divider(color: Colors.white10),

            const Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Text(
                'ABOUT',
                style: TextStyle(
                  color: AppTheme.primaryBright,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            const ListTile(
              leading: Icon(Icons.info_outline, color: Colors.white),
              title: Text('VaultX', style: TextStyle(color: Colors.white)),
              subtitle:
                  Text('Version 2.0.0', style: TextStyle(color: Colors.white54)),
            ),
            const ListTile(
              leading: Icon(Icons.code, color: Colors.orangeAccent),
              title: Text('Crafted by Nitin',
                  style: TextStyle(color: Colors.white)),
              subtitle: Text('Made with ❤️ in India',
                  style: TextStyle(color: Colors.white54)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCloudCard(
    BuildContext context,
    WidgetRef ref,
    CloudSyncState cloud,
  ) {
    final controller = ref.read(cloudSyncProvider.notifier);

    Color statusColor = Colors.white54;
    String statusText = 'Not connected';
    IconData statusIcon = Icons.cloud_off_rounded;

    switch (cloud.status) {
      case CloudSyncStatus.disconnected:
        statusColor = Colors.white54;
        statusText = 'Encrypted auto-backup to your private Google Drive';
        statusIcon = Icons.cloud_outlined;
        break;
      case CloudSyncStatus.idle:
        statusColor = AppTheme.accentColor;
        statusText = 'Connected • Ready to sync';
        statusIcon = Icons.cloud_queue_rounded;
        break;
      case CloudSyncStatus.syncing:
        statusColor = AppTheme.warningColor;
        statusText = 'Syncing encrypted backup...';
        statusIcon = Icons.cloud_sync_rounded;
        break;
      case CloudSyncStatus.synced:
        statusColor = AppTheme.mintBright;
        final t = cloud.lastSyncedAt;
        statusText = t != null
            ? 'Synced • ${DateFormat('d MMM, hh:mm a').format(t)}'
            : 'Synced';
        statusIcon = Icons.cloud_done_rounded;
        break;
      case CloudSyncStatus.error:
        statusColor = AppTheme.errorColor;
        statusText = cloud.lastError ?? 'Sync failed';
        statusIcon = Icons.cloud_off_rounded;
        break;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151519),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cloud.isConnected
              ? statusColor.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(statusIcon, color: statusColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cloud.isConnected
                          ? cloud.email!
                          : 'Google Drive Auto-Backup',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      style: TextStyle(color: statusColor, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 14, color: AppTheme.mintBright),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Zero-Knowledge AES-256-GCM: Data is encrypted on your phone before upload. Nobody else can read it.',
                    style: TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          if (!cloud.isConnected) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.add_to_drive, size: 18),
                    label: const Text('Connect Drive'),
                    onPressed: () => _showConnectDriveDialog(context, ref),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () => _showRestoreFromDriveDialog(context, ref),
                  child: const Text('Restore'),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'Auto-backup on every change',
                style: TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              subtitle: const Text(
                'Silently syncs 5s after any edit/add/delete',
                style: TextStyle(color: Colors.white54, fontSize: 11),
              ),
              value: cloud.autoBackupEnabled,
              activeThumbColor: AppTheme.primaryColor,
              onChanged: (v) => controller.setAutoBackupEnabled(v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'Include CVV & Net Banking Passwords',
                style: TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              subtitle: const Text(
                'Protected by AES-256-GCM Master Password',
                style: TextStyle(color: Colors.white54, fontSize: 11),
              ),
              value: cloud.includeSensitiveSecrets,
              activeThumbColor: AppTheme.primaryColor,
              onChanged: (v) => controller.setIncludeSensitiveSecrets(v),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.cloud_upload_outlined, size: 17),
                    label: const Text('Backup Now',
                        style: TextStyle(fontSize: 13)),
                    onPressed: cloud.status == CloudSyncStatus.syncing
                        ? null
                        : () async {
                            final ok =
                                await controller.backupNow(silent: false);
                            if (context.mounted && ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Encrypted backup uploaded to Drive!'),
                                ),
                              );
                            }
                          },
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.cloud_download_outlined, size: 17),
                  label: const Text('Restore', style: TextStyle(fontSize: 13)),
                  onPressed: () => _showRestoreFromDriveDialog(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.key_rounded, size: 16),
                  label: const Text('Change Master Key',
                      style: TextStyle(fontSize: 12)),
                  onPressed: () => _showChangeMasterKeyDialog(context, ref),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                      foregroundColor: AppTheme.errorColor),
                  icon: const Icon(Icons.link_off_rounded, size: 16),
                  label:
                      const Text('Disconnect', style: TextStyle(fontSize: 12)),
                  onPressed: () => controller.disconnect(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showConnectDriveDialog(BuildContext context, WidgetRef ref) {
    final pwController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Set Master Password',
            style: TextStyle(color: Colors.white)),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'This password encrypts all Drive backups on your phone. If you forget it, nobody can recover the backup — keep a safe offline copy!',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: pwController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration:
                      const InputDecoration(labelText: 'Master Password'),
                  validator: (v) => (v == null || v.length < 6)
                      ? 'Minimum 6 characters'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration:
                      const InputDecoration(labelText: 'Confirm Password'),
                  validator: (v) => v != pwController.text
                      ? 'Passwords do not match'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final pw = pwController.text;
              Navigator.pop(dialogCtx);
              ref
                  .read(cloudSyncProvider.notifier)
                  .connectAndEnable(masterPassword: pw);
            },
            child: const Text('Connect Google'),
          ),
        ],
      ),
    );
  }

  void _showRestoreFromDriveDialog(BuildContext context, WidgetRef ref) {
    final pwController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Restore from Google Drive',
            style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter the Master Password you used when creating the Google Drive backup.',
              style: TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: pwController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Master Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final pw = pwController.text;
              if (pw.isEmpty) return;
              Navigator.pop(dialogCtx);
              try {
                final version = await ref
                    .read(cloudSyncProvider.notifier)
                    .restoreFromDrive(pw);
                ref.invalidate(cardsProvider);
                ref.invalidate(bankAccountsProvider);
                ref.invalidate(ledgerCustomersProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          'Restored successfully from Drive (v$version)!'),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Restore failed: $e'),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              }
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  void _showChangeMasterKeyDialog(BuildContext context, WidgetRef ref) {
    final pwController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Change Master Password',
            style: TextStyle(color: Colors.white)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: pwController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration:
                    const InputDecoration(labelText: 'New Master Password'),
                validator: (v) => (v == null || v.length < 6)
                    ? 'Minimum 6 characters'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration:
                    const InputDecoration(labelText: 'Confirm Password'),
                validator: (v) =>
                    v != pwController.text ? 'Passwords do not match' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final pw = pwController.text;
              Navigator.pop(dialogCtx);
              final controller = ref.read(cloudSyncProvider.notifier);
              await controller.setMasterPassword(pw);
              final ok = await controller.backupNow(silent: false);
              if (context.mounted && ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Master password updated & backup re-encrypted!'),
                  ),
                );
              }
            },
            child: const Text('Save & Sync'),
          ),
        ],
      ),
    );
  }

  void _showPasswordDialog(BuildContext context, {required bool isExport}) {
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isExport ? 'Encrypt Backup' : 'Decrypt Backup',
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isExport
                  ? 'Enter a password to encrypt your backup file. You will need this password to restore it.'
                  : 'Enter the password used to encrypt this backup file.',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Password',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (passwordController.text.isNotEmpty) {
                Navigator.pop(dialogContext);
                if (isExport) {
                  BackupService.exportData(context, passwordController.text);
                } else {
                  BackupService.importData(context, passwordController.text);
                }
              }
            },
            child: Text(isExport ? 'Export' : 'Restore'),
          ),
        ],
      ),
    );
  }
}

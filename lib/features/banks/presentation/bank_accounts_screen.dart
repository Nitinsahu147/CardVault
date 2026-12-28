import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/bank_logo.dart';
import '../../../../core/widgets/crimson_atmosphere.dart';
import '../../../../core/widgets/vault_search_bar.dart';
import '../../settings/presentation/settings_screen.dart';
import '../data/bank_account_repository.dart';
import '../domain/bank_account_model.dart';
import 'add_bank_account_screen.dart';

final bankBoxChangeProvider = StreamProvider<void>((ref) async* {
  yield null;
  final repo = ref.watch(bankAccountRepositoryProvider);
  yield* repo.watchBankAccounts();
});

final bankAccountsProvider =
    FutureProvider<List<BankAccountModel>>((ref) async {
  ref.watch(bankBoxChangeProvider);
  final repo = ref.watch(bankAccountRepositoryProvider);
  return repo.getAllBankAccounts();
});

final bankSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredBankAccountsProvider = Provider<List<BankAccountModel>>((ref) {
  final accounts = ref.watch(bankAccountsProvider).value ?? [];
  final query = ref.watch(bankSearchQueryProvider);
  if (query.trim().isEmpty) return accounts;

  return accounts.where((acc) {
    return AppFormatters.matchesMultiToken(
      query,
      [
        acc.bankName,
        acc.holderName,
        acc.accountNumber,
        acc.ifscCode,
        acc.netBankingId,
        acc.branchName,
      ],
    );
  }).toList();
});

List<Color> _bankGradientColors(int index) {
  const options = [
    [Color(0xFF6B1829), Color(0xFF210910)], // Crimson Velvet
    [Color(0xFF27272E), Color(0xFF111114)], // Matte Obsidian
    [Color(0xFF42183A), Color(0xFF140B18)], // Royal Plum
    [Color(0xFF1B2E3C), Color(0xFF0E1419)], // Deep Slate
  ];
  return options[index.abs() % options.length];
}

class BankAccountsScreen extends ConsumerStatefulWidget {
  const BankAccountsScreen({super.key});

  @override
  ConsumerState<BankAccountsScreen> createState() => _BankAccountsScreenState();
}

class _BankAccountsScreenState extends ConsumerState<BankAccountsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final accountsAsync = ref.watch(bankAccountsProvider);
    final accounts = ref.watch(filteredBankAccountsProvider);
    final query = ref.watch(bankSearchQueryProvider);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: CrimsonBackdrop(
        glowColor: const Color(0xFF4E0E1E),
        glowHeight: 320,
        child: Column(
          children: [
            VaultHeaderBar(
              title: 'Bank Details',
              onSettingsTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const SettingsScreen()),
                );
              },
              rightActions: [
                IconButton(
                  icon: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 22),
                  tooltip: 'Add Bank Account',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddBankAccountScreen(),
                      ),
                    );
                    ref.invalidate(bankAccountsProvider);
                  },
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: VaultSearchBar(
                hintText: 'Search name + bank (e.g. nitin hdfc)...',
                value: query,
                onChanged: (value) =>
                    ref.read(bankSearchQueryProvider.notifier).state = value,
              ),
            ),
            Expanded(
              child: accountsAsync.isLoading && !accountsAsync.hasValue
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryBright,
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        color: AppTheme.obsidianSurface,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                        border: Border(
                          top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      child: accounts.isEmpty
                          ? Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(24, 24, 24, 110),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.account_balance_outlined,
                                      size: 60,
                                      color: Colors.white24,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      query.isEmpty
                                          ? 'No bank accounts added yet'
                                          : 'No bank accounts found',
                                      style: const TextStyle(
                                        color: Colors.white54,
                                      ),
                                    ),
                                    if (query.isEmpty) ...[
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Tap a saved tile anytime to view full bank & net banking details privately.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      ElevatedButton.icon(
                                        icon: const Icon(Icons.add),
                                        onPressed: () async {
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const AddBankAccountScreen(),
                                            ),
                                          );
                                          ref.invalidate(bankAccountsProvider);
                                        },
                                        label: const Text('Add Bank Account'),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 16, 16, 108),
                              itemCount: accounts.length,
                              itemBuilder: (context, index) {
                                return _BankAccountTile(
                                    account: accounts[index]);
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact private tile showing only Bank Name + Holder Name.
/// Tapping opens a floating hover-style detail dialog with full info.
class _BankAccountTile extends StatelessWidget {
  final BankAccountModel account;

  const _BankAccountTile({required this.account});

  @override
  Widget build(BuildContext context) {
    final colors = _bankGradientColors(account.colorIndex);
    final last4 = account.accountNumber.length >= 4
        ? account.accountNumber.substring(account.accountNumber.length - 4)
        : account.accountNumber;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _showBankHoverDialog(context, account),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                BankLogo(
                  bankName: account.bankName,
                  size: 46,
                  borderRadius: 13,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.bankName.toUpperCase(),
                        style: GoogleFonts.sourceCodePro(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        account.holderName,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (last4.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '•••• $last4',
                          style: GoogleFonts.sourceCodePro(
                            color: Colors.white54,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View',
                          style: TextStyle(
                            color: AppTheme.accentColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.accentColor,
                          size: 16,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _showBankHoverDialog(BuildContext context, BankAccountModel account) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close bank details',
    barrierColor: Colors.black.withValues(alpha: 0.65),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Material(
            color: Colors.transparent,
            child: _BankAccountDetailModal(account: account),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 8 * animation.value,
          sigmaY: 8 * animation.value,
        ),
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

class _BankAccountDetailModal extends ConsumerStatefulWidget {
  final BankAccountModel account;

  const _BankAccountDetailModal({required this.account});

  @override
  ConsumerState<_BankAccountDetailModal> createState() =>
      _BankAccountDetailModalState();
}

class _BankAccountDetailModalState
    extends ConsumerState<_BankAccountDetailModal> {
  bool _showPassword = false;

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied!'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copyAll(BankAccountModel acc) {
    final buffer = StringBuffer()
      ..writeln('Bank: ${acc.bankName}')
      ..writeln('Holder: ${acc.holderName}')
      ..writeln('Account No: ${acc.accountNumber}')
      ..writeln('IFSC: ${acc.ifscCode.toUpperCase()}');
    if (acc.netBankingId.isNotEmpty) {
      buffer.writeln('Net Banking ID: ${acc.netBankingId}');
    }
    if (acc.netBankingPassword.isNotEmpty) {
      buffer.writeln('Net Banking Password: ${acc.netBankingPassword}');
    }
    if ((acc.branchName ?? '').isNotEmpty) {
      buffer.writeln('Branch: ${acc.branchName}');
    }
    _copy('All bank details', buffer.toString().trim());
  }

  @override
  Widget build(BuildContext context) {
    final acc = widget.account;
    final colors = _bankGradientColors(acc.colorIndex);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 440,
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1D),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.35),
              blurRadius: 28,
              spreadRadius: 2,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Colored Gradient Header
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Row(
                  children: [
                    BankLogo(
                      bankName: acc.bankName,
                      size: 44,
                      borderRadius: 13,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            acc.bankName.toUpperCase(),
                            style: GoogleFonts.sourceCodePro(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            acc.holderName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // Full Details Body
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 10),
                child: Column(
                  children: [
                    _buildDetailRow(
                      icon: Icons.numbers,
                      label: 'Account Number',
                      value: acc.accountNumber,
                      monospace: true,
                      onCopy: () => _copy('Account number', acc.accountNumber),
                    ),
                    const Divider(color: Colors.white10, height: 18),
                    _buildDetailRow(
                      icon: Icons.qr_code,
                      label: 'IFSC Code',
                      value: acc.ifscCode.toUpperCase(),
                      monospace: true,
                      onCopy: () =>
                          _copy('IFSC code', acc.ifscCode.toUpperCase()),
                    ),
                    if (acc.netBankingId.isNotEmpty) ...[
                      const Divider(color: Colors.white10, height: 18),
                      _buildDetailRow(
                        icon: Icons.person_outline,
                        label: 'Net Banking ID',
                        value: acc.netBankingId,
                        monospace: true,
                        onCopy: () => _copy('Net Banking ID', acc.netBankingId),
                      ),
                    ],
                    if (acc.netBankingPassword.isNotEmpty) ...[
                      const Divider(color: Colors.white10, height: 18),
                      _buildDetailRow(
                        icon: Icons.lock_outline,
                        label: 'Net Banking Password',
                        value: _showPassword
                            ? acc.netBankingPassword
                            : '•' *
                                acc.netBankingPassword.length.clamp(6, 12),
                        monospace: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                _showPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 19,
                                color: Colors.white60,
                              ),
                              tooltip: _showPassword ? 'Hide' : 'Show',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => setState(
                                  () => _showPassword = !_showPassword),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.copy,
                                size: 18,
                                color: AppTheme.accentColor,
                              ),
                              tooltip: 'Copy Password',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _copy(
                                'Net Banking Password',
                                acc.netBankingPassword,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if ((acc.branchName ?? '').isNotEmpty) ...[
                      const Divider(color: Colors.white10, height: 18),
                      _buildDetailRow(
                        icon: Icons.location_on_outlined,
                        label: 'Branch',
                        value: acc.branchName!,
                      ),
                    ],
                    if ((acc.notes ?? '').isNotEmpty) ...[
                      const Divider(color: Colors.white10, height: 18),
                      _buildDetailRow(
                        icon: Icons.notes,
                        label: 'Notes',
                        value: acc.notes!,
                      ),
                    ],
                  ],
                ),
              ),

              // Action Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.16)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.copy_all, size: 17),
                        label: const Text('Copy All',
                            style: TextStyle(fontSize: 12.5)),
                        onPressed: () => _copyAll(acc),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.accentColor,
                          side: BorderSide(
                            color:
                                AppTheme.accentColor.withValues(alpha: 0.4),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Edit',
                            style: TextStyle(fontSize: 12.5)),
                        onPressed: () async {
                          Navigator.pop(context);
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  AddBankAccountScreen(accountToEdit: acc),
                            ),
                          );
                          ref.invalidate(bankAccountsProvider);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      style: IconButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: BorderSide(
                          color: Colors.redAccent.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      tooltip: 'Delete Account',
                      icon: const Icon(Icons.delete_outline, size: 19),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: const Color(0xFF1E1E1E),
                            title: const Text(
                              'Delete Bank Account?',
                              style: TextStyle(color: Colors.white),
                            ),
                            content: Text(
                              'Delete ${acc.bankName} (${acc.holderName})?',
                              style: const TextStyle(color: Colors.white70),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.redAccent,
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          await ref
                              .read(bankAccountRepositoryProvider)
                              .deleteBankAccount(acc.id);
                          ref.invalidate(bankAccountsProvider);
                          if (context.mounted) Navigator.pop(context);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    bool monospace = false,
    VoidCallback? onCopy,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.white38),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
              const SizedBox(height: 2),
              SelectableText(
                value,
                style: monospace
                    ? GoogleFonts.sourceCodePro(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      )
                    : const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          trailing
        else if (onCopy != null)
          IconButton(
            icon: const Icon(
              Icons.copy,
              size: 18,
              color: AppTheme.accentColor,
            ),
            tooltip: 'Copy $label',
            visualDensity: VisualDensity.compact,
            onPressed: onCopy,
          ),
      ],
    );
  }
}

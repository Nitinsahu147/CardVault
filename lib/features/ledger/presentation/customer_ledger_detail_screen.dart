import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/export/pdf_statement_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/crimson_atmosphere.dart';
import '../../../../core/widgets/edit_history_sheet.dart';
import '../data/ledger_repository.dart';
import '../domain/ledger_models.dart';
import 'ledger_screen.dart';
import 'providers/ledger_providers.dart';

class CustomerLedgerDetailScreen extends ConsumerStatefulWidget {
  final LedgerCustomerModel customer;
  final String? highlightTransactionId;

  const CustomerLedgerDetailScreen({
    super.key,
    required this.customer,
    this.highlightTransactionId,
  });

  @override
  ConsumerState<CustomerLedgerDetailScreen> createState() =>
      _CustomerLedgerDetailScreenState();
}

class _CustomerLedgerDetailScreenState
    extends ConsumerState<CustomerLedgerDetailScreen>
    with SingleTickerProviderStateMixin {
  final Map<String, GlobalKey> _entryKeys = {};
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _glowController;
  String? _activeHighlightId;
  bool _didScrollToHighlight = false;

  LedgerCustomerModel get customer => widget.customer;

  @override
  void initState() {
    super.initState();
    _activeHighlightId = widget.highlightTransactionId;
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (_activeHighlightId != null) {
      _glowController.repeat(reverse: true);
      Future.delayed(const Duration(milliseconds: 3400), () {
        if (!mounted) return;
        _glowController.stop();
        setState(() => _activeHighlightId = null);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  void _scheduleScrollToHighlight(List<LedgerEntryWithBalance> entries) {
    if (_didScrollToHighlight || widget.highlightTransactionId == null) return;
    final targetId = widget.highlightTransactionId!;
    final targetIndex = entries.indexWhere((e) => e.tx.id == targetId);
    if (targetIndex == -1) return;

    _didScrollToHighlight = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final ctx = _entryKeys[targetId]?.currentContext;
      if (ctx != null) {
        await Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          alignment: 0.42,
        );
        return;
      }
      // If entry is off-screen inside lazy SliverList, scroll near it first
      if (_scrollController.hasClients) {
        final approxOffset = (targetIndex * 88.0)
            .clamp(0.0, _scrollController.position.maxScrollExtent);
        _scrollController.jumpTo(approxOffset);
        await Future<void>.delayed(const Duration(milliseconds: 60));
        if (!mounted) return;
        final mountedCtx = _entryKeys[targetId]?.currentContext;
        if (mountedCtx != null) {
          await Scrollable.ensureVisible(
            mountedCtx,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: 0.42,
          );
        }
      }
    });
  }

  String _formatCurrency(double amount, {int decimals = 0}) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: decimals,
    ).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    // Watch live customer data in case user edits name/phone
    final liveCustomer = ref.watch(ledgerCustomersProvider).value?.firstWhere(
          (c) => c.id == customer.id,
          orElse: () => customer,
        ) ??
        customer;

    final txsAsync = ref.watch(customerLedgerTransactionsProvider(customer.id));

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: const Color(0xFF1A080E),
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              liveCustomer.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
            if ((liveCustomer.phone ?? '').isNotEmpty)
              Text(
                liveCustomer.phone!,
                style: const TextStyle(fontSize: 12, color: Colors.white60),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Export PDF Statement',
            onPressed: () {
              final txs = txsAsync.value ?? [];
              PdfStatementService.exportLedgerStatement(
                  context, liveCustomer, txs);
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'export_pdf') {
                final txs = txsAsync.value ?? [];
                await PdfStatementService.exportLedgerStatement(
                    context, liveCustomer, txs);
              } else if (value == 'copy_summary') {
                final txs = txsAsync.value ?? [];
                double gave = 0;
                double got = 0;
                for (var t in txs) {
                  if (t.type == LedgerTransactionType.gave) {
                    gave += t.amount;
                  } else {
                    got += t.amount;
                  }
                }
                final net = gave - got;
                final status = net > 0.005
                    ? 'Total Due: ₹${net.toStringAsFixed(2)}'
                    : (net < -0.005
                        ? 'Total Advance: ₹${net.abs().toStringAsFixed(2)}'
                        : 'Settled (₹0)');
                final summary = StringBuffer()
                  ..writeln('Ledger Statement - ${liveCustomer.name}')
                  ..writeln('Total Gave: ₹${gave.toStringAsFixed(2)}')
                  ..writeln('Total Got: ₹${got.toStringAsFixed(2)}')
                  ..writeln(status);
                Clipboard.setData(ClipboardData(text: summary.toString()));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Statement copied!')),
                );
              } else if (value == 'edit') {
                showAddEditCustomerSheet(
                  context,
                  ref,
                  customerToEdit: liveCustomer,
                );
              } else if (value == 'delete') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    backgroundColor: const Color(0xFF1E1E1E),
                    title: const Text(
                      'Delete Customer?',
                      style: TextStyle(color: Colors.white),
                    ),
                    content: Text(
                      'Delete ${liveCustomer.name} and all their ledger transactions?',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref
                      .read(ledgerRepositoryProvider)
                      .deleteCustomer(liveCustomer.id);
                  if (context.mounted) Navigator.pop(context);
                }
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'export_pdf',
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Export Statement PDF'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'copy_summary',
                child: Row(
                  children: [
                    Icon(Icons.copy, size: 20),
                    SizedBox(width: 10),
                    Text('Copy Statement'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 20),
                    SizedBox(width: 10),
                    Text('Edit Customer'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: Colors.red, size: 20),
                    SizedBox(width: 10),
                    Text('Delete Customer', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: CrimsonBackdrop(
        glowColor: const Color(0xFF520E1D),
        glowHeight: 280,
        child: txsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text('Error: $err', style: const TextStyle(color: Colors.red)),
        ),
        data: (transactions) {
          double totalGave = 0;
          double totalGot = 0;
          for (var tx in transactions.where((e) => !e.isDeleted)) {
            if (tx.type == LedgerTransactionType.gave) {
              totalGave += tx.amount;
            } else {
              totalGot += tx.amount;
            }
          }
          final net = totalGave - totalGot;
          final isDue = net > 0.005;
          final isAdvance = net < -0.005;
          final entries = computeRunningBalances(transactions);
          _scheduleScrollToHighlight(entries);

          return CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Customer Balance Summary Card
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: (isDue
                                ? Colors.redAccent
                                : (isAdvance
                                    ? AppTheme.successColor
                                    : Colors.white))
                            .withOpacity(0.22),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isDue
                                  ? 'Total Due (You will get)'
                                  : (isAdvance
                                      ? 'Total Advance'
                                      : 'Account Settled'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isDue || isAdvance
                                    ? _formatCurrency(
                                        net.abs(),
                                        decimals: net.abs() % 1 == 0 ? 0 : 2,
                                      )
                                    : '₹0',
                                style: TextStyle(
                                  color: isDue
                                      ? const Color(0xFFFF6B6B)
                                      : (isAdvance
                                          ? AppTheme.successColor
                                          : Colors.white70),
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white10, height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.arrow_upward,
                                      size: 14, color: Colors.redAccent),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Gave: ${_formatCurrency(totalGave, decimals: totalGave % 1 == 0 ? 0 : 2)}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  const Icon(Icons.arrow_downward,
                                      size: 14, color: Colors.greenAccent),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Got: ${_formatCurrency(totalGot, decimals: totalGot % 1 == 0 ? 0 : 2)}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if ((liveCustomer.note ?? '').isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Note: ${liveCustomer.note}',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // OkCredit-style Table Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Row(
                    children: const [
                      Expanded(
                        flex: 5,
                        child: Text(
                          'ENTRIES',
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'YOU GAVE',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'YOU GOT',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (entries.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildEntryRow(
                        context,
                        ref,
                        liveCustomer,
                        entries[index],
                      ),
                      childCount: entries.length,
                    ),
                  ),
                )
              else
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 52,
                            color: Colors.white24,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No len-den recorded yet',
                            style: TextStyle(color: Colors.white54),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tap "You Gave" or "You Got" below to add an entry',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xFF111114),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_upward, size: 18),
                  label: const Text(
                    'YOU GAVE ₹',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  onPressed: () => _showAddEditEntrySheet(
                    context,
                    ref,
                    liveCustomer.id,
                    initialType: LedgerTransactionType.gave,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.successColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_downward, size: 18),
                  label: const Text(
                    'YOU GOT ₹',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  onPressed: () => _showAddEditEntrySheet(
                    context,
                    ref,
                    liveCustomer.id,
                    initialType: LedgerTransactionType.got,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEntryRow(
    BuildContext context,
    WidgetRef ref,
    LedgerCustomerModel liveCustomer,
    LedgerEntryWithBalance entry,
  ) {
    final tx = entry.tx;
    final isGave = tx.type == LedgerTransactionType.gave;
    final runBal = entry.runningBalance;
    final runIsDue = runBal > 0.005;
    final runIsAdv = runBal < -0.005;
    final isHighlighted = _activeHighlightId == tx.id;
    final isDeleted = tx.isDeleted;
    final isEdited = tx.wasEdited;
    final itemKey = _entryKeys.putIfAbsent(tx.id, () => GlobalKey());

    Widget cardContent = Opacity(
      opacity: isDeleted ? 0.52 : 1.0,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showEntryOptions(context, ref, liveCustomer.id, tx),
          onLongPress: () => _showEntryOptions(context, ref, liveCustomer.id, tx),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                // Entry note, date, running balance
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.note.isEmpty
                            ? (isGave ? 'You Gave' : 'You Got')
                            : tx.note,
                        style: TextStyle(
                          color: isDeleted ? Colors.white60 : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          decoration:
                              isDeleted ? TextDecoration.lineThrough : null,
                          decorationColor: AppTheme.errorColor,
                          decorationThickness: 2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        DateFormat('d MMM y').format(tx.date),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (isDeleted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color:
                                    AppTheme.errorColor.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: const Text(
                                'Deleted',
                                style: TextStyle(
                                  color: AppTheme.errorColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (runIsDue
                                        ? Colors.redAccent
                                        : (runIsAdv
                                            ? AppTheme.successColor
                                            : Colors.white38))
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                runIsDue
                                    ? 'Bal: ${_formatCurrency(runBal, decimals: runBal % 1 == 0 ? 0 : 2)} Due'
                                    : runIsAdv
                                        ? 'Bal: ${_formatCurrency(runBal.abs(), decimals: runBal.abs() % 1 == 0 ? 0 : 2)} Adv'
                                        : 'Settled',
                                style: TextStyle(
                                  color: runIsDue
                                      ? const Color(0xFFFF8A8A)
                                      : (runIsAdv
                                          ? Colors.greenAccent
                                          : Colors.white60),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (!isDeleted &&
                              isGave &&
                              (tx.earnedAmount ?? 0) > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                'Earned: ${_formatCurrency(tx.earnedAmount!, decimals: tx.earnedAmount! % 1 == 0 ? 0 : 2)}',
                                style: const TextStyle(
                                  color: Colors.amberAccent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (isEdited)
                            InkWell(
                              borderRadius: BorderRadius.circular(5),
                              onTap: () => showTransactionEditHistorySheet(
                                context: context,
                                title: 'Entry Edit History',
                                currentSnapshot: tx.toHistorySnapshot(),
                                editHistoryJson: tx.editHistoryJson,
                                extraFieldLabel: 'Earned',
                                extraFieldKey: 'earnedAmount',
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.accentColor
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: AppTheme.accentColor
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.history_rounded,
                                      size: 11,
                                      color: AppTheme.accentColor,
                                    ),
                                    SizedBox(width: 3),
                                    Text(
                                      'Edited',
                                      style: TextStyle(
                                        color: AppTheme.accentColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // YOU GAVE column
                Expanded(
                  flex: 2,
                  child: isGave
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 6),
                          decoration: BoxDecoration(
                            color: isDeleted
                                ? Colors.white.withValues(alpha: 0.05)
                                : const Color(0xFFDC2626)
                                    .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              _formatCurrency(
                                tx.amount,
                                decimals: tx.amount % 1 == 0 ? 0 : 2,
                              ),
                              style: TextStyle(
                                color: isDeleted
                                    ? Colors.white54
                                    : const Color(0xFFFF6B6B),
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                decoration: isDeleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppTheme.errorColor,
                                decorationThickness: 2,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(),
                ),
                const SizedBox(width: 8),

                // YOU GOT column
                Expanded(
                  flex: 2,
                  child: !isGave
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 6),
                          decoration: BoxDecoration(
                            color: isDeleted
                                ? Colors.white.withValues(alpha: 0.05)
                                : const Color(0xFF16A34A)
                                    .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              _formatCurrency(
                                tx.amount,
                                decimals: tx.amount % 1 == 0 ? 0 : 2,
                              ),
                              style: TextStyle(
                                color: isDeleted
                                    ? Colors.white54
                                    : AppTheme.successColor,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                decoration: isDeleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppTheme.errorColor,
                                decorationThickness: 2,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (isHighlighted) {
      return AnimatedBuilder(
        key: itemKey,
        animation: _glowController,
        builder: (context, child) {
          final pulse = _glowController.value;
          final glowColor = AppTheme.warningColor;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Color.lerp(
                AppTheme.cardColor,
                glowColor.withValues(alpha: 0.22),
                0.35 + 0.65 * pulse,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: glowColor.withValues(alpha: 0.5 + 0.5 * pulse),
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.25 + 0.35 * pulse),
                  blurRadius: 12 + 10 * pulse,
                  spreadRadius: 1 + 1.5 * pulse,
                ),
              ],
            ),
            child: child,
          );
        },
        child: cardContent,
      );
    }

    return Container(
      key: itemKey,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: cardContent,
    );
  }

  void _showEntryOptions(
    BuildContext context,
    WidgetRef ref,
    String customerId,
    LedgerTransactionModel tx,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tx.wasEdited)
              ListTile(
                leading: const Icon(Icons.history_rounded,
                    color: AppTheme.accentColor),
                title: const Text(
                  'View Edit History',
                  style: TextStyle(color: AppTheme.accentColor),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showTransactionEditHistorySheet(
                    context: context,
                    title: 'Entry Edit History',
                    currentSnapshot: tx.toHistorySnapshot(),
                    editHistoryJson: tx.editHistoryJson,
                    extraFieldLabel: 'Earned',
                    extraFieldKey: 'earnedAmount',
                  );
                },
              ),
            if (!tx.isDeleted) ...[
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.white),
                title: const Text(
                  'Edit Entry',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showAddEditEntrySheet(
                    context,
                    ref,
                    customerId,
                    initialType: tx.type,
                    txToEdit: tx,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Delete Entry',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      backgroundColor: const Color(0xFF1E1E1E),
                      title: const Text(
                        'Delete Entry?',
                        style: TextStyle(color: Colors.white),
                      ),
                      content: const Text(
                        'It will stay visible with a cross line so you know what was here, and will NOT count in totals.',
                        style: TextStyle(color: Colors.white70),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          style:
                              TextButton.styleFrom(foregroundColor: Colors.red),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await ref.read(ledgerRepositoryProvider).updateTransaction(
                          tx.copyWith(
                            isDeleted: true,
                            deletedAt: DateTime.now(),
                          ),
                        );
                  }
                },
              ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.restore_rounded,
                    color: AppTheme.mintBright),
                title: const Text(
                  'Restore Entry',
                  style: TextStyle(color: AppTheme.mintBright),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await ref.read(ledgerRepositoryProvider).updateTransaction(
                        LedgerTransactionModel(
                          id: tx.id,
                          customerId: tx.customerId,
                          amount: tx.amount,
                          type: tx.type,
                          note: tx.note,
                          date: tx.date,
                          createdAt: tx.createdAt,
                          earnedAmount: tx.earnedAmount,
                          isDeleted: false,
                          deletedAt: null,
                          editHistoryJson: tx.editHistoryJson,
                        ),
                      );
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.delete_forever, color: Colors.redAccent),
                title: const Text(
                  'Delete Permanently',
                  style: TextStyle(color: Colors.redAccent),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  await ref
                      .read(ledgerRepositoryProvider)
                      .deleteTransaction(tx.id);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddEditEntrySheet(
    BuildContext context,
    WidgetRef ref,
    String customerId, {
    required LedgerTransactionType initialType,
    LedgerTransactionModel? txToEdit,
  }) {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: txToEdit != null
          ? (txToEdit.amount % 1 == 0
              ? txToEdit.amount.toStringAsFixed(0)
              : txToEdit.amount.toString())
          : '',
    );
    final noteController = TextEditingController(text: txToEdit?.note ?? '');
    final earnedController = TextEditingController(
      text: txToEdit != null && (txToEdit.earnedAmount ?? 0) > 0
          ? (txToEdit.earnedAmount! % 1 == 0
              ? txToEdit.earnedAmount!.toStringAsFixed(0)
              : txToEdit.earnedAmount!.toString())
          : '',
    );
    DateTime selectedDate = txToEdit?.date ?? DateTime.now();
    LedgerTransactionType selectedType = txToEdit?.type ?? initialType;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isGave = selectedType == LedgerTransactionType.gave;
            final accent = isGave
                ? const Color(0xFFDC2626)
                : const Color(0xFF16A34A);

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        txToEdit == null
                            ? (isGave
                                ? 'You Gave (Diya)'
                                : 'You Got (Liya)')
                            : 'Edit Entry',
                        style: TextStyle(
                          color: isGave
                              ? const Color(0xFFFF6B6B)
                              : AppTheme.successColor,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Type toggle
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const Text('You Gave (Due)'),
                              selected: isGave,
                              selectedColor:
                                  const Color(0xFFDC2626).withOpacity(0.35),
                              onSelected: (_) => setSheetState(() {
                                selectedType = LedgerTransactionType.gave;
                              }),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ChoiceChip(
                              label: const Text('You Got (Paid)'),
                              selected: !isGave,
                              selectedColor:
                                  const Color(0xFF16A34A).withOpacity(0.35),
                              onSelected: (_) => setSheetState(() {
                                selectedType = LedgerTransactionType.got;
                              }),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: amountController,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Amount',
                          hintText: '0.00',
                          prefixIcon: Icon(Icons.currency_rupee, color: accent),
                        ),
                        validator: (v) {
                          final val = double.tryParse((v ?? '').trim());
                          if (val == null || val <= 0) {
                            return 'Enter a valid amount';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: noteController,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Note / Details',
                          hintText: isGave
                              ? 'e.g. Udhar, Bill payment, Product'
                              : 'e.g. Cash, UPI, Advance',
                          prefixIcon: Icon(Icons.edit_note, color: accent),
                        ),
                      ),
                      if (isGave) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: earnedController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style: const TextStyle(color: Colors.amberAccent),
                          decoration: InputDecoration(
                            labelText: 'Earned on this transaction (Optional)',
                            hintText: 'e.g. 500 profit / commission',
                            prefixIcon: const Icon(
                              Icons.trending_up_rounded,
                              color: Colors.amberAccent,
                            ),
                            helperText:
                                'Auto-added to Earnings tab with note & time',
                            helperStyle: TextStyle(
                              color: Colors.amberAccent.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                          validator: (v) {
                            final text = (v ?? '').trim();
                            if (text.isEmpty) return null;
                            final val = double.tryParse(text);
                            if (val == null || val < 0) {
                              return 'Enter a valid amount';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 14),

                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: const ColorScheme.dark(
                                    primary: AppTheme.primaryColor,
                                    onPrimary: Colors.white,
                                    surface: Color(0xFF1E1E1E),
                                    onSurface: Colors.white,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null) {
                            setSheetState(() => selectedDate = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppTheme.cardColor,
                            border: Border.all(color: Colors.white12),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today,
                                color: Colors.white70,
                                size: 18,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                DateFormat('MMM d, y').format(selectedDate),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final amount =
                              double.parse(amountController.text.trim());
                          final note = noteController.text.trim();
                          final earnedRaw = earnedController.text.trim();
                          final double? parsedEarned =
                              (selectedType == LedgerTransactionType.gave &&
                                      earnedRaw.isNotEmpty)
                                  ? double.tryParse(earnedRaw)
                                  : null;
                          final double? earnedAmount =
                              (parsedEarned != null && parsedEarned > 0)
                                  ? parsedEarned
                                  : null;

                          final resolvedNote = note.isEmpty
                              ? (selectedType == LedgerTransactionType.gave
                                  ? 'You Gave'
                                  : 'You Got')
                              : note;

                          String? updatedHistory = txToEdit?.editHistoryJson;
                          if (txToEdit != null) {
                            final changed = txToEdit.amount != amount ||
                                txToEdit.type != selectedType ||
                                txToEdit.note != resolvedNote ||
                                txToEdit.date != selectedDate ||
                                (txToEdit.earnedAmount ?? 0) !=
                                    (earnedAmount ?? 0);
                            if (changed) {
                              updatedHistory = appendEditHistory(
                                txToEdit.editHistoryJson,
                                txToEdit.toHistorySnapshot(
                                  editedAt: DateTime.now(),
                                ),
                              );
                            }
                          }

                          final tx = LedgerTransactionModel(
                            id: txToEdit?.id,
                            customerId: customerId,
                            amount: amount,
                            type: selectedType,
                            note: resolvedNote,
                            date: selectedDate,
                            createdAt: txToEdit?.createdAt ?? DateTime.now(),
                            earnedAmount: earnedAmount,
                            isDeleted: txToEdit?.isDeleted ?? false,
                            deletedAt: txToEdit?.deletedAt,
                            editHistoryJson: updatedHistory,
                          );

                          final repo = ref.read(ledgerRepositoryProvider);
                          if (txToEdit == null) {
                            await repo.addTransaction(tx);
                          } else {
                            await repo.updateTransaction(tx);
                          }

                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                        },
                        child: Text(
                          txToEdit == null
                              ? (isGave ? 'SAVE YOU GAVE' : 'SAVE YOU GOT')
                              : 'UPDATE ENTRY',
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

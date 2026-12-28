import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/export/pdf_statement_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/crimson_atmosphere.dart';
import '../../../../core/widgets/edit_history_sheet.dart';
import '../domain/card_model.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/presentation/providers/transaction_providers.dart';
import '../data/card_repository.dart';
import 'card_stack_screen.dart';
import 'widgets/card_widget.dart';
import 'add_card_screen.dart';

enum _TxFilter { all, debit, credit, pendingCashback }

class CardDetailScreen extends ConsumerStatefulWidget {
  final CardModel card;

  const CardDetailScreen({super.key, required this.card});

  @override
  ConsumerState<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends ConsumerState<CardDetailScreen> {
  _TxFilter _activeFilter = _TxFilter.all;

  String _formatCurrency(double amount, {int decimals = 2}) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: decimals,
    ).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    // Watch live card list so edits stay synced
    final allCards = ref.watch(cardsProvider).value;
    final card = allCards?.firstWhere(
          (c) => c.id == widget.card.id,
          orElse: () => widget.card,
        ) ??
        widget.card;

    final transactionsAsync = ref.watch(transactionsProvider(card.id));

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(card.bankName),
        backgroundColor: const Color(0xFF1A080E),
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Export PDF Statement',
            onPressed: () {
              final txs = transactionsAsync.value ?? [];
              PdfStatementService.exportCardStatement(context, card, txs);
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'export_pdf') {
                final txs = transactionsAsync.value ?? [];
                await PdfStatementService.exportCardStatement(
                    context, card, txs);
              } else if (value == 'copy') {
                final details =
                    "Bank: ${card.bankName} ${card.subCategory}\nCard: ${card.cardNumber}\nExpiry: ${card.expiryDate}\nCVV: ${card.cvv}\nHolder: ${card.holderName}";
                Clipboard.setData(ClipboardData(text: details));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Card details copied to clipboard'),
                  ),
                );
              } else if (value == 'edit') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddCardScreen(cardToEdit: card),
                  ),
                );
                ref.invalidate(cardsProvider);
              } else if (value == 'delete') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: const Color(0xFF1E1E1E),
                    title: const Text(
                      'Delete Card?',
                      style: TextStyle(color: Colors.white),
                    ),
                    content: const Text(
                      'Are you sure you want to delete this card? This action cannot be undone.',
                      style: TextStyle(color: Colors.white70),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await ref.read(cardRepositoryProvider).deleteCard(card.id);
                  ref.invalidate(cardsProvider);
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
                value: 'copy',
                child: Row(
                  children: [
                    Icon(Icons.copy, size: 20),
                    SizedBox(width: 10),
                    Text('Copy Details'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 20),
                    SizedBox(width: 10),
                    Text('Edit Card'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: Colors.red, size: 20),
                    SizedBox(width: 10),
                    Text('Delete Card', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: CrimsonBackdrop(
        glowColor: const Color(0xFF520E1D),
        glowHeight: 320,
        child: transactionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text('Error: $err', style: const TextStyle(color: Colors.red)),
        ),
        data: (allTransactions) {
          // Compute totals from ALL transactions (unfiltered)
          double totalDebits = 0;
          double totalCredits = 0;
          double totalCashback = 0;
          double receivedCashback = 0;

          for (var t in allTransactions.where((e) => !e.isDeleted)) {
            if (t.type == TransactionType.debit) {
              totalDebits += t.amount;
            } else {
              totalCredits += t.amount;
            }
            final cb = t.cashbackAmount ?? 0;
            totalCashback += cb;
            if (t.isCashbackReceived == true) {
              receivedCashback += cb;
            }
          }

          final double netSpent = totalDebits - totalCredits;
          final bool showCashback = card.providesCashback || totalCashback > 0;

          // Apply active filter to transaction list
          final filteredTransactions = allTransactions.where((t) {
            switch (_activeFilter) {
              case _TxFilter.all:
                return true;
              case _TxFilter.debit:
                return t.type == TransactionType.debit;
              case _TxFilter.credit:
                return t.type == TransactionType.credit;
              case _TxFilter.pendingCashback:
                return (t.cashbackAmount ?? 0) > 0 &&
                    t.isCashbackReceived != true;
            }
          }).toList();

          // Single unified CustomScrollView so transactions scroll FULL SCREEN!
          return CustomScrollView(
            slivers: [
              // Card widget scrolls smoothly out of view as user scrolls transactions
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                  child: Hero(
                    tag: card.id,
                    child: CardWidget(card: card, enableBlur: true),
                  ),
                ),
              ),

              // Top rounded sheet container with header + Total Debit/Limit + Cashback summaries
              SliverToBoxAdapter(
                child: Container(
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
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Small drag indicator aesthetic
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _activeFilter == _TxFilter.all
                                ? 'Transactions (${allTransactions.length})'
                                : '${_filterLabel(_activeFilter)} (${filteredTransactions.length})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          PopupMenuButton<_TxFilter>(
                            tooltip: 'Filter Transactions',
                            icon: Icon(
                              Icons.filter_list,
                              color: _activeFilter == _TxFilter.all
                                  ? Colors.white70
                                  : AppTheme.accentColor,
                            ),
                            onSelected: (val) =>
                                setState(() => _activeFilter = val),
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: _TxFilter.all,
                                child: Text('All Transactions'),
                              ),
                              const PopupMenuItem(
                                value: _TxFilter.debit,
                                child: Text('Debit Only'),
                              ),
                              const PopupMenuItem(
                                value: _TxFilter.credit,
                                child: Text('Credit Only'),
                              ),
                              if (showCashback)
                                const PopupMenuItem(
                                  value: _TxFilter.pendingCashback,
                                  child: Text('Pending Cashback'),
                                ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Card Financial Summary (ALWAYS includes Total Debited!)
                      _buildFinancialSummaryCard(
                        card: card,
                        netSpent: netSpent,
                        totalDebits: totalDebits,
                        totalCredits: totalCredits,
                      ),

                      if (showCashback) ...[
                        const SizedBox(height: 10),
                        _buildCashbackSummaryCard(
                          totalCashback: totalCashback,
                          receivedCashback: receivedCashback,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Full-screen scrollable transactions list seamlessly inside same dark surface
              if (filteredTransactions.isNotEmpty)
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final tx = filteredTransactions[index];
                      return Container(
                        color: AppTheme.obsidianSurface,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: _buildTransactionTile(context, card, tx),
                      );
                    },
                    childCount: filteredTransactions.length,
                  ),
                ),

              // Empty state or bottom filler so dark sheet always stretches to bottom
              if (filteredTransactions.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Container(
                    color: AppTheme.obsidianSurface,
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 96),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            size: 48,
                            color: Colors.white24,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _activeFilter == _TxFilter.all
                                ? 'No transactions yet'
                                : 'No matching transactions',
                            style: const TextStyle(color: Colors.white54),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Container(
                    color: AppTheme.obsidianSurface,
                    height: 88,
                  ),
                ),
            ],
          );
        },
      ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTransactionSheet(context, card),
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add),
      ),
    );
  }

  String _filterLabel(_TxFilter filter) {
    switch (filter) {
      case _TxFilter.all:
        return 'Transactions';
      case _TxFilter.debit:
        return 'Debits';
      case _TxFilter.credit:
        return 'Credits';
      case _TxFilter.pendingCashback:
        return 'Pending Cashback';
    }
  }

  Widget _buildFinancialSummaryCard({
    required CardModel card,
    required double netSpent,
    required double totalDebits,
    required double totalCredits,
  }) {
    final isCreditWithLimit =
        card.cardType == CardType.credit && (card.creditLimit ?? 0) > 0;

    if (isCreditWithLimit) {
      final double limit = card.creditLimit!;
      final double available = limit - netSpent;
      final double usedRatio =
          netSpent > 0 ? (netSpent / limit).clamp(0.0, 1.0) : 0.0;

      final bool isAdvance = netSpent < 0;
      final Color dueColor = netSpent > 0
          ? const Color(0xFFFF6B6B)
          : (isAdvance ? AppTheme.successColor : Colors.white70);

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Total Debited / Advance Paid (FIXED: previously missing!)
                Expanded(
                  child: _buildMetricColumn(
                    label: isAdvance ? 'Advance Paid' : 'Total Debited',
                    value: _formatCurrency(netSpent.abs()),
                    color: dueColor,
                    fontSize: 19,
                    alignment: CrossAxisAlignment.start,
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: Colors.white12,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                ),
                // Available Credit
                Expanded(
                  child: _buildMetricColumn(
                    label: 'Available Credit',
                    value: _formatCurrency(available),
                    color: available < 0
                        ? const Color(0xFFFF6B6B)
                        : AppTheme.successColor,
                    fontSize: 19,
                    alignment: CrossAxisAlignment.end,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Credit utilization bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: usedRatio,
                minHeight: 6,
                backgroundColor: Colors.white10,
                valueColor: AlwaysStoppedAnimation<Color>(
                  usedRatio > 0.8
                      ? Colors.redAccent
                      : (usedRatio > 0.5
                          ? Colors.orangeAccent
                          : AppTheme.primaryColor),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Used: ${(usedRatio * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
                Text(
                  'Total Limit: ${_formatCurrency(limit, decimals: 0)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Debit cards OR credit cards without a credit limit set
    final isDebitCard = card.cardType == CardType.debit;
    final bool isAdvance = !isDebitCard && netSpent < 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildMetricColumn(
              label: isDebitCard
                  ? 'Total Debited'
                  : (isAdvance ? 'Advance Paid' : 'Total Debited'),
              value: _formatCurrency(isDebitCard ? totalDebits : netSpent.abs()),
              color: isDebitCard
                  ? (totalDebits > 0 ? const Color(0xFFFF6B6B) : Colors.white70)
                  : (netSpent > 0
                      ? const Color(0xFFFF6B6B)
                      : (isAdvance ? AppTheme.successColor : Colors.white70)),
              fontSize: 19,
              alignment: CrossAxisAlignment.start,
            ),
          ),
          Container(
            width: 1,
            height: 36,
            color: Colors.white12,
            margin: const EdgeInsets.symmetric(horizontal: 12),
          ),
          Expanded(
            child: _buildMetricColumn(
              label: 'Total Credited',
              value: _formatCurrency(totalCredits),
              color: totalCredits > 0 ? AppTheme.successColor : Colors.white70,
              fontSize: 19,
              alignment: CrossAxisAlignment.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn({
    required String label,
    required String value,
    required Color color,
    required double fontSize,
    required CrossAxisAlignment alignment,
  }) {
    final isEnd = alignment == CrossAxisAlignment.end;
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: isEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCashbackSummaryCard({
    required double totalCashback,
    required double receivedCashback,
  }) {
    final pendingCashback = totalCashback - receivedCashback;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF3A101B).withValues(alpha: 0.72),
            const Color(0xFF1A1015).withValues(alpha: 0.9),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cashback Summary',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: Colors.greenAccent, size: 14),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'Received: ${_formatCurrency(receivedCashback)}',
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.pending,
                        color: Colors.orangeAccent, size: 14),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'Pending: ${_formatCurrency(pendingCashback)}',
                        style: const TextStyle(
                          color: Colors.orangeAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Total Earned',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _formatCurrency(totalCashback),
                  style: const TextStyle(
                    color: AppTheme.successColor,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(
    BuildContext context,
    CardModel card,
    TransactionModel transaction,
  ) {
    final isCredit = transaction.type == TransactionType.credit;
    final hasCashback = (transaction.cashbackAmount ?? 0) > 0;
    final cbReceived = transaction.isCashbackReceived == true;
    final isDeleted = transaction.isDeleted;
    final isEdited = transaction.wasEdited;

    return Opacity(
      opacity: isDeleted ? 0.52 : 1.0,
      child: Material(
      color: isDeleted
          ? Colors.red.withValues(alpha: 0.05)
          : Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onLongPress: () => _showTransactionOptions(context, card, transaction),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: isDeleted
                    ? Colors.white.withValues(alpha: 0.08)
                    : (isCredit
                        ? Colors.green.withValues(alpha: 0.18)
                        : Colors.red.withValues(alpha: 0.18)),
                child: Icon(
                  isDeleted
                      ? Icons.close_rounded
                      : (isCredit ? Icons.arrow_downward : Icons.arrow_upward),
                  color: isDeleted
                      ? Colors.white54
                      : (isCredit ? Colors.greenAccent : Colors.redAccent),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.note,
                      style: TextStyle(
                        color: isDeleted ? Colors.white60 : Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        decoration:
                            isDeleted ? TextDecoration.lineThrough : null,
                        decorationColor: AppTheme.errorColor,
                        decorationThickness: 2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          DateFormat('MMM d, y').format(transaction.date),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                        if (isDeleted)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.errorColor.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Text(
                              'Deleted',
                              style: TextStyle(
                                color: AppTheme.errorColor,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (isEdited)
                          InkWell(
                            borderRadius: BorderRadius.circular(5),
                            onTap: () => showTransactionEditHistorySheet(
                              context: context,
                              title: 'Transaction Edit History',
                              currentSnapshot: transaction.toHistorySnapshot(),
                              editHistoryJson: transaction.editHistoryJson,
                              extraFieldLabel: 'Cashback',
                              extraFieldKey: 'cashbackAmount',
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
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (hasCashback && !isDeleted) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (cbReceived ? Colors.green : Colors.orange)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.redeem,
                              size: 12,
                              color: cbReceived
                                  ? Colors.greenAccent
                                  : Colors.orangeAccent,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'CB: ${_formatCurrency(transaction.cashbackAmount!)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: cbReceived
                                      ? Colors.greenAccent
                                      : Colors.orangeAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${isCredit ? "+" : "-"}${_formatCurrency(transaction.amount, decimals: transaction.amount % 1 == 0 ? 0 : 2)}',
                    style: TextStyle(
                      color: isDeleted
                          ? Colors.white54
                          : (isCredit ? Colors.greenAccent : Colors.redAccent),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      decoration:
                          isDeleted ? TextDecoration.lineThrough : null,
                      decorationColor: AppTheme.errorColor,
                      decorationThickness: 2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (hasCashback && !isDeleted) ...[
                    const SizedBox(height: 4),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () async {
                        final updated = TransactionModel(
                          id: transaction.id,
                          cardId: transaction.cardId,
                          amount: transaction.amount,
                          date: transaction.date,
                          note: transaction.note,
                          type: transaction.type,
                          cashbackAmount: transaction.cashbackAmount,
                          isCashbackReceived: !cbReceived,
                          isDeleted: transaction.isDeleted,
                          deletedAt: transaction.deletedAt,
                          editHistoryJson: transaction.editHistoryJson,
                        );
                        await ref
                            .read(transactionRepositoryProvider)
                            .updateTransaction(updated);
                        ref.invalidate(transactionsProvider(card.id));
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              cbReceived
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              color: cbReceived
                                  ? Colors.greenAccent
                                  : Colors.white38,
                              size: 16,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              cbReceived ? 'Got' : 'Mark',
                              style: TextStyle(
                                color: cbReceived
                                    ? Colors.greenAccent
                                    : Colors.white54,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  void _showTransactionOptions(
    BuildContext context,
    CardModel card,
    TransactionModel transaction,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (transaction.wasEdited)
              ListTile(
                leading: const Icon(Icons.history_rounded,
                    color: AppTheme.accentColor),
                title: const Text(
                  'View Edit History',
                  style: TextStyle(color: AppTheme.accentColor),
                ),
                onTap: () {
                  Navigator.pop(context);
                  showTransactionEditHistorySheet(
                    context: context,
                    title: 'Transaction Edit History',
                    currentSnapshot: transaction.toHistorySnapshot(),
                    editHistoryJson: transaction.editHistoryJson,
                    extraFieldLabel: 'Cashback',
                    extraFieldKey: 'cashbackAmount',
                  );
                },
              ),
            if (!transaction.isDeleted) ...[
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.white),
                title: const Text(
                  'Edit Transaction',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showAddTransactionSheet(
                    context,
                    card,
                    transactionToEdit: transaction,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Delete Transaction',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: const Color(0xFF1E1E1E),
                      title: const Text(
                        'Delete Transaction?',
                        style: TextStyle(color: Colors.white),
                      ),
                      content: const Text(
                        'It will remain visible with a cross line so you know what was here, and will NOT be counted in totals.',
                        style: TextStyle(color: Colors.white70),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          style:
                              TextButton.styleFrom(foregroundColor: Colors.red),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    final softDeleted = TransactionModel(
                      id: transaction.id,
                      cardId: transaction.cardId,
                      amount: transaction.amount,
                      date: transaction.date,
                      note: transaction.note,
                      type: transaction.type,
                      cashbackAmount: transaction.cashbackAmount,
                      isCashbackReceived: transaction.isCashbackReceived,
                      isDeleted: true,
                      deletedAt: DateTime.now(),
                      editHistoryJson: transaction.editHistoryJson,
                    );
                    await ref
                        .read(transactionRepositoryProvider)
                        .updateTransaction(softDeleted);
                    ref.invalidate(transactionsProvider(card.id));
                  }
                },
              ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.restore_rounded,
                    color: AppTheme.mintBright),
                title: const Text(
                  'Restore Transaction',
                  style: TextStyle(color: AppTheme.mintBright),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final restored = TransactionModel(
                    id: transaction.id,
                    cardId: transaction.cardId,
                    amount: transaction.amount,
                    date: transaction.date,
                    note: transaction.note,
                    type: transaction.type,
                    cashbackAmount: transaction.cashbackAmount,
                    isCashbackReceived: transaction.isCashbackReceived,
                    isDeleted: false,
                    deletedAt: null,
                    editHistoryJson: transaction.editHistoryJson,
                  );
                  await ref
                      .read(transactionRepositoryProvider)
                      .updateTransaction(restored);
                  ref.invalidate(transactionsProvider(card.id));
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
                  Navigator.pop(context);
                  await ref
                      .read(transactionRepositoryProvider)
                      .deleteTransaction(transaction.id);
                  ref.invalidate(transactionsProvider(card.id));
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddTransactionSheet(
    BuildContext context,
    CardModel card, {
    TransactionModel? transactionToEdit,
  }) {
    final amountController =
        TextEditingController(text: transactionToEdit?.amount.toString());
    final noteController = TextEditingController(text: transactionToEdit?.note);
    final cashbackPercentController = TextEditingController(
      text: transactionToEdit != null &&
              transactionToEdit.amount > 0 &&
              transactionToEdit.cashbackAmount != null
          ? ((transactionToEdit.cashbackAmount! / transactionToEdit.amount) *
                  100)
              .toStringAsFixed(1)
          : '',
    );
    DateTime selectedDate = transactionToEdit?.date ?? DateTime.now();
    TransactionType selectedType =
        transactionToEdit?.type ?? TransactionType.debit;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final transactionsAsync = ref.read(transactionsProvider(card.id));
            final hasHistory = transactionsAsync.value
                    ?.any((t) => (t.cashbackAmount ?? 0) > 0) ??
                false;

            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        transactionToEdit == null
                            ? 'Add Transaction'
                            : 'Edit Transaction',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Amount',
                            style: GoogleFonts.sourceCodePro(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: TextField(
                              controller: amountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white,
                              ),
                              decoration: const InputDecoration(
                                hintText: '0.00',
                                prefixIcon: Icon(
                                  Icons.currency_rupee,
                                  color: AppTheme.primaryColor,
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Note',
                            style: GoogleFonts.sourceCodePro(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: TextField(
                              controller: noteController,
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'e.g. Grocery, Netflix',
                                prefixIcon: Icon(
                                  Icons.edit_note,
                                  color: AppTheme.primaryColor,
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if ((card.providesCashback || hasHistory) &&
                          selectedType == TransactionType.debit) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cashback Percentage (%)',
                              style: GoogleFonts.sourceCodePro(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: TextField(
                                controller: cashbackPercentController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                style: GoogleFonts.sourceCodePro(
                                  color: Colors.white,
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'e.g. 5.0',
                                  prefixIcon: Icon(
                                    Icons.percent,
                                    color: AppTheme.primaryColor,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      InkWell(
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
                            vertical: 12,
                            horizontal: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white24),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today,
                                color: Colors.white70,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                DateFormat('MMM d, y').format(selectedDate),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const Text('Debit'),
                              selected: selectedType == TransactionType.debit,
                              onSelected: (_) => setSheetState(
                                () => selectedType = TransactionType.debit,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ChoiceChip(
                              label: const Text('Credit'),
                              selected: selectedType == TransactionType.credit,
                              onSelected: (_) => setSheetState(
                                () => selectedType = TransactionType.credit,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            final amount =
                                double.tryParse(amountController.text.trim());
                            final note = noteController.text.trim();
                            if (amount == null || amount <= 0 || note.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Please enter a valid amount and note.'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                              return;
                            }

                            double? cashbackAmount;
                            if ((card.providesCashback || hasHistory) &&
                                selectedType == TransactionType.debit) {
                              final percent = double.tryParse(
                                      cashbackPercentController.text.trim()) ??
                                  0;
                              if (percent > 0) {
                                cashbackAmount = (amount * percent) / 100;
                              }
                            }

                            String? updatedHistory =
                                transactionToEdit?.editHistoryJson;
                            if (transactionToEdit != null) {
                              final changed =
                                  transactionToEdit.amount != amount ||
                                      transactionToEdit.note != note ||
                                      transactionToEdit.type != selectedType ||
                                      transactionToEdit.date != selectedDate ||
                                      (transactionToEdit.cashbackAmount ?? 0) !=
                                          (cashbackAmount ?? 0);
                              if (changed) {
                                updatedHistory = appendEditHistory(
                                  transactionToEdit.editHistoryJson,
                                  transactionToEdit.toHistorySnapshot(
                                    editedAt: DateTime.now(),
                                  ),
                                );
                              }
                            }

                            final transaction = TransactionModel(
                              id: transactionToEdit?.id,
                              cardId: card.id,
                              amount: amount,
                              date: selectedDate,
                              note: note,
                              type: selectedType,
                              cashbackAmount: cashbackAmount,
                              isCashbackReceived:
                                  transactionToEdit?.isCashbackReceived ??
                                      false,
                              isDeleted: transactionToEdit?.isDeleted ?? false,
                              deletedAt: transactionToEdit?.deletedAt,
                              editHistoryJson: updatedHistory,
                            );

                            if (transactionToEdit == null) {
                              await ref
                                  .read(transactionRepositoryProvider)
                                  .addTransaction(transaction);
                            } else {
                              await ref
                                  .read(transactionRepositoryProvider)
                                  .updateTransaction(transaction);
                            }

                            ref.invalidate(transactionsProvider(card.id));
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: Text(
                            transactionToEdit == null
                                ? 'Add Transaction'
                                : 'Update Transaction',
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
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

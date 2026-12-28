import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/crimson_atmosphere.dart';
import '../../../../core/widgets/vault_search_bar.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/presentation/providers/transaction_providers.dart';
import '../../transactions/data/transaction_repository.dart';
import '../data/card_repository.dart';
import '../domain/card_model.dart';
import 'add_card_screen.dart';
import 'card_detail_screen.dart';
import 'widgets/card_widget.dart';

// Provider to fetch all cards
final cardsProvider = FutureProvider<List<CardModel>>((ref) async {
  final repo = ref.watch(cardRepositoryProvider);
  return repo.getAllCards();
});

// Privacy toggle to hide/show hero balances across dashboard
final hideBalancesProvider = StateProvider<bool>((ref) => false);

// State for search query per card type
final searchQueryProvider =
    StateProvider.family<String, CardType>((ref, _) => '');

// Advanced Sorting Options
enum CardSortOption {
  highestDebit,
  lowestDebit,
  recentlyAddedTransaction,
  recentlyAddedCard,
}

// State for sort option per card type
final cardSortOptionProvider =
    StateProvider.family<CardSortOption, CardType>(
        (ref, _) => CardSortOption.highestDebit);

// Provider to get the last transaction date for each card
final cardLastTransactionDateProvider =
    Provider<Map<String, DateTime?>>((ref) {
  final cards = ref.watch(cardsProvider).valueOrNull ?? [];
  ref.watch(transactionBoxChangeProvider);
  final repo = ref.watch(transactionRepositoryProvider);

  final Map<String, DateTime?> lastDates = {};
  for (var card in cards) {
    final transactions = repo.getTransactionsForCard(card.id);
    lastDates[card.id] = transactions.isNotEmpty ? transactions.first.date : null;
  }
  return lastDates;
});

// Synchronous stats map per card so scrolling never waits on per-card Futures
class CardStats {
  final double totalDebits;
  final double totalCredits;
  final double pendingCashback;

  const CardStats({
    this.totalDebits = 0,
    this.totalCredits = 0,
    this.pendingCashback = 0,
  });

  double get netSpent => totalDebits - totalCredits;
}

final cardStatsMapProvider = Provider<Map<String, CardStats>>((ref) {
  final cards = ref.watch(cardsProvider).valueOrNull ?? [];
  ref.watch(transactionBoxChangeProvider);
  final repo = ref.watch(transactionRepositoryProvider);

  final Map<String, CardStats> map = {};
  for (var card in cards) {
    final txs = repo.getTransactionsForCard(card.id);
    double debits = 0;
    double credits = 0;
    double pendingCb = 0;
    for (var t in txs) {
      if (t.isDeleted) continue;
      if (t.type == TransactionType.debit) {
        debits += t.amount;
      } else {
        credits += t.amount;
      }
      if (t.cashbackAmount != null && t.isCashbackReceived != true) {
        pendingCb += t.cashbackAmount!;
      }
    }
    map[card.id] = CardStats(
      totalDebits: debits,
      totalCredits: credits,
      pendingCashback: pendingCb,
    );
  }
  return map;
});

// Calculated debit totals for all cards (derived from shared stats map)
final cardDebitTotalsProvider = Provider<Map<String, double>>((ref) {
  final statsMap = ref.watch(cardStatsMapProvider);
  return {
    for (final entry in statsMap.entries) entry.key: entry.value.netSpent,
  };
});

// Filtered and Sorted cards provider per card type
final filteredCardsProvider =
    Provider.family<List<CardModel>, CardType>((ref, cardType) {
  final cards = ref.watch(cardsProvider).valueOrNull ?? [];
  final query = ref.watch(searchQueryProvider(cardType)).toLowerCase().trim();
  final debitTotals = ref.watch(cardDebitTotalsProvider);
  final sortOption = ref.watch(cardSortOptionProvider(cardType));
  final lastTransactionDates = ref.watch(cardLastTransactionDateProvider);

  var results = cards.where((c) => c.cardType == cardType).toList();

  if (query.isNotEmpty) {
    results = results.where((card) {
      return AppFormatters.matchesMultiToken(
        query,
        [
          card.bankName,
          card.holderName,
          card.subCategory,
          card.cardNumber,
          card.last4Digits,
        ],
      );
    }).toList();
  }

  results.sort((a, b) {
    switch (sortOption) {
      case CardSortOption.highestDebit:
        return (debitTotals[b.id] ?? 0).compareTo(debitTotals[a.id] ?? 0);
      case CardSortOption.lowestDebit:
        return (debitTotals[a.id] ?? 0).compareTo(debitTotals[b.id] ?? 0);
      case CardSortOption.recentlyAddedTransaction:
        final dateA = lastTransactionDates[a.id];
        final dateB = lastTransactionDates[b.id];
        if (dateA == null && dateB == null) {
          return b.createdAt.compareTo(a.createdAt);
        }
        if (dateA == null) return 1;
        if (dateB == null) return -1;
        return dateB.compareTo(dateA);
      case CardSortOption.recentlyAddedCard:
        return b.createdAt.compareTo(a.createdAt);
    }
  });

  return results;
});

class CardStackScreen extends ConsumerStatefulWidget {
  final CardType cardType;

  const CardStackScreen({
    super.key,
    this.cardType = CardType.credit,
  });

  @override
  ConsumerState<CardStackScreen> createState() => _CardStackScreenState();
}

class _CardStackScreenState extends ConsumerState<CardStackScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final ScrollController _scrollController = ScrollController();

  CardType get cardType => widget.cardType;
  bool get _isCredit => cardType == CardType.credit;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openAddCard() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCardScreen(initialCardType: cardType),
      ),
    );
    ref.invalidate(cardsProvider);
  }

  void _openCardDetail(CardModel card) {
    // Open immediately with zero disk write delay or phantom cloud backup trigger
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CardDetailScreen(card: card)),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cardsAsync = ref.watch(cardsProvider);
    final cards = ref.watch(filteredCardsProvider(cardType));
    final statsMap = ref.watch(cardStatsMapProvider);
    final query = ref.watch(searchQueryProvider(cardType));
    final hideBalances = ref.watch(hideBalancesProvider);

    // Only show full-screen spinner on very first cold load (never on refresh)
    final isInitialLoading = cardsAsync.isLoading && !cardsAsync.hasValue;

    final allCardsInSection = (cardsAsync.valueOrNull ?? [])
        .where((c) => c.cardType == cardType)
        .length;

    final heroAmount = _isCredit
        ? (ref.watch(grandTotalDebitProvider).valueOrNull ?? 0)
        : (ref.watch(debitCardsTotalSpentProvider).valueOrNull ?? 0);

    final advancePaid =
        ref.watch(grandTotalAdvancePaidProvider).valueOrNull ?? 0;
    final pendingCashback =
        ref.watch(grandTotalPendingCashbackProvider).valueOrNull ?? 0;
    final debitReceived =
        ref.watch(debitCardsTotalCreditedProvider).valueOrNull ?? 0;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: CrimsonBackdrop(
        glowColor:
            _isCredit ? const Color(0xFF560F1F) : const Color(0xFF3E1128),
        glowHeight: 330,
        child: isInitialLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBright),
              )
            : CustomScrollView(
                key: PageStorageKey('cards_scroll_${cardType.name}'),
                controller: _scrollController,
                slivers: [
                  // Clean Glass Header Bar (CardVault's own titles & controls)
                  SliverToBoxAdapter(
                    child: VaultHeaderBar(
                      title: _isCredit ? 'Credit Cards' : 'Debit Cards',
                      onSettingsTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SettingsScreen(),
                          ),
                        );
                      },
                      rightActions: [
                        IconButton(
                          icon: const Icon(Icons.tune_rounded,
                              color: Colors.white, size: 20),
                          tooltip: 'Sort Cards',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _showFilterDialog(context),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_rounded,
                              color: Colors.white, size: 22),
                          tooltip:
                              _isCredit ? 'Add Credit Card' : 'Add Debit Card',
                          visualDensity: VisualDensity.compact,
                          onPressed: _openAddCard,
                        ),
                      ],
                    ),
                  ),

                  // Compact Split-Decimal Hero Balance with Eye Toggle
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: () => ref
                                .read(hideBalancesProvider.notifier)
                                .state = !hideBalances,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _isCredit ? 'Total Bill Due' : 'Total Debited',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  hideBalances
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: Colors.white54,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          SplitDecimalBalance(
                            amount: heroAmount,
                            currencyLabel: 'INR',
                            hidden: hideBalances,
                            fontSize: 34,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // CardVault's Original 3-Stat Summary Strip in Obsidian Glass
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141418).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: _isCredit
                            ? Row(
                                children: [
                                  Expanded(
                                    child: _summaryStat(
                                      label: 'Cards',
                                      value: '$allCardsInSection',
                                      color: Colors.white,
                                      icon: Icons.credit_card_rounded,
                                    ),
                                  ),
                                  _verticalDivider(),
                                  Expanded(
                                    child: _summaryStat(
                                      label: 'Advance',
                                      value: hideBalances
                                          ? '₹•••'
                                          : AppFormatters.currency(advancePaid,
                                              decimals: 0),
                                      color: AppTheme.mintBright,
                                      icon: Icons.check_circle_outline_rounded,
                                    ),
                                  ),
                                  _verticalDivider(),
                                  Expanded(
                                    child: _summaryStat(
                                      label: 'Cashback',
                                      value: hideBalances
                                          ? '₹•••'
                                          : AppFormatters.currency(
                                              pendingCashback,
                                              decimals: 0),
                                      color: AppTheme.warningColor,
                                      icon: Icons.redeem_rounded,
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(
                                    child: _summaryStat(
                                      label: 'Cards',
                                      value: '$allCardsInSection',
                                      color: Colors.white,
                                      icon: Icons.payment_rounded,
                                    ),
                                  ),
                                  _verticalDivider(),
                                  Expanded(
                                    child: _summaryStat(
                                      label: 'Debited',
                                      value: hideBalances
                                          ? '₹•••'
                                          : AppFormatters.currency(heroAmount,
                                              decimals: 0),
                                      color: AppTheme.primaryBright,
                                      icon: Icons.north_east_rounded,
                                    ),
                                  ),
                                  _verticalDivider(),
                                  Expanded(
                                    child: _summaryStat(
                                      label: 'Credited',
                                      value: hideBalances
                                          ? '₹•••'
                                          : AppFormatters.currency(
                                              debitReceived,
                                              decimals: 0),
                                      color: AppTheme.mintBright,
                                      icon: Icons.south_west_rounded,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),

                  // Search Bar immediately above the Card Stack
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
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: VaultSearchBar(
                        hintText: _isCredit
                            ? 'Search name + bank (e.g. nitin axis)...'
                            : 'Search name + bank...',
                        value: query,
                        onChanged: (value) => ref
                            .read(searchQueryProvider(cardType).notifier)
                            .state = value,
                      ),
                    ),
                  ),

                  // Card Stack List
                  if (cards.isNotEmpty)
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final card = cards[index];
                          final stats = statsMap[card.id] ?? const CardStats();

                          return RepaintBoundary(
                            child: Container(
                              color: AppTheme.obsidianSurface,
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _openCardDetail(card),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Hero(
                                      tag: card.id,
                                      child: CardWidget(card: card),
                                    ),
                                    const SizedBox(height: 8),
                                    _buildCardStatsStrip(
                                      card,
                                      stats,
                                      hideBalances,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                        childCount: cards.length,
                      ),
                    ),

                  // Empty state OR bottom spacer for floating nav pill
                  if (cards.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Container(
                        color: AppTheme.obsidianSurface,
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isCredit
                                  ? Icons.credit_card_off_rounded
                                  : Icons.payment_outlined,
                              size: 58,
                              color: Colors.white24,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              query.isEmpty
                                  ? (_isCredit
                                      ? 'No credit cards added yet'
                                      : 'No debit cards added yet')
                                  : 'No cards match "$query"',
                              style: const TextStyle(color: Colors.white54),
                              textAlign: TextAlign.center,
                            ),
                            if (query.isEmpty) ...[
                              const SizedBox(height: 18),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.add),
                                onPressed: _openAddCard,
                                label: Text(_isCredit
                                    ? 'Add Your First Credit Card'
                                    : 'Add Your First Debit Card'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  else
                    SliverToBoxAdapter(
                      child: Container(
                        color: AppTheme.obsidianSurface,
                        height: 100,
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Colors.white.withValues(alpha: 0.08),
    );
  }

  Widget _summaryStat({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color.withValues(alpha: 0.85)),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  /// Sleek, overlap-proof stat strip styled in the obsidian-crimson aesthetic.
  Widget _buildCardStatsStrip(
    CardModel card,
    CardStats stats,
    bool hideBalances,
  ) {
    final double totalDebits = stats.totalDebits;
    final double totalCredits = stats.totalCredits;
    final double pendingCashback = stats.pendingCashback;
    final double netSpent = stats.netSpent;

    if (card.cardType == CardType.debit) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF17171C),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildStatItem(
                label: 'TOTAL DEBITED',
                value: hideBalances
                    ? '₹ ••••'
                    : AppFormatters.currencyFixed(totalDebits),
                valueColor:
                    totalDebits > 0 ? AppTheme.errorColor : Colors.white70,
                icon: Icons.north_east,
                alignment: CrossAxisAlignment.start,
              ),
            ),
            Container(
              width: 1,
              height: 28,
              color: Colors.white12,
              margin: const EdgeInsets.symmetric(horizontal: 12),
            ),
            Expanded(
              child: _buildStatItem(
                label: 'TOTAL CREDITED',
                value: hideBalances
                    ? '₹ ••••'
                    : AppFormatters.currencyFixed(totalCredits),
                valueColor:
                    totalCredits > 0 ? AppTheme.mintBright : Colors.white70,
                icon: Icons.south_west,
                alignment: CrossAxisAlignment.end,
              ),
            ),
          ],
        ),
      );
    }

    final bool showPending = pendingCashback > 0 || card.providesCashback;
    final String primaryLabel = netSpent < 0 ? 'ADVANCE PAID' : 'TOTAL DEBITED';
    final double primaryValue = netSpent.abs();
    final Color primaryColor = netSpent > 0
        ? AppTheme.errorColor
        : (netSpent < 0 ? AppTheme.mintBright : Colors.white70);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF17171C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatItem(
              label: primaryLabel,
              value: hideBalances
                  ? '₹ ••••'
                  : AppFormatters.currencyFixed(primaryValue),
              valueColor: primaryColor,
              icon: netSpent < 0
                  ? Icons.check_circle_outline
                  : Icons.receipt_long_outlined,
              alignment: CrossAxisAlignment.start,
            ),
          ),
          if (showPending) ...[
            Container(
              width: 1,
              height: 28,
              color: Colors.white12,
              margin: const EdgeInsets.symmetric(horizontal: 12),
            ),
            Expanded(
              child: _buildStatItem(
                label: 'PENDING CASHBACK',
                value: hideBalances
                    ? '₹ ••••'
                    : AppFormatters.currencyFixed(pendingCashback),
                valueColor: AppTheme.warningColor,
                icon: Icons.redeem,
                alignment: CrossAxisAlignment.end,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required Color valueColor,
    required IconData icon,
    required CrossAxisAlignment alignment,
  }) {
    final isEnd = alignment == CrossAxisAlignment.end;
    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment:
              isEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isEnd) ...[
              Icon(icon, size: 12, color: valueColor.withValues(alpha: 0.85)),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isEnd) ...[
              const SizedBox(width: 4),
              Icon(icon, size: 12, color: valueColor.withValues(alpha: 0.85)),
            ],
          ],
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: isEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  void _showFilterDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141418),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Sort Cards',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildSortOption(
                title: 'Recently Added Transaction',
                option: CardSortOption.recentlyAddedTransaction,
                icon: Icons.history,
              ),
              _buildSortOption(
                title: 'Recently Added New Card',
                option: CardSortOption.recentlyAddedCard,
                icon: Icons.new_releases_outlined,
              ),
              _buildSortOption(
                title: 'Higher Debit Amount',
                option: CardSortOption.highestDebit,
                icon: Icons.trending_up_rounded,
              ),
              _buildSortOption(
                title: 'Lower Debit Amount',
                option: CardSortOption.lowestDebit,
                icon: Icons.trending_down_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSortOption({
    required String title,
    required CardSortOption option,
    required IconData icon,
  }) {
    final currentOption = ref.watch(cardSortOptionProvider(cardType));
    final isSelected = currentOption == option;

    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(
        icon,
        color: isSelected ? AppTheme.primaryBright : Colors.white54,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? AppTheme.primaryBright : Colors.white,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle_rounded,
              color: AppTheme.primaryBright)
          : null,
      onTap: () {
        ref.read(cardSortOptionProvider(cardType).notifier).state = option;
        Navigator.pop(context);
      },
    );
  }
}

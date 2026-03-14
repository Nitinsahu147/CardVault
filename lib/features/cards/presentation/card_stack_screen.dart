import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../data/card_repository.dart';
import '../domain/card_model.dart';
import 'add_card_screen.dart';
import 'widgets/card_widget.dart';
import 'card_detail_screen.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/presentation/providers/transaction_providers.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../settings/presentation/settings_screen.dart';

// Provider to fetch cards
final cardsProvider = FutureProvider<List<CardModel>>((ref) async {
  final repo = ref.watch(cardRepositoryProvider);
  return repo.getAllCards();
});

// State for search query
final searchQueryProvider = StateProvider<String>((ref) => '');

// Advanced Sorting Options
enum CardSortOption {
  highestDebit,
  lowestDebit,
  recentlyAddedTransaction,
  recentlyAddedCard,
}

// State for sort option
final cardSortOptionProvider = StateProvider<CardSortOption>((ref) => CardSortOption.highestDebit);

// Provider to get the last transaction date for each card
final cardLastTransactionDateProvider = Provider<Map<String, DateTime?>>((ref) {
  final cards = ref.watch(cardsProvider).value ?? [];
  ref.watch(transactionBoxChangeProvider);
  final repo = ref.watch(transactionRepositoryProvider);
  
  Map<String, DateTime?> lastDates = {};
  for (var card in cards) {
    final transactions = repo.getTransactionsForCard(card.id);
    if (transactions.isNotEmpty) {
      lastDates[card.id] = transactions.first.date;
    } else {
      lastDates[card.id] = null;
    }
  }
  return lastDates;
});

// Calculated debit totals for all cards
final cardDebitTotalsProvider = Provider<Map<String, double>>((ref) {
  final cards = ref.watch(cardsProvider).value ?? [];
  ref.watch(transactionBoxChangeProvider); // Watch for transaction changes
  final repo = ref.watch(transactionRepositoryProvider);
  
  Map<String, double> totals = {};
  for (var card in cards) {
    final transactions = repo.getTransactionsForCard(card.id);
    double spent = 0;
    for (var t in transactions) {
      if (t.type == TransactionType.debit) spent += t.amount;
      if (t.type == TransactionType.credit) spent -= t.amount;
    }
    totals[card.id] = spent;
  }
  return totals;
});

// Filtered and Sorted cards provider
final filteredCardsProvider = Provider<List<CardModel>>((ref) {
  final cards = ref.watch(cardsProvider).value ?? [];
  final query = ref.watch(searchQueryProvider).toLowerCase();
  final debitTotals = ref.watch(cardDebitTotalsProvider);
  final sortOption = ref.watch(cardSortOptionProvider);
  final lastTransactionDates = ref.watch(cardLastTransactionDateProvider);
  
  var results = List<CardModel>.from(cards);
  
  // Apply Search Filter
  if (query.isNotEmpty) {
    results = results.where((card) {
      return card.bankName.toLowerCase().contains(query) ||
             card.holderName.toLowerCase().contains(query) ||
             card.subCategory.toLowerCase().contains(query) ||
             card.cardNumber.endsWith(query);
    }).toList();
  }

  // Apply Sorting
  results.sort((a, b) {
    switch (sortOption) {
      case CardSortOption.highestDebit:
        final totalA = debitTotals[a.id] ?? 0;
        final totalB = debitTotals[b.id] ?? 0;
        return totalB.compareTo(totalA);
      
      case CardSortOption.lowestDebit:
        final totalA = debitTotals[a.id] ?? 0;
        final totalB = debitTotals[b.id] ?? 0;
        return totalA.compareTo(totalB);
      
      case CardSortOption.recentlyAddedTransaction:
        final dateA = lastTransactionDates[a.id];
        final dateB = lastTransactionDates[b.id];
        if (dateA == null && dateB == null) return b.createdAt.compareTo(a.createdAt);
        if (dateA == null) return 1;
        if (dateB == null) return -1;
        return dateB.compareTo(dateA);
      
      case CardSortOption.recentlyAddedCard:
        return b.createdAt.compareTo(a.createdAt);
    }
  });
  
  return results;
});

class CardStackScreen extends ConsumerWidget {
  const CardStackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch filtered cards instead of raw cardsProvider
    final cards = ref.watch(filteredCardsProvider);
    final isLoading = ref.watch(cardsProvider).isLoading;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('My Cards'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (value) =>
                        ref.read(searchQueryProvider.notifier).state = value,
                    decoration: InputDecoration(
                      hintText: 'Search cards...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white10,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.filter_alt, color: Colors.white),
                  onPressed: () => _showFilterDialog(context, ref),
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddCardScreen()),
              );
              // Refresh cards
              ref.invalidate(cardsProvider);
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Total Bill Card
                        Expanded(
                          child: ref.watch(grandTotalDebitProvider).when(
                            data: (total) => _buildSummaryCard(
                              title: 'Bill',
                              value: '₹${total.toStringAsFixed(0)}',
                              subtitle: 'Balance',
                              icon: Icons.account_balance_wallet,
                              color: AppTheme.primaryColor,
                            ),
                            loading: () => _buildSummaryLoadingCard(),
                            error: (_, __) => const SizedBox(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Total Advance Card
                        Expanded(
                          child: ref.watch(grandTotalAdvancePaidProvider).when(
                            data: (total) => _buildSummaryCard(
                              title: 'Advance',
                              value: '₹${total.toStringAsFixed(0)}',
                              subtitle: 'Paid',
                              icon: Icons.check_circle,
                              color: Colors.green,
                            ),
                            loading: () => _buildSummaryLoadingCard(),
                            error: (_, __) => const SizedBox(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Pending Cashback Card
                        Expanded(
                          child: ref.watch(grandTotalPendingCashbackProvider).when(
                            data: (total) => _buildSummaryCard(
                              title: 'Cashback',
                              value: '₹${total.toStringAsFixed(0)}',
                              subtitle: 'Pending',
                              icon: Icons.redeem,
                              color: Colors.orange,
                            ),
                            loading: () => _buildSummaryLoadingCard(),
                            error: (_, __) => const SizedBox(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final card = cards[index];
                        // Calculate total debited
                        final transactionsAsync =
                            ref.watch(transactionsProvider(card.id));

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: GestureDetector(
                            onTap: () async {
                              // Increment usage count
                              await ref
                                  .read(cardRepositoryProvider)
                                  .incrementUsageCount(card.id);
                              // Invalidate provider to refresh sort order
                              ref.invalidate(cardsProvider);

                              if (context.mounted) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        CardDetailScreen(card: card),
                                  ),
                                );
                              }
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Hero(
                                  tag: card.id,
                                  child: CardWidget(card: card),
                                ),
                                const SizedBox(height: 8),
                                transactionsAsync.when(
                                  data: (transactions) {
                                    // Calculate spent amount
                                    double spent = 0;
                                    for (var t in transactions) {
                                      if (t.type == TransactionType.debit) {
                                        spent += t.amount;
                                      }
                                      if (t.type == TransactionType.credit) {
                                        spent -= t.amount;
                                      }
                                    }

                                    Color valueColor = Colors.white70;
                                    if (spent > 0) {
                                      valueColor = Colors.red;
                                    } else if (spent < 0) {
                                      valueColor = Colors.green;
                                    }

                                    return Padding(
                                      padding: const EdgeInsets.only(left: 8.0, right: 8.0, top: 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            spent < 0 
                                              ? "Advance Paid: ₹${spent.abs().toStringAsFixed(2)}"
                                              : "Total Debited: ₹${spent.toStringAsFixed(2)}",
                                            style: TextStyle(
                                                color: valueColor,
                                                fontWeight: FontWeight.bold),
                                          ),
                                          Builder(
                                            builder: (context) {
                                              double pending = 0;
                                              for (var t in transactions) {
                                                if (t.cashbackAmount != null && t.isCashbackReceived != true) {
                                                  pending += t.cashbackAmount!;
                                                }
                                              }
                                              if (pending <= 0 && !card.providesCashback) {
                                                return const SizedBox();
                                              }
                                              return Text(
                                                "Pending: ₹${pending.toStringAsFixed(2)}",
                                                style: const TextStyle(
                                                    color: Colors.orange,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  loading: () => const SizedBox(),
                                  error: (_, __) => const SizedBox(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      childCount: cards.length,
                    ),
                  ),
                ),
                if (cards.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.credit_card_off,
                              size: 64, color: Colors.white24),
                          const SizedBox(height: 16),
                          Text(
                            ref.read(searchQueryProvider).isEmpty
                                ? 'No cards added yet'
                                : 'No cards found',
                            style: const TextStyle(color: Colors.white54),
                          ),
                          if (ref.read(searchQueryProvider).isEmpty) ...[
                            const SizedBox(height: 24),
                            ElevatedButton(
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            const AddCardScreen()),
                                  );
                                  ref.invalidate(cardsProvider);
                                },
                                child: const Text("Add Your First Card"))
                          ]
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  void _showFilterDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Sort & Filter',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildSortOption(
              context,
              ref,
              title: 'Recently Added Transaction',
              option: CardSortOption.recentlyAddedTransaction,
              icon: Icons.history,
            ),
            _buildSortOption(
              context,
              ref,
              title: 'Recently Added New Card',
              option: CardSortOption.recentlyAddedCard,
              icon: Icons.new_releases,
            ),
            _buildSortOption(
              context,
              ref,
              title: 'Higher Debit Amount',
              option: CardSortOption.highestDebit,
              icon: Icons.trending_up,
            ),
            _buildSortOption(
              context,
              ref,
              title: 'Lower Debit Amount',
              option: CardSortOption.lowestDebit,
              icon: Icons.trending_down,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withOpacity(0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title, 
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                )
              ),
              Icon(icon, color: Colors.white, size: 12),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle, 
            style: const TextStyle(color: Colors.white70, fontSize: 9),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryLoadingCard() {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  Widget _buildSortOption(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required CardSortOption option,
    required IconData icon,
    CardSortOption? actualOption,
  }) {
    final currentOption = ref.watch(cardSortOptionProvider);
    final targetOption = actualOption ?? option;
    final isSelected = currentOption == targetOption;

    return ListTile(
      leading: Icon(icon, color: isSelected ? AppTheme.primaryColor : Colors.white54),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? AppTheme.primaryColor : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected ? const Icon(Icons.check_circle, color: AppTheme.primaryColor) : null,
      onTap: () {
        ref.read(cardSortOptionProvider.notifier).state = targetOption;
        Navigator.pop(context);
      },
    );
  }
}


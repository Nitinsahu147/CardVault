import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/crimson_atmosphere.dart';
import '../../../../core/widgets/vault_search_bar.dart';
import '../../cards/presentation/card_stack_screen.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/customer_ledger_detail_screen.dart';
import '../../ledger/presentation/providers/ledger_providers.dart';
import '../../settings/presentation/settings_screen.dart';

enum EarningsPeriod { all, today, thisMonth, thisYear }

class EarningEntry {
  final LedgerTransactionModel transaction;
  final LedgerCustomerModel? customer;

  const EarningEntry({
    required this.transaction,
    required this.customer,
  });

  double get earned => transaction.earnedAmount ?? 0;

  DateTime get displayDateTime => DateTime(
        transaction.date.year,
        transaction.date.month,
        transaction.date.day,
        transaction.createdAt.hour,
        transaction.createdAt.minute,
        transaction.createdAt.second,
      );
}

final earningsPeriodProvider =
    StateProvider<EarningsPeriod>((ref) => EarningsPeriod.all);
final earningsSearchQueryProvider = StateProvider<String>((ref) => '');

final allEarningEntriesProvider = Provider<List<EarningEntry>>((ref) {
  ref.watch(ledgerTxBoxChangeProvider);
  final customers = ref.watch(ledgerCustomersProvider).value ?? [];
  final repo = ref.watch(ledgerRepositoryProvider);

  final customerMap = {for (final c in customers) c.id: c};
  final entries = repo
      .getAllTransactions()
      .where((tx) => !tx.isDeleted && (tx.earnedAmount ?? 0) > 0)
      .map((tx) => EarningEntry(
            transaction: tx,
            customer: customerMap[tx.customerId],
          ))
      .toList();

  entries.sort((a, b) => b.displayDateTime.compareTo(a.displayDateTime));
  return entries;
});

final filteredEarningEntriesProvider = Provider<List<EarningEntry>>((ref) {
  final all = ref.watch(allEarningEntriesProvider);
  final period = ref.watch(earningsPeriodProvider);
  final query = ref.watch(earningsSearchQueryProvider);
  final now = DateTime.now();

  return all.where((entry) {
    final dt = entry.transaction.date;
    switch (period) {
      case EarningsPeriod.all:
        break;
      case EarningsPeriod.today:
        if (dt.year != now.year || dt.month != now.month || dt.day != now.day) {
          return false;
        }
        break;
      case EarningsPeriod.thisMonth:
        if (dt.year != now.year || dt.month != now.month) return false;
        break;
      case EarningsPeriod.thisYear:
        if (dt.year != now.year) return false;
        break;
    }

    return AppFormatters.matchesMultiToken(
      query,
      [entry.customer?.name, entry.transaction.note],
    );
  }).toList();
});

class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final allEntries = ref.watch(allEarningEntriesProvider);
    final filtered = ref.watch(filteredEarningEntriesProvider);
    final period = ref.watch(earningsPeriodProvider);
    final query = ref.watch(earningsSearchQueryProvider);
    final hideBalances = ref.watch(hideBalancesProvider);

    final now = DateTime.now();
    double totalEarnings = 0;
    double todayEarnings = 0;
    double monthEarnings = 0;

    for (final e in allEntries) {
      totalEarnings += e.earned;
      final d = e.transaction.date;
      if (d.year == now.year && d.month == now.month) {
        monthEarnings += e.earned;
        if (d.day == now.day) {
          todayEarnings += e.earned;
        }
      }
    }

    final filteredTotal =
        filtered.fold<double>(0, (sum, entry) => sum + entry.earned);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      body: CrimsonBackdrop(
        glowColor: const Color(0xFF4D1020),
        glowHeight: 360,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: VaultHeaderBar(
                title: 'Earnings',
                onSettingsTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                },
              ),
            ),

            // Hero Split-Decimal Total Earnings
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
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
                            'Total Earnings',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 13.5,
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
                    const SizedBox(height: 6),
                    SplitDecimalBalance(
                      amount: totalEarnings,
                      currencyLabel: 'INR',
                      hidden: hideBalances,
                      fontSize: 38,
                    ),
                  ],
                ),
              ),
            ),

            // Today & This Month Obsidian Dock
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151519),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _miniStat(
                          label: 'Today',
                          value: hideBalances
                              ? '₹ ••••'
                              : AppFormatters.currency(todayEarnings),
                          color: AppTheme.mintBright,
                          icon: Icons.today_rounded,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 44,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        color: Colors.white10,
                      ),
                      Expanded(
                        child: _miniStat(
                          label: 'This Month',
                          value: hideBalances
                              ? '₹ ••••'
                              : AppFormatters.currency(monthEarnings),
                          color: AppTheme.warningColor,
                          icon: Icons.calendar_month_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Obsidian Rounded Sheet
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
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'History (${filtered.length})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (period != EarningsPeriod.all ||
                            query.trim().isNotEmpty)
                          Text(
                            hideBalances
                                ? '₹ ••••'
                                : AppFormatters.currency(filteredTotal),
                            style: const TextStyle(
                              color: AppTheme.warningColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    VaultSearchBar(
                      hintText: 'Search customer or note...',
                      value: query,
                      onChanged: (value) => ref
                          .read(earningsSearchQueryProvider.notifier)
                          .state = value,
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _periodChip('All Time', EarningsPeriod.all, period),
                          const SizedBox(width: 8),
                          _periodChip('Today', EarningsPeriod.today, period),
                          const SizedBox(width: 8),
                          _periodChip('This Month', EarningsPeriod.thisMonth,
                              period),
                          const SizedBox(width: 8),
                          _periodChip(
                              'This Year', EarningsPeriod.thisYear, period),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (filtered.isNotEmpty)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => Container(
                    color: AppTheme.obsidianSurface,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: _buildEarningTile(
                        context, filtered[index], hideBalances),
                  ),
                  childCount: filtered.length,
                ),
              ),

            if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Container(
                  color: AppTheme.obsidianSurface,
                  padding: const EdgeInsets.fromLTRB(28, 28, 28, 110),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.trending_up_rounded,
                        size: 58,
                        color: AppTheme.primaryBright.withValues(alpha: 0.35),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        allEntries.isEmpty
                            ? 'No earnings recorded yet'
                            : 'No earnings match this filter',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'While adding a "You Gave" entry in Ledger, enter "Earned on this transaction" and it will appear here automatically.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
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

  Widget _miniStat({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _periodChip(
    String label,
    EarningsPeriod value,
    EarningsPeriod active,
  ) {
    final selected = value == active;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppTheme.primaryColor.withValues(alpha: 0.24),
      backgroundColor: const Color(0xFF18181D),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.white60,
        fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
        fontSize: 12.5,
      ),
      side: BorderSide(
        color: selected ? AppTheme.primaryColor : Colors.white10,
      ),
      onSelected: (_) =>
          ref.read(earningsPeriodProvider.notifier).state = value,
    );
  }

  Widget _buildEarningTile(
    BuildContext context,
    EarningEntry entry,
    bool hideBalances,
  ) {
    final tx = entry.transaction;
    final customer = entry.customer;
    final customerName = customer?.name ?? 'Deleted Customer';
    final dateStr =
        DateFormat('d MMM y • hh:mm a').format(entry.displayDateTime);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: customer == null
            ? null
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CustomerLedgerDetailScreen(
                      customer: customer,
                      highlightTransactionId: tx.id,
                    ),
                  ),
                );
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: AppTheme.warningColor.withValues(alpha: 0.24),
                  ),
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: AppTheme.warningColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.note.isEmpty ? 'Ledger Transaction' : tx.note,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$customerName • $dateStr',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11.5,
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
                  Text(
                    hideBalances
                        ? '+₹•••'
                        : '+${AppFormatters.currency(entry.earned)}',
                    style: const TextStyle(
                      color: AppTheme.mintBright,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hideBalances
                        ? 'on ₹•••'
                        : 'on ${AppFormatters.currency(tx.amount)}',
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

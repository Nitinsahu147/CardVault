import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/ledger_repository.dart';
import '../../domain/ledger_models.dart';

final ledgerCustomerBoxChangeProvider = StreamProvider<void>((ref) async* {
  yield null;
  final repo = ref.watch(ledgerRepositoryProvider);
  yield* repo.watchCustomers();
});

final ledgerTxBoxChangeProvider = StreamProvider<void>((ref) async* {
  yield null;
  final repo = ref.watch(ledgerRepositoryProvider);
  yield* repo.watchTransactions();
});

final ledgerCustomersProvider =
    FutureProvider<List<LedgerCustomerModel>>((ref) async {
  ref.watch(ledgerCustomerBoxChangeProvider);
  return ref.watch(ledgerRepositoryProvider).getAllCustomers();
});

final customerLedgerTransactionsProvider =
    FutureProvider.family<List<LedgerTransactionModel>, String>(
        (ref, customerId) async {
  ref.watch(ledgerTxBoxChangeProvider);
  return ref
      .watch(ledgerRepositoryProvider)
      .getTransactionsForCustomer(customerId);
});

class CustomerLedgerSummary {
  final LedgerCustomerModel customer;
  final double totalGave;
  final double totalGot;
  final String? lastNote;
  final DateTime? lastDate;
  final int transactionCount;

  const CustomerLedgerSummary({
    required this.customer,
    required this.totalGave,
    required this.totalGot,
    this.lastNote,
    this.lastDate,
    required this.transactionCount,
  });

  /// Positive => customer owes you (**Due**)
  /// Negative => customer paid extra (**Advance**)
  double get netBalance => totalGave - totalGot;

  bool get isDue => netBalance > 0.005;
  bool get isAdvance => netBalance < -0.005;
  bool get isSettled => !isDue && !isAdvance;
}

class LedgerOverallSummary {
  final double totalDue;
  final double totalAdvance;
  final int customerCount;

  const LedgerOverallSummary({
    required this.totalDue,
    required this.totalAdvance,
    required this.customerCount,
  });

  double get netBalance => totalDue - totalAdvance;
}

enum LedgerFilter { all, due, advance, settled }

enum LedgerSort { recent, highestDue, highestAdvance, name }

final ledgerSearchQueryProvider = StateProvider<String>((ref) => '');
final ledgerFilterProvider =
    StateProvider<LedgerFilter>((ref) => LedgerFilter.all);
final ledgerSortProvider = StateProvider<LedgerSort>((ref) => LedgerSort.recent);

final customerSummariesProvider = Provider<List<CustomerLedgerSummary>>((ref) {
  final customers = ref.watch(ledgerCustomersProvider).value ?? [];
  ref.watch(ledgerTxBoxChangeProvider);
  final repo = ref.watch(ledgerRepositoryProvider);

  return customers.map((customer) {
    final txs = repo
        .getTransactionsForCustomer(customer.id)
        .where((tx) => !tx.isDeleted)
        .toList();
    double gave = 0;
    double got = 0;
    for (var tx in txs) {
      if (tx.type == LedgerTransactionType.gave) {
        gave += tx.amount;
      } else {
        got += tx.amount;
      }
    }
    return CustomerLedgerSummary(
      customer: customer,
      totalGave: gave,
      totalGot: got,
      lastNote: txs.isNotEmpty ? txs.first.note : null,
      lastDate: txs.isNotEmpty ? txs.first.date : null,
      transactionCount: txs.length,
    );
  }).toList();
});

final ledgerOverallSummaryProvider = Provider<LedgerOverallSummary>((ref) {
  final summaries = ref.watch(customerSummariesProvider);
  double totalDue = 0;
  double totalAdvance = 0;

  for (var s in summaries) {
    if (s.netBalance > 0.005) {
      totalDue += s.netBalance;
    } else if (s.netBalance < -0.005) {
      totalAdvance += s.netBalance.abs();
    }
  }

  return LedgerOverallSummary(
    totalDue: totalDue,
    totalAdvance: totalAdvance,
    customerCount: summaries.length,
  );
});

final filteredCustomerSummariesProvider =
    Provider<List<CustomerLedgerSummary>>((ref) {
  final all = ref.watch(customerSummariesProvider);
  final query = ref.watch(ledgerSearchQueryProvider).toLowerCase().trim();
  final filter = ref.watch(ledgerFilterProvider);
  final sort = ref.watch(ledgerSortProvider);

  var results = all.where((s) {
    if (query.isNotEmpty) {
      if (!AppFormatters.matchesMultiToken(
        query,
        [s.customer.name, s.customer.phone, s.customer.note],
      )) {
        return false;
      }
    }
    switch (filter) {
      case LedgerFilter.all:
        return true;
      case LedgerFilter.due:
        return s.isDue;
      case LedgerFilter.advance:
        return s.isAdvance;
      case LedgerFilter.settled:
        return s.isSettled;
    }
  }).toList();

  results.sort((a, b) {
    switch (sort) {
      case LedgerSort.recent:
        final dateA = a.lastDate ?? a.customer.createdAt;
        final dateB = b.lastDate ?? b.customer.createdAt;
        return dateB.compareTo(dateA);
      case LedgerSort.highestDue:
        return b.netBalance.compareTo(a.netBalance);
      case LedgerSort.highestAdvance:
        return a.netBalance.compareTo(b.netBalance);
      case LedgerSort.name:
        return a.customer.name
            .toLowerCase()
            .compareTo(b.customer.name.toLowerCase());
    }
  });

  return results;
});

class LedgerEntryWithBalance {
  final LedgerTransactionModel tx;
  final double runningBalance;

  const LedgerEntryWithBalance({
    required this.tx,
    required this.runningBalance,
  });
}

/// Computes chronological running balance for each transaction,
/// then returns the list newest-first for OkCredit-style display.
List<LedgerEntryWithBalance> computeRunningBalances(
  List<LedgerTransactionModel> transactionsNewestFirst,
) {
  final ascending = List<LedgerTransactionModel>.from(transactionsNewestFirst)
    ..sort((a, b) {
      final cmp = a.date.compareTo(b.date);
      if (cmp != 0) return cmp;
      return a.createdAt.compareTo(b.createdAt);
    });

  double running = 0;
  final result = <LedgerEntryWithBalance>[];
  for (var tx in ascending) {
    if (!tx.isDeleted) {
      if (tx.type == LedgerTransactionType.gave) {
        running += tx.amount;
      } else {
        running -= tx.amount;
      }
    }
    result.add(LedgerEntryWithBalance(tx: tx, runningBalance: running));
  }

  return result.reversed.toList();
}

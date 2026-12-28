import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/transaction_repository.dart';
import '../../domain/transaction_model.dart';
import '../../../cards/data/card_repository.dart';
import '../../../cards/domain/card_model.dart';
import '../../../cards/presentation/card_stack_screen.dart';

final transactionBoxChangeProvider = StreamProvider<void>((ref) async* {
  yield null; // Emit initial event to trigger first fetch
  final repo = ref.watch(transactionRepositoryProvider);
  yield* repo.watchTransactions();
});

final transactionsProvider =
    FutureProvider.family<List<TransactionModel>, String>((ref, cardId) async {
  ref.watch(transactionBoxChangeProvider);
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getTransactionsForCard(cardId);
});

final allTransactionsProvider =
    FutureProvider<List<TransactionModel>>((ref) async {
  ref.watch(transactionBoxChangeProvider);
  final cards = ref.watch(cardRepositoryProvider).getAllCards();
  final repo = ref.watch(transactionRepositoryProvider);

  final List<TransactionModel> allTransactions = [];
  for (var card in cards) {
    allTransactions.addAll(repo.getTransactionsForCard(card.id));
  }
  return allTransactions;
});

final grandTotalDebitProvider = Provider<AsyncValue<double>>((ref) {
  final cardsAsync = ref.watch(cardsProvider);
  ref.watch(transactionBoxChangeProvider);

  return cardsAsync.whenData((cards) {
    final repo = ref.read(transactionRepositoryProvider);
    double totalBill = 0;

    for (var card in cards.where((c) => c.cardType == CardType.credit)) {
      final transactions = repo.getTransactionsForCard(card.id);
      double spent = 0;
      for (var t in transactions.where((tx) => !tx.isDeleted)) {
        if (t.type == TransactionType.debit) spent += t.amount;
        if (t.type == TransactionType.credit) spent -= t.amount;
      }
      if (spent > 0) totalBill += spent;
    }
    return totalBill;
  });
});

final grandTotalAdvancePaidProvider = Provider<AsyncValue<double>>((ref) {
  final cardsAsync = ref.watch(cardsProvider);
  ref.watch(transactionBoxChangeProvider);

  return cardsAsync.whenData((cards) {
    final repo = ref.read(transactionRepositoryProvider);
    double totalAdvance = 0;

    for (var card in cards.where((c) => c.cardType == CardType.credit)) {
      final transactions = repo.getTransactionsForCard(card.id);
      double spent = 0;
      for (var t in transactions.where((tx) => !tx.isDeleted)) {
        if (t.type == TransactionType.debit) spent += t.amount;
        if (t.type == TransactionType.credit) spent -= t.amount;
      }
      if (spent < 0) totalAdvance += spent.abs();
    }
    return totalAdvance;
  });
});

final grandTotalPendingCashbackProvider = Provider<AsyncValue<double>>((ref) {
  final cardsAsync = ref.watch(cardsProvider);
  ref.watch(transactionBoxChangeProvider);

  return cardsAsync.whenData((cards) {
    final repo = ref.read(transactionRepositoryProvider);
    double total = 0;
    for (var card in cards.where((c) => c.cardType == CardType.credit)) {
      final transactions = repo.getTransactionsForCard(card.id);
      for (var t in transactions.where((tx) => !tx.isDeleted)) {
        if (t.cashbackAmount != null && t.isCashbackReceived != true) {
          total += t.cashbackAmount!;
        }
      }
    }
    return total;
  });
});

final debitCardsTotalSpentProvider = Provider<AsyncValue<double>>((ref) {
  final cardsAsync = ref.watch(cardsProvider);
  ref.watch(transactionBoxChangeProvider);

  return cardsAsync.whenData((cards) {
    final repo = ref.read(transactionRepositoryProvider);
    double total = 0;
    for (var card in cards.where((c) => c.cardType == CardType.debit)) {
      final transactions = repo.getTransactionsForCard(card.id);
      for (var t in transactions.where((tx) => !tx.isDeleted)) {
        if (t.type == TransactionType.debit) total += t.amount;
      }
    }
    return total;
  });
});

final debitCardsTotalCreditedProvider = Provider<AsyncValue<double>>((ref) {
  final cardsAsync = ref.watch(cardsProvider);
  ref.watch(transactionBoxChangeProvider);

  return cardsAsync.whenData((cards) {
    final repo = ref.read(transactionRepositoryProvider);
    double total = 0;
    for (var card in cards.where((c) => c.cardType == CardType.debit)) {
      final transactions = repo.getTransactionsForCard(card.id);
      for (var t in transactions.where((tx) => !tx.isDeleted)) {
        if (t.type == TransactionType.credit) total += t.amount;
      }
    }
    return total;
  });
});

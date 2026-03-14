import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/transaction_repository.dart';
import '../../domain/transaction_model.dart';
import '../../../cards/data/card_repository.dart';
import '../../../cards/presentation/card_stack_screen.dart';

final transactionBoxChangeProvider = StreamProvider<void>((ref) async* {
  yield null; // Emit initial event to trigger first fetch
  final repo = ref.watch(transactionRepositoryProvider);
  yield* repo.watchTransactions();
});

final transactionsProvider = FutureProvider.family<List<TransactionModel>, String>((ref, cardId) async {
  ref.watch(transactionBoxChangeProvider); // Rebuild on any transaction change
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getTransactionsForCard(cardId);
});

final allTransactionsProvider = FutureProvider<List<TransactionModel>>((ref) async {
  ref.watch(transactionBoxChangeProvider); // Rebuild on any transaction change
  final cards = await ref.watch(cardRepositoryProvider).getAllCards();
  final repo = ref.watch(transactionRepositoryProvider);
  
  List<TransactionModel> allTransactions = [];
  for (var card in cards) {
    allTransactions.addAll(repo.getTransactionsForCard(card.id));
  }
  return allTransactions;
});

final grandTotalDebitProvider = Provider<AsyncValue<double>>((ref) {
  final cardsAsync = ref.watch(cardsProvider);
  final transactionChange = ref.watch(transactionBoxChangeProvider);

  return cardsAsync.whenData((cards) {
    final repo = ref.read(transactionRepositoryProvider);
    double totalBill = 0;
    
    for (var card in cards) {
      final transactions = repo.getTransactionsForCard(card.id);
      double spent = 0;
      for (var t in transactions) {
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
  final transactionChange = ref.watch(transactionBoxChangeProvider);

  return cardsAsync.whenData((cards) {
    final repo = ref.read(transactionRepositoryProvider);
    double totalAdvance = 0;
    
    for (var card in cards) {
      final transactions = repo.getTransactionsForCard(card.id);
      double spent = 0;
      for (var t in transactions) {
        if (t.type == TransactionType.debit) spent += t.amount;
        if (t.type == TransactionType.credit) spent -= t.amount;
      }
      if (spent < 0) totalAdvance += spent.abs();
    }
    return totalAdvance;
  });
});

final grandTotalPendingCashbackProvider = Provider<AsyncValue<double>>((ref) {
  final transactionsAsync = ref.watch(allTransactionsProvider);
  
  return transactionsAsync.whenData((transactions) {
    double total = 0;
    for (var t in transactions) {
      if (t.cashbackAmount != null && t.isCashbackReceived != true) {
        total += t.cashbackAmount!;
      }
    }
    return total;
  });
});

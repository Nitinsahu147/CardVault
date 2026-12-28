import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/storage/hive_storage.dart';
import '../domain/ledger_models.dart';

final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  return LedgerRepository();
});

class LedgerRepository {
  Box<LedgerCustomerModel> get _customerBox =>
      Hive.box<LedgerCustomerModel>(HiveStorage.ledgerCustomerBoxName);

  Box<LedgerTransactionModel> get _transactionBox =>
      Hive.box<LedgerTransactionModel>(HiveStorage.ledgerTransactionBoxName);

  // Customers
  Future<void> addCustomer(LedgerCustomerModel customer) async {
    await _customerBox.put(customer.id, customer);
  }

  Future<void> updateCustomer(LedgerCustomerModel customer) async {
    await _customerBox.put(customer.id, customer);
  }

  Future<void> deleteCustomer(String customerId) async {
    final txKeysToDelete = _transactionBox.values
        .where((tx) => tx.customerId == customerId)
        .map((tx) => tx.id)
        .toList();
    await _transactionBox.deleteAll(txKeysToDelete);
    await _customerBox.delete(customerId);
  }

  List<LedgerCustomerModel> getAllCustomers() {
    return _customerBox.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  LedgerCustomerModel? getCustomer(String id) {
    return _customerBox.get(id);
  }

  Stream<BoxEvent> watchCustomers() {
    return _customerBox.watch();
  }

  // Transactions
  Future<void> addTransaction(LedgerTransactionModel tx) async {
    await _transactionBox.put(tx.id, tx);
  }

  Future<void> updateTransaction(LedgerTransactionModel tx) async {
    await _transactionBox.put(tx.id, tx);
  }

  Future<void> deleteTransaction(String id) async {
    await _transactionBox.delete(id);
  }

  List<LedgerTransactionModel> getTransactionsForCustomer(String customerId) {
    return _transactionBox.values
        .where((tx) => tx.customerId == customerId)
        .toList()
      ..sort((a, b) {
        final dateCmp = b.date.compareTo(a.date);
        if (dateCmp != 0) return dateCmp;
        return b.createdAt.compareTo(a.createdAt);
      });
  }

  List<LedgerTransactionModel> getAllTransactions() {
    return _transactionBox.values.toList();
  }

  Stream<BoxEvent> watchTransactions() {
    return _transactionBox.watch();
  }
}

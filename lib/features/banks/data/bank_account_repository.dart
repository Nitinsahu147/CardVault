import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/storage/hive_storage.dart';
import '../domain/bank_account_model.dart';

final bankAccountRepositoryProvider = Provider<BankAccountRepository>((ref) {
  return BankAccountRepository();
});

class BankAccountRepository {
  Box<BankAccountModel> get _box =>
      Hive.box<BankAccountModel>(HiveStorage.bankAccountBoxName);

  Future<void> addBankAccount(BankAccountModel account) async {
    await _box.put(account.id, account);
  }

  Future<void> updateBankAccount(BankAccountModel account) async {
    await _box.put(account.id, account);
  }

  Future<void> deleteBankAccount(String id) async {
    await _box.delete(id);
  }

  List<BankAccountModel> getAllBankAccounts() {
    return _box.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  BankAccountModel? getBankAccount(String id) {
    return _box.get(id);
  }

  Stream<BoxEvent> watchBankAccounts() {
    return _box.watch();
  }
}

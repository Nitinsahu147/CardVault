import 'package:hive_flutter/hive_flutter.dart';
import '../../features/banks/domain/bank_account_model.dart';
import '../../features/cards/domain/card_model.dart';
import '../../features/ledger/domain/ledger_models.dart';
import '../../features/transactions/domain/transaction_model.dart';
import 'secure_storage.dart';

class HiveStorage {
  static const String cardBoxName = 'cards_box';
  static const String transactionBoxName = 'transactions_box';
  static const String bankAccountBoxName = 'bank_accounts_box';
  static const String ledgerCustomerBoxName = 'ledger_customers_box';
  static const String ledgerTransactionBoxName = 'ledger_transactions_box';
  static const String settingsBoxName = 'settings_box';

  static Future<void> init() async {
    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(CardTypeAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(CardNetworkAdapter());
    if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(CardModelAdapter());
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(TransactionTypeAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(TransactionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(BankAccountModelAdapter());
    }
    if (!Hive.isAdapterRegistered(6)) {
      Hive.registerAdapter(LedgerCustomerModelAdapter());
    }
    if (!Hive.isAdapterRegistered(7)) {
      Hive.registerAdapter(LedgerTransactionTypeAdapter());
    }
    if (!Hive.isAdapterRegistered(8)) {
      Hive.registerAdapter(LedgerTransactionModelAdapter());
    }

    final encryptionKey = await SecureStorageService.getHiveEncryptionKey();
    final cipher = HiveAesCipher(encryptionKey);

    await Hive.openBox<CardModel>(cardBoxName, encryptionCipher: cipher);
    await Hive.openBox<TransactionModel>(
      transactionBoxName,
      encryptionCipher: cipher,
    );
    await Hive.openBox<BankAccountModel>(
      bankAccountBoxName,
      encryptionCipher: cipher,
    );
    await Hive.openBox<LedgerCustomerModel>(
      ledgerCustomerBoxName,
      encryptionCipher: cipher,
    );
    await Hive.openBox<LedgerTransactionModel>(
      ledgerTransactionBoxName,
      encryptionCipher: cipher,
    );

    // Settings might not need encryption, but good for privacy
    await Hive.openBox(settingsBoxName);
  }

  static Box<CardModel> get cardBox => Hive.box<CardModel>(cardBoxName);
  static Box<TransactionModel> get transactionBox =>
      Hive.box<TransactionModel>(transactionBoxName);
  static Box<BankAccountModel> get bankAccountBox =>
      Hive.box<BankAccountModel>(bankAccountBoxName);
  static Box<LedgerCustomerModel> get ledgerCustomerBox =>
      Hive.box<LedgerCustomerModel>(ledgerCustomerBoxName);
  static Box<LedgerTransactionModel> get ledgerTransactionBox =>
      Hive.box<LedgerTransactionModel>(ledgerTransactionBoxName);
  static Box get settingsBox => Hive.box(settingsBoxName);
}

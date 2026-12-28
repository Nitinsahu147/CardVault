import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:card_vault/core/cloud/e2ee_crypto.dart';
import 'package:card_vault/core/export/pdf_statement_service.dart';
import 'package:card_vault/core/utils/formatters.dart';
import 'package:card_vault/core/widgets/bank_logo.dart';
import 'package:card_vault/core/widgets/edit_history_sheet.dart';
import 'package:card_vault/features/banks/domain/bank_account_model.dart';
import 'package:card_vault/features/cards/domain/card_model.dart';
import 'package:card_vault/features/ledger/domain/ledger_models.dart';
import 'package:card_vault/features/ledger/presentation/providers/ledger_providers.dart';
import 'package:card_vault/features/transactions/domain/transaction_model.dart';

void main() {
  group('Multi-token search', () {
    test('matches name + bank in any order', () {
      final fields = ['AXIS', 'NITIN SAHU', 'Flipkart', '5334670031146646'];
      expect(AppFormatters.matchesMultiToken('nitin axis', fields), isTrue);
      expect(AppFormatters.matchesMultiToken('axis nitin', fields), isTrue);
      expect(AppFormatters.matchesMultiToken('nitin 6646', fields), isTrue);
      expect(AppFormatters.matchesMultiToken('nitin flipkart', fields), isTrue);
      expect(AppFormatters.matchesMultiToken('nitin hdfc', fields), isFalse);
      expect(AppFormatters.matchesMultiToken('   ', fields), isTrue);
    });
  });

  group('American Express & Indian Bank Logos', () {
    test('formats 15-digit Amex as 4-6-5 and 16-digit card as 4-4-4-4', () {
      final amex = CardModel(
        bankName: 'American Express',
        holderName: 'Nitin Sahu',
        cardNumber: '378282246310005',
        expiryDate: '12/29',
        cvv: '1234',
        cardType: CardType.credit,
        subCategory: 'Membership Rewards',
        colorIndex: 0,
      );
      expect(amex.isAmex, isTrue);
      expect(amex.formattedCardNumber, '3782 822463 10005');

      final visa = CardModel(
        bankName: 'Axis',
        holderName: 'Nitin Sahu',
        cardNumber: '5334670031146646',
        expiryDate: '04/28',
        cvv: '484',
        cardType: CardType.credit,
        subCategory: 'Flipkart',
        colorIndex: 0,
      );
      expect(visa.isAmex, isFalse);
      expect(visa.formattedCardNumber, '5334 6700 3114 6646');
    });

    test('resolves major Indian bank logos to real bundled PNG assets', () {
      expect(BankLogo.resolve('HDFC Bank').key, 'hdfc');
      expect(BankLogo.resolve('HDFC Bank').assetPath, 'assets/bank_logos/hdfc.png');
      expect(BankLogo.resolve('State Bank of India').key, 'sbin');
      expect(BankLogo.resolve('SBI').key, 'sbin');
      expect(BankLogo.resolve('ICICI').key, 'icic');
      expect(BankLogo.resolve('Axis').key, 'utib');
      expect(BankLogo.resolve('Kotak Mahindra').key, 'kkbk');
      expect(BankLogo.resolve('American Express').key, 'amex');
      expect(BankLogo.resolve('Bank of Baroda').key, 'barb');
      expect(BankLogo.resolve('PNB').key, 'punb');
      expect(BankLogo.resolve('Yes Bank').key, 'yesb');
      expect(BankLogo.resolve('HSBC').key, 'hsbc');
      expect(BankLogo.resolve('IDFC First Bank').key, 'idfb');
      expect(BankLogo.resolve('RBL Bank').key, 'ratn');
      expect(BankLogo.resolve('Slice').key, 'nesf');
      expect(BankLogo.resolve('Paytm').key, 'pytm');
    });
  });

  group('PDF StatementPeriod filtering', () {
    test('includes dates within range and detects dates before start', () {
      final period = StatementPeriod(
        label: 'Dec 2026',
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31),
      );
      expect(period.isBeforeStart(DateTime(2026, 11, 30)), isTrue);
      expect(period.includes(DateTime(2026, 11, 30)), isFalse);
      expect(period.includes(DateTime(2026, 12, 1)), isTrue);
      expect(period.includes(DateTime(2026, 12, 15, 23, 59)), isTrue);
      expect(period.includes(DateTime(2026, 12, 31)), isTrue);
      expect(period.includes(DateTime(2027, 1, 1)), isFalse);

      const allTime = StatementPeriod(label: 'All Time');
      expect(allTime.isBeforeStart(DateTime(2000, 1, 1)), isFalse);
      expect(allTime.includes(DateTime(2000, 1, 1)), isTrue);
    });
  });

  group('Ledger balance calculations', () {
    test('calculates due, advance, and settled states accurately', () {
      final customer = LedgerCustomerModel(name: 'Rahul');

      final dueSummary = CustomerLedgerSummary(
        customer: customer,
        totalGave: 5000,
        totalGot: 3200,
        transactionCount: 2,
      );
      expect(dueSummary.netBalance, 1800);
      expect(dueSummary.isDue, isTrue);
      expect(dueSummary.isAdvance, isFalse);
      expect(dueSummary.isSettled, isFalse);

      final advSummary = CustomerLedgerSummary(
        customer: customer,
        totalGave: 2000,
        totalGot: 3500,
        transactionCount: 2,
      );
      expect(advSummary.netBalance, -1500);
      expect(advSummary.isDue, isFalse);
      expect(advSummary.isAdvance, isTrue);
      expect(advSummary.isSettled, isFalse);

      final settledSummary = CustomerLedgerSummary(
        customer: customer,
        totalGave: 1200,
        totalGot: 1200,
        transactionCount: 2,
      );
      expect(settledSummary.netBalance, 0);
      expect(settledSummary.isSettled, isTrue);
    });

    test('computes chronological running balances and returns newest first', () {
      final t1 = LedgerTransactionModel(
        id: '1',
        customerId: 'c1',
        amount: 1000,
        type: LedgerTransactionType.gave,
        note: 'First gave',
        date: DateTime(2026, 12, 1),
        createdAt: DateTime(2026, 12, 1, 9, 0),
      );
      final t2 = LedgerTransactionModel(
        id: '2',
        customerId: 'c1',
        amount: 1500,
        type: LedgerTransactionType.got,
        note: 'Got advance',
        date: DateTime(2026, 12, 2),
        createdAt: DateTime(2026, 12, 2, 10, 0),
      );
      final t3 = LedgerTransactionModel(
        id: '3',
        customerId: 'c1',
        amount: 800,
        type: LedgerTransactionType.gave,
        note: 'Second gave',
        date: DateTime(2026, 12, 3),
        createdAt: DateTime(2026, 12, 3, 11, 0),
      );

      final result = computeRunningBalances([t3, t2, t1]);
      expect(result.map((e) => e.tx.id).toList(), ['3', '2', '1']);
      expect(result[0].runningBalance, 300);
      expect(result[1].runningBalance, -500);
      expect(result[2].runningBalance, 1000);
    });

    test('skips soft-deleted entries in running balance calculations', () {
      final t1 = LedgerTransactionModel(
        id: '1',
        customerId: 'c1',
        amount: 1000,
        type: LedgerTransactionType.gave,
        note: 'Active gave',
        date: DateTime(2026, 12, 1),
      );
      final t2 = LedgerTransactionModel(
        id: '2',
        customerId: 'c1',
        amount: 500,
        type: LedgerTransactionType.gave,
        note: 'Deleted gave',
        date: DateTime(2026, 12, 2),
        isDeleted: true,
        deletedAt: DateTime(2026, 12, 2, 12, 0),
      );
      final result = computeRunningBalances([t2, t1]);
      expect(result.length, 2); // Deleted entry stays visible
      expect(result[0].tx.isDeleted, isTrue);
      expect(result[0].runningBalance, 1000); // Excluded from math!
      expect(result[1].runningBalance, 1000);
    });
  });

  group('Zero-knowledge E2EE crypto (PBKDF2 + AES-256-GCM)', () {
    test('encrypts and decrypts payload with correct password', () {
      const secret = '{"cards":[{"bank":"Axis"}],"ledger":[{"note":"Test"}]}';
      final envelope = E2eeCrypto.encryptJson(
        secret,
        'SuperSecret@123',
        iterations: 1000, // Fast iteration count for unit test
      );
      expect(envelope.contains('Axis'), isFalse);
      final decrypted = E2eeCrypto.decryptJson(envelope, 'SuperSecret@123');
      expect(decrypted, secret);
    });

    test('rejects wrong password and tampered ciphertext', () {
      const secret = '{"cvv":"999"}';
      final envelope = E2eeCrypto.encryptJson(
        secret,
        'CorrectPass1!',
        iterations: 1000,
      );
      expect(
        () => E2eeCrypto.decryptJson(envelope, 'WrongPass!'),
        throwsFormatException,
      );
      final tampered = envelope.replaceFirst('cipher":"', 'cipher":"AA');
      expect(
        () => E2eeCrypto.decryptJson(tampered, 'CorrectPass1!'),
        throwsA(anything),
      );
    });

    test('appends and counts edit history snapshots', () {
      final t = TransactionModel(
        cardId: 'card1',
        amount: 500,
        date: DateTime(2026, 12, 28),
        note: 'Old note',
        type: TransactionType.debit,
      );
      final h1 = appendEditHistory(
        null,
        t.toHistorySnapshot(editedAt: DateTime(2026, 12, 28, 11, 0)),
      );
      expect(countEditHistory(h1), 1);
      final h2 = appendEditHistory(
        h1,
        t.toHistorySnapshot(editedAt: DateTime(2026, 12, 28, 12, 0)),
      );
      expect(countEditHistory(h2), 2);
    });
  });

  group('Hive adapter round-trip', () {
    late Directory tempDir;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('cardvault_hive_test_');
      Hive.init(tempDir.path);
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
    });

    tearDownAll(() async {
      await Hive.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('persists and reads BankAccountModel', () async {
      final box = await Hive.openBox<BankAccountModel>('test_banks');
      final original = BankAccountModel(
        id: 'b1',
        bankName: 'HDFC',
        holderName: 'Nitin Sahu',
        accountNumber: '123456789012',
        ifscCode: 'HDFC0001234',
        netBankingId: 'user123',
        netBankingPassword: 'secret!@#',
        branchName: 'Main Branch',
        notes: 'Primary savings',
        colorIndex: 2,
        createdAt: DateTime(2026, 12, 28, 9, 30),
      );
      await box.put(original.id, original);
      await box.close();

      final reopened = await Hive.openBox<BankAccountModel>('test_banks');
      final read = reopened.get('b1')!;
      expect(read.bankName, 'HDFC');
      expect(read.holderName, 'Nitin Sahu');
      expect(read.accountNumber, '123456789012');
      expect(read.ifscCode, 'HDFC0001234');
      expect(read.netBankingPassword, 'secret!@#');
      await reopened.close();
    });

    test('persists and reads LedgerTransactionModel with earnedAmount',
        () async {
      final cBox = await Hive.openBox<LedgerCustomerModel>('test_customers');
      final tBox = await Hive.openBox<LedgerTransactionModel>('test_txs');

      final c = LedgerCustomerModel(
        id: 'c1',
        name: 'Amit Verma',
        createdAt: DateTime(2026, 12, 28),
      );
      final tx = LedgerTransactionModel(
        id: 'tx1',
        customerId: 'c1',
        amount: 2500.50,
        type: LedgerTransactionType.gave,
        note: 'Order payment',
        date: DateTime(2026, 12, 28),
        createdAt: DateTime(2026, 12, 28, 10, 15),
        earnedAmount: 350.0,
      );
      await cBox.put(c.id, c);
      await tBox.put(tx.id, tx);
      await cBox.close();
      await tBox.close();

      final tReopened =
          await Hive.openBox<LedgerTransactionModel>('test_txs');
      final readTx = tReopened.get('tx1')!;
      expect(readTx.earnedAmount, 350.0);
      expect(readTx.createdAt, DateTime(2026, 12, 28, 10, 15));
      await tReopened.close();
    });
  });
}

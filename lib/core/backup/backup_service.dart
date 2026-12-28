import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:card_vault/core/storage/hive_storage.dart';
import 'package:card_vault/features/banks/domain/bank_account_model.dart';
import 'package:card_vault/features/cards/domain/card_model.dart';
import 'package:card_vault/features/ledger/domain/ledger_models.dart';
import 'package:card_vault/features/transactions/domain/transaction_model.dart';

class BackupService {
  static const _backupExtension = 'cvbackup';

  /// Builds a structured map of all local Hive boxes.
  /// Shared by both manual `.cvbackup` export and E2EE Google Drive auto-backup.
  static Map<String, dynamic> buildBackupPayload({
    bool includeSensitiveSecrets = true,
  }) {
    final cardsJson = HiveStorage.cardBox.values.map((card) {
      return {
        'id': card.id,
        'bankName': card.bankName,
        'holderName': card.holderName,
        'cardNumber': card.cardNumber,
        'expiryDate': card.expiryDate,
        'cvv': includeSensitiveSecrets ? card.cvv : '',
        'cardType': card.cardType.index,
        'subCategory': card.subCategory,
        'creditLimit': card.creditLimit,
        'colorIndex': card.colorIndex,
        'usageCount': card.usageCount,
        'createdAt': card.createdAt.toIso8601String(),
        'offersCashback': card.offersCashback,
      };
    }).toList();

    final transactionsJson = HiveStorage.transactionBox.values.map((tx) {
      return {
        'id': tx.id,
        'cardId': tx.cardId,
        'amount': tx.amount,
        'date': tx.date.toIso8601String(),
        'note': tx.note,
        'type': tx.type.index,
        'cashbackAmount': tx.cashbackAmount,
        'isCashbackReceived': tx.isCashbackReceived,
        'isDeleted': tx.isDeleted,
        'deletedAt': tx.deletedAt?.toIso8601String(),
        'editHistoryJson': tx.editHistoryJson,
      };
    }).toList();

    final bankAccountsJson = HiveStorage.bankAccountBox.values.map((bank) {
      return {
        'id': bank.id,
        'bankName': bank.bankName,
        'holderName': bank.holderName,
        'accountNumber': bank.accountNumber,
        'ifscCode': bank.ifscCode,
        'netBankingId': bank.netBankingId,
        'netBankingPassword':
            includeSensitiveSecrets ? bank.netBankingPassword : '',
        'branchName': bank.branchName,
        'notes': bank.notes,
        'colorIndex': bank.colorIndex,
        'createdAt': bank.createdAt.toIso8601String(),
      };
    }).toList();

    final ledgerCustomersJson =
        HiveStorage.ledgerCustomerBox.values.map((customer) {
      return {
        'id': customer.id,
        'name': customer.name,
        'phone': customer.phone,
        'note': customer.note,
        'createdAt': customer.createdAt.toIso8601String(),
      };
    }).toList();

    final ledgerTransactionsJson =
        HiveStorage.ledgerTransactionBox.values.map((tx) {
      return {
        'id': tx.id,
        'customerId': tx.customerId,
        'amount': tx.amount,
        'type': tx.type.index,
        'note': tx.note,
        'date': tx.date.toIso8601String(),
        'createdAt': tx.createdAt.toIso8601String(),
        'earnedAmount': tx.earnedAmount,
        'isDeleted': tx.isDeleted,
        'deletedAt': tx.deletedAt?.toIso8601String(),
        'editHistoryJson': tx.editHistoryJson,
      };
    }).toList();

    return {
      'version': 3,
      'timestamp': DateTime.now().toIso8601String(),
      'cards': cardsJson,
      'transactions': transactionsJson,
      'bankAccounts': bankAccountsJson,
      'ledgerCustomers': ledgerCustomersJson,
      'ledgerTransactions': ledgerTransactionsJson,
    };
  }

  /// Restores data from a decoded backup map (supports v1, v2, and v3).
  static Future<int> restoreFromMap(Map<String, dynamic> data) async {
    final version = data['version'];
    if (version != 1 && version != 2 && version != 3) {
      throw 'Unsupported backup version: $version';
    }

    final cardBox = HiveStorage.cardBox;
    final transactionBox = HiveStorage.transactionBox;

    await cardBox.clear();
    await transactionBox.clear();

    final List cards = data['cards'] ?? [];
    for (var c in cards) {
      final card = CardModel(
        id: c['id'],
        bankName: c['bankName'],
        holderName: c['holderName'],
        cardNumber: c['cardNumber'],
        expiryDate: c['expiryDate'],
        cvv: c['cvv'] ?? '',
        cardType: CardType.values[c['cardType']],
        subCategory: c['subCategory'] ?? 'Other',
        creditLimit: (c['creditLimit'] as num?)?.toDouble(),
        colorIndex: c['colorIndex'] ?? 0,
        usageCount: c['usageCount'] ?? 0,
        createdAt: c['createdAt'] != null
            ? DateTime.tryParse(c['createdAt'])
            : null,
        offersCashback: c['offersCashback'] ?? false,
      );
      await cardBox.put(card.id, card);
    }

    final List transactions = data['transactions'] ?? [];
    for (var t in transactions) {
      final tx = TransactionModel(
        id: t['id'],
        cardId: t['cardId'],
        amount: (t['amount'] as num).toDouble(),
        date: DateTime.parse(t['date']),
        note: t['note'] ?? '',
        type: TransactionType.values[t['type']],
        cashbackAmount: (t['cashbackAmount'] as num?)?.toDouble(),
        isCashbackReceived: t['isCashbackReceived'],
        isDeleted: (t['isDeleted'] as bool?) ?? false,
        deletedAt: t['deletedAt'] != null
            ? DateTime.tryParse(t['deletedAt'])
            : null,
        editHistoryJson: t['editHistoryJson'] as String?,
      );
      await transactionBox.put(tx.id, tx);
    }

    if (version >= 2) {
      final bankAccountBox = HiveStorage.bankAccountBox;
      final ledgerCustomerBox = HiveStorage.ledgerCustomerBox;
      final ledgerTransactionBox = HiveStorage.ledgerTransactionBox;

      if (data.containsKey('bankAccounts')) {
        await bankAccountBox.clear();
        final List banks = data['bankAccounts'] ?? [];
        for (var b in banks) {
          final bank = BankAccountModel(
            id: b['id'],
            bankName: b['bankName'] ?? '',
            holderName: b['holderName'] ?? '',
            accountNumber: b['accountNumber'] ?? '',
            ifscCode: b['ifscCode'] ?? '',
            netBankingId: b['netBankingId'] ?? '',
            netBankingPassword: b['netBankingPassword'] ?? '',
            branchName: b['branchName'],
            notes: b['notes'],
            colorIndex: b['colorIndex'] ?? 0,
            createdAt: b['createdAt'] != null
                ? DateTime.tryParse(b['createdAt'])
                : null,
          );
          await bankAccountBox.put(bank.id, bank);
        }
      }

      if (data.containsKey('ledgerCustomers')) {
        await ledgerCustomerBox.clear();
        final List customers = data['ledgerCustomers'] ?? [];
        for (var c in customers) {
          final customer = LedgerCustomerModel(
            id: c['id'],
            name: c['name'] ?? '',
            phone: c['phone'],
            note: c['note'],
            createdAt: c['createdAt'] != null
                ? DateTime.tryParse(c['createdAt'])
                : null,
          );
          await ledgerCustomerBox.put(customer.id, customer);
        }
      }

      if (data.containsKey('ledgerTransactions')) {
        await ledgerTransactionBox.clear();
        final List ledgerTxs = data['ledgerTransactions'] ?? [];
        for (var t in ledgerTxs) {
          final tx = LedgerTransactionModel(
            id: t['id'],
            customerId: t['customerId'] ?? '',
            amount: (t['amount'] as num).toDouble(),
            type: LedgerTransactionType.values[t['type'] ?? 0],
            note: t['note'] ?? '',
            date: DateTime.parse(t['date']),
            createdAt: t['createdAt'] != null
                ? DateTime.tryParse(t['createdAt'])
                : null,
            earnedAmount: (t['earnedAmount'] as num?)?.toDouble(),
            isDeleted: (t['isDeleted'] as bool?) ?? false,
            deletedAt: t['deletedAt'] != null
                ? DateTime.tryParse(t['deletedAt'])
                : null,
            editHistoryJson: t['editHistoryJson'] as String?,
          );
          await ledgerTransactionBox.put(tx.id, tx);
        }
      }
    }

    return version as int;
  }

  // --- Manual Export Data ---
  static Future<void> exportData(BuildContext context, String password) async {
    try {
      final fullData = buildBackupPayload(includeSensitiveSecrets: true);
      final jsonString = jsonEncode(fullData);

      final key = encrypt.Key.fromUtf8(password.padRight(32).substring(0, 32));
      final iv = encrypt.IV.fromLength(16);
      final encrypter = encrypt.Encrypter(encrypt.AES(key));

      final encrypted = encrypter.encrypt(jsonString, iv: iv);
      final encryptedData = '${iv.base64}:${encrypted.base64}';

      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/backup_${DateTime.now().millisecondsSinceEpoch}.$_backupExtension',
      );
      await file.writeAsString(encryptedData);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'VaultX Backup',
        ),
      );

      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1E1E1E),
            title: const Text(
              'Backup Successful',
              style: TextStyle(color: Colors.white),
            ),
            content: const Text(
              'Backup successful! Includes Cards, Bank Details, Ledger, Earnings & Edit History. Please remember the password for restore.',
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export Failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // --- Manual Import Data ---
  static Future<void> importData(BuildContext context, String password) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result == null || result.files.single.path == null) {
        return;
      }

      final file = File(result.files.single.path!);
      if (!await file.exists()) {
        throw 'File not found at path: ${result.files.single.path}';
      }

      final encryptedContent = await file.readAsString();

      final parts = encryptedContent.split(':');
      if (parts.length != 2) throw 'Invalid backup file format';

      final iv = encrypt.IV.fromBase64(parts[0]);
      final encryptedData = parts[1];

      final key = encrypt.Key.fromUtf8(password.padRight(32).substring(0, 32));
      final encrypter = encrypt.Encrypter(encrypt.AES(key));

      final decrypted = encrypter.decrypt64(encryptedData, iv: iv);
      final data = jsonDecode(decrypted) as Map<String, dynamic>;

      final version = await restoreFromMap(data);

      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1E1E1E),
            title: const Text(
              'Restore Successful',
              style: TextStyle(color: Colors.white),
            ),
            content: Text(
              version == 1
                  ? 'Cards and transactions restored from v1 backup! Your bank details and ledger were kept untouched.'
                  : 'All data restored successfully! Please restart the app if any screen does not refresh automatically.',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restore Failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

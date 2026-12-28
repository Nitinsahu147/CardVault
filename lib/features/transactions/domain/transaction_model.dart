import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'transaction_model.g.dart';

@HiveType(typeId: 3)
enum TransactionType {
  @HiveField(0)
  debit,
  @HiveField(1)
  credit,
}

@HiveType(typeId: 4)
class TransactionModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String cardId;

  @HiveField(2)
  final double amount;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final String note;

  @HiveField(5)
  final TransactionType type;

  @HiveField(6)
  final double? cashbackAmount;

  @HiveField(7)
  final bool? isCashbackReceived;

  @HiveField(8, defaultValue: false)
  final bool isDeleted;

  @HiveField(9)
  final DateTime? deletedAt;

  @HiveField(10)
  final String? editHistoryJson;

  TransactionModel({
    String? id,
    required this.cardId,
    required this.amount,
    required this.date,
    required this.note,
    required this.type,
    this.cashbackAmount,
    this.isCashbackReceived,
    this.isDeleted = false,
    this.deletedAt,
    this.editHistoryJson,
  }) : id = id ?? const Uuid().v4();

  bool get wasEdited => editHistoryJson != null && editHistoryJson!.isNotEmpty;

  Map<String, dynamic> toHistorySnapshot({DateTime? editedAt}) {
    return {
      if (editedAt != null) 'editedAt': editedAt.toIso8601String(),
      'amount': amount,
      'note': note,
      'type': type == TransactionType.credit ? 'Credit' : 'Debit',
      'date': date.toIso8601String(),
      'cashbackAmount': cashbackAmount,
    };
  }
}

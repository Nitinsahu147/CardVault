import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class LedgerCustomerModel extends HiveObject {
  final String id;
  final String name;
  final String? phone;
  final String? note;
  final DateTime createdAt;

  LedgerCustomerModel({
    String? id,
    required this.name,
    this.phone,
    this.note,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  LedgerCustomerModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? note,
    DateTime? createdAt,
  }) {
    return LedgerCustomerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

enum LedgerTransactionType {
  /// You gave money/credit to customer (customer owes you -> increases Due)
  gave,

  /// You received money from customer (reduces Due / increases Advance)
  got,
}

class LedgerTransactionModel extends HiveObject {
  final String id;
  final String customerId;
  final double amount;
  final LedgerTransactionType type;
  final String note;
  final DateTime date;
  final DateTime createdAt;
  final double? earnedAmount;
  final bool isDeleted;
  final DateTime? deletedAt;
  final String? editHistoryJson;

  LedgerTransactionModel({
    String? id,
    required this.customerId,
    required this.amount,
    required this.type,
    required this.note,
    required this.date,
    DateTime? createdAt,
    this.earnedAmount,
    this.isDeleted = false,
    this.deletedAt,
    this.editHistoryJson,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  bool get wasEdited => editHistoryJson != null && editHistoryJson!.isNotEmpty;

  Map<String, dynamic> toHistorySnapshot({DateTime? editedAt}) {
    return {
      if (editedAt != null) 'editedAt': editedAt.toIso8601String(),
      'amount': amount,
      'note': note,
      'type': type == LedgerTransactionType.gave ? 'You Gave' : 'You Got',
      'date': date.toIso8601String(),
      'earnedAmount': earnedAmount,
    };
  }

  LedgerTransactionModel copyWith({
    String? id,
    String? customerId,
    double? amount,
    LedgerTransactionType? type,
    String? note,
    DateTime? date,
    DateTime? createdAt,
    double? earnedAmount,
    bool? isDeleted,
    DateTime? deletedAt,
    String? editHistoryJson,
  }) {
    return LedgerTransactionModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      note: note ?? this.note,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      earnedAmount: earnedAmount ?? this.earnedAmount,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      editHistoryJson: editHistoryJson ?? this.editHistoryJson,
    );
  }
}

class LedgerCustomerModelAdapter extends TypeAdapter<LedgerCustomerModel> {
  @override
  final int typeId = 6;

  @override
  LedgerCustomerModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LedgerCustomerModel(
      id: fields[0] as String?,
      name: (fields[1] as String?) ?? '',
      phone: fields[2] as String?,
      note: fields[3] as String?,
      createdAt: fields[4] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, LedgerCustomerModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.phone)
      ..writeByte(3)
      ..write(obj.note)
      ..writeByte(4)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LedgerCustomerModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class LedgerTransactionTypeAdapter extends TypeAdapter<LedgerTransactionType> {
  @override
  final int typeId = 7;

  @override
  LedgerTransactionType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return LedgerTransactionType.gave;
      case 1:
        return LedgerTransactionType.got;
      default:
        return LedgerTransactionType.gave;
    }
  }

  @override
  void write(BinaryWriter writer, LedgerTransactionType obj) {
    switch (obj) {
      case LedgerTransactionType.gave:
        writer.writeByte(0);
        break;
      case LedgerTransactionType.got:
        writer.writeByte(1);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LedgerTransactionTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class LedgerTransactionModelAdapter extends TypeAdapter<LedgerTransactionModel> {
  @override
  final int typeId = 8;

  @override
  LedgerTransactionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LedgerTransactionModel(
      id: fields[0] as String?,
      customerId: (fields[1] as String?) ?? '',
      amount: (fields[2] as double?) ?? 0.0,
      type: (fields[3] as LedgerTransactionType?) ?? LedgerTransactionType.gave,
      note: (fields[4] as String?) ?? '',
      date: (fields[5] as DateTime?) ?? DateTime.now(),
      createdAt: fields[6] as DateTime?,
      earnedAmount: (fields[7] as num?)?.toDouble(),
      isDeleted: fields[8] == null ? false : fields[8] as bool,
      deletedAt: fields[9] as DateTime?,
      editHistoryJson: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, LedgerTransactionModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.customerId)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.type)
      ..writeByte(4)
      ..write(obj.note)
      ..writeByte(5)
      ..write(obj.date)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.earnedAmount)
      ..writeByte(8)
      ..write(obj.isDeleted)
      ..writeByte(9)
      ..write(obj.deletedAt)
      ..writeByte(10)
      ..write(obj.editHistoryJson);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LedgerTransactionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

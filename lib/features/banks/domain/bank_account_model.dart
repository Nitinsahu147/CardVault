import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class BankAccountModel extends HiveObject {
  final String id;
  final String bankName;
  final String holderName;
  final String accountNumber;
  final String ifscCode;
  final String netBankingId;
  final String netBankingPassword;
  final String? branchName;
  final String? notes;
  final int colorIndex;
  final DateTime createdAt;

  BankAccountModel({
    String? id,
    required this.bankName,
    required this.holderName,
    required this.accountNumber,
    required this.ifscCode,
    this.netBankingId = '',
    this.netBankingPassword = '',
    this.branchName,
    this.notes,
    this.colorIndex = 0,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  BankAccountModel copyWith({
    String? id,
    String? bankName,
    String? holderName,
    String? accountNumber,
    String? ifscCode,
    String? netBankingId,
    String? netBankingPassword,
    String? branchName,
    String? notes,
    int? colorIndex,
    DateTime? createdAt,
  }) {
    return BankAccountModel(
      id: id ?? this.id,
      bankName: bankName ?? this.bankName,
      holderName: holderName ?? this.holderName,
      accountNumber: accountNumber ?? this.accountNumber,
      ifscCode: ifscCode ?? this.ifscCode,
      netBankingId: netBankingId ?? this.netBankingId,
      netBankingPassword: netBankingPassword ?? this.netBankingPassword,
      branchName: branchName ?? this.branchName,
      notes: notes ?? this.notes,
      colorIndex: colorIndex ?? this.colorIndex,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class BankAccountModelAdapter extends TypeAdapter<BankAccountModel> {
  @override
  final int typeId = 5;

  @override
  BankAccountModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BankAccountModel(
      id: fields[0] as String?,
      bankName: (fields[1] as String?) ?? '',
      holderName: (fields[2] as String?) ?? '',
      accountNumber: (fields[3] as String?) ?? '',
      ifscCode: (fields[4] as String?) ?? '',
      netBankingId: (fields[5] as String?) ?? '',
      netBankingPassword: (fields[6] as String?) ?? '',
      branchName: fields[7] as String?,
      notes: fields[8] as String?,
      colorIndex: (fields[9] as int?) ?? 0,
      createdAt: fields[10] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, BankAccountModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.bankName)
      ..writeByte(2)
      ..write(obj.holderName)
      ..writeByte(3)
      ..write(obj.accountNumber)
      ..writeByte(4)
      ..write(obj.ifscCode)
      ..writeByte(5)
      ..write(obj.netBankingId)
      ..writeByte(6)
      ..write(obj.netBankingPassword)
      ..writeByte(7)
      ..write(obj.branchName)
      ..writeByte(8)
      ..write(obj.notes)
      ..writeByte(9)
      ..write(obj.colorIndex)
      ..writeByte(10)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BankAccountModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

import 'package:flutter/material.dart';
import 'transaction_type.dart';

/// Represents a single expense, income, or inter-account transfer entry with space binding and creator audit trail.
class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.ledgerId,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.accountId,
    this.toAccountId,
    required this.dateTime,
    required this.creatorId,
    required this.creatorName,
    required this.creatorRoleName,
    required this.creatorAvatarColorValue,
  });

  final String id;
  final String ledgerId;
  final String title;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String accountId;
  final String? toAccountId;
  final DateTime dateTime;
  final String creatorId;
  final String creatorName;
  final String creatorRoleName;
  final int creatorAvatarColorValue;

  Color get creatorAvatarColor => Color(creatorAvatarColorValue);

  String get creatorBadgeLabel => '$creatorRoleName-$creatorName';

  TransactionModel copyWith({
    String? id,
    String? ledgerId,
    String? title,
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? accountId,
    String? toAccountId,
    bool clearToAccountId = false,
    DateTime? dateTime,
    String? creatorId,
    String? creatorName,
    String? creatorRoleName,
    int? creatorAvatarColorValue,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      ledgerId: ledgerId ?? this.ledgerId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      toAccountId: clearToAccountId ? null : (toAccountId ?? this.toAccountId),
      dateTime: dateTime ?? this.dateTime,
      creatorId: creatorId ?? this.creatorId,
      creatorName: creatorName ?? this.creatorName,
      creatorRoleName: creatorRoleName ?? this.creatorRoleName,
      creatorAvatarColorValue:
          creatorAvatarColorValue ?? this.creatorAvatarColorValue,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'ledgerId': ledgerId,
        'title': title,
        'amount': amount,
        'type': type.name,
        'categoryId': categoryId,
        'accountId': accountId,
        'toAccountId': toAccountId,
        'dateTime': dateTime.toIso8601String(),
        'creatorId': creatorId,
        'creatorName': creatorName,
        'creatorRoleName': creatorRoleName,
        'creatorAvatarColorValue': creatorAvatarColorValue,
      };

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      ledgerId: json['ledgerId'] as String? ?? 'space_family',
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: TransactionType.values.byName(json['type'] as String),
      categoryId: json['categoryId'] as String,
      accountId: json['accountId'] as String,
      toAccountId: json['toAccountId'] as String?,
      dateTime: DateTime.parse(json['dateTime'] as String),
      creatorId: json['creatorId'] as String? ?? 'mem_mom',
      creatorName: json['creatorName'] as String? ?? '妈妈',
      creatorRoleName: json['creatorRoleName'] as String? ?? '家庭总管',
      creatorAvatarColorValue:
          json['creatorAvatarColorValue'] as int? ?? 0xFF3E6846,
    );
  }
}

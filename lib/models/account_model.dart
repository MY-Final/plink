import 'package:flutter/material.dart';
import 'category_model.dart';

/// Represents a payment/asset account strictly bound to a LedgerSpace.
class AccountModel {
  const AccountModel({
    required this.id,
    required this.ledgerId,
    required this.name,
    required this.subtitle,
    required this.balance,
    required this.iconKey,
    required this.containerColorValue,
    required this.iconColorValue,
  });

  final String id;
  final String ledgerId;
  final String name;
  final String subtitle;
  final double balance;
  final String iconKey;
  final int containerColorValue;
  final int iconColorValue;

  IconData get icon => LucideIconRegistry.resolve(iconKey);
  Color get containerColor => Color(containerColorValue);
  Color get iconColor => Color(iconColorValue);

  AccountModel copyWith({
    String? id,
    String? ledgerId,
    String? name,
    String? subtitle,
    double? balance,
    String? iconKey,
    int? containerColorValue,
    int? iconColorValue,
  }) {
    return AccountModel(
      id: id ?? this.id,
      ledgerId: ledgerId ?? this.ledgerId,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      balance: balance ?? this.balance,
      iconKey: iconKey ?? this.iconKey,
      containerColorValue: containerColorValue ?? this.containerColorValue,
      iconColorValue: iconColorValue ?? this.iconColorValue,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'ledgerId': ledgerId,
        'name': name,
        'subtitle': subtitle,
        'balance': balance,
        'iconKey': iconKey,
        'containerColorValue': containerColorValue,
        'iconColorValue': iconColorValue,
      };

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      id: json['id'] as String,
      ledgerId: json['ledgerId'] as String? ?? 'space_family',
      name: json['name'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      balance: (json['balance'] as num).toDouble(),
      iconKey: json['iconKey'] as String? ?? 'wallet',
      containerColorValue: json['containerColorValue'] as int? ?? 0xFFDDF0FF,
      iconColorValue: json['iconColorValue'] as int? ?? 0xFF00639B,
    );
  }
}

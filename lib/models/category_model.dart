import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'transaction_type.dart';

/// Metadata entry for a selectable Lucide icon in the custom category picker.
class LucideIconOption {
  const LucideIconOption({
    required this.key,
    required this.label,
    required this.keywords,
  });

  final String key;
  final String label;
  final String keywords;
}

/// String-keyed Lucide icon registry for persistence-ready serialization.
class LucideIconRegistry {
  LucideIconRegistry._();

  static const Map<String, IconData> iconMap = <String, IconData>{
    'utensils': LucideIcons.utensils,
    'coffee': LucideIcons.coffee,
    'cupSoda': LucideIcons.cupSoda,
    'pizza': LucideIcons.pizza,
    'bus': LucideIcons.bus,
    'car': LucideIcons.car,
    'trainFront': LucideIcons.trainFront,
    'plane': LucideIcons.plane,
    'shoppingBag': LucideIcons.shoppingBag,
    'shoppingCart': LucideIcons.shoppingCart,
    'shirt': LucideIcons.shirt,
    'clapperboard': LucideIcons.clapperboard,
    'gamepad2': LucideIcons.gamepad2,
    'music': LucideIcons.music,
    'camera': LucideIcons.camera,
    'cat': LucideIcons.cat,
    'dog': LucideIcons.dog,
    'home': LucideIcons.home,
    'smartphone': LucideIcons.smartphone,
    'wifi': LucideIcons.wifi,
    'zap': LucideIcons.zap,
    'dumbbell': LucideIcons.dumbbell,
    'heartPulse': LucideIcons.heartPulse,
    'stethoscope': LucideIcons.stethoscope,
    'bookOpen': LucideIcons.bookOpen,
    'graduationCap': LucideIcons.graduationCap,
    'briefcase': LucideIcons.briefcase,
    'trendingUp': LucideIcons.trendingUp,
    'gift': LucideIcons.gift,
    'wallet': LucideIcons.wallet,
    'banknote': LucideIcons.banknote,
    'coins': LucideIcons.coins,
    'piggyBank': LucideIcons.piggyBank,
    'creditCard': LucideIcons.creditCard,
    'landmark': LucideIcons.landmark,
    'wrench': LucideIcons.wrench,
    'arrowLeftRight': LucideIcons.arrowLeftRight,
    'user': LucideIcons.user,
    'users': LucideIcons.users,
  };

  /// Curated lifestyle & finance icons shown in the custom category dialog.
  static const List<LucideIconOption> pickerOptions = <LucideIconOption>[
    LucideIconOption(key: 'coffee', label: '咖啡', keywords: 'coffee 咖啡 饮品 下午茶'),
    LucideIconOption(key: 'utensils', label: '餐饮', keywords: 'utensils 餐饮 吃饭 美食'),
    LucideIconOption(key: 'cupSoda', label: '奶茶', keywords: 'cupsoda 奶茶 饮料 果汁'),
    LucideIconOption(key: 'pizza', label: '快餐', keywords: 'pizza 披萨 快餐 夜宵'),
    LucideIconOption(key: 'bus', label: '公交', keywords: 'bus 公交 地铁 通勤'),
    LucideIconOption(key: 'car', label: '打车', keywords: 'car 汽车 打车 自驾 加油'),
    LucideIconOption(key: 'trainFront', label: '高铁', keywords: 'train 高铁 火车 动车'),
    LucideIconOption(key: 'plane', label: '旅行', keywords: 'plane 飞机 旅行 机票 出行'),
    LucideIconOption(key: 'shoppingBag', label: '购物', keywords: 'shoppingbag 购物 买买买 百货'),
    LucideIconOption(key: 'shoppingCart', label: '超市', keywords: 'shoppingcart 超市 买菜 日用'),
    LucideIconOption(key: 'shirt', label: '服饰', keywords: 'shirt 衣服 穿搭 服饰'),
    LucideIconOption(key: 'clapperboard', label: '影视', keywords: 'clapperboard 电影 娱乐 演出'),
    LucideIconOption(key: 'gamepad2', label: '游戏', keywords: 'gamepad 游戏 电竞 娱乐'),
    LucideIconOption(key: 'music', label: '音乐', keywords: 'music 音乐 演唱会 会员'),
    LucideIconOption(key: 'camera', label: '摄影', keywords: 'camera 相机 摄影 数码'),
    LucideIconOption(key: 'cat', label: '猫咪', keywords: 'cat 猫 宠物 养宠'),
    LucideIconOption(key: 'dog', label: '狗狗', keywords: 'dog 狗 宠物 汪星人'),
    LucideIconOption(key: 'home', label: '居家', keywords: 'home 居家 房租 住房 装修'),
    LucideIconOption(key: 'smartphone', label: '话费', keywords: 'smartphone 手机 话费 通讯'),
    LucideIconOption(key: 'wifi', label: '宽带', keywords: 'wifi 宽带 网络 流量'),
    LucideIconOption(key: 'zap', label: '水电', keywords: 'zap 水电 燃气 缴费'),
    LucideIconOption(key: 'dumbbell', label: '健身', keywords: 'dumbbell 健身 运动 瑜伽'),
    LucideIconOption(key: 'heartPulse', label: '健康', keywords: 'heartpulse 健康 医疗 体检'),
    LucideIconOption(key: 'stethoscope', label: '看病', keywords: 'stethoscope 医院 买药 挂号'),
    LucideIconOption(key: 'bookOpen', label: '阅读', keywords: 'bookopen 书籍 阅读 知识'),
    LucideIconOption(key: 'graduationCap', label: '学习', keywords: 'graduationcap 学习 课程 教育'),
    LucideIconOption(key: 'gift', label: '礼金', keywords: 'gift 礼物 红包 人情'),
    LucideIconOption(key: 'briefcase', label: '办公', keywords: 'briefcase 工作 薪资 办公'),
    LucideIconOption(key: 'trendingUp', label: '理财', keywords: 'trendingup 理财 基金 投资'),
    LucideIconOption(key: 'piggyBank', label: '存钱', keywords: 'piggybank 存钱 储蓄 零钱'),
    LucideIconOption(key: 'wallet', label: '钱包', keywords: 'wallet 钱包 账户 现金'),
    LucideIconOption(key: 'wrench', label: '维修', keywords: 'wrench 维修 保养 工具'),
  ];

  static IconData resolve(String iconKey) {
    return iconMap[iconKey] ?? LucideIcons.sparkles;
  }

  static List<LucideIconOption> filter(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return pickerOptions;
    return pickerOptions
        .where((option) =>
            option.label.toLowerCase().contains(trimmed) ||
            option.key.toLowerCase().contains(trimmed) ||
            option.keywords.toLowerCase().contains(trimmed))
        .toList();
  }
}

/// Ledger category strictly bound to a LedgerSpace and backed by a Lucide icon string key.
class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.ledgerId,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.containerColorValue,
    required this.iconColorValue,
    this.isCustom = false,
  });

  final String id;
  final String ledgerId;
  final String name;
  final TransactionType type;
  final String iconKey;
  final int containerColorValue;
  final int iconColorValue;
  final bool isCustom;

  IconData get icon => LucideIconRegistry.resolve(iconKey);
  Color get containerColor => Color(containerColorValue);
  Color get iconColor => Color(iconColorValue);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'ledgerId': ledgerId,
        'name': name,
        'type': type.name,
        'iconKey': iconKey,
        'containerColorValue': containerColorValue,
        'iconColorValue': iconColorValue,
        'isCustom': isCustom,
      };

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      ledgerId: json['ledgerId'] as String? ?? 'space_family',
      name: json['name'] as String,
      type: TransactionType.values.byName(json['type'] as String),
      iconKey: json['iconKey'] as String,
      containerColorValue: json['containerColorValue'] as int,
      iconColorValue: json['iconColorValue'] as int,
      isCustom: json['isCustom'] as bool? ?? false,
    );
  }
}

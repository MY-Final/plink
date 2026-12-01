import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_theme.dart';
import 'common/app_bottom_sheet.dart';

/// Opens the Material 3 System Permission Management bottom sheet.
Future<void> showPermissionManagerSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    title: '系统权限管理',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    builder: (_) => const _PermissionManagerContent(),
  );
}

class _PermissionItemConfig {
  const _PermissionItemConfig({
    required this.permission,
    required this.title,
    required this.description,
    required this.icon,
    required this.containerColor,
    required this.iconColor,
  });

  final Permission permission;
  final String title;
  final String description;
  final IconData icon;
  final Color containerColor;
  final Color iconColor;
}

class _PermissionManagerContent extends StatefulWidget {
  const _PermissionManagerContent();

  @override
  State<_PermissionManagerContent> createState() =>
      _PermissionManagerContentState();
}

class _PermissionManagerContentState extends State<_PermissionManagerContent>
    with WidgetsBindingObserver {
  static const List<_PermissionItemConfig> _items = <_PermissionItemConfig>[
    _PermissionItemConfig(
      permission: Permission.notification,
      title: '通知提醒权限',
      description: '用于每日定时记账提醒与预算超支预警。',
      icon: LucideIcons.bell,
      containerColor: Color(0xFFFFF0C7),
      iconColor: Color(0xFFB06000),
    ),
    _PermissionItemConfig(
      permission: Permission.camera,
      title: '相机权限',
      description: '用于拍摄消费小票与发票留档。',
      icon: LucideIcons.camera,
      containerColor: Color(0xFFDDF0FF),
      iconColor: Color(0xFF00639B),
    ),
  ];

  final ValueNotifier<Map<Permission, PermissionStatus>> _statuses =
      ValueNotifier<Map<Permission, PermissionStatus>>(
    const <Permission, PermissionStatus>{},
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _statuses.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatuses();
    }
  }

  Future<void> _refreshStatuses() async {
    final next = <Permission, PermissionStatus>{};
    for (final item in _items) {
      try {
        next[item.permission] = await item.permission.status;
      } catch (_) {
        next[item.permission] = PermissionStatus.denied;
      }
    }
    if (mounted) {
      _statuses.value = next;
    }
  }

  Future<void> _handlePermissionTap(
    Permission permission,
    PermissionStatus status,
  ) async {
    HapticFeedback.selectionClick();
    final isGranted = status.isGranted || status.isLimited;
    if (isGranted) {
      await openAppSettings();
      return;
    }

    if (status.isPermanentlyDenied || status.isRestricted) {
      await openAppSettings();
      return;
    }

    PermissionStatus result = PermissionStatus.denied;
    try {
      result = await permission.request();
    } catch (_) {
      result = PermissionStatus.denied;
    }

    if (!mounted) return;
    _statuses.value = <Permission, PermissionStatus>{
      ..._statuses.value,
      permission: result,
    };

    if (result.isPermanentlyDenied || result.isRestricted) {
      await openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueListenableBuilder<Map<Permission, PermissionStatus>>(
            valueListenable: _statuses,
            builder: (context, map, _) {
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  final status =
                      map[item.permission] ?? PermissionStatus.denied;
                  final isGranted = status.isGranted || status.isLimited;

                  return DecoratedBox(
                    decoration:
                        AppTheme.cardDecoration(colorScheme, radius: 18),
                    child: InkWell(
                      onTap: () =>
                          _handlePermissionTap(item.permission, status),
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: item.containerColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(
                                  item.icon,
                                  size: 20,
                                  color: item.iconColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.description,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: isGranted
                                    ? const Color(0xFFD3F5E3)
                                    : colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                child: Text(
                                  isGranted ? '已开启' : '去开启',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: isGranted
                                        ? const Color(0xFF146C2E)
                                        : colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '导出备份与相册选图均使用系统原生面板，无需申请全局存储权限。',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

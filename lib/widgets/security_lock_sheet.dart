import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/time_dimension.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import 'common/app_bottom_sheet.dart';

/// Settings sheet for configuring PIN, 3x3 Pattern, or Biometric unlock (all disabled by default).
Future<void> showSecurityLockSheet(
  BuildContext context,
  LedgerController controller,
) {
  return showAppBottomSheet<void>(
    context: context,
    title: '安全解锁',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    builder: (sheetContext) => _SecurityLockOptions(controller: controller),
  );
}

class _SecurityLockOptions extends StatelessWidget {
  const _SecurityLockOptions({required this.controller});

  final LedgerController controller;

  Future<void> _setupPin(BuildContext context) async {
    final pin = await showAppBottomSheet<String>(
      context: context,
      title: '设置 4 位数字密码',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      builder: (ctx) => _PinPadWidget(
        subtitle: '请输入 4 位解锁数字',
        onCompleted: (code) => Navigator.of(ctx).pop(code),
      ),
    );
    if (pin != null) {
      controller.enablePinLock(pin);
    }
  }

  Future<void> _setupPattern(BuildContext context) async {
    final pattern = await showAppBottomSheet<String>(
      context: context,
      title: '绘制手势密码',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      builder: (ctx) => _PatternLockWidget(
        subtitle: '至少连接 4 个圆点',
        onCompleted: (seq) => Navigator.of(ctx).pop(seq),
      ),
    );
    if (pattern != null) {
      controller.enablePatternLock(pattern);
    }
  }

  Future<void> _enableBiometric(BuildContext context) async {
    final auth = LocalAuthentication();
    bool ok = false;
    try {
      final supported = await auth.isDeviceSupported();
      if (!supported) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(content: Text('当前设备暂不支持生物识别')),
            );
        }
        return;
      }
      ok = await auth.authenticate(
        localizedReason: '验证指纹或面容以开启应用锁',
        biometricOnly: true,
      );
    } catch (_) {
      ok = false;
    }
    if (ok) {
      controller.enableBiometricLock();
    } else if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('生物识别验证未通过')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final current = controller.lockType;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LockOptionTile(
                title: '关闭解锁验证',
                selected: current == AppLockType.none,
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.disableLock();
                },
              ),
              const SizedBox(height: 8),
              _LockOptionTile(
                title: '数字密码（4位）',
                selected: current == AppLockType.pin,
                onTap: () => _setupPin(context),
              ),
              const SizedBox(height: 8),
              _LockOptionTile(
                title: '手势九宫格',
                selected: current == AppLockType.pattern,
                onTap: () => _setupPattern(context),
              ),
              const SizedBox(height: 8),
              _LockOptionTile(
                title: '指纹 / 生物识别',
                selected: current == AppLockType.biometric,
                onTap: () => _enableBiometric(context),
              ),
              const SizedBox(height: 6),
              Text(
                '开启后将在下次启动应用时要求验证',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LockOptionTile extends StatelessWidget {
  const _LockOptionTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colorScheme.secondaryContainer.withValues(alpha: 0.55)
          : colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                    color: colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                if (selected)
                  Icon(LucideIcons.check, size: 17, color: colorScheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen Material 3 lock overlay shown on startup when lock is enabled.
class AppLockOverlay extends StatefulWidget {
  const AppLockOverlay({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  @override
  State<AppLockOverlay> createState() => _AppLockOverlayState();
}

class _AppLockOverlayState extends State<AppLockOverlay> {
  final ValueNotifier<String?> _error = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    if (widget.controller.lockType == AppLockType.biometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _triggerBiometric());
    }
  }

  @override
  void dispose() {
    _error.dispose();
    super.dispose();
  }

  Future<void> _triggerBiometric() async {
    try {
      final auth = LocalAuthentication();
      final ok = await auth.authenticate(
        localizedReason: '验证身份以解锁 Plink 记账',
        biometricOnly: true,
      );
      if (ok) {
        widget.controller.unlock();
      } else {
        _error.value = '验证取消，请点击重试';
      }
    } catch (_) {
      _error.value = '生物识别不可用，请重试';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final lockType = widget.controller.lockType;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Plink 极简记账',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<String?>(
                    valueListenable: _error,
                    builder: (context, err, _) {
                      return Text(
                        err ?? '请验证${lockType.label}',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: err != null
                              ? colorScheme.error
                              : colorScheme.onSurfaceVariant,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  if (lockType == AppLockType.pin)
                    _PinPadWidget(
                      subtitle: '',
                      onCompleted: (pin) {
                        if (!widget.controller.verifyLockSecret(pin)) {
                          _error.value = '密码错误，请重试';
                        }
                      },
                    )
                  else if (lockType == AppLockType.pattern)
                    _PatternLockWidget(
                      subtitle: '',
                      onCompleted: (seq) {
                        if (!widget.controller.verifyLockSecret(seq)) {
                          _error.value = '手势错误，请重试';
                        }
                      },
                    )
                  else
                    FilledButton.tonal(
                      onPressed: _triggerBiometric,
                      style: FilledButton.styleFrom(
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                      ),
                      child: const Text('点击进行指纹 / 面容解锁'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinPadWidget extends StatefulWidget {
  const _PinPadWidget({
    required this.subtitle,
    required this.onCompleted,
  });

  final String subtitle;
  final ValueChanged<String> onCompleted;

  @override
  State<_PinPadWidget> createState() => _PinPadWidgetState();
}

class _PinPadWidgetState extends State<_PinPadWidget> {
  final ValueNotifier<String> _digits = ValueNotifier<String>('');

  @override
  void dispose() {
    _digits.dispose();
    super.dispose();
  }

  void _tapDigit(String d) {
    HapticFeedback.selectionClick();
    if (d == 'del') {
      if (_digits.value.isNotEmpty) {
        _digits.value = _digits.value.substring(0, _digits.value.length - 1);
      }
      return;
    }
    if (_digits.value.length >= 4) return;
    final next = '${_digits.value}$d';
    _digits.value = next;
    if (next.length == 4) {
      widget.onCompleted(next);
      _digits.value = '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.subtitle.isNotEmpty) ...[
          Text(
            widget.subtitle,
            style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
        ],
        ValueListenableBuilder<String>(
          valueListenable: _digits,
          builder: (context, code, _) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < 4; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < code.length
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerHighest,
                      ),
                      child: const SizedBox(width: 14, height: 14),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: 240,
          child: GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.5,
            children: [
              for (final label in [
                '1',
                '2',
                '3',
                '4',
                '5',
                '6',
                '7',
                '8',
                '9',
                '',
                '0',
                'del',
              ])
                if (label.isEmpty)
                  const SizedBox.shrink()
                else
                  Material(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => _tapDigit(label),
                      borderRadius: BorderRadius.circular(14),
                      child: Center(
                        child: label == 'del'
                            ? Icon(
                                LucideIcons.delete,
                                size: 18,
                                color: colorScheme.onSurfaceVariant,
                              )
                            : Text(
                                label,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: colorScheme.onSurface,
                                ).merge(AppTheme.tabularStyle),
                              ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PatternLockWidget extends StatefulWidget {
  const _PatternLockWidget({
    required this.subtitle,
    required this.onCompleted,
  });

  final String subtitle;
  final ValueChanged<String> onCompleted;

  @override
  State<_PatternLockWidget> createState() => _PatternLockWidgetState();
}

class _PatternLockWidgetState extends State<_PatternLockWidget> {
  static const double _boardSize = 228;
  final ValueNotifier<List<int>> _selected = ValueNotifier<List<int>>(<int>[]);
  final ValueNotifier<Offset?> _dragOffset = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _selected.dispose();
    _dragOffset.dispose();
    super.dispose();
  }

  Offset _nodeCenter(int index) {
    final row = index ~/ 3;
    final col = index % 3;
    const step = _boardSize / 3;
    return Offset(col * step + step / 2, row * step + step / 2);
  }

  void _hitTest(Offset pos) {
    _dragOffset.value = pos;
    for (int i = 0; i < 9; i++) {
      if ((_nodeCenter(i) - pos).distance <= 26 &&
          !_selected.value.contains(i)) {
        HapticFeedback.selectionClick();
        _selected.value = <int>[..._selected.value, i];
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.subtitle.isNotEmpty) ...[
          Text(
            widget.subtitle,
            style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
        ],
        GestureDetector(
          onPanStart: (details) {
            _selected.value = <int>[];
            _hitTest(details.localPosition);
          },
          onPanUpdate: (details) => _hitTest(details.localPosition),
          onPanEnd: (_) {
            _dragOffset.value = null;
            final seq = _selected.value;
            if (seq.length >= 4) {
              widget.onCompleted(seq.join(','));
            }
            _selected.value = <int>[];
          },
          child: SizedBox(
            width: _boardSize,
            height: _boardSize,
            child: ListenableBuilder(
              listenable: Listenable.merge(<Listenable>[_selected, _dragOffset]),
              builder: (context, _) {
                return CustomPaint(
                  painter: _PatternPainter(
                    selected: _selected.value,
                    dragOffset: _dragOffset.value,
                    primary: colorScheme.primary,
                    idleColor: colorScheme.outlineVariant,
                    nodeCenter: _nodeCenter,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _PatternPainter extends CustomPainter {
  const _PatternPainter({
    required this.selected,
    required this.dragOffset,
    required this.primary,
    required this.idleColor,
    required this.nodeCenter,
  });

  final List<int> selected;
  final Offset? dragOffset;
  final Color primary;
  final Color idleColor;
  final Offset Function(int) nodeCenter;

  @override
  void paint(Canvas canvas, Size size) {
    if (selected.isNotEmpty) {
      final linePaint = Paint()
        ..color = primary.withValues(alpha: 0.65)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < selected.length - 1; i++) {
        canvas.drawLine(
          nodeCenter(selected[i]),
          nodeCenter(selected[i + 1]),
          linePaint,
        );
      }
      if (dragOffset != null) {
        canvas.drawLine(nodeCenter(selected.last), dragOffset!, linePaint);
      }
    }

    for (int i = 0; i < 9; i++) {
      final center = nodeCenter(i);
      final isSelected = selected.contains(i);
      final ringPaint = Paint()
        ..color = isSelected ? primary : idleColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 2 : 1.2;
      canvas.drawCircle(center, 18, ringPaint);

      final dotPaint = Paint()
        ..color = isSelected ? primary : idleColor.withValues(alpha: 0.75);
      canvas.drawCircle(center, isSelected ? 7 : 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) {
    return oldDelegate.selected != selected ||
        oldDelegate.dragOffset != dragOffset ||
        oldDelegate.primary != primary;
  }
}

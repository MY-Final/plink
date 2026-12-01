import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import 'common/app_bottom_sheet.dart';
import 'common/m3_segmented_switch.dart';

/// Unified "个性装扮" sheet: Light/Dark/System mode, curated swatches,
/// continuous Hue Slider, and custom wallpaper upload + opacity slider.
Future<void> showAppearanceSheet(
  BuildContext context,
  LedgerController controller,
) {
  return showAppBottomSheet<void>(
    context: context,
    title: '个性装扮',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    maxHeightFactor: 0.88,
    builder: (_) => _AppearanceSheetContent(controller: controller),
  );
}

class _AppearanceSheetContent extends StatefulWidget {
  const _AppearanceSheetContent({required this.controller});

  final LedgerController controller;

  @override
  State<_AppearanceSheetContent> createState() =>
      _AppearanceSheetContentState();
}

class _AppearanceSheetContentState extends State<_AppearanceSheetContent> {
  static const List<Color> _hueStops = <Color>[
    Color(0xFFFF3B30),
    Color(0xFFFFCC00),
    Color(0xFF34C759),
    Color(0xFF00C7BE),
    Color(0xFF007AFF),
    Color(0xFFAF52DE),
    Color(0xFFFF2D55),
    Color(0xFFFF3B30),
  ];

  late final ValueNotifier<double> _hueNotifier;

  @override
  void initState() {
    super.initState();
    _hueNotifier = ValueNotifier<double>(
      HSVColor.fromColor(widget.controller.seedColor).hue,
    );
  }

  @override
  void dispose() {
    _hueNotifier.dispose();
    super.dispose();
  }

  Color _colorFromHue(double hue) {
    return HSVColor.fromAHSV(1.0, hue.clamp(0.0, 360.0), 0.78, 0.72).toColor();
  }

  Future<void> _pickWallpaper() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (picked != null) {
        widget.controller.setWallpaperPath(picked.path);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('无法打开相册，请检查存储/相册权限')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: widget.controller.themeModeNotifier,
            builder: (context, mode, _) {
              return SizedBox(
                width: double.infinity,
                child: M3SegmentedSwitch<ThemeMode>(
                  segments: const [
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      icon: Icon(LucideIcons.sun, size: 15),
                      label: Text('浅色'),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      icon: Icon(LucideIcons.moon, size: 15),
                      label: Text('深色'),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      icon: Icon(LucideIcons.monitor, size: 15),
                      label: Text('跟随系统'),
                    ),
                  ],
                  selected: mode,
                  onChanged: widget.controller.setThemeMode,
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Text(
            '主题色彩',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 70,
            child: ValueListenableBuilder<Color>(
              valueListenable: widget.controller.seedColorNotifier,
              builder: (context, activeColor, _) {
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: AppSeedTheme.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final preset = AppSeedTheme.values[index];
                    final isSelected =
                        activeColor.toARGB32() == preset.seedColor.toARGB32();
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _hueNotifier.value =
                            HSVColor.fromColor(preset.seedColor).hue;
                        widget.controller.setSeedColor(preset.seedColor);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: preset.seedColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? colorScheme.onSurface
                                      : colorScheme.outlineVariant
                                          .withValues(alpha: 0.4),
                                  width: isSelected ? 2.2 : 1,
                                ),
                              ),
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: isSelected
                                    ? const Icon(
                                        LucideIcons.check,
                                        size: 18,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              preset.name,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isSelected
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: isSelected
                                    ? colorScheme.onSurface
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '自由色相调节',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              ValueListenableBuilder<Color>(
                valueListenable: widget.controller.seedColorNotifier,
                builder: (context, activeColor, _) {
                  final hex = activeColor
                      .toARGB32()
                      .toRadixString(16)
                      .padLeft(8, '0')
                      .substring(2)
                      .toUpperCase();
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: activeColor,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox(width: 14, height: 14),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '#$hex',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: colorScheme.onSurfaceVariant,
                        ).merge(AppTheme.tabularStyle),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<double>(
            valueListenable: _hueNotifier,
            builder: (context, hue, _) {
              final thumbColor = _colorFromHue(hue);
              return SizedBox(
                height: 36,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: const LinearGradient(colors: _hueStops),
                      ),
                      child: const SizedBox(
                        width: double.infinity,
                        height: 14,
                      ),
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 14,
                        activeTrackColor: Colors.transparent,
                        inactiveTrackColor: Colors.transparent,
                        thumbColor: thumbColor,
                        overlayColor: thumbColor.withValues(alpha: 0.16),
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 11,
                          elevation: 1,
                        ),
                      ),
                      child: Slider(
                        value: hue.clamp(0.0, 360.0),
                        min: 0.0,
                        max: 360.0,
                        onChanged: (nextHue) {
                          _hueNotifier.value = nextHue;
                          widget.controller.setSeedColor(
                            _colorFromHue(nextHue),
                            persist: false,
                          );
                        },
                        onChangeEnd: (_) {
                          HapticFeedback.selectionClick();
                          widget.controller.commitSeedColor();
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Text(
            '背景壁纸',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<String?>(
            valueListenable: widget.controller.wallpaperPathNotifier,
            builder: (context, wpPath, _) {
              final hasWallpaper = wpPath != null &&
                  wpPath.isNotEmpty &&
                  (kIsWeb || File(wpPath).existsSync());
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _pickWallpaper,
                          style: FilledButton.styleFrom(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(LucideIcons.camera, size: 17),
                          label: Text(
                            hasWallpaper ? '更换壁纸' : '从相册上传壁纸',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                      if (hasWallpaper) ...[
                        const SizedBox(width: 10),
                        TextButton.icon(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            widget.controller.setWallpaperPath(null);
                          },
                          icon: Icon(
                            LucideIcons.trash2,
                            size: 16,
                            color: colorScheme.error,
                          ),
                          label: Text(
                            '清除',
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (hasWallpaper) ...[
                    const SizedBox(height: 12),
                    ValueListenableBuilder<double>(
                      valueListenable: widget.controller.wallpaperOpacityNotifier,
                      builder: (context, opacity, _) {
                        return Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  '壁纸透明度',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${(opacity * 100).round()}%',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: colorScheme.onSurface,
                                  ).merge(AppTheme.tabularStyle),
                                ),
                              ],
                            ),
                            Slider(
                              value: opacity,
                              min: 0.05,
                              max: 0.65,
                              onChanged: (val) => widget.controller
                                  .setWallpaperOpacity(val, persist: false),
                              onChangeEnd: (_) {
                                HapticFeedback.selectionClick();
                                widget.controller.commitWallpaperOpacity();
                              },
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/time_dimension.dart';
import '../state/ledger_controller.dart';
import 'common/app_bottom_sheet.dart';
import 'common/m3_segmented_switch.dart';

/// Bottom sheet for editing local account profile: nickname, gender, and avatar.
Future<void> showProfileEditorSheet(
  BuildContext context,
  LedgerController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 230),
      reverseDuration: Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    ),
    backgroundColor: Colors.transparent,
    builder: (_) => _ProfileEditorContent(controller: controller),
  );
}

class _ProfileEditorContent extends StatefulWidget {
  const _ProfileEditorContent({required this.controller});

  final LedgerController controller;

  @override
  State<_ProfileEditorContent> createState() => _ProfileEditorContentState();
}

class _ProfileEditorContentState extends State<_ProfileEditorContent> {
  late final TextEditingController _nameController;
  late final ValueNotifier<UserGender> _genderNotifier;
  late final ValueNotifier<String?> _avatarPathNotifier;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.controller.nickname);
    _genderNotifier = ValueNotifier<UserGender>(widget.controller.gender);
    _avatarPathNotifier = ValueNotifier<String?>(widget.controller.avatarPath);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _genderNotifier.dispose();
    _avatarPathNotifier.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        imageQuality: 85,
      );
      if (picked != null) {
        _avatarPathNotifier.value = picked.path;
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('无法打开相册，请检查权限')),
        );
    }
  }

  void _save() {
    final nextPath = _avatarPathNotifier.value;
    widget.controller.updateProfile(
      nickname: _nameController.text,
      gender: _genderNotifier.value,
      avatarPath: nextPath,
      clearAvatarPath: nextPath == null,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AppBottomSheet(
      title: '个人资料',
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
        visualDensity: VisualDensity.compact,
      ),
      trailing: FilledButton(
        onPressed: _save,
        style: FilledButton.styleFrom(
          elevation: 0,
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Text(
          '保存',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: ValueListenableBuilder<String?>(
                valueListenable: _avatarPathNotifier,
                builder: (context, path, _) {
                  final hasImage = path != null &&
                      path.isNotEmpty &&
                      (kIsWeb || File(path).existsSync());
                  return Column(
                    children: [
                      InkWell(
                        onTap: _pickAvatar,
                        borderRadius: BorderRadius.circular(40),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                            image: hasImage
                                ? DecorationImage(
                                    image: kIsWeb
                                        ? NetworkImage(path) as ImageProvider
                                        : FileImage(File(path)),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: hasImage
                                ? null
                                : Center(
                                    child: Text(
                                      _nameController.text.trim().isNotEmpty
                                          ? _nameController.text
                                              .trim()
                                              .characters
                                              .first
                                          : 'M',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w500,
                                        color: colorScheme.onPrimary,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            onPressed: _pickAvatar,
                            icon: const Icon(LucideIcons.camera, size: 15),
                            label: const Text('更换头像'),
                          ),
                          if (hasImage)
                            TextButton(
                              onPressed: () => _avatarPathNotifier.value = null,
                              child: Text(
                                '恢复默认',
                                style: TextStyle(color: colorScheme.error),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              maxLength: 14,
              decoration: InputDecoration(
                labelText: '昵称',
                counterText: '',
                filled: true,
                fillColor: colorScheme.surfaceContainerLowest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '性别',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<UserGender>(
              valueListenable: _genderNotifier,
              builder: (context, gender, _) {
                return SizedBox(
                  width: double.infinity,
                  child: M3SegmentedSwitch<UserGender>(
                    segments: const [
                      ButtonSegment<UserGender>(
                        value: UserGender.secret,
                        label: Text('保密'),
                      ),
                      ButtonSegment<UserGender>(
                        value: UserGender.male,
                        label: Text('男'),
                      ),
                      ButtonSegment<UserGender>(
                        value: UserGender.female,
                        label: Text('女'),
                      ),
                    ],
                    selected: gender,
                    onChanged: (next) => _genderNotifier.value = next,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

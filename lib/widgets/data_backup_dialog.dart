import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../state/ledger_controller.dart';
import 'common/app_bottom_sheet.dart';

/// Keyboard-safe AppBottomSheet for exporting full ledger data as JSON and restoring from pasted JSON.
Future<void> showDataBackupDialog(
  BuildContext context,
  LedgerController controller,
) {
  return showAppBottomSheet<void>(
    context: context,
    title: '数据导出与恢复',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    maxHeightFactor: 0.85,
    builder: (sheetContext) => _DataBackupContent(controller: controller),
  );
}

class _DataBackupContent extends StatefulWidget {
  const _DataBackupContent({required this.controller});

  final LedgerController controller;

  @override
  State<_DataBackupContent> createState() => _DataBackupContentState();
}

class _DataBackupContentState extends State<_DataBackupContent> {
  final TextEditingController _importController = TextEditingController();
  final ValueNotifier<String?> _statusMessage = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _importController.dispose();
    _statusMessage.dispose();
    super.dispose();
  }

  Future<void> _copyExportJson() async {
    final jsonText = widget.controller.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: jsonText));
    _statusMessage.value =
        '已复制完整 JSON 备份到剪贴板（共 ${widget.controller.totalTransactionCount} 笔账单）';
  }

  Future<void> _copyExportCsv() async {
    final csvText = widget.controller.exportCsv();
    await Clipboard.setData(ClipboardData(text: csvText));
    _statusMessage.value =
        '已复制「${widget.controller.activeSpace.name}」当前视角可见账单 CSV 到剪贴板（共 ${widget.controller.totalTransactionCount} 笔）';
  }

  void _importJson() {
    final text = _importController.text.trim();
    if (text.isEmpty) {
      _statusMessage.value = '请先粘贴 JSON 备份内容';
      return;
    }
    final ok = widget.controller.importBackupJson(text);
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('已成功恢复本地账单与分类数据')),
        );
    } else {
      _statusMessage.value = 'JSON 格式无效，请检查后重试';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '所有账单、账户与自定义分类均已自动保存在本机。你也可以随时导出 JSON 备份或粘贴恢复。',
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _copyExportCsv,
                  style: FilledButton.styleFrom(
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(LucideIcons.fileSpreadsheet, size: 17),
                  label: const Text('导出视角 CSV'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _copyExportJson,
                  style: FilledButton.styleFrom(
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(LucideIcons.copy, size: 17),
                  label: const Text('复制 JSON 备份'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _importController,
            maxLines: 4,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              hintText: '粘贴此前导出的 JSON 备份以恢复数据...',
              filled: true,
              fillColor: colorScheme.surfaceContainerLowest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          ValueListenableBuilder<String?>(
            valueListenable: _statusMessage,
            builder: (context, msg, _) {
              if (msg == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  msg,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.primary,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('关闭'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _importJson,
                style: FilledButton.styleFrom(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(LucideIcons.upload, size: 16),
                label: const Text('导入恢复'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

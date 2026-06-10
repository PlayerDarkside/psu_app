import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/support_service.dart';

class SupportReportSheet extends StatefulWidget {
  final User user;
  final String title;
  final String subject;
  final String targetType;
  final String targetId;

  const SupportReportSheet({
    super.key,
    required this.user,
    required this.title,
    required this.subject,
    required this.targetType,
    required this.targetId,
  });

  @override
  State<SupportReportSheet> createState() => _SupportReportSheetState();
}

class _SupportReportSheetState extends State<SupportReportSheet> {
  final TextEditingController _reasonController = TextEditingController();
  final List<_PickedSupportFile> _files = [];
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
    );
    if (!mounted || result == null) return;

    final picked = result.files
        .where((file) => file.bytes != null && file.bytes!.isNotEmpty)
        .map((file) => _PickedSupportFile(name: file.name, bytes: file.bytes!))
        .toList();
    if (picked.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось прочитать выбранный файл')),
      );
      return;
    }

    setState(() {
      _files.addAll(picked);
    });
  }

  Future<void> _submit() async {
    final reason = _reasonController.text.trim();
    if (_isSubmitting || (reason.isEmpty && _files.isEmpty)) return;

    setState(() => _isSubmitting = true);
    try {
      final urls = <String>[];
      for (final file in _files) {
        urls.add(
          await SupportService.uploadAttachment(
            fileName: file.name,
            bytes: file.bytes,
          ),
        );
      }

      final ticket = await SupportService.createTicket(
        userId: widget.user.id,
        userName: widget.user.name,
        subject: widget.subject,
        targetType: widget.targetType,
        targetId: widget.targetId,
        content: reason,
        attachmentUrls: urls,
      );

      if (!mounted) return;
      Navigator.pop(context, ticket);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось создать обращение')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              enabled: !_isSubmitting,
              autofocus: true,
              maxLines: 4,
              minLines: 2,
              decoration: const InputDecoration(
                hintText: 'Опишите проблему для поддержки',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _isSubmitting ? null : _pickFiles,
              icon: const Icon(Icons.attach_file_rounded),
              label: const Text('Прикрепить файлы'),
            ),
            if (_files.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _files.length; i++)
                    InputChip(
                      avatar: const Icon(Icons.attach_file_rounded),
                      label: Text(
                        _files[i].name,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onDeleted:
                          _isSubmitting ? null : () => setState(() => _files.removeAt(i)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                    child: const Text('Отмена'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Создать чат'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PickedSupportFile {
  final String name;
  final Uint8List bytes;

  const _PickedSupportFile({required this.name, required this.bytes});
}

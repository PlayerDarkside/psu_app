import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/support_message.dart';
import '../models/support_ticket.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/support_service.dart';

class SupportChatScreen extends StatefulWidget {
  final User user;
  final SupportTicket ticket;

  const SupportChatScreen({
    super.key,
    required this.user,
    required this.ticket,
  });

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<_PickedSupportAttachment> _attachments = [];
  late Future<List<SupportMessage>> _messagesFuture;
  List<SupportMessage> _messages = [];
  bool _isSending = false;

  bool get _isClosed => widget.ticket.status.toUpperCase() == 'CLOSED';

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  void _loadMessages() {
    _messagesFuture = SupportService.fetchMessages(
      ticketId: widget.ticket.id,
      requesterId: widget.user.id,
    ).then((messages) {
      _messages = messages;
      return messages;
    });
  }

  Future<void> _refresh() async {
    setState(_loadMessages);
    await _messagesFuture;
  }

  Future<void> _pickAttachments() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
    );
    if (!mounted || result == null) return;

    final picked = result.files
        .where((file) => file.bytes != null && file.bytes!.isNotEmpty)
        .map(
          (file) => _PickedSupportAttachment(
            name: file.name,
            bytes: file.bytes!,
          ),
        )
        .toList();
    if (picked.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось прочитать выбранный файл')),
      );
      return;
    }

    setState(() {
      _attachments.addAll(picked);
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (_isClosed || _isSending || (text.isEmpty && _attachments.isEmpty)) {
      return;
    }

    setState(() => _isSending = true);
    try {
      final urls = <String>[];
      for (final attachment in _attachments) {
        urls.add(
          await SupportService.uploadAttachment(
            fileName: attachment.name,
            bytes: attachment.bytes,
          ),
        );
      }

      final message = await SupportService.sendMessage(
        ticketId: widget.ticket.id,
        senderId: widget.user.id,
        senderName: widget.user.name,
        content: text,
        attachmentUrls: urls,
      );

      if (!mounted) return;
      setState(() {
        _controller.clear();
        _attachments.clear();
        _messages = [..._messages, message];
        _messagesFuture = Future.value(_messages);
        _isSending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось отправить сообщение')),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.ticket.subject,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<SupportMessage>>(
              future: _messagesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    _messages.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError && _messages.isEmpty) {
                  return Center(
                    child: TextButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Повторить загрузку'),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      return _SupportMessageBubble(
                        message: message,
                        isMine: message.senderId == widget.user.id,
                      );
                    },
                  ),
                );
              },
            ),
          ),
          if (_isClosed)
            Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset + 12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Icons.lock_rounded),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('Обращение закрыто. Отправка сообщений недоступна.'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset + 12),
              child: _SupportComposer(
                controller: _controller,
                attachments: _attachments,
                isSending: _isSending,
                onPickAttachments: _pickAttachments,
                onRemoveAttachment: (index) =>
                    setState(() => _attachments.removeAt(index)),
                onSend: _send,
              ),
            ),
        ],
      ),
    );
  }
}

class _SupportMessageBubble extends StatelessWidget {
  final SupportMessage message;
  final bool isMine;

  const _SupportMessageBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final date = DateFormat('dd.MM.yyyy HH:mm').format(message.createdAt);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: MediaQuery.sizeOf(context).width * 0.82,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isMine ? colorScheme.primaryContainer : theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.senderName,
              style: theme.textTheme.labelLarge?.copyWith(
                color: isMine ? colorScheme.onPrimaryContainer : colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              date,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (message.content.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                message.content,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
              ),
            ],
            if (message.attachmentUrls.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: message.attachmentUrls
                    .map((url) => _SupportAttachmentChip(url: url))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SupportAttachmentChip extends StatelessWidget {
  final String url;

  const _SupportAttachmentChip({required this.url});

  @override
  Widget build(BuildContext context) {
    final resolved = ApiService.resolveResourceUrl(url);
    final fileName = Uri.tryParse(resolved)?.pathSegments.last ?? 'Файл';

    return ActionChip(
      avatar: Icon(_isImage(url) ? Icons.image_rounded : Icons.attach_file_rounded),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 180),
        child: Text(fileName, overflow: TextOverflow.ellipsis),
      ),
      onPressed: () => unawaited(_openUrl(resolved)),
    );
  }

  bool _isImage(String value) {
    final lower = value.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp');
  }
}

class _SupportComposer extends StatelessWidget {
  final TextEditingController controller;
  final List<_PickedSupportAttachment> attachments;
  final bool isSending;
  final VoidCallback onPickAttachments;
  final ValueChanged<int> onRemoveAttachment;
  final VoidCallback onSend;

  const _SupportComposer({
    required this.controller,
    required this.attachments,
    required this.isSending,
    required this.onPickAttachments,
    required this.onRemoveAttachment,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (attachments.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < attachments.length; i++)
                      InputChip(
                        avatar: const Icon(Icons.attach_file_rounded),
                        label: Text(
                          attachments[i].name,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onDeleted: isSending ? null : () => onRemoveAttachment(i),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: isSending ? null : onPickAttachments,
                  icon: const Icon(Icons.attach_file_rounded),
                  tooltip: 'Прикрепить файл',
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 5,
                    enabled: !isSending,
                    decoration: const InputDecoration(
                      hintText: 'Сообщение поддержке',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton.filled(
                  onPressed: isSending ? null : onSend,
                  icon: isSending
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                  tooltip: 'Отправить',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PickedSupportAttachment {
  final String name;
  final Uint8List bytes;

  const _PickedSupportAttachment({required this.name, required this.bytes});
}

Future<void> _openUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

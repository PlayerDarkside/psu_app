import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../models/forum_comment.dart';
import '../../models/forum_post.dart';
import '../../models/forum_topic.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';
import '../profile_screen.dart';
import '../support_chat_screen.dart';
import '../support_report_sheet.dart';

class ThreadScreen extends StatefulWidget {
  final ForumPost post;
  final User user;

  const ThreadScreen({super.key, required this.post, required this.user});

  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen> {
  late ForumPost _post;
  late Future<List<ForumComment>> commentsFuture;

  final TextEditingController _controller = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final List<_PickedForumImage> _pickedImages = [];
  ForumComment? _replyingTo;
  bool _isSending = false;
  bool _isReportingPost = false;

  bool get _isAdmin => widget.user.role.toUpperCase() == 'ADMIN';
  bool get _canManagePost => _isAdmin || _post.authorId == widget.user.id;
  bool get _canReportPost => !_isAdmin && _post.authorId != widget.user.id;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _loadComments();
  }

  void _loadComments() {
    setState(() {
      commentsFuture = ApiService.getForumComments(_post.id);
    });
  }

  bool _canManageComment(ForumComment comment) {
    return _isAdmin || comment.authorId == widget.user.id;
  }

  bool _canReportComment(ForumComment comment) {
    return !_isAdmin && comment.authorId != widget.user.id;
  }

  Future<void> _sendComment() async {
    final text = _controller.text.trim();

    if (text.isEmpty && _pickedImages.isEmpty) return;

    setState(() {
      _isSending = true;
    });

    try {
      final imageUrls = await _uploadPickedImages(_pickedImages);
      final success = await ApiService.createForumComment(
        postId: _post.id,
        content: text,
        authorName: widget.user.name,
        authorId: widget.user.id,
        imageUrls: imageUrls,
        replyToCommentId: _replyingTo?.id,
      );

      if (!mounted) return;

      if (success) {
        _controller.clear();
        setState(() {
          _pickedImages.clear();
          _replyingTo = null;
          _isSending = false;
        });
        _loadComments();
        return;
      }
    } catch (_) {
      // The snackbar below gives the same recovery path for upload and send.
    }

    if (!mounted) return;
    setState(() {
      _isSending = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Не удалось отправить сообщение')),
    );
  }

  Future<List<String>> _uploadPickedImages(
    List<_PickedForumImage> images,
  ) async {
    final imageUrls = <String>[];
    for (final image in images) {
      imageUrls.add(
        await ApiService.uploadForumImage(
          fileName: image.file.name,
          bytes: image.bytes,
        ),
      );
    }
    return imageUrls;
  }

  Future<void> _pickImagesFromGallery() async {
    final files = await _imagePicker.pickMultiImage(imageQuality: 85);
    if (!mounted || files.isEmpty) return;
    final picked = <_PickedForumImage>[];
    for (final file in files) {
      picked.add(
        _PickedForumImage(file: file, bytes: await file.readAsBytes()),
      );
    }
    setState(() {
      _pickedImages.addAll(picked);
    });
  }

  Future<void> _pickImageFromCamera() async {
    final file = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (!mounted || file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _pickedImages.add(_PickedForumImage(file: file, bytes: bytes));
    });
  }

  void _showImageSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Выбрать из галереи'),
              onTap: () {
                Navigator.pop(context);
                unawaited(_pickImagesFromGallery());
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Сделать фото'),
              onTap: () {
                Navigator.pop(context);
                unawaited(_pickImageFromCamera());
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editPost() async {
    final draft = await showModalBottomSheet<_ForumPostDraft>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _EditPostSheet(post: _post),
    );
    if (draft == null) return;

    try {
      final uploadedUrls = await _uploadPickedImages(draft.pickedImages);
      final updated = await ApiService.updateForumPost(
        postId: _post.id,
        title: draft.title,
        content: draft.content,
        topics: draft.topics,
        requesterId: widget.user.id,
        imageUrls: [...draft.imageUrls, ...uploadedUrls],
      );

      if (!mounted) return;
      if (updated != null) {
        setState(() {
          _post = updated;
        });
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Не удалось обновить пост')));
  }

  Future<void> _reportPost() async {
    if (_isReportingPost) return;

    setState(() => _isReportingPost = true);
    final ticket = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SupportReportSheet(
        user: widget.user,
        title: 'Обращение по теме',
        subject: 'Жалоба на тему: ${_post.title}',
        targetType: 'FORUM_POST',
        targetId: _post.id.toString(),
      ),
    );
    if (!mounted) return;
    setState(() => _isReportingPost = false);
    if (ticket == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SupportChatScreen(
          user: widget.user,
          ticket: ticket,
        ),
      ),
    );
  }

  Future<void> _reportComment(ForumComment comment) async {
    final ticket = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SupportReportSheet(
        user: widget.user,
        title: 'Обращение по сообщению',
        subject: 'Жалоба на сообщение в теме: ${_post.title}',
        targetType: 'FORUM_COMMENT',
        targetId: comment.id.toString(),
      ),
    );
    if (!mounted || ticket == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SupportChatScreen(
          user: widget.user,
          ticket: ticket,
        ),
      ),
    );
  }

  Future<void> _editComment(ForumComment comment) async {
    final draft = await showModalBottomSheet<_ForumCommentDraft>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _EditCommentSheet(comment: comment),
    );
    if (draft == null) return;

    try {
      final uploadedUrls = await _uploadPickedImages(draft.pickedImages);
      final updated = await ApiService.updateForumComment(
        commentId: comment.id,
        content: draft.content,
        requesterId: widget.user.id,
        imageUrls: [...draft.imageUrls, ...uploadedUrls],
      );

      if (!mounted) return;
      if (updated != null) {
        _loadComments();
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Не удалось обновить сообщение')),
    );
  }

  void _replyTo(ForumComment comment) {
    setState(() {
      _replyingTo = comment;
    });
  }

  Future<void> _openUserProfile(int? userId) async {
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Профиль пользователя недоступен')),
      );
      return;
    }

    try {
      final targetUser = userId == widget.user.id
          ? widget.user
          : await ApiService.getUserById(userId);
      if (!mounted) return;

      if (targetUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть профиль')),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProfileScreen(
            user: targetUser,
            currentUser: widget.user,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть профиль')),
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
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_post.title),
        actions: [
          if (_canManagePost)
            IconButton(
              tooltip: 'Редактировать пост',
              onPressed: _editPost,
              icon: const Icon(Icons.edit_rounded),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final composerMaxHeight =
              (constraints.maxHeight * 0.34).clamp(132.0, 260.0);

          return Column(
            children: [
              Expanded(
                child: FutureBuilder<List<ForumComment>>(
                  future: commentsFuture,
                  builder: (_, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final comments = snapshot.data!;

                    return ListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: comments.length + 1,
                      itemBuilder: (_, index) {
                        if (index == 0) {
                          return Column(
                            children: [
                              _ThreadPostCard(
                                post: _post,
                                canEdit: _canManagePost,
                                canReport: _canReportPost && !_isReportingPost,
                                onEdit: _editPost,
                                onReport: _reportPost,
                                onAuthorTap: () =>
                                    _openUserProfile(_post.authorId),
                              ),
                              if (comments.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 28),
                                  child: Text('Пока нет ответов'),
                                ),
                            ],
                          );
                        }

                        final comment = comments[index - 1];

                        return _SwipeReplyCommentCard(
                          comment: comment,
                          canEdit: _canManageComment(comment),
                          canReport: _canReportComment(comment),
                          onReply: () => _replyTo(comment),
                          onEdit: () => _editComment(comment),
                          onReport: () => _reportComment(comment),
                          onAuthorTap: () =>
                              _openUserProfile(comment.authorId),
                        );
                      },
                    );
                  },
                ),
              ),
              _ReplyInput(
                maxHeight: composerMaxHeight,
                controller: _controller,
                pickedImages: _pickedImages,
                replyingTo: _replyingTo,
                isSending: _isSending,
                onAttach: _showImageSourceSheet,
                onCancelReply: () => setState(() => _replyingTo = null),
                onRemoveImage: (index) =>
                    setState(() => _pickedImages.removeAt(index)),
                onSend: _sendComment,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ThreadPostCard extends StatelessWidget {
  final ForumPost post;
  final bool canEdit;
  final bool canReport;
  final VoidCallback onEdit;
  final VoidCallback onReport;
  final VoidCallback onAuthorTap;

  const _ThreadPostCard({
    required this.post,
    required this.canEdit,
    required this.canReport,
    required this.onEdit,
    required this.onReport,
    required this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.20 : 0.04,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: post.topics
                      .map((topic) => _TopicPill(text: topic))
                      .toList(),
                ),
              ),
              if (canEdit || canReport)
                PopupMenuButton<String>(
	                  onSelected: (value) {
	                    if (value == 'edit') onEdit();
	                    if (value == 'report') onReport();
	                  },
                  itemBuilder: (context) => [
                    if (canEdit)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Редактировать'),
                      ),
                    if (canReport)
                      const PopupMenuItem(
                        value: 'report',
                        child: Text('Пожаловаться'),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onAuthorTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  _ForumAuthorAvatar(
                    name: post.authorName,
                    avatarUrl: post.authorAvatarUrl,
                    radius: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      post.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          _TimestampLine(
            createdLabel: 'Опубликовано',
            createdAt: post.createdAt,
            editedLabel: 'Изменено',
            editedAt: post.editedAt,
          ),
          const SizedBox(height: 16),
          Text(
            post.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          if (post.content.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              post.content,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
                height: 1.45,
              ),
            ),
          ],
          if (post.imageUrls.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ForumImageStrip(imageUrls: post.imageUrls),
          ],
        ],
      ),
    );
  }
}

class _SwipeReplyCommentCard extends StatelessWidget {
  final ForumComment comment;
  final bool canEdit;
  final bool canReport;
  final VoidCallback onReply;
  final VoidCallback onEdit;
  final VoidCallback onReport;
  final VoidCallback onAuthorTap;

  const _SwipeReplyCommentCard({
    required this.comment,
    required this.canEdit,
    required this.canReport,
    required this.onReply,
    required this.onEdit,
    required this.onReport,
    required this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('comment-${comment.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        onReply();
        return false;
      },
      background: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: const EdgeInsets.only(right: 24),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.reply_rounded, color: colorScheme.onPrimaryContainer),
      ),
      child: _CommentCard(
        comment: comment,
        canEdit: canEdit,
        canReport: canReport,
        onEdit: onEdit,
        onReport: onReport,
        onAuthorTap: onAuthorTap,
      ),
    );
  }
}

class _CommentCard extends StatelessWidget {
  final ForumComment comment;
  final bool canEdit;
  final bool canReport;
  final VoidCallback onEdit;
  final VoidCallback onReport;
  final VoidCallback onAuthorTap;

  const _CommentCard({
    required this.comment,
    required this.canEdit,
    required this.canReport,
    required this.onEdit,
    required this.onReport,
    required this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: onAuthorTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        _ForumAuthorAvatar(
                          name: comment.authorName,
                          avatarUrl: comment.authorAvatarUrl,
                          radius: 16,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            comment.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (canEdit || canReport)
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'report') onReport();
                  },
                  itemBuilder: (context) => [
                    if (canEdit)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Редактировать'),
                      ),
                    if (canReport)
                      const PopupMenuItem(
                        value: 'report',
                        child: Text('Пожаловаться'),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 6),
          _TimestampLine(
            createdLabel: 'Отправлено',
            createdAt: comment.createdAt,
            editedLabel: 'Изменено',
            editedAt: comment.editedAt,
          ),
          if (comment.replyToCommentId != null) ...[
            const SizedBox(height: 12),
            _ReplyQuote(
              authorName: comment.replyToAuthorName,
              content: comment.replyToContent,
            ),
          ],
          if (comment.content.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              comment.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                height: 1.4,
              ),
            ),
          ],
          if (comment.imageUrls.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ForumImageStrip(imageUrls: comment.imageUrls),
          ],
        ],
      ),
    );
  }
}

class _ForumAuthorAvatar extends StatelessWidget {
  final String name;
  final String avatarUrl;
  final double radius;

  const _ForumAuthorAvatar({
    required this.name,
    required this.avatarUrl,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final visibleAvatarUrl = _visibleUserAvatarUrl(avatarUrl);

    return CircleAvatar(
      radius: radius,
      backgroundColor: colorScheme.primary,
      foregroundImage:
          visibleAvatarUrl == null ? null : NetworkImage(visibleAvatarUrl),
      child: Text(
        _initial(name),
        style: TextStyle(
          color: colorScheme.onPrimary,
          fontSize: radius * 0.9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TimestampLine extends StatelessWidget {
  final String createdLabel;
  final String? createdAt;
  final String editedLabel;
  final String? editedAt;

  const _TimestampLine({
    required this.createdLabel,
    required this.createdAt,
    required this.editedLabel,
    required this.editedAt,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final created = _formatForumTimestamp(createdAt);
    final edited = _formatForumTimestamp(editedAt);
    final parts = <String>[
      if (created != null) '$createdLabel $created',
      if (edited != null) '$editedLabel $edited',
    ];

    if (parts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Text(
      parts.join(' | '),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelSmall?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _ReplyInput extends StatelessWidget {
  final double maxHeight;
  final TextEditingController controller;
  final List<_PickedForumImage> pickedImages;
  final ForumComment? replyingTo;
  final bool isSending;
  final VoidCallback onAttach;
  final VoidCallback onCancelReply;
  final ValueChanged<int> onRemoveImage;
  final VoidCallback onSend;

  const _ReplyInput({
    required this.maxHeight,
    required this.controller,
    required this.pickedImages,
    required this.replyingTo,
    required this.isSending,
    required this.onAttach,
    required this.onCancelReply,
    required this.onRemoveImage,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: BoxDecoration(
          color: theme.cardColor,
          border: Border(
            top: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (replyingTo != null) ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 64),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _ReplyQuote(
                            authorName: replyingTo!.authorName,
                            content: replyingTo!.content,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Отменить ответ',
                          visualDensity: VisualDensity.compact,
                          onPressed: onCancelReply,
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (pickedImages.isNotEmpty) ...[
                  SizedBox(
                    height: 72,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemBuilder: (context, index) => _ImagePreviewTile(
                        size: 72,
                        image: Image.memory(
                          pickedImages[index].bytes,
                          fit: BoxFit.cover,
                        ),
                        onRemove: () => onRemoveImage(index),
                      ),
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 8),
                      itemCount: pickedImages.length,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Прикрепить изображение',
                      onPressed: isSending ? null : onAttach,
                      icon: const Icon(Icons.add_photo_alternate_rounded),
                    ),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Написать ответ...',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filled(
                      onPressed: isSending ? null : onSend,
                      icon: isSending
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
class _EditPostSheet extends StatefulWidget {
  final ForumPost post;

  const _EditPostSheet({required this.post});

  @override
  State<_EditPostSheet> createState() => _EditPostSheetState();
}

class _EditPostSheetState extends State<_EditPostSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  final ImagePicker _imagePicker = ImagePicker();
  late final Set<String> _selectedTopics;
  late final List<String> _imageUrls;
  final List<_PickedForumImage> _pickedImages = [];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.post.title);
    _contentController = TextEditingController(text: widget.post.content);
    _selectedTopics = Set.of(widget.post.topics);
    _imageUrls = List.of(widget.post.imageUrls);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final files = await _imagePicker.pickMultiImage(imageQuality: 85);
    if (!mounted || files.isEmpty) return;
    final picked = <_PickedForumImage>[];
    for (final file in files) {
      picked.add(
        _PickedForumImage(file: file, bytes: await file.readAsBytes()),
      );
    }
    setState(() => _pickedImages.addAll(picked));
  }

  void _submit() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty ||
        (content.isEmpty && _imageUrls.isEmpty && _pickedImages.isEmpty) ||
        _selectedTopics.isEmpty) {
      return;
    }
    Navigator.pop(
      context,
      _ForumPostDraft(
        title: title,
        content: content,
        topics: ForumTopics.categories.where(_selectedTopics.contains).toList(),
        imageUrls: List.of(_imageUrls),
        pickedImages: List.of(_pickedImages),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Редактировать пост',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Заголовок'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ForumTopics.categories.map((topic) {
                  return FilterChip(
                    label: Text(topic),
                    selected: _selectedTopics.contains(topic),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedTopics.add(topic);
                        } else {
                          _selectedTopics.remove(topic);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _contentController,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(labelText: 'Сообщение'),
              ),
              const SizedBox(height: 12),
              _EditableImages(
                imageUrls: _imageUrls,
                pickedImages: _pickedImages,
                onPickImages: _pickImages,
                onRemoveUrl: (index) =>
                    setState(() => _imageUrls.removeAt(index)),
                onRemovePicked: (index) =>
                    setState(() => _pickedImages.removeAt(index)),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _submit,
                child: const Text('Сохранить'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditCommentSheet extends StatefulWidget {
  final ForumComment comment;

  const _EditCommentSheet({required this.comment});

  @override
  State<_EditCommentSheet> createState() => _EditCommentSheetState();
}

class _EditCommentSheetState extends State<_EditCommentSheet> {
  late final TextEditingController _contentController;
  final ImagePicker _imagePicker = ImagePicker();
  late final List<String> _imageUrls;
  final List<_PickedForumImage> _pickedImages = [];

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController(text: widget.comment.content);
    _imageUrls = List.of(widget.comment.imageUrls);
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final files = await _imagePicker.pickMultiImage(imageQuality: 85);
    if (!mounted || files.isEmpty) return;
    final picked = <_PickedForumImage>[];
    for (final file in files) {
      picked.add(
        _PickedForumImage(file: file, bytes: await file.readAsBytes()),
      );
    }
    setState(() => _pickedImages.addAll(picked));
  }

  void _submit() {
    final content = _contentController.text.trim();
    if (content.isEmpty && _imageUrls.isEmpty && _pickedImages.isEmpty) return;
    Navigator.pop(
      context,
      _ForumCommentDraft(
        content: content,
        imageUrls: List.of(_imageUrls),
        pickedImages: List.of(_pickedImages),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Редактировать сообщение',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _contentController,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(labelText: 'Сообщение'),
              ),
              const SizedBox(height: 12),
              _EditableImages(
                imageUrls: _imageUrls,
                pickedImages: _pickedImages,
                onPickImages: _pickImages,
                onRemoveUrl: (index) =>
                    setState(() => _imageUrls.removeAt(index)),
                onRemovePicked: (index) =>
                    setState(() => _pickedImages.removeAt(index)),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _submit,
                child: const Text('Сохранить'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditableImages extends StatelessWidget {
  final List<String> imageUrls;
  final List<_PickedForumImage> pickedImages;
  final VoidCallback onPickImages;
  final ValueChanged<int> onRemoveUrl;
  final ValueChanged<int> onRemovePicked;

  const _EditableImages({
    required this.imageUrls,
    required this.pickedImages,
    required this.onPickImages,
    required this.onRemoveUrl,
    required this.onRemovePicked,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: onPickImages,
          icon: const Icon(Icons.add_photo_alternate_rounded),
          label: const Text('Прикрепить изображения'),
        ),
        if (imageUrls.isNotEmpty || pickedImages.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < imageUrls.length; i++)
                _ImagePreviewTile(
                  image: Image.network(
                    imageUrls[i],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image_rounded),
                  ),
                  onRemove: () => onRemoveUrl(i),
                ),
              for (var i = 0; i < pickedImages.length; i++)
                _ImagePreviewTile(
                  image: Image.memory(pickedImages[i].bytes, fit: BoxFit.cover),
                  onRemove: () => onRemovePicked(i),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ForumImageStrip extends StatelessWidget {
  final List<String> imageUrls;

  const _ForumImageStrip({required this.imageUrls});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final imageUrl = imageUrls[index];
          final resolvedImageUrl = ApiService.resolveResourceUrl(imageUrl);
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () => _showImagePreview(context, resolvedImageUrl),
              child: Image.network(
                resolvedImageUrl,
                width: 160,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 160,
                  height: 120,
                  color: colorScheme.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_rounded),
                ),
              ),
            ),
          );
        },
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemCount: imageUrls.length,
      ),
    );
  }
}

class _ReplyQuote extends StatelessWidget {
  final String? authorName;
  final String? content;
  final bool compact;

  const _ReplyQuote({
    required this.authorName,
    required this.content,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final text = (content ?? '').trim().isEmpty
        ? 'Изображение'
        : content!.trim();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 6 : 8),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: colorScheme.primary, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (authorName ?? 'Сообщение').trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            text,
            maxLines: compact ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImagePreviewTile extends StatelessWidget {
  final Image image;
  final VoidCallback onRemove;
  final double size;

  const _ImagePreviewTile({
    required this.image,
    required this.onRemove,
    this.size = 104,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: size,
            height: size,
            color: colorScheme.surfaceContainerHighest,
            child: image,
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: Material(
            color: colorScheme.surface.withValues(alpha: 0.86),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 18),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TopicPill extends StatelessWidget {
  final String text;

  const _TopicPill({required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.85),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PickedForumImage {
  final XFile file;
  final Uint8List bytes;

  const _PickedForumImage({required this.file, required this.bytes});
}

class _ForumPostDraft {
  final String title;
  final String content;
  final List<String> topics;
  final List<String> imageUrls;
  final List<_PickedForumImage> pickedImages;

  const _ForumPostDraft({
    required this.title,
    required this.content,
    required this.topics,
    required this.imageUrls,
    required this.pickedImages,
  });
}

class _ForumCommentDraft {
  final String content;
  final List<String> imageUrls;
  final List<_PickedForumImage> pickedImages;

  const _ForumCommentDraft({
    required this.content,
    required this.imageUrls,
    required this.pickedImages,
  });
}

String _initial(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '?';
  return trimmed.characters.first.toUpperCase();
}

String? _visibleUserAvatarUrl(String value) {
  final avatarUrl = value.trim();
  if (avatarUrl.contains('/api/uploads/user-avatars/')) {
    return avatarUrl;
  }

  return null;
}

String? _formatForumTimestamp(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(value.trim());
  if (parsed == null) return null;
  final localTime = parsed.isUtc ? parsed.toLocal() : parsed;
  return DateFormat('dd.MM.yyyy HH:mm').format(localTime);
}

void _showImagePreview(BuildContext context, String imageUrl) {
  final resolvedImageUrl = ApiService.resolveResourceUrl(imageUrl);
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 5,
            child: Image.network(
              resolvedImageUrl,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.broken_image_rounded, color: Colors.white),
            ),
          ),
        ),
      ),
    ),
  );
}



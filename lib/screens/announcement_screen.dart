import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/announcement.dart';
import '../models/poll.dart';
import '../models/user.dart';
import '../services/announcement_service.dart';
import '../services/api_service.dart';
import '../services/poll_service.dart';
import 'profile_screen.dart';

enum _CreateContentType { announcement, poll }

const _audiences = ['ALL', 'STUDENTS', 'TEACHERS', 'ADMINS', 'GROUP'];

class _AnnouncementDraft {
  final String title;
  final String description;
  final String audience;
  final String? targetGroupName;
  final List<String> imageUrls;
  final List<String> attachmentUrls;
  final List<_PickedAnnouncementImage> pickedImages;
  final bool pinned;
  final DateTime? expiresAt;

  const _AnnouncementDraft({
    required this.title,
    required this.description,
    required this.audience,
    this.targetGroupName,
    required this.imageUrls,
    this.attachmentUrls = const [],
    required this.pickedImages,
    required this.pinned,
    this.expiresAt,
  });
}

class _PickedAnnouncementImage {
  final XFile file;
  final Uint8List bytes;

  const _PickedAnnouncementImage({required this.file, required this.bytes});
}

class _PollDraft {
  final String question;
  final List<String> options;
  final bool anonymous;
  final DateTime? expiresAt;

  const _PollDraft({
    required this.question,
    required this.options,
    required this.anonymous,
    this.expiresAt,
  });
}

class AnnouncementScreen extends StatefulWidget {
  final User? user;

  const AnnouncementScreen({super.key, this.user});

  @override
  State<AnnouncementScreen> createState() => _AnnouncementScreenState();
}

class _AnnouncementScreenState extends State<AnnouncementScreen> {
  final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  List<Announcement> _announcements = [];
  List<Poll> polls = [];
  bool _loading = true;
  String? _error;

  bool get _canManageFeed {
    final role = widget.user?.role.toUpperCase();
    return role == 'TEACHER' || role == 'ADMIN' || role == 'ADMINISTRATOR';
  }

  bool get _isAdmin {
    final role = widget.user?.role.toUpperCase();
    return role == 'ADMIN' || role == 'ADMINISTRATOR';
  }

  @override
  void initState() {
    super.initState();
    _loadFeed(showLoader: false);
  }

  Future<void> _loadFeed({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final result = await Future.wait<dynamic>([
        AnnouncementService.fetchAnnouncements(userId: widget.user?.id),
        PollService.fetchPolls(userId: widget.user?.id),
      ]);

      if (!mounted) return;

      setState(() {
        _announcements = result[0] as List<Announcement>;
        polls = result[1] as List<Poll>;
        _error = null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Не удалось загрузить объявления';
        _loading = false;
      });
    }
  }

  Future<void> _openCreateFlow() async {
    final type = await Navigator.push<_CreateContentType>(
      context,
      MaterialPageRoute(builder: (_) => const _CreateContentScreen()),
    );

    if (!mounted || type == null) return;

    if (type == _CreateContentType.announcement) {
      final draft = await Navigator.push<_AnnouncementDraft>(
        context,
        MaterialPageRoute(builder: (_) => const _CreateAnnouncementScreen()),
      );

      if (!mounted || draft == null) return;
      await _publishAnnouncement(draft);
    } else {
      final draft = await Navigator.push<_PollDraft>(
        context,
        MaterialPageRoute(builder: (_) => const _CreatePollScreen()),
      );

      if (!mounted || draft == null) return;
      _publishPoll(draft);
    }
  }

  Future<void> _publishAnnouncement(_AnnouncementDraft draft) async {
    final user = widget.user;
    final authorName = user?.name ?? 'Администрация';
    final authorRole = user?.role ?? 'ADMIN';
    late final List<String> imageUrls;
    try {
      imageUrls = await _resolveImageUrls(draft);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось загрузить изображения')),
      );
      return;
    }
    if (!mounted) return;

    final tempId = DateTime.now().microsecondsSinceEpoch.toString();
    final announcement = Announcement(
      id: tempId,
      title: draft.title,
      description: draft.description,
      date: DateTime.now(),
      authorId: user?.id,
      authorName: authorName,
      authorRole: authorRole,
      audience: draft.audience,
      targetGroupName: draft.targetGroupName,
      imageUrls: imageUrls,
      attachmentUrls: draft.attachmentUrls,
      pinned: draft.pinned,
      expiresAt: draft.expiresAt,
    );

    setState(() {
      _announcements.insert(0, announcement);
      _error = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Объявление отправлено')));

    unawaited(
      AnnouncementService.createAnnouncement(
            title: draft.title,
            description: draft.description,
            authorId: user?.id ?? 0,
            authorName: authorName,
            authorRole: authorRole,
            audience: draft.audience,
            targetGroupName: draft.targetGroupName,
            imageUrls: imageUrls,
            attachmentUrls: draft.attachmentUrls,
            pinned: draft.pinned,
            expiresAt: draft.expiresAt,
          )
          .then((savedAnnouncement) {
            if (!mounted) return;
            setState(() {
              final index = _announcements.indexWhere(
                (item) => item.id == tempId,
              );
              if (index != -1) _announcements[index] = savedAnnouncement;
            });
          })
          .catchError((_) {
            if (!mounted) return;
            setState(() {
              _announcements.removeWhere((item) => item.id == tempId);
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Сервер не подтвердил объявление')),
            );
          }),
    );
  }

  Future<List<String>> _resolveImageUrls(_AnnouncementDraft draft) async {
    final uploadedUrls = <String>[];
    for (final image in draft.pickedImages) {
      uploadedUrls.add(
        await AnnouncementService.uploadAnnouncementImage(
          fileName: image.file.name,
          bytes: image.bytes,
        ),
      );
    }
    return [...draft.imageUrls, ...uploadedUrls];
  }

  void _publishPoll(_PollDraft draft) {
    final user = widget.user;
    final authorName = user?.name ?? 'Администрация';
    final authorRole = user?.role ?? 'ADMIN';
    final tempId = DateTime.now().microsecondsSinceEpoch.toString();
    final poll = Poll.create(
      id: tempId,
      question: draft.question,
      options: draft.options,
      date: DateTime.now(),
      authorId: user?.id,
      authorName: authorName,
      authorRole: authorRole,
      anonymous: draft.anonymous,
      expiresAt: draft.expiresAt,
    );

    setState(() {
      polls.insert(0, poll);
      _error = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Опрос отправлен')));

    unawaited(
      PollService.createPoll(
            question: draft.question,
            options: draft.options,
            authorId: user?.id ?? 0,
            authorName: authorName,
            authorRole: authorRole,
            anonymous: draft.anonymous,
            expiresAt: draft.expiresAt,
          )
          .then((savedPoll) {
            if (!mounted) return;
            setState(() {
              final index = polls.indexWhere((item) => item.id == tempId);
              if (index != -1) polls[index] = savedPoll;
            });
          })
          .catchError((_) {
            if (!mounted) return;
            setState(() {
              polls.removeWhere((item) => item.id == tempId);
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Сервер не подтвердил опрос')),
            );
          }),
    );
  }

  Future<void> _editAnnouncement(Announcement announcement) async {
    final requesterId = widget.user?.id;
    if (requesterId == null) return;

    final draft = await Navigator.push<_AnnouncementDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => _CreateAnnouncementScreen(initial: announcement),
      ),
    );
    if (!mounted || draft == null) return;

    try {
      final imageUrls = await _resolveImageUrls(draft);
      final updated = await AnnouncementService.updateAnnouncement(
        id: announcement.id,
        title: draft.title,
        description: draft.description,
        requesterId: requesterId,
        audience: draft.audience,
        targetGroupName: draft.targetGroupName,
        imageUrls: imageUrls,
        attachmentUrls: draft.attachmentUrls,
        pinned: draft.pinned,
        expiresAt: draft.expiresAt,
      );
      if (!mounted) return;
      setState(() {
        final index = _announcements.indexWhere(
          (item) => item.id == announcement.id,
        );
        if (index != -1) _announcements[index] = updated;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Объявление обновлено')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось обновить объявление')),
      );
    }
  }

  Future<void> _editPoll(Poll poll) async {
    final requesterId = widget.user?.id;
    if (requesterId == null) return;

    final draft = await Navigator.push<_PollDraft>(
      context,
      MaterialPageRoute(builder: (_) => _CreatePollScreen(initial: poll)),
    );
    if (!mounted || draft == null) return;

    try {
      final updated = await PollService.updatePoll(
        pollId: poll.id,
        question: draft.question,
        options: draft.options,
        requesterId: requesterId,
        anonymous: draft.anonymous,
        expiresAt: draft.expiresAt,
      );
      if (!mounted) return;
      setState(() {
        final index = polls.indexWhere((item) => item.id == poll.id);
        if (index != -1) polls[index] = updated;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Опрос обновлен')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось обновить опрос')),
      );
    }
  }

  Future<void> _deletePoll(Poll poll) async {
    final requesterId = widget.user?.id;
    if (requesterId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить опрос?'),
        content: Text(poll.question),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final removedIndex = polls.indexWhere((item) => item.id == poll.id);
    setState(() {
      polls.removeWhere((item) => item.id == poll.id);
    });

    try {
      await PollService.deletePoll(pollId: poll.id, requesterId: requesterId);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Опрос удален')));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (removedIndex >= 0 && removedIndex <= polls.length) {
          polls.insert(removedIndex, poll);
        }
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Не удалось удалить опрос')));
    }
  }

  Future<void> _deleteAnnouncement(Announcement announcement) async {
    final requesterId = widget.user?.id;
    if (requesterId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить объявление?'),
        content: Text(announcement.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final removedIndex = _announcements.indexWhere(
      (item) => item.id == announcement.id,
    );
    setState(() {
      _announcements.removeWhere((item) => item.id == announcement.id);
    });

    try {
      await AnnouncementService.deleteAnnouncement(
        id: announcement.id,
        requesterId: requesterId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Объявление удалено')));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (removedIndex >= 0 && removedIndex <= _announcements.length) {
          _announcements.insert(removedIndex, announcement);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось удалить объявление')),
      );
    }
  }

  bool _canManageAnnouncement(Announcement announcement) {
    if (!_canManageFeed) return false;
    return _isAdmin ||
        announcement.authorId == null ||
        announcement.authorId == widget.user?.id;
  }

  bool _canManagePoll(Poll poll) {
    if (!_canManageFeed) return false;
    return _isAdmin ||
        poll.authorId == null ||
        poll.authorId == widget.user?.id;
  }

  Future<void> _vote(Poll poll, String option) async {
    if (poll.selectedOption != null) return;

    final userId = widget.user?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось определить пользователя')),
      );
      return;
    }

    try {
      final updatedPoll = await PollService.vote(
        pollId: poll.id,
        option: option,
        userId: userId,
      );
      if (!mounted || updatedPoll == null) return;

      setState(() {
        final index = polls.indexWhere((item) => item.id == poll.id);
        if (index != -1) polls[index] = updatedPoll;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить голос')),
      );
    }
  }

  void _showPollResults(BuildContext context, Poll poll) {
    final totalVotes = poll.votes.values.fold<int>(0, (a, b) => a + b);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(poll.question),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: poll.options.map((option) {
              final voteCount = poll.votes[option] ?? 0;
              final percent = totalVotes > 0
                  ? (voteCount / totalVotes * 100).round()
                  : 0;
              final voters = poll.voters[option] ?? const <String>[];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(option)),
                        Text('$percent% ($voteCount)'),
                      ],
                    ),
                    if (!poll.anonymous && voters.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          voters.join(', '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAuthorProfile(int? userId) async {
    final currentUser = widget.user;
    if (userId == null || currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Профиль пользователя недоступен')),
      );
      return;
    }

    try {
      final targetUser = userId == currentUser.id
          ? currentUser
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
            currentUser: currentUser,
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Объявления')),
      floatingActionButton: _canManageFeed
          ? FloatingActionButton.extended(
              onPressed: _openCreateFlow,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Добавить'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => _loadFeed(showLoader: false),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 220),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 180),
          Center(child: Text(_error!)),
        ],
      );
    }

    final items = [
      ..._announcements.map((a) => {'type': 'announcement', 'data': a}),
      ...polls.map((p) => {'type': 'poll', 'data': p}),
    ];

    items.sort((a, b) {
      final DateTime aDate = a['type'] == 'announcement'
          ? (a['data'] as Announcement).date
          : (a['data'] as Poll).date;
      final DateTime bDate = b['type'] == 'announcement'
          ? (b['data'] as Announcement).date
          : (b['data'] as Poll).date;
      return bDate.compareTo(aDate);
    });

    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 120),
          Icon(Icons.campaign_outlined, size: 56),
          SizedBox(height: 16),
          Center(
            child: Text(
              'Пока нет объявлений и опросов',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        if (item['type'] == 'announcement') {
          final announcement = item['data'] as Announcement;
          return _AnnouncementCard(
            announcement: announcement,
            formattedDate: _dateFormat.format(announcement.date),
            expiresAt: announcement.expiresAt == null
                ? null
                : _dateFormat.format(announcement.expiresAt!),
            canManage: _canManageAnnouncement(announcement),
            canReport: false,
            onEdit: () => _editAnnouncement(announcement),
            onDelete: () => _deleteAnnouncement(announcement),
            onReport: () {},
            onAuthorTap: () => _openAuthorProfile(announcement.authorId),
          );
        }

        final poll = item['data'] as Poll;
        return _PollCard(
          poll: poll,
          formattedDate: _dateFormat.format(poll.date),
          expiresAt: poll.expiresAt == null
              ? null
              : _dateFormat.format(poll.expiresAt!),
          onVote: _vote,
          onShowResults: _showPollResults,
          canManage: _canManagePoll(poll),
          onEdit: () => _editPoll(poll),
          onDelete: () => _deletePoll(poll),
          onAuthorTap: () => _openAuthorProfile(poll.authorId),
        );
      },
    );
  }
}

class _CreateContentScreen extends StatelessWidget {
  const _CreateContentScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Добавить')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(18),
              leading: const Icon(Icons.campaign_rounded),
              title: const Text('Объявление'),
              subtitle: const Text('Текст, аудитория, срок и изображения'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  Navigator.pop(context, _CreateContentType.announcement),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(18),
              leading: const Icon(Icons.poll_rounded),
              title: const Text('Опрос'),
              subtitle: const Text('Анонимный или открытый опрос со сроком'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, _CreateContentType.poll),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateAnnouncementScreen extends StatefulWidget {
  final Announcement? initial;

  const _CreateAnnouncementScreen({this.initial});

  @override
  State<_CreateAnnouncementScreen> createState() =>
      _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState extends State<_CreateAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _targetGroupController = TextEditingController();
  final _imagePicker = ImagePicker();
  final List<String> _existingImageUrls = [];
  final List<String> _existingAttachmentUrls = [];
  final List<_PickedAnnouncementImage> _pickedImages = [];
  String _audience = 'ALL';
  bool _pinned = false;
  DateTime? _expiresAt;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial == null) return;
    _titleController.text = initial.title;
    _descriptionController.text = initial.description;
    _targetGroupController.text = initial.targetGroupName ?? '';
    _audience = _audiences.contains(initial.audience)
        ? initial.audience
        : 'ALL';
    _pinned = initial.pinned;
    _expiresAt = initial.expiresAt;
    _existingImageUrls.addAll(initial.imageUrls);
    _existingAttachmentUrls.addAll(initial.attachmentUrls);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetGroupController.dispose();
    super.dispose();
  }

  Future<void> _pickImagesFromGallery() async {
    final files = await _imagePicker.pickMultiImage(imageQuality: 85);
    if (!mounted || files.isEmpty) return;
    final picked = <_PickedAnnouncementImage>[];
    for (final file in files) {
      picked.add(
        _PickedAnnouncementImage(file: file, bytes: await file.readAsBytes()),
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
    final picked = _PickedAnnouncementImage(
      file: file,
      bytes: await file.readAsBytes(),
    );
    setState(() {
      _pickedImages.add(picked);
    });
  }

  void _removeExistingImage(int index) {
    setState(() {
      _existingImageUrls.removeAt(index);
    });
  }

  void _removePickedImage(int index) {
    setState(() {
      _pickedImages.removeAt(index);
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

  bool get _hasImages {
    return _existingImageUrls.isNotEmpty || _pickedImages.isNotEmpty;
  }

  List<Widget> _buildImagePreviewTiles() {
    final tiles = <Widget>[];
    for (var i = 0; i < _existingImageUrls.length; i++) {
      tiles.add(
        _ImagePreviewTile(
          image: Image.network(
            _existingImageUrls[i],
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.broken_image_rounded),
          ),
          onRemove: () => _removeExistingImage(i),
        ),
      );
    }
    for (var i = 0; i < _pickedImages.length; i++) {
      tiles.add(
        _ImagePreviewTile(
          image: Image.memory(_pickedImages[i].bytes, fit: BoxFit.cover),
          onRemove: () => _removePickedImage(i),
        ),
      );
    }
    return tiles;
  }

  Future<void> _pickExpiration() async {
    final now = DateTime.now();
    final initial = _expiresAt ?? now.add(const Duration(days: 7));
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now)
          ? initial
          : now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _expiresAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final targetGroupName = _audience == 'GROUP'
        ? _targetGroupController.text.trim()
        : null;

    Navigator.pop(
      context,
      _AnnouncementDraft(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        audience: _audience,
        targetGroupName: targetGroupName?.isEmpty == true
            ? null
            : targetGroupName,
        imageUrls: List.of(_existingImageUrls),
        attachmentUrls: List.of(_existingAttachmentUrls),
        pickedImages: List.of(_pickedImages),
        pinned: _pinned,
        expiresAt: _expiresAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm');
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Редактировать объявление' : 'Новое объявление',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Заголовок',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите заголовок';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              minLines: 6,
              maxLines: 10,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Текст объявления',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите текст объявления';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _audience,
              decoration: const InputDecoration(
                labelText: 'Аудитория',
                prefixIcon: Icon(Icons.groups_rounded),
              ),
              items: _audiences
                  .map(
                    (audience) => DropdownMenuItem(
                      value: audience,
                      child: Text(_audienceLabel(audience)),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _audience = value ?? 'ALL'),
            ),
            if (_audience == 'GROUP') ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _targetGroupController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Группа',
                  prefixIcon: Icon(Icons.badge_rounded),
                ),
                validator: (value) {
                  if (_audience == 'GROUP' &&
                      (value == null || value.trim().isEmpty)) {
                    return 'Введите группу';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _pinned,
              onChanged: (value) => setState(() => _pinned = value),
              title: const Text('Закрепить'),
              secondary: const Icon(Icons.push_pin_rounded),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_available_rounded),
              title: Text(
                _expiresAt == null
                    ? 'Без срока действия'
                    : 'До ${dateFormat.format(_expiresAt!)}',
              ),
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    tooltip: 'Выбрать срок',
                    icon: const Icon(Icons.edit_calendar_rounded),
                    onPressed: _pickExpiration,
                  ),
                  if (_expiresAt != null)
                    IconButton(
                      tooltip: 'Убрать срок',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() => _expiresAt = null),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Изображения',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _showImageSourceSheet,
                  icon: const Icon(Icons.add_photo_alternate_rounded),
                  label: const Text('Добавить'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_hasImages)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _buildImagePreviewTiles(),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colorScheme.outlineVariant),
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.35,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.image_rounded),
                    SizedBox(width: 12),
                    Expanded(child: Text('Изображения не выбраны')),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.send_rounded),
              label: Text(_isEditing ? 'Сохранить' : 'Опубликовать'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePreviewTile extends StatelessWidget {
  final Image image;
  final VoidCallback onRemove;

  const _ImagePreviewTile({required this.image, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 104,
            height: 104,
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

class _CreatePollScreen extends StatefulWidget {
  final Poll? initial;

  const _CreatePollScreen({this.initial});

  @override
  State<_CreatePollScreen> createState() => _CreatePollScreenState();
}

class _CreatePollScreenState extends State<_CreatePollScreen> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final _optionControllers = [TextEditingController(), TextEditingController()];
  bool _anonymous = true;
  DateTime? _expiresAt;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial == null) return;
    _questionController.text = initial.question;
    _anonymous = initial.anonymous;
    _expiresAt = initial.expiresAt;
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    _optionControllers
      ..clear()
      ..addAll(
        initial.options.map((option) => TextEditingController(text: option)),
      );
    while (_optionControllers.length < 2) {
      _optionControllers.add(TextEditingController());
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    setState(() {
      _optionControllers.add(TextEditingController());
    });
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= 2) return;

    final controller = _optionControllers.removeAt(index);
    controller.dispose();
    setState(() {});
  }

  Future<void> _pickExpiration() async {
    final now = DateTime.now();
    final initial = _expiresAt ?? now.add(const Duration(days: 7));
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now)
          ? initial
          : now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _expiresAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final options = _optionControllers
        .map((controller) => controller.text.trim())
        .where((option) => option.isNotEmpty)
        .toList();

    if (options.toSet().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Добавьте минимум два разных варианта')),
      );
      return;
    }

    Navigator.pop(
      context,
      _PollDraft(
        question: _questionController.text.trim(),
        options: options,
        anonymous: _anonymous,
        expiresAt: _expiresAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm');
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Редактировать опрос' : 'Новый опрос'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _questionController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Вопрос',
                prefixIcon: Icon(Icons.help_outline_rounded),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите вопрос';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: !_anonymous,
              onChanged: (value) => setState(() => _anonymous = !value),
              title: const Text('Открытый опрос'),
              subtitle: const Text(
                'В результатах будут видны имена участников',
              ),
              secondary: const Icon(Icons.visibility_rounded),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_available_rounded),
              title: Text(
                _expiresAt == null
                    ? 'Без срока действия'
                    : 'До ${dateFormat.format(_expiresAt!)}',
              ),
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    tooltip: 'Выбрать срок',
                    icon: const Icon(Icons.edit_calendar_rounded),
                    onPressed: _pickExpiration,
                  ),
                  if (_expiresAt != null)
                    IconButton(
                      tooltip: 'Убрать срок',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() => _expiresAt = null),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Варианты ответа',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ..._optionControllers.asMap().entries.map((entry) {
              final index = entry.key;
              final controller = entry.value;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextFormField(
                  controller: controller,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Вариант ${index + 1}',
                    prefixIcon: const Icon(Icons.radio_button_off),
                    suffixIcon: _optionControllers.length > 2
                        ? IconButton(
                            tooltip: 'Удалить вариант',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => _removeOption(index),
                          )
                        : null,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введите вариант ответа';
                    }
                    return null;
                  },
                ),
              );
            }),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addOption,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Добавить вариант'),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.send_rounded),
              label: Text(_isEditing ? 'Сохранить' : 'Опубликовать'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final Announcement announcement;
  final String formattedDate;
  final String? expiresAt;
  final bool canManage;
  final bool canReport;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReport;
  final VoidCallback onAuthorTap;

  const _AnnouncementCard({
    required this.announcement,
    required this.formattedDate,
    required this.expiresAt,
    required this.canManage,
    required this.canReport,
    required this.onEdit,
    required this.onDelete,
    required this.onReport,
    required this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final author = announcement.authorName.trim().isEmpty
        ? 'Администрация'
        : announcement.authorName.trim();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(0, 0, 0, 12),
      padding: const EdgeInsets.all(16),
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
                CircleAvatar(
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.14),
                  child: Icon(
                    Icons.campaign_rounded,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        announcement.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onAuthorTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '$author • $formattedDate',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (canManage || canReport)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                      if (value == 'report') onReport();
                    },
                    itemBuilder: (context) => [
                      if (canManage)
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Редактировать'),
                        ),
                      if (canManage)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Удалить'),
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetaChip(
                  icon: Icons.groups_rounded,
                  label: _audienceLabel(announcement.audience),
                ),
                if (announcement.targetGroupName?.isNotEmpty == true)
                  _MetaChip(
                    icon: Icons.badge_rounded,
                    label: announcement.targetGroupName!,
                  ),
                if (announcement.pinned)
                  const _MetaChip(
                    icon: Icons.push_pin_rounded,
                    label: 'Закреплено',
                  ),
                if (expiresAt != null)
                  _MetaChip(
                    icon: Icons.event_available_rounded,
                    label: 'До $expiresAt',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              announcement.description,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
            ),
            if (announcement.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: () => _showImagePreview(
                        context,
                        ApiService.resolveResourceUrl(
                          announcement.imageUrls[index],
                        ),
                      ),
                      child: Image.network(
                        ApiService.resolveResourceUrl(
                          announcement.imageUrls[index],
                        ),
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
                  ),
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemCount: announcement.imageUrls.length,
                ),
              ),
            ],
            if (announcement.attachmentUrls.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: announcement.attachmentUrls
                    .map(
                      (url) => InputChip(
                        avatar: const Icon(Icons.attach_file_rounded),
                        label: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: Text(
                            _fileNameFromUrl(url),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        onPressed: () => _openAttachment(context, url),
                        deleteIcon: const Icon(Icons.download_rounded),
                        onDeleted: () => _downloadAttachment(context, url),
                        deleteButtonTooltipMessage: 'Скачать',
                        tooltip: 'Открыть',
                      ),
                    )
                    .toList(),
              ),
            ],
            if (announcement.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _downloadAttachment(
                    context,
                    announcement.imageUrls.first,
                  ),
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Скачать изображение'),
                        ),
              ),
            ],
          ],
        ),
    );
  }

  void _showImagePreview(BuildContext context, String imageUrl) {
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
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.broken_image_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAttachment(BuildContext context, String url) async {
    final uri = Uri.tryParse(ApiService.resolveResourceUrl(url));
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Некорректная ссылка на файл')),
      );
      return;
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть файл')),
      );
    }
  }

  Future<void> _downloadAttachment(BuildContext context, String url) async {
    final uri = Uri.tryParse(ApiService.resolveDownloadUrl(url));
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Некорректная ссылка на файл')),
      );
      return;
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось скачать файл')),
      );
    }
  }

  String _fileNameFromUrl(String url) {
    final uri = Uri.tryParse(url);
    final segment = uri?.pathSegments.isNotEmpty == true
        ? uri!.pathSegments.last
        : url.split('/').last;
    return Uri.decodeComponent(segment.isEmpty ? 'Файл' : segment);
  }
}

class _PollCard extends StatelessWidget {
  final Poll poll;
  final String formattedDate;
  final String? expiresAt;
  final Future<void> Function(Poll poll, String option) onVote;
  final void Function(BuildContext context, Poll poll) onShowResults;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAuthorTap;

  const _PollCard({
    required this.poll,
    required this.formattedDate,
    required this.expiresAt,
    required this.onVote,
    required this.onShowResults,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
    required this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalVotes = poll.votes.values.fold<int>(0, (a, b) => a + b);
    final theme = Theme.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final author = poll.authorName.trim().isEmpty
        ? 'Администрация'
        : poll.authorName.trim();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.secondary.withValues(
                    alpha: 0.14,
                  ),
                  child: Icon(Icons.poll_rounded, color: colorScheme.secondary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poll.question,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onAuthorTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '$author • $formattedDate',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (canManage)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Редактировать'),
                      ),
                      PopupMenuItem(value: 'delete', child: Text('Удалить')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetaChip(
                  icon: poll.anonymous
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  label: poll.anonymous ? 'Анонимный' : 'Открытый',
                ),
                if (expiresAt != null)
                  _MetaChip(
                    icon: Icons.event_available_rounded,
                    label: 'До $expiresAt',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Column(
              children: poll.options.map((option) {
                final isSelected = poll.selectedOption == option;
                final voteCount = poll.votes[option] ?? 0;
                final percent = totalVotes > 0 ? voteCount / totalVotes : 0.0;

                return Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(option),
                      trailing: isSelected
                          ? Icon(Icons.check, color: colorScheme.primary)
                          : null,
                      onTap: () => onVote(poll, option),
                    ),
                    if (totalVotes > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: LinearProgressIndicator(
                          value: percent,
                          minHeight: 6,
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.outline,
                          backgroundColor: colorScheme.outlineVariant,
                        ),
                      ),
                    const SizedBox(height: 4),
                  ],
                );
              }).toList(),
            ),
            if (poll.selectedOption != null || totalVotes > 0)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => onShowResults(context, poll),
                  child: const Text('Показать результаты'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      backgroundColor: colorScheme.surfaceContainerHighest,
      side: BorderSide(color: colorScheme.outlineVariant),
      visualDensity: VisualDensity.compact,
    );
  }
}

String _audienceLabel(String audience) {
  return switch (audience.toUpperCase()) {
    'STUDENTS' => 'Студенты',
    'TEACHERS' => 'Преподаватели',
    'ADMINS' => 'Администраторы',
    'GROUP' => 'Группа',
    _ => 'Все',
  };
}

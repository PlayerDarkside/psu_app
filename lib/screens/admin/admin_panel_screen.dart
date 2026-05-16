import 'package:flutter/material.dart';

import '../../models/announcement.dart';
import '../../models/forum_post.dart';
import '../../models/interest_group.dart';
import '../../models/user.dart';
import '../../services/admin_service.dart';
import '../../services/announcement_service.dart';
import '../../services/api_service.dart';
import '../../services/interest_group_service.dart';
import '../profile_screen.dart';
import '../settings_screen.dart';

class AdminPanelScreen extends StatefulWidget {
  final User user;

  const AdminPanelScreen({super.key, required this.user});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  int _announcementCount = 0;
  int _postCount = 0;
  int _groupCount = 0;
  int _userCount = 0;

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await Future.wait<dynamic>([
        AnnouncementService.fetchAnnouncements(),
        ApiService.getForumPosts(),
        InterestGroupService.fetchGroups(),
        AdminService.fetchUsers(requesterId: widget.user.id),
      ]);

      if (!mounted) return;
      setState(() {
        _announcementCount = (result[0] as List<Announcement>).length;
        _postCount = (result[1] as List<ForumPost>).length;
        _groupCount = (result[2] as List<InterestGroup>).length;
        _userCount = (result[3] as List<User>).length;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Не удалось загрузить данные администратора';
        _loading = false;
      });
    }
  }

  Future<void> _openSection(Widget screen) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    if (mounted) {
      await _loadCounts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Администратор: ${widget.user.name}'),
        actions: [
          IconButton(
            tooltip: 'Профиль',
            icon: const Icon(Icons.person_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(user: widget.user),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _AdminEmptyState(
              icon: Icons.admin_panel_settings_outlined,
              title: _error!,
              actionLabel: 'Повторить',
              onAction: _loadCounts,
            )
          : RefreshIndicator(
              onRefresh: _loadCounts,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _SectionCard(
                    icon: Icons.campaign_rounded,
                    title: 'Объявления',
                    subtitle: 'Поиск по названию, редактирование и удаление',
                    count: _announcementCount,
                    onTap: () => _openSection(
                      _AnnouncementsAdminScreen(requesterId: widget.user.id),
                    ),
                  ),
                  _SectionCard(
                    icon: Icons.forum_rounded,
                    title: 'Форум',
                    subtitle: 'Поиск постов, редактирование и удаление',
                    count: _postCount,
                    onTap: () => _openSection(
                      _ForumPostsAdminScreen(requesterId: widget.user.id),
                    ),
                  ),
                  _SectionCard(
                    icon: Icons.diversity_3_rounded,
                    title: 'Группы по интересам',
                    subtitle: 'Добавление, поиск, редактирование и удаление',
                    count: _groupCount,
                    onTap: () => _openSection(
                      _InterestGroupsAdminScreen(requesterId: widget.user.id),
                    ),
                  ),
                  _SectionCard(
                    icon: Icons.manage_accounts_rounded,
                    title: 'Пользователи',
                    subtitle: 'Поиск и регистрация новых пользователей',
                    count: _userCount,
                    onTap: () => _openSection(
                      _UsersAdminScreen(requesterId: widget.user.id),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _AnnouncementsAdminScreen extends StatefulWidget {
  final int requesterId;

  const _AnnouncementsAdminScreen({required this.requesterId});

  @override
  State<_AnnouncementsAdminScreen> createState() =>
      _AnnouncementsAdminScreenState();
}

class _AnnouncementsAdminScreenState extends State<_AnnouncementsAdminScreen> {
  final _searchController = TextEditingController();
  List<Announcement> _announcements = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final announcements = await AnnouncementService.fetchAnnouncements();
      if (!mounted) return;
      setState(() {
        _announcements = announcements;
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

  List<Announcement> get _filteredAnnouncements {
    if (_query.isEmpty) {
      return _announcements;
    }

    return _announcements
        .where(
          (announcement) => announcement.title.toLowerCase().contains(_query),
        )
        .toList();
  }

  Future<void> _edit(Announcement announcement) async {
    final draft = await showDialog<_TextContentDraft>(
      context: context,
      builder: (_) => _TextContentDialog(
        title: 'Редактировать объявление',
        titleText: announcement.title,
        contentText: announcement.description,
        titleLabel: 'Заголовок',
        contentLabel: 'Текст объявления',
      ),
    );

    if (draft == null) return;
    await _runAction(() async {
      await AdminService.updateAnnouncement(
        announcementId: announcement.id,
        requesterId: widget.requesterId,
        title: draft.title,
        description: draft.content,
      );
    });
  }

  Future<void> _delete(Announcement announcement) async {
    if (!await _confirmDelete(
      context,
      'Удалить объявление "${announcement.title}"?',
    )) {
      return;
    }

    await _runAction(() async {
      await AdminService.deleteAnnouncement(
        announcementId: announcement.id,
        requesterId: widget.requesterId,
      );
    });
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_saving) return;
    setState(() {
      _saving = true;
    });

    try {
      await action();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Изменения сохранены')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить изменения')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final announcements = _filteredAnnouncements;

    return _AdminSectionScaffold(
      title: 'Объявления',
      loading: _loading,
      saving: _saving,
      error: _error,
      onRefresh: _load,
      emptyIcon: Icons.campaign_outlined,
      children: [
        _SearchField(controller: _searchController, label: 'Поиск по названию'),
        const SizedBox(height: 14),
        if (announcements.isEmpty)
          const _InlineEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Ничего не найдено',
          )
        else
          ...announcements.map(
            (announcement) => _AdminEntityCard(
              icon: Icons.campaign_rounded,
              title: announcement.title,
              subtitle: announcement.description,
              footer: announcement.authorName,
              onEdit: () => _edit(announcement),
              onDelete: () => _delete(announcement),
            ),
          ),
      ],
    );
  }
}

class _ForumPostsAdminScreen extends StatefulWidget {
  final int requesterId;

  const _ForumPostsAdminScreen({required this.requesterId});

  @override
  State<_ForumPostsAdminScreen> createState() => _ForumPostsAdminScreenState();
}

class _ForumPostsAdminScreenState extends State<_ForumPostsAdminScreen> {
  final _searchController = TextEditingController();
  List<ForumPost> _posts = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final posts = await ApiService.getForumPosts();
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Не удалось загрузить посты форума';
        _loading = false;
      });
    }
  }

  List<ForumPost> get _filteredPosts {
    if (_query.isEmpty) {
      return _posts;
    }

    return _posts
        .where((post) => post.title.toLowerCase().contains(_query))
        .toList();
  }

  Future<void> _edit(ForumPost post) async {
    final draft = await showDialog<_ForumPostDraft>(
      context: context,
      builder: (_) => _ForumPostDialog(post: post),
    );

    if (draft == null) return;
    await _runAction(() async {
      await AdminService.updateForumPost(
        postId: post.id,
        requesterId: widget.requesterId,
        title: draft.title,
        content: draft.content,
        topic: draft.topic,
      );
    });
  }

  Future<void> _delete(ForumPost post) async {
    if (!await _confirmDelete(context, 'Удалить пост "${post.title}"?')) {
      return;
    }

    await _runAction(() async {
      await AdminService.deleteForumPost(
        postId: post.id,
        requesterId: widget.requesterId,
      );
    });
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_saving) return;
    setState(() {
      _saving = true;
    });

    try {
      await action();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Изменения сохранены')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить изменения')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final posts = _filteredPosts;

    return _AdminSectionScaffold(
      title: 'Форум',
      loading: _loading,
      saving: _saving,
      error: _error,
      onRefresh: _load,
      emptyIcon: Icons.forum_outlined,
      children: [
        _SearchField(controller: _searchController, label: 'Поиск по названию'),
        const SizedBox(height: 14),
        if (posts.isEmpty)
          const _InlineEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Ничего не найдено',
          )
        else
          ...posts.map(
            (post) => _AdminEntityCard(
              icon: Icons.forum_rounded,
              title: post.title,
              subtitle: post.content,
              footer: '${post.authorName} • ${post.topic}',
              onEdit: () => _edit(post),
              onDelete: () => _delete(post),
            ),
          ),
      ],
    );
  }
}

class _InterestGroupsAdminScreen extends StatefulWidget {
  final int requesterId;

  const _InterestGroupsAdminScreen({required this.requesterId});

  @override
  State<_InterestGroupsAdminScreen> createState() =>
      _InterestGroupsAdminScreenState();
}

class _InterestGroupsAdminScreenState
    extends State<_InterestGroupsAdminScreen> {
  final _searchController = TextEditingController();
  List<InterestGroup> _groups = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final groups = await InterestGroupService.fetchGroups();
      if (!mounted) return;
      setState(() {
        _groups = groups;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Не удалось загрузить группы';
        _loading = false;
      });
    }
  }

  List<InterestGroup> get _filteredGroups {
    if (_query.isEmpty) {
      return _groups;
    }

    return _groups
        .where((group) => group.name.toLowerCase().contains(_query))
        .toList();
  }

  Future<void> _create() async {
    final draft = await showDialog<_InterestGroupDraft>(
      context: context,
      builder: (_) => const _InterestGroupDialog(),
    );

    if (draft == null) return;
    await _runAction(() async {
      await AdminService.createInterestGroup(
        requesterId: widget.requesterId,
        description: draft.description,
        linkUrl: draft.linkUrl,
      );
    });
  }

  Future<void> _edit(InterestGroup group) async {
    final draft = await showDialog<_InterestGroupDraft>(
      context: context,
      builder: (_) => _InterestGroupDialog(group: group),
    );

    if (draft == null) return;
    await _runAction(() async {
      await AdminService.updateInterestGroup(
        groupId: group.id,
        requesterId: widget.requesterId,
        description: draft.description,
        linkUrl: draft.linkUrl,
      );
    });
  }

  Future<void> _delete(InterestGroup group) async {
    if (!await _confirmDelete(context, 'Удалить группу "${group.name}"?')) {
      return;
    }

    await _runAction(() async {
      await AdminService.deleteInterestGroup(
        groupId: group.id,
        requesterId: widget.requesterId,
      );
    });
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_saving) return;
    setState(() {
      _saving = true;
    });

    try {
      await action();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Изменения сохранены')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить изменения')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = _filteredGroups;

    return _AdminSectionScaffold(
      title: 'Группы по интересам',
      loading: _loading,
      saving: _saving,
      error: _error,
      onRefresh: _load,
      emptyIcon: Icons.diversity_3_outlined,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Добавить'),
      ),
      children: [
        _SearchField(controller: _searchController, label: 'Поиск по названию'),
        const SizedBox(height: 14),
        if (groups.isEmpty)
          const _InlineEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Ничего не найдено',
          )
        else
          ...groups.map(
            (group) => _AdminEntityCard(
              icon: Icons.diversity_3_rounded,
              imageUrl: group.avatarUrl,
              title: group.name,
              subtitle: group.description.trim().isEmpty
                  ? 'Описание не добавлено'
                  : group.description,
              footer:
                  '${group.socialLink.trim().isEmpty ? 'VK' : group.socialLink} '
                  '• Участников: ${group.membersCount}'
                  '${group.linkUrl.trim().isEmpty ? '' : ' • ${group.linkUrl}'}',
              onEdit: () => _edit(group),
              onDelete: () => _delete(group),
            ),
          ),
      ],
    );
  }
}

class _UsersAdminScreen extends StatefulWidget {
  final int requesterId;

  const _UsersAdminScreen({required this.requesterId});

  @override
  State<_UsersAdminScreen> createState() => _UsersAdminScreenState();
}

class _UsersAdminScreenState extends State<_UsersAdminScreen> {
  final _searchController = TextEditingController();
  List<User> _users = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final users = await AdminService.fetchUsers(
        requesterId: widget.requesterId,
      );
      if (!mounted) return;
      setState(() {
        _users = users;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Не удалось загрузить пользователей';
        _loading = false;
      });
    }
  }

  List<User> get _filteredUsers {
    if (_query.isEmpty) {
      return _users;
    }

    return _users.where((user) {
      final name = user.name.toLowerCase();
      final email = user.email.toLowerCase();
      return name.contains(_query) || email.contains(_query);
    }).toList();
  }

  Future<void> _register() async {
    final draft = await showDialog<_UserDraft>(
      context: context,
      builder: (_) => const _UserDialog(),
    );

    if (draft == null) return;
    await _runAction(() async {
      await AdminService.registerUser(
        requesterId: widget.requesterId,
        name: draft.name,
        email: draft.email,
        password: draft.password,
        role: draft.role,
      );
    });
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_saving) return;
    setState(() {
      _saving = true;
    });

    try {
      await action();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Пользователь создан')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось создать пользователя')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = _filteredUsers;

    return _AdminSectionScaffold(
      title: 'Пользователи',
      loading: _loading,
      saving: _saving,
      error: _error,
      onRefresh: _load,
      emptyIcon: Icons.manage_accounts_outlined,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _register,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Создать'),
      ),
      children: [
        _SearchField(
          controller: _searchController,
          label: 'Поиск по имени или email',
        ),
        const SizedBox(height: 14),
        if (users.isEmpty)
          const _InlineEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Ничего не найдено',
          )
        else
          ...users.map(
            (user) => _InfoEntityCard(
              icon: Icons.account_circle_rounded,
              title: user.name,
              subtitle: user.email,
              footer: _roleTitle(user.role),
            ),
          ),
      ],
    );
  }
}

class _AdminSectionScaffold extends StatelessWidget {
  final String title;
  final bool loading;
  final bool saving;
  final String? error;
  final Future<void> Function() onRefresh;
  final IconData emptyIcon;
  final List<Widget> children;
  final Widget? floatingActionButton;

  const _AdminSectionScaffold({
    required this.title,
    required this.loading,
    required this.saving,
    required this.error,
    required this.onRefresh,
    required this.emptyIcon,
    required this.children,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: floatingActionButton,
      body: Stack(
        children: [
          if (loading)
            const Center(child: CircularProgressIndicator())
          else if (error != null)
            _AdminEmptyState(
              icon: emptyIcon,
              title: error!,
              actionLabel: 'Повторить',
              onAction: onRefresh,
            )
          else
            RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                children: children,
              ),
            ),
          if (saving)
            ColoredBox(
              color: theme.colorScheme.scrim.withValues(alpha: 0.18),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  final TextEditingController controller;
  final String label;

  const _SearchField({required this.controller, required this.label});

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.isNotEmpty;
    widget.controller.addListener(_sync);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    final hasText = widget.controller.text.isNotEmpty;
    if (hasText == _hasText) return;
    setState(() {
      _hasText = hasText;
    });
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _hasText
            ? IconButton(
                tooltip: 'Очистить поиск',
                icon: const Icon(Icons.close_rounded),
                onPressed: widget.controller.clear,
              )
            : null,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: colorScheme.primary.withValues(alpha: 0.13),
                child: Icon(icon, color: colorScheme.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _CountBadge(count: count),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminEntityCard extends StatelessWidget {
  final IconData icon;
  final String imageUrl;
  final String title;
  final String subtitle;
  final String footer;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AdminEntityCard({
    required this.icon,
    this.imageUrl = '',
    required this.title,
    required this.subtitle,
    required this.onEdit,
    required this.onDelete,
    this.footer = '',
  });

  @override
  Widget build(BuildContext context) {
    return _EntityCardShell(
      icon: icon,
      imageUrl: imageUrl,
      title: title,
      subtitle: subtitle,
      footer: footer,
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          if (value == 'edit') onEdit();
          if (value == 'delete') onDelete();
        },
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'edit', child: Text('Редактировать')),
          PopupMenuItem(value: 'delete', child: Text('Удалить')),
        ],
      ),
    );
  }
}

class _InfoEntityCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String footer;

  const _InfoEntityCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.footer = '',
  });

  @override
  Widget build(BuildContext context) {
    return _EntityCardShell(
      icon: icon,
      title: title,
      subtitle: subtitle,
      footer: footer,
    );
  }
}

class _EntityCardShell extends StatelessWidget {
  final IconData icon;
  final String imageUrl;
  final String title;
  final String subtitle;
  final String footer;
  final Widget? trailing;

  const _EntityCardShell({
    required this.icon,
    this.imageUrl = '',
    required this.title,
    required this.subtitle,
    this.footer = '',
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final visibleImageUrl = imageUrl.trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: colorScheme.primary.withValues(alpha: 0.14),
              foregroundImage:
                  visibleImageUrl.isEmpty ? null : NetworkImage(visibleImageUrl),
              child: visibleImageUrl.isEmpty
                  ? Icon(icon, color: colorScheme.primary)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.3),
                  ),
                  if (footer.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      footer,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final int count;

  const _CountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        count.toString(),
        style: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _AdminEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _AdminEmptyState({
    required this.icon,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 100),
        Icon(icon, size: 58, color: colorScheme.primary),
        const SizedBox(height: 16),
        Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 18),
          FilledButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    );
  }
}

class _InlineEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;

  const _InlineEmptyState({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 72),
      child: Column(
        children: [
          Icon(icon, size: 54, color: colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _TextContentDialog extends StatefulWidget {
  final String title;
  final String titleText;
  final String contentText;
  final String titleLabel;
  final String contentLabel;

  const _TextContentDialog({
    required this.title,
    required this.titleText,
    required this.contentText,
    required this.titleLabel,
    required this.contentLabel,
  });

  @override
  State<_TextContentDialog> createState() => _TextContentDialogState();
}

class _TextContentDialogState extends State<_TextContentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.titleText);
    _contentController = TextEditingController(text: widget.contentText);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _TextContentDraft(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(labelText: widget.titleLabel),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contentController,
                minLines: 5,
                maxLines: 8,
                decoration: InputDecoration(labelText: widget.contentLabel),
                validator: _requiredValidator,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Сохранить')),
      ],
    );
  }
}

class _ForumPostDialog extends StatefulWidget {
  final ForumPost post;

  const _ForumPostDialog({required this.post});

  @override
  State<_ForumPostDialog> createState() => _ForumPostDialogState();
}

class _ForumPostDialogState extends State<_ForumPostDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _topicController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.post.title);
    _contentController = TextEditingController(text: widget.post.content);
    _topicController = TextEditingController(text: widget.post.topic);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _ForumPostDraft(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        topic: _topicController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Редактировать пост'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Заголовок'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _topicController,
                decoration: const InputDecoration(labelText: 'Тема'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contentController,
                minLines: 5,
                maxLines: 8,
                decoration: const InputDecoration(labelText: 'Текст поста'),
                validator: _requiredValidator,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Сохранить')),
      ],
    );
  }
}

class _InterestGroupDialog extends StatefulWidget {
  final InterestGroup? group;

  const _InterestGroupDialog({this.group});

  @override
  State<_InterestGroupDialog> createState() => _InterestGroupDialogState();
}

class _InterestGroupDialogState extends State<_InterestGroupDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descriptionController;
  late final TextEditingController _linkController;

  @override
  void initState() {
    super.initState();
    final group = widget.group;
    _descriptionController = TextEditingController(
      text: group?.description ?? '',
    );
    _linkController = TextEditingController(text: group?.linkUrl ?? '');
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _InterestGroupDraft(
        description: _descriptionController.text.trim(),
        linkUrl: _linkController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.group == null ? 'Новая группа' : 'Редактировать группу',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _linkController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Ссылка на группу ВК',
                  hintText: 'https://vk.com/example',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
                validator: (value) {
                  final link = value?.trim() ?? '';
                  if (link.isEmpty) {
                    return 'Укажите ссылку на группу ВК';
                  }
                  if (!link.contains('vk.com')) {
                    return 'Пока поддерживаются только группы ВК';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Краткое описание',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Сохранить')),
      ],
    );
  }
}

class _UserDialog extends StatefulWidget {
  const _UserDialog();

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _role = 'STUDENT';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _UserDraft(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: _role,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Новый пользователь'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Имя'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Пароль'),
                validator: (value) {
                  if (value == null || value.trim().length < 4) {
                    return 'Минимум 4 символа';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Роль'),
                items: const [
                  DropdownMenuItem(value: 'STUDENT', child: Text('Студент')),
                  DropdownMenuItem(
                    value: 'TEACHER',
                    child: Text('Преподаватель'),
                  ),
                  DropdownMenuItem(
                    value: 'ADMIN',
                    child: Text('Администратор'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _role = value;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Создать')),
      ],
    );
  }
}

class _TextContentDraft {
  final String title;
  final String content;

  const _TextContentDraft({required this.title, required this.content});
}

class _ForumPostDraft {
  final String title;
  final String content;
  final String topic;

  const _ForumPostDraft({
    required this.title,
    required this.content,
    required this.topic,
  });
}

class _InterestGroupDraft {
  final String description;
  final String linkUrl;

  const _InterestGroupDraft({
    required this.description,
    required this.linkUrl,
  });
}

class _UserDraft {
  final String name;
  final String email;
  final String password;
  final String role;

  const _UserDraft({
    required this.name,
    required this.email,
    required this.password,
    required this.role,
  });
}

Future<bool> _confirmDelete(BuildContext context, String title) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Подтвердите удаление'),
      content: Text(title),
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
  return result == true;
}

String? _requiredValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Заполните поле';
  }
  return null;
}

String _roleTitle(String role) {
  switch (role.toUpperCase()) {
    case 'ADMIN':
    case 'ADMINISTRATOR':
      return 'Администратор';
    case 'TEACHER':
      return 'Преподаватель';
    default:
      return 'Студент';
  }
}

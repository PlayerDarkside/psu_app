import 'package:flutter/material.dart';
import 'package:psu_app/models/user.dart';

import '../../models/forum_post.dart';
import '../../models/forum_topic.dart';
import '../../services/api_service.dart';
import '../profile_screen.dart';
import 'create_thread_screen.dart';
import 'thread_screen.dart';

class ForumScreen extends StatefulWidget {
  final User user;

  const ForumScreen({super.key, required this.user});

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  List<ForumPost> posts = [];
  List<String> topics = [ForumTopics.all];
  String selectedTopic = ForumTopics.all;
  bool isLoadingPosts = true;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    final filterTopic = selectedTopic;
    setState(() {
      isLoadingPosts = true;
    });

    final loadedPosts = await ApiService.getForumPosts();
    if (!mounted) return;

    final visibleTopics = _visibleTopicsFor(loadedPosts);
    var actualFilterTopic = filterTopic;

    if (!visibleTopics.contains(actualFilterTopic)) {
      actualFilterTopic = ForumTopics.all;
    }

    final filteredPosts = actualFilterTopic == ForumTopics.all
        ? loadedPosts
        : loadedPosts
              .where((post) => post.topics.contains(actualFilterTopic))
              .toList();

    setState(() {
      posts = filteredPosts;
      topics = visibleTopics;
      selectedTopic = actualFilterTopic;
      isLoadingPosts = false;
    });
  }

  Future<void> _openCreateThreadScreen() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CreateThreadScreen(user: widget.user)),
    );

    if (created == true && mounted) {
      await _loadPosts();
    }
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

  void _selectTopic(String topic) {
    selectedTopic = topic;
    _loadPosts();
  }

  List<String> _visibleTopicsFor(List<ForumPost> posts) {
    final usedTopics = posts.expand((post) => post.topics).toSet();
    final visibleTopics = ForumTopics.categories
        .where(usedTopics.contains)
        .toList();

    return [ForumTopics.all, ...visibleTopics];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Форум')),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateThreadScreen,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              scrollDirection: Axis.horizontal,
              itemCount: topics.length,
              itemBuilder: (_, index) {
                final topic = topics[index];

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: ChoiceChip(
                    label: Text(topic),
                    selected: selectedTopic == topic,
                    onSelected: (_) => _selectTopic(topic),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: isLoadingPosts
                ? const Center(child: CircularProgressIndicator())
                : _ForumPostList(
                    posts: posts,
                    user: widget.user,
                    onAuthorTap: _openUserProfile,
                  ),
          ),
        ],
      ),
    );
  }
}

class _ForumPostList extends StatelessWidget {
  final List<ForumPost> posts;
  final User user;
  final void Function(int? userId) onAuthorTap;

  const _ForumPostList({
    required this.posts,
    required this.user,
    required this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return const Center(child: Text('Пока нет сообщений'));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      itemCount: posts.length,
      itemBuilder: (_, index) {
        final post = posts[index];

        return _ForumPostCard(
          post: post,
          onAuthorTap: () => onAuthorTap(post.authorId),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ThreadScreen(post: post, user: user),
              ),
            );
          },
        );
      },
    );
  }
}

class _ForumPostCard extends StatelessWidget {
  final ForumPost post;
  final VoidCallback onTap;
  final VoidCallback onAuthorTap;

  const _ForumPostCard({
    required this.post,
    required this.onTap,
    required this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.75),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.18 : 0.04,
                  ),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: post.topics
                      .map((topic) => _TopicPill(text: topic))
                      .toList(),
                ),
                const SizedBox(height: 12),
                Text(
                  post.content,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurface,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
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
                          radius: 16,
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
                const SizedBox(height: 8),
                Text(
                  'Открыть обсуждение',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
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
          color: colorScheme.outlineVariant.withValues(alpha: 0.8),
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

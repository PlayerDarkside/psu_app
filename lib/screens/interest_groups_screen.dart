import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/interest_group.dart';
import '../services/interest_group_service.dart';

class InterestGroupsScreen extends StatefulWidget {
  const InterestGroupsScreen({super.key});

  @override
  State<InterestGroupsScreen> createState() => _InterestGroupsScreenState();
}

class _InterestGroupsScreenState extends State<InterestGroupsScreen> {
  late Future<List<InterestGroup>> _groupsFuture;

  @override
  void initState() {
    super.initState();
    _groupsFuture = InterestGroupService.fetchGroups();
  }

  Future<void> _refresh() async {
    setState(() {
      _groupsFuture = InterestGroupService.fetchGroups();
    });
    await _groupsFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Группы по интересам')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<InterestGroup>>(
          future: _groupsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 120),
                  Icon(Icons.groups_outlined, size: 56),
                  SizedBox(height: 16),
                  Center(child: Text('Не удалось загрузить группы')),
                ],
              );
            }

            final groups = snapshot.data ?? [];
            if (groups.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 120),
                  Icon(Icons.diversity_3_outlined, size: 56),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Пока нет групп по интересам',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: groups.length,
              itemBuilder: (context, index) {
                return _InterestGroupCard(group: groups[index]);
              },
            );
          },
        ),
      ),
    );
  }
}

class _InterestGroupCard extends StatelessWidget {
  final InterestGroup group;

  const _InterestGroupCard({required this.group});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final socialLabel = group.socialLink.trim().isEmpty
        ? 'Сообщество'
        : group.socialLink.trim();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.15),
                  foregroundImage: group.avatarUrl.trim().isEmpty
                      ? null
                      : NetworkImage(group.avatarUrl.trim()),
                  child: group.avatarUrl.trim().isEmpty
                      ? Text(
                          group.name.isEmpty
                              ? '?'
                              : group.name[0].toUpperCase(),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: colorScheme.primary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Участников: ${group.membersCount}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              group.description.trim().isEmpty
                  ? 'Описание скоро появится'
                  : group.description,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: () => _openGroup(context),
                icon: const Icon(Icons.link_rounded),
                label: Text(socialLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openGroup(BuildContext context) async {
    final webUri = _webUri();
    if (webUri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ссылка на группу пока не указана')),
      );
      return;
    }

    final appUri = _vkAppUri(webUri);
    if (appUri != null) {
      try {
        if (await launchUrl(appUri, mode: LaunchMode.externalApplication)) {
          return;
        }
      } catch (_) {}
    }

    try {
      if (await launchUrl(webUri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {}

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Не удалось открыть группу')),
    );
  }

  Uri? _webUri() {
    final value = group.linkUrl.trim();
    if (value.isEmpty) {
      return null;
    }

    final normalized = value.startsWith(RegExp(r'https?://'))
        ? value
        : 'https://$value';
    return Uri.tryParse(normalized);
  }

  Uri? _vkAppUri(Uri webUri) {
    var host = webUri.host.toLowerCase();
    if (host.startsWith('www.')) {
      host = host.substring(4);
    }
    if (host.startsWith('m.')) {
      host = host.substring(2);
    }
    if (host != 'vk.com') {
      return null;
    }

    final screenName = webUri.path.replaceFirst(RegExp(r'^/+'), '');
    if (screenName.trim().isEmpty) {
      return null;
    }

    return Uri(scheme: 'vk', host: 'vk.com', path: '/$screenName');
  }
}

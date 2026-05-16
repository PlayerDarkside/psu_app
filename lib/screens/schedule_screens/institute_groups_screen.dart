import 'package:flutter/material.dart';
import 'package:psu_app/dto/group_section.dart';

import '../../services/api_service.dart';
import 'schedule_screen.dart';

class InstituteGroupsScreen extends StatefulWidget {
  final String instituteName;
  final String instituteUrl;
  final String form;

  const InstituteGroupsScreen({
    super.key,
    required this.instituteName,
    required this.instituteUrl,
    required this.form,
  });

  @override
  State<InstituteGroupsScreen> createState() => _InstituteGroupsScreenState();
}

class _InstituteGroupsScreenState extends State<InstituteGroupsScreen> {
  late Future<List<GroupSection>> sectionsFuture;

  @override
  void initState() {
    super.initState();
    sectionsFuture = ApiService.getInstituteGroups(widget.instituteUrl);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          widget.instituteName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<List<GroupSection>>(
        future: sectionsFuture,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final sections = snap.data ?? [];

          if (sections.isEmpty) {
            return const Center(child: Text('Группы не найдены'));
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            itemCount: sections.length,
            itemBuilder: (_, sectionIndex) {
              final section = sections[sectionIndex];

              return _SectionBlock(
                section: section,
                onGroupTap: (groupName) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ScheduleScreen(
                        title: groupName,
                        groupName: groupName,
                        form: widget.form,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _SectionBlock extends StatelessWidget {
  final GroupSection section;
  final ValueChanged<String> onGroupTap;

  const _SectionBlock({required this.section, required this.onGroupTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: section.title, count: section.groups.length),
          const SizedBox(height: 12),
          ...section.groups.map(
            (group) => _GroupCard(
              title: group.name,
              onTap: () => onGroupTap(group.name),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            Icons.auto_stories_rounded,
            color: colorScheme.primary,
            size: 23,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.3,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count гр.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _GroupCard({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.groups_rounded,
                    color: colorScheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.primary,
                  size: 26,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

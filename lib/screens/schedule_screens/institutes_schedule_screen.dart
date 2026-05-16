import 'package:flutter/material.dart';

import '../../models/institute.dart';
import '../../services/api_service.dart';
import 'institute_groups_screen.dart';

class InstitutesScheduleScreen extends StatefulWidget {
  final String form;
  final String title;

  const InstitutesScheduleScreen({
    super.key,
    this.form = 'full-time',
    this.title = 'Институты',
  });

  @override
  State<InstitutesScheduleScreen> createState() =>
      _InstitutesScheduleScreenState();
}

class _InstitutesScheduleScreenState extends State<InstitutesScheduleScreen> {
  late Future<List<Institute>> institutesFuture;

  @override
  void initState() {
    super.initState();
    institutesFuture = ApiService.getInstitutes(widget.form);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<List<Institute>>(
        future: institutesFuture,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final institutes = snap.data ?? [];

          if (institutes.isEmpty) {
            return const Center(child: Text('Институты не найдены'));
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            itemCount: institutes.length,
            itemBuilder: (_, i) {
              final institute = institutes[i];

              return _InstituteCard(
                title: institute.name,
                index: i,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InstituteGroupsScreen(
                        instituteName: institute.name,
                        instituteUrl: institute.url,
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

class _InstituteCard extends StatelessWidget {
  final String title;
  final int index;
  final VoidCallback onTap;

  const _InstituteCard({
    required this.title,
    required this.index,
    required this.onTap,
  });

  IconData get icon {
    final icons = [
      Icons.language_rounded,
      Icons.account_balance_rounded,
      Icons.precision_manufacturing_rounded,
      Icons.engineering_rounded,
      Icons.psychology_alt_rounded,
      Icons.biotech_rounded,
      Icons.computer_rounded,
    ];

    return icons[index % icons.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(icon, color: colorScheme.primary, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.primary,
                    size: 24,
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

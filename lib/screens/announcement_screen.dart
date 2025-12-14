import 'package:flutter/material.dart';
import '../models/announcement.dart';
import '../models/poll.dart';
import '../services/announcement_service.dart';
import '../services/poll_service.dart';
import 'package:intl/intl.dart';

class AnnouncementScreen extends StatefulWidget {
  const AnnouncementScreen({super.key});

  @override
  State<AnnouncementScreen> createState() => _AnnouncementScreenState();
}

class _AnnouncementScreenState extends State<AnnouncementScreen> {
  late Future<List<Announcement>> announcementsFuture;
  late Future<List<Poll>> pollsFuture;
  List<Poll> polls = [];

  @override
  void initState() {
    super.initState();
    announcementsFuture = AnnouncementService.fetchAnnouncements();
    pollsFuture = PollService.fetchPolls();
    pollsFuture.then((value) => polls = value);
  }

  void _vote(Poll poll, String option) {
    setState(() {
      if (poll.selectedOption == null) {
        final newVotes = Map<String, int>.from(poll.votes);
        newVotes[option] = (newVotes[option] ?? 0) + 1;
        final index = polls.indexOf(poll);
        polls[index] = poll.copyWith(selectedOption: option, votes: newVotes);
      }
    });
  }

  void _showPollResults(BuildContext context, Poll poll) {
    final totalVotes = poll.votes.values.fold<int>(0, (a, b) => a + b);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(poll.question),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: poll.options.map((option) {
            final voteCount = poll.votes[option] ?? 0;
            final percent = totalVotes > 0 ? (voteCount / totalVotes * 100).round() : 0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(option)),
                  Text('$percent% ($voteCount)'),
                ],
              ),
            );
          }).toList(),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Объявления')),
      body: FutureBuilder<List<Announcement>>(
        future: announcementsFuture,
        builder: (context, annSnapshot) {
          if (annSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (annSnapshot.hasError) {
            return const Center(child: Text('Ошибка загрузки объявлений'));
          }

          final announcements = annSnapshot.data!;
          announcements.sort((a, b) => b.date.compareTo(a.date));

          return FutureBuilder<List<Poll>>(
            future: pollsFuture,
            builder: (context, pollSnapshot) {
              if (pollSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (pollSnapshot.hasError) {
                return const Center(child: Text('Ошибка загрузки опросов'));
              }

              final pollsData = pollSnapshot.data!;
              polls = pollsData;

              final items = [
                ...announcements.map((a) => {'type': 'announcement', 'data': a}),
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

              return ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];

                  if (item['type'] == 'announcement') {
                    final ann = item['data'] as Announcement;
                    final formattedDate =
                        DateFormat('dd.MM.yyyy').format(ann.date);

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        title: Text(
                          ann.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: Text(
                          ann.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                          formattedDate,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey),
                        ),
                      ),
                    );
                  } else {
                    final poll = item['data'] as Poll;
                    final totalVotes = poll.votes.values.fold<int>(0, (a, b) => a + b);

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              poll.question,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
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
                                          ? const Icon(Icons.check, color: Colors.blue)
                                          : null,
                                      onTap: () => _vote(poll, option),
                                    ),
                                    if (totalVotes > 0)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                        child: LinearProgressIndicator(
                                          value: percent,
                                          minHeight: 6,
                                          color: isSelected ? Colors.blue : Colors.grey,
                                          backgroundColor: Colors.grey.shade300,
                                        ),
                                      ),
                                    const SizedBox(height: 4),
                                  ],
                                );
                              }).toList(),
                            ),
                            if (poll.selectedOption != null)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => _showPollResults(context, poll),
                                  child: const Text('Показать все голоса'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

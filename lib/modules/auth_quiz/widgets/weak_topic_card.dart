import 'package:flutter/material.dart';

class TopicPerformance {
  final String topic;
  final int score;
  final int total;

  const TopicPerformance({
    required this.topic,
    required this.score,
    required this.total,
  });

  double get percentage => total == 0 ? 0 : (score / total) * 100;
}

class WeakTopicAnalyzer {
  static TopicPerformance? findWeakestTopic(List<TopicPerformance> history) {
    if (history.isEmpty) return null;

    // "DSA", "dsa " and "Dsa" are the same topic. The first spelling is shown.
    final grouped = <String, List<double>>{};
    final displayName = <String, String>{};
    for (final item in history) {
      final key = item.topic.trim().toLowerCase();
      if (key.isEmpty) continue;
      displayName.putIfAbsent(key, () => item.topic.trim());
      grouped.putIfAbsent(key, () => []).add(item.percentage);
    }

    String? weakestTopic;
    double lowestAvg = 60.0;

    grouped.forEach((key, scores) {
      final avg = scores.reduce((a, b) => a + b) / scores.length;
      if (avg < lowestAvg) {
        lowestAvg = avg;
        weakestTopic = displayName[key];
      }
    });

    if (weakestTopic == null) return null;
    return TopicPerformance(
      topic: weakestTopic!,
      score: lowestAvg.round(),
      total: 100,
    );
  }
}

class WeakTopicCard extends StatelessWidget {
  final TopicPerformance? weakestTopic;
  final ValueChanged<String> onPracticeTopic;

  const WeakTopicCard({
    super.key,
    required this.weakestTopic,
    required this.onPracticeTopic,
  });

  @override
  Widget build(BuildContext context) {
    if (weakestTopic == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.errorContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.insights_rounded, color: theme.colorScheme.error, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Weak Area Detected (${weakestTopic!.score}% avg)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    weakestTopic!.topic,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () => onPracticeTopic(weakestTopic!.topic),
              child: const Text('Practice'),
            ),
          ],
        ),
      ),
    );
  }
}
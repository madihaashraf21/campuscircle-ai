import 'package:campuscircle_ai/modules/auth_quiz/widgets/weak_topic_card.dart';
import 'package:flutter_test/flutter_test.dart';

TopicPerformance attempt(String topic, int score, int total) =>
    TopicPerformance(topic: topic, score: score, total: total);

void main() {
  group('Weak topic', () {
    test('no history gives no weak topic', () {
      expect(WeakTopicAnalyzer.findWeakestTopic([]), isNull);
    });

    test('topics at 60% or above are not weak', () {
      final weak = WeakTopicAnalyzer.findWeakestTopic([
        attempt('DSA', 3, 5),
        attempt('OOP', 5, 5),
      ]);
      expect(weak, isNull);
    });

    test('the lowest average under 60% is picked', () {
      final weak = WeakTopicAnalyzer.findWeakestTopic([
        attempt('DSA', 1, 5),
        attempt('OOP', 2, 5),
        attempt('DB', 5, 5),
      ]);
      expect(weak?.topic, 'DSA');
      expect(weak?.score, 20);
    });

    test('same topic with different capital letters is grouped', () {
      final weak = WeakTopicAnalyzer.findWeakestTopic([
        attempt('DSA', 0, 5),
        attempt('dsa ', 2, 5),
        attempt('OOP', 1, 5),
      ]);
      // DSA average = (0% + 40%) / 2 = 20%, OOP = 20% -> DSA comes first
      expect(weak?.topic, 'DSA');
      expect(weak?.score, 20);
    });
  });
}

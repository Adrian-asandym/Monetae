import '../data/api_dtos.dart';
import 'api_client.dart';
import 'home_controller.dart';
import 'transaction_feed.dart';

final class GoalDetailData {
  const GoalDetailData({required this.goal, required this.feed});
  final GoalDto goal;
  final TransactionFeed feed;
}

final class GoalDetailController {
  GoalDetailController(ApiClient api, {required String id}) {
    detail = HomeBlock(() async {
      // Progress and report totals belong to the server, as on Home. Never
      // derive savings/spending from transaction amounts (loans include capital).
      // TODO: /reports/goals is declared in 0.8.0 but has no backend handler.
      final goal = await api.goal(id);
      final feed = TransactionFeed(api, goalId: id);
      await feed.load();
      return GoalDetailData(goal: goal, feed: feed);
    });
  }

  late final HomeBlock<GoalDetailData> detail;
  void dispose() => detail.dispose();
}

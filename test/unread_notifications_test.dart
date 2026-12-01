import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/network/app_providers.dart';

void main() {
  test('countUnreadNotifications counts maps without readAt', () {
    expect(countUnreadNotifications(const []), 0);
    expect(
      countUnreadNotifications([
        {'id': 1, 'readAt': null},
        {'id': 2, 'readAt': '2026-11-01'},
        {'id': 3, 'readAt': null},
        'not a map',
      ]),
      2,
    );
  });

  test('unreadNotificationCountProvider derives the count from the alerts', () async {
    final container = ProviderContainer(overrides: [
      budgetAlertsProvider.overrideWith((ref) async => [
            {'id': 1, 'readAt': null},
            {'id': 2, 'readAt': '2026-11-01'},
          ]),
    ]);
    addTearDown(container.dispose);
    final sub = container.listen(unreadNotificationCountProvider, (_, __) {});
    addTearDown(sub.close);

    await container.read(budgetAlertsProvider.future);
    expect(container.read(unreadNotificationCountProvider), 1);
  });
}

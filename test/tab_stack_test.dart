import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/widgets/preserving_tab_stack.dart';

void main() {
  testWidgets('builds a tab only once it is first shown', (tester) async {
    final built = <String>[];
    Widget page(String name) => Builder(builder: (_) {
          built.add(name);
          return Text(name);
        });
    var index = 0;

    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (context, setState) => Column(
          children: [
            TextButton(
              onPressed: () => setState(() => index = 1),
              child: const Text('go'),
            ),
            Expanded(
              child: PreservingTabStack(
                index: index,
                children: [page('home'), page('activity')],
              ),
            ),
          ],
        ),
      ),
    ));

    expect(built, contains('home'));
    expect(built, isNot(contains('activity')));

    await tester.tap(find.text('go'));
    await tester.pump();

    expect(built, contains('activity'));
  });
}

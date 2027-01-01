import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/utils/router.dart';

void main() {
  test('route extra helpers accept only valid data', () {
    expect(routeExtraMap(null), isEmpty);
    expect(routeExtraMap('bad'), isEmpty);
    expect(routeExtraMap({'a': 1}), {'a': 1});
    expect(routeExtraString({'id': 'x'}, 'id'), 'x');
    expect(routeExtraString({'id': ''}, 'id'), isNull);
    expect(routeExtraString(null, 'id'), isNull);
    expect(routeExtraString({'id': 4}, 'id'), isNull);
    expect(routeExtraMapArg({'endpoint': {'x': 1}}, 'endpoint'), {'x': 1});
    expect(routeExtraMapArg({'endpoint': 'bad'}, 'endpoint'), isNull);
  });

  testWidgets('MyPageView starts on the selected branch page', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MyPageView(
          currentIndex: 2,
          children: [Text('A'), Text('B'), Text('C')],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final state = tester.state<MyPageViewState>(find.byType(MyPageView));
    expect(state.controller.initialPage, 2);
    expect(state.controller.page, 2.0);
  });
}

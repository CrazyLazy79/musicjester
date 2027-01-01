import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/screens/settings/about/last_error_section.dart';
import 'package:gyawun/services/last_error.dart';

Widget _app({required Future<LastErrorRecord?> Function() loadLastError}) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: LastErrorSection(loadLastError: loadLastError),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the saved last error and opens its details', (
    tester,
  ) async {
    final record = LastErrorRecord(
      time: DateTime.utc(2027, 1, 1, 12, 30),
      tag: 'playback',
      message: 'Could not play https://music.test/stream?token=secret',
    );
    await tester.pumpWidget(_app(loadLastError: () async => record));
    await tester.pumpAndSettle();

    expect(find.text('Last app error'), findsOneWidget);
    expect(find.text(record.formattedTime), findsOneWidget);
    expect(find.textContaining('token=***'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);

    await tester.tap(find.textContaining('token=***'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining(record.formattedTime), findsWidgets);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('shows a friendly message when no error is saved', (
    tester,
  ) async {
    await tester.pumpWidget(_app(loadLastError: () async => null));
    await tester.pumpAndSettle();

    expect(find.text('No app errors recorded'), findsOneWidget);
    expect(
      find.text('The last error will show here. Login data is removed.'),
      findsOneWidget,
    );
  });
}

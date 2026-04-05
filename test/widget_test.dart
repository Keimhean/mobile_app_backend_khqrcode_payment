// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:keimhean_store/main.dart';

void main() {
  testWidgets('renders splash branding on startup', (WidgetTester tester) async {
    await tester.pumpWidget(const KeimHeanStoreApp());

    expect(find.text('KH'), findsOneWidget);

    // Let splash bootstrap timers complete so test teardown has no pending timers.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}

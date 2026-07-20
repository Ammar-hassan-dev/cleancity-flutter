// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clean_city/main.dart';

void main() {
  testWidgets('CleanCity smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const CleanCityApp());

    // Verify that our app shows the title.
    expect(find.text('CleanCity'), findsAtLeastOneWidget);
    
    // Verify that the Report button (FloatingActionButton) is present.
    expect(find.text('Report'), findsOneWidget);
    expect(find.byIcon(Icons.add_a_photo), findsOneWidget);

    // Verify that summary cards are present.
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);
    expect(find.text('Points'), findsOneWidget);
  });
}

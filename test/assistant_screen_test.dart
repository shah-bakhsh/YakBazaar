import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/assistant_screen.dart';

void main() {
  testWidgets('Yak Assistant discloses rules and read-only behavior',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: AssistantSafetyNote()),
    ));

    expect(find.textContaining('Smart Insights Preview'), findsOneWidget);
    expect(find.textContaining('not a connected AI model'), findsOneWidget);
    expect(find.textContaining('cannot change inventory'), findsOneWidget);
  });
}

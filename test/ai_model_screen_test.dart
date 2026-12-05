import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakbazaar/src/ai_model_screen.dart';

void main() {
  testWidgets('AI screen explicitly discloses server-only and read-only mode',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: YakModelDisclosure()),
    ));

    expect(find.textContaining('Real AI model'), findsOneWidget);
    expect(find.textContaining('Dart server'), findsOneWidget);
    expect(find.textContaining('read-only'), findsOneWidget);
    expect(find.textContaining('API key'), findsOneWidget);
  });
}

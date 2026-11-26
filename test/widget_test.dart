import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Smoke test inicial', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Por tu salud'),
          ),
        ),
      ),
    );

    expect(find.text('Por tu salud'), findsOneWidget);
  });
}
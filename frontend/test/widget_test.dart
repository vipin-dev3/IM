import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/views/pos_view.dart';

void main() {
  testWidgets('POS view renders its main controls', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PosView(isDark: false),
        ),
      ),
    );

    expect(find.text('Point of Sale'), findsOneWidget);
    expect(find.text('Current Bill'), findsOneWidget);
    expect(find.text('GENERATE BILL'), findsOneWidget);
  });
}

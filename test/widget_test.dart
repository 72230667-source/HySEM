import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hysem/main.dart';

void main() {
  testWidgets('HySEM splash screen test', (WidgetTester tester) async {
    await tester.pumpWidget(const HySEMApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}

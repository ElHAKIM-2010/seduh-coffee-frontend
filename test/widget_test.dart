import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/config/app_theme.dart';
import 'package:frontendseduhcoffe/widgets/brand_mark.dart';

void main() {
  testWidgets('shows Seduh Coffee brand mark', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: BrandMark()),
      ),
    );

    expect(find.text('Seduh Coffee'), findsOneWidget);
    expect(find.text('Kopi dengan tenang'), findsOneWidget);
    expect(find.byIcon(Icons.local_cafe_rounded), findsOneWidget);
  });
}

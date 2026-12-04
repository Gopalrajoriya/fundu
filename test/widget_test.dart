import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fundu_app/main.dart';

void main() {
  testWidgets('FunduApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: FunduApp()),
    );
    // Allow any pending async microtasks to drain (Dio timer)
    await tester.pump(const Duration(seconds: 0));
    // Verify the app bootstraps without crashing
    expect(find.byType(MaterialApp), findsWidgets);
  }, timeout: const Timeout(Duration(minutes: 1)));
}

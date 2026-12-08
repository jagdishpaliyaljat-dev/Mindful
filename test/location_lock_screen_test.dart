import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful/ui/screens/location_lock/location_lock_screen.dart';

void main() {
  testWidgets(
    'LocationLockScreen builds and lays out',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: LocationLockScreen()),
        ),
      );

      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(tester.takeException(), isNull);
      expect(find.byType(LocationLockScreen), findsOneWidget);
    },
    timeout: const Timeout(Duration(seconds: 45)),
  );
}

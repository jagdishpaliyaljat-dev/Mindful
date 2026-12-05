import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful/ui/screens/location_lock/location_map_picker.dart';

void main() {
  testWidgets('LocationMapPicker renders without exceptions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocationMapPicker(
            latitude: 28.6139,
            longitude: 77.2090,
            radiusMeters: 300,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(LocationMapPicker), findsOneWidget);
  });

  testWidgets('LocationMapPicker renders without coordinates', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocationMapPicker(
            latitude: null,
            longitude: null,
            radiusMeters: 300,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}

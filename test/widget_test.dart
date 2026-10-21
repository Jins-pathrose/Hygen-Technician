import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hygen_technician/core/update/bloc/app_update_state.dart';
import 'package:hygen_technician/core/update/widgets/mandatory_update_view.dart';

void main() {
  testWidgets('MandatoryUpdateView renders title and action buttons', (WidgetTester tester) async {
    const state = AppUpdateMandatoryBlocked(
      reason: 'A critical security update is required to continue.',
      currentVersionCode: 5,
      availableVersionCode: 6,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: MandatoryUpdateView(state: state),
      ),
    );

    expect(find.text('Update Required'), findsOneWidget);
    expect(find.text('A critical security update is required to continue.'), findsOneWidget);
    expect(find.text('Installed: Build #5'), findsOneWidget);
    expect(find.text('Available: Build #6'), findsOneWidget);
    expect(find.text('Update Now via Google Play'), findsOneWidget);
    expect(find.text('Exit App'), findsOneWidget);
  });
}

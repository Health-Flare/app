import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:health_flare/features/onboarding/widgets/weather_opt_in_sheet.dart';

Widget _buildSheet({required VoidCallback onContinue}) {
  return MaterialApp(
    home: Scaffold(body: WeatherTrackingOptInSheet(onContinue: onContinue)),
  );
}

void main() {
  group('WeatherTrackingOptInSheet', () {
    testWidgets('shows a descriptive title', (tester) async {
      await tester.pumpWidget(_buildSheet(onContinue: () {}));
      expect(find.text('Track weather with every log'), findsOneWidget);
      expect(
        find.textContaining('approximate location is sent to Open-Meteo'),
        findsOneWidget,
      );
      expect(find.textContaining('never shared'), findsNothing);
    });

    testWidgets('shows an explanation mentioning barometric pressure', (
      tester,
    ) async {
      await tester.pumpWidget(_buildSheet(onContinue: () {}));
      expect(
        find.textContaining('barometric pressure', findRichText: true),
        findsOneWidget,
      );
    });

    // App Store guideline 5.1.1(iv): a custom pre-permission message must
    // not offer its own decline path, and its button must not be worded
    // like it's granting the permission itself ("Enable weather
    // tracking") — the real decision happens at the OS prompt next.
    testWidgets('shows exactly one neutral "Continue" action, no decline', (
      tester,
    ) async {
      await tester.pumpWidget(_buildSheet(onContinue: () {}));
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Enable weather tracking'), findsNothing);
      expect(find.text('No thanks'), findsNothing);
      expect(find.text('Not now'), findsNothing);
    });

    testWidgets('"Continue" calls onContinue', (tester) async {
      var called = false;
      await tester.pumpWidget(_buildSheet(onContinue: () => called = true));

      await tester.tap(find.text('Continue'));
      await tester.pump();

      expect(called, isTrue);
    });
  });
}

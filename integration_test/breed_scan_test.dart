import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paws_gate/features/skin_care/presentation/skin_care_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'on-device TFLite model classifies example photo as Golden Retriever',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: BreedScannerScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Try the example photo'));
      await tester.pump();

      final deadline = DateTime.now().add(const Duration(seconds: 20));
      while (DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 200));
        if (find.text('Breed matches').evaluate().isNotEmpty ||
            find.text('Retry scan').evaluate().isNotEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();

      expect(find.text('Breed matches'), findsOneWidget);
      expect(find.text('Golden Retriever'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

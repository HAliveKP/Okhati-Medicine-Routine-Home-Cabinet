import 'package:flutter_test/flutter_test.dart';
import 'helpers/pump_app.dart';

void main() {
  testWidgets(
    'app starts onboarding and opens language selection',
    (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      expect(find.text('Okhati'), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      expect(find.text('EN'), findsOneWidget);
      expect(find.text('नेपाली'), findsOneWidget);
      await tester.tap(find.text('नेपाली'));
      await tester.pumpAndSettle();
      expect(find.text('EN'), findsOneWidget);
    },
  );
}

import 'package:emsi_connect/main.dart';
import 'package:emsi_connect/screens/home_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EMSI Connect starts on the TP home with four sections', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('EMSI Connect'), findsOneWidget);
    for (final title in ['Mes cours', 'Planning', 'Mon profil', 'Mes tâches']) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('EMSI Planner'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

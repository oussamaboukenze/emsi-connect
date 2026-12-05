import 'package:emsi_connect/screens/login_page.dart';
import 'package:emsi_connect/screens/register_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Validates empty login and opens registration', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    final submit = find.text('Se connecter');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Email obligatoire'), findsOneWidget);
    expect(find.text('Mot de passe obligatoire'), findsOneWidget);

    final register = find.text('Créer un compte');
    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();

    expect(find.byType(RegisterPage), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sos_trabalho/screens/reset_password_screen.dart';

void main() {
  testWidgets('requires account email and reset link', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ResetPasswordScreen()));

    await tester.ensureVisible(find.text('Salvar nova senha'));
    await tester.tap(find.text('Salvar nova senha'));
    await tester.pumpAndSettle();

    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    expect(find.text('Cole o link ou informe o código.'), findsOneWidget);
    expect(find.text('Use pelo menos 8 caracteres.'), findsOneWidget);
  });

  testWidgets('requires matching password confirmation', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ResetPasswordScreen()));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'a@b.com');
    await tester.enterText(fields.at(1), 'token-123');
    await tester.enterText(fields.at(2), 'senha-segura-123');
    await tester.enterText(fields.at(3), 'outra-senha-123');

    await tester.ensureVisible(find.text('Salvar nova senha'));
    await tester.tap(find.text('Salvar nova senha'));
    await tester.pumpAndSettle();

    expect(find.text('As senhas não coincidem.'), findsOneWidget);
  });
}

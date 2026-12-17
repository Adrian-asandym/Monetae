import 'dart:convert';
import 'dart:io';
import 'package:budget/loans/loan.dart';
import 'package:budget/loans/loanPage.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Choose a monthly rate with a decimal comma in Spanish',
      (tester) async {
    Localization.load(const Locale('es'),
        translations: Translations(jsonDecode(
            File('assets/translations/generated/es.json').readAsStringSync())));
    var terms = const LoanTerms();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: LoanTermsTile(terms, 2, (selected) => terms = selected))));
    await tester.tap(find.text('Sin interés'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<LoanMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tasa mensual').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '2,5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(terms.mode, LoanMode.monthly);
    expect(terms.value, 25000);
  });
}

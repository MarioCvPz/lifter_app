import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lifter_app/models/models.dart';
import 'package:lifter_app/screens/admin/role_menu.dart';

void main() {
  /// Pinta el menú con [role], lo abre y devuelve la lista de roles que
  /// se han elegido al pulsar (para comprobar qué se envía).
  Future<List<UserRole>> openMenu(WidgetTester tester, UserRole role) async {
    final chosen = <UserRole>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: RoleMenu(role: role, onChanged: chosen.add),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(RoleMenu));
    await tester.pumpAndSettle();
    return chosen;
  }

  CheckedPopupMenuItem<UserRole> item(WidgetTester tester, String text) =>
      tester.widget<CheckedPopupMenuItem<UserRole>>(
        find.widgetWithText(CheckedPopupMenuItem<UserRole>, text),
      );

  testWidgets('Menú de rol: un usuario normal se puede hacer entrenador', (
    tester,
  ) async {
    final chosen = await openMenu(tester, UserRole.user);

    // "Usuario" siempre marcado y sin poder tocarlo.
    expect(item(tester, 'Usuario').checked, isTrue);
    expect(item(tester, 'Usuario').enabled, isFalse);
    expect(item(tester, 'Entrenador').checked, isFalse);

    // Pulsar "Usuario" no hace nada.
    await tester.tap(find.text('Usuario').last);
    await tester.pumpAndSettle();
    expect(chosen, isEmpty);

    await tester.tap(find.byType(RoleMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrenador'));
    await tester.pumpAndSettle();
    expect(chosen, [UserRole.trainer]);
  });

  testWidgets('Menú de rol: a un entrenador se le quita el rol', (
    tester,
  ) async {
    final chosen = await openMenu(tester, UserRole.trainer);

    expect(item(tester, 'Usuario').checked, isTrue);
    expect(item(tester, 'Entrenador').checked, isTrue);

    await tester.tap(find.text('Entrenador').last);
    await tester.pumpAndSettle();
    expect(chosen, [UserRole.user]);
  });
}

import 'package:estora/features/admin/presentation/screens/admin_screen.dart';
import 'package:estora/features/auth/domain/entities/auth_user.dart';
import 'package:estora/shared/mock/mock_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Test d'affichage de l'espace Administration en mode simulé : les quatre
/// onglets se construisent sans erreur de mise en page sur un petit écran.
void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('les quatre onglets s\'affichent avec leurs données', (tester) async {
    // Petit téléphone : 360 x 690 points.
    tester.view.physicalSize = const Size(360, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    MockStore.instance.currentUser = const AuthUser(
      id: 1,
      phone: '2250700000001',
      fullName: 'Équipe EstoraCI',
      roles: ['admin'],
    );

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AdminScreen())),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Administration'), findsOneWidget);
    expect(find.text('Duplex moderne 4 pièces'), findsOneWidget);

    await tester.tap(find.text('Abonnements'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Nadia Ouattara'), findsOneWidget);
    expect(find.text('En retard'), findsOneWidget);

    await tester.ensureVisible(find.text('Signalements'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Signalements'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Bien déjà vendu ou indisponible'), findsOneWidget);

    await tester.ensureVisible(find.text('Membres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Membres'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Awa Coulibaly'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}

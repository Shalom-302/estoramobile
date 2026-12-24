import 'package:estora/features/properties/domain/entities/property.dart';
import 'package:estora/features/properties/presentation/screens/property_detail_screen.dart';
import 'package:estora/features/trust/data/trust_demo_store.dart';
import 'package:estora/features/trust/domain/trust_entities.dart';
import 'package:estora/features/trust/presentation/screens/audit_tracking_screen.dart';
import 'package:estora/features/trust/presentation/screens/evidence_vault_screen.dart';
import 'package:estora/features/trust/presentation/screens/partner_screens.dart';
import 'package:estora/shared/mock/mock_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// V2 « Confiance » : le niveau `audite` ne vient que d'un rapport de
/// partenaire, et chaque écran du parcours s'affiche sur un petit téléphone.
void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  Property byId(int id) =>
      MockStore.instance.properties.firstWhere((p) => p.id == id);

  void smallPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  test('un audit complet fait passer le bien à « Audité »', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final store = container.read(trustDemoStoreProvider.notifier);
    final terrain = byId(8);

    // « Vérifié » en V1 = dossier complet en V2, jamais « audité ».
    expect(store.levelOf(terrain), TrustLevel.dossierComplet);
    expect(store.levelOf(byId(6)), TrustLevel.declare);
    expect(store.levelOf(byId(1)), TrustLevel.audite);

    final id = store.order(
      property: terrain,
      package: TrustDemoStore.packages[1],
      requesterId: 3,
      requesterName: 'Koffi Yao',
    );
    AuditOrder order() => container
        .read(trustDemoStoreProvider)
        .orders
        .firstWhere((o) => o.id == id);

    // Jusqu'au notaire, le badge ne bouge pas.
    while (!order().awaitsNotary) {
      store.advance(id);
    }
    expect(store.levelOf(terrain), TrustLevel.dossierComplet);
    expect(store.activeOn(8)?.id, id);

    final sealedBefore = store
        .documentsOf(terrain)
        .where((d) => d.isSealed)
        .length;
    store.submitNotaryReport(
      orderId: id,
      conclusion: ReportConclusion.favorable,
      observations: 'RAS',
    );
    expect(order().isFinished, isTrue);
    expect(store.levelOf(terrain), TrustLevel.audite);
    // Le rapport du notaire est une pièce scellée de plus.
    expect(
      store.documentsOf(terrain).where((d) => d.isSealed).length,
      sealedBefore + 1,
    );
    // Un rapport déjà déposé ne peut pas être remplacé.
    store.submitNotaryReport(
      orderId: id,
      conclusion: ReportConclusion.defavorable,
      observations: '',
    );
    expect(order().conclusion, ReportConclusion.favorable);
  });

  test('une conclusion défavorable ne donne pas le badge', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final store = container.read(trustDemoStoreProvider.notifier);

    // La commande 9002 (terrain n° 9) attend le rapport du notaire.
    store.submitNotaryReport(
      orderId: 9002,
      conclusion: ReportConclusion.defavorable,
      observations: 'Hypothèque inscrite.',
    );
    expect(store.levelOf(byId(9)), TrustLevel.dossierComplet);
  });

  test('un forfait sans géomètre saute les étapes de bornage', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final store = container.read(trustDemoStoreProvider.notifier);
    final id = store.order(
      property: byId(8),
      package: TrustDemoStore.packages[0],
      requesterId: 3,
      requesterName: 'Koffi Yao',
    );
    final order = container
        .read(trustDemoStoreProvider)
        .orders
        .firstWhere((o) => o.id == id);
    expect(order.steps, isNot(contains(AuditStep.geometre)));
    expect(order.steps.length, 5);
  });

  testWidgets('le suivi, le coffre-fort et les missions s\'affichent', (
    tester,
  ) async {
    smallPhone(tester);

    Future<void> show(Widget screen) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          child: MaterialApp(home: screen),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull, reason: '$screen');
    }

    await show(const AuditTrackingScreen(orderId: 9002));
    expect(find.text('Transmis au notaire'), findsOneWidget);
    // Le bouton de démonstration dépose le rapport et clôt l'audit.
    await tester.scrollUntilVisible(
      find.textContaining('Démonstration :'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.textContaining('Démonstration :'));
    await tester.pump(const Duration(milliseconds: 300));
    // Le résultat s'affiche en haut de l'écran.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Conclusion : Favorable'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await show(const AuditTrackingScreen(orderId: 9001));
    expect(find.textContaining('Conclusion : Favorable'), findsOneWidget);

    await show(EvidenceVaultScreen(property: byId(1)));
    await tester.scrollUntilVisible(
      find.text('Rapport du notaire'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rapport du notaire'), findsOneWidget);
    expect(find.textContaining('Empreinte'), findsWidgets);

    await show(EvidenceVaultScreen(property: byId(6)));
    await tester.scrollUntilVisible(
      find.text('Manquante'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Manquante'), findsOneWidget);

    await show(const PartnerHomeScreen());
    expect(find.text('À traiter (1)'), findsOneWidget);

    await show(const MissionDetailScreen(orderId: 9002));
    expect(find.text('Déposer mon rapport'), findsOneWidget);
  });

  testWidgets('un acheteur ne voit que le résultat, jamais le notaire', (
    tester,
  ) async {
    smallPhone(tester);
    for (final (id, expected) in [
      (2, 'Ce bien n\'a pas encore été audité par un notaire agréé.'),
      (1, 'Sécuriser l\'achat chez le notaire'),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          child: MaterialApp(home: PropertyDetailScreen(propertyId: id)),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.scrollUntilVisible(
        find.text(expected),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Ni commande d'audit, ni dossier, ni nom de cabinet.
      expect(find.text('Faire auditer ce bien'), findsNothing);
      expect(find.textContaining('Coffre-fort'), findsNothing);
      expect(find.textContaining('Riviera (démo)'), findsNothing);
      expect(find.textContaining('Topo-Lagune'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
}

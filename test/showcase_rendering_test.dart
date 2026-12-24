import 'package:estora/features/properties/domain/entities/property.dart';
import 'package:estora/features/properties/presentation/screens/property_detail_screen.dart';
import 'package:estora/features/properties/presentation/widgets/photo_viewer.dart';
import 'package:estora/features/properties/presentation/widgets/property_card.dart';
import 'package:estora/features/properties/presentation/widgets/property_illustration.dart';
import 'package:estora/shared/mock/mock_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Rendu de la vitrine : carte et fiche détail d'un bien, sur un petit
/// téléphone, avec les photos embarquées du mode démonstration.
void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  Property byId(int id) => [
    ...MockStore.instance.properties,
    ...MockStore.instance.pendingReview,
  ].firstWhere((p) => p.id == id);

  void smallPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  test('une photo est lue depuis les assets ou depuis le réseau', () {
    expect(
      propertyPhotoProvider('assets/showcase/1613977257363-707ba9348227.jpg'),
      isA<AssetImage>(),
    );
    expect(
      propertyPhotoProvider('https://api.test/api/v1/media/properties/3/a.jpg'),
      isA<NetworkImage>(),
    );
  });

  testWidgets('la carte d\'une villa montre prix, photos et pièces', (
    tester,
  ) async {
    smallPhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PropertyCard(
                property: byId(1),
                onTap: () {},
                onToggleFavorite: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Forme courte sur la photo, montant exact et prix au m² dessous.
    expect(find.text('450\u00A0M\u00A0FCFA'), findsOneWidget);
    expect(find.text('450\u00A0000\u00A0000\u00A0FCFA'), findsOneWidget);
    expect(find.text('562\u00A0500\u00A0FCFA/m²'), findsOneWidget);
    // V2 : la villa n° 1 a été auditée par un partenaire agréé.
    expect(find.text('Audité'), findsOneWidget);
    // 5 photos, 4 chambres, 5 salles de bain.
    expect(find.text('5'), findsOneWidget);
    expect(find.text('4 ch.'), findsOneWidget);
    expect(find.text('5 sdb'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la carte d\'un terrain n\'affiche ni chambres ni compteur', (
    tester,
  ) async {
    smallPhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PropertyCard(
                // Terrain d'angle : une seule photo.
                property: byId(9),
                onTap: () {},
                onToggleFavorite: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('90\u00A0M\u00A0FCFA'), findsOneWidget);
    expect(find.text('600\u00A0m²'), findsOneWidget);
    expect(find.textContaining('ch.'), findsNothing);
    expect(find.byIcon(Icons.photo_library_outlined), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la fiche détail affiche galerie, équipements et annonceur', (
    tester,
  ) async {
    smallPhone(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: PropertyDetailScreen(propertyId: 1)),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('1 / 5'), findsOneWidget);
    expect(find.text('450\u00A0000\u00A0000\u00A0FCFA'), findsOneWidget);
    expect(find.text('562\u00A0500\u00A0FCFA/m²'), findsOneWidget);
    expect(find.text('Visite vidéo WhatsApp'), findsOneWidget);

    // Balayage : l'indicateur suit la photo affichée.
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 5'), findsOneWidget);

    // Un appui ouvre la visionneuse plein écran sur la même photo.
    await tester.tap(find.byType(PageView));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewerScreen), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('2 / 5'), findsOneWidget);
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewerScreen), findsNothing);

    for (final text in [
      'Chambres',
      'Salles de bain',
      'Type de titre',
      'Équipements',
      'Gardiennage 24 h/24',
      'Description',
      'Audité par un partenaire agréé',
      'Annonceur',
      'Koné Immobilier',
      'Zone : Cocody, Riviera, Assinie',
    ]) {
      await tester.scrollUntilVisible(
        find.text(text),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('sans numéro d\'annonceur, le bouton WhatsApp est masqué', (
    tester,
  ) async {
    smallPhone(tester);
    final store = MockStore.instance;
    final index = store.properties.indexWhere((p) => p.id == 8);
    final original = store.properties[index];
    // Même bien, annonceur sans numéro (cas des comptes fictifs du serveur).
    store.properties[index] = Property(
      id: original.id,
      title: original.title,
      description: original.description,
      kind: original.kind,
      price: original.price,
      areaM2: original.areaM2,
      commune: original.commune,
      quartier: original.quartier,
      documentType: original.documentType,
      legalStatus: original.legalStatus,
      status: original.status,
      createdAt: original.createdAt,
      photos: original.photos,
      features: original.features,
      collaborator: const PropertyCollaborator(
        id: MockStore.koffiId,
        fullName: 'Koffi Yao',
        agencyName: 'Yao Foncier',
      ),
    );
    addTearDown(() => store.properties[index] = original);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: PropertyDetailScreen(propertyId: 8)),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Planifier une visite'), findsOneWidget);
    expect(find.text('Visite vidéo WhatsApp'), findsNothing);
    expect(find.textContaining('WhatsApp'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

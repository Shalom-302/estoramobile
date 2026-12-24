import 'package:estora/core/utils/formatters.dart';
import 'package:estora/features/properties/domain/entities/property.dart';
import 'package:estora/features/properties/domain/entities/property_filter.dart';
import 'package:estora/shared/mock/mock_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('les prix sont formatés en FCFA avec séparateur de milliers', () {
    expect(Formatters.fcfa(21000000), '21\u00A0000\u00A0000\u00A0FCFA');
    expect(Formatters.fcfaPerM2(35000), '35\u00A0000\u00A0FCFA/m²');
    expect(Formatters.thousands(500), '500');
  });

  test('la forme courte des prix abrège millions et milliards', () {
    expect(Formatters.fcfaShort(450000000), '450\u00A0M\u00A0FCFA');
    expect(Formatters.fcfaShort(22500000), '22,5\u00A0M\u00A0FCFA');
    expect(Formatters.fcfaShort(1250000000), '1,3\u00A0Md\u00A0FCFA');
    // Sous le million, le montant complet reste le plus lisible.
    expect(Formatters.fcfaShort(850000), '850\u00A0000\u00A0FCFA');
  });

  test('la vitrine simulée compte 8 biens publiés, 3 en attente, 1 vendu', () {
    final store = MockStore.instance;
    final all = [...store.properties, ...store.pendingReview];
    expect(all.map((p) => p.id).toSet(), {for (var i = 1; i <= 12; i++) i});

    final published =
        all.where((p) => p.status == PropertyStatus.publie).toList();
    expect(published, hasLength(8));
    // Les quatre villas de luxe et au moins trois terrains sont en ligne.
    expect(published.map((p) => p.id), containsAll([1, 2, 3, 4]));
    expect(published.where((p) => p.isLand).length, greaterThanOrEqualTo(3));
    expect(published.any((p) => p.isLand && p.isVerified), isTrue);

    expect(store.pendingReview.map((p) => p.id), unorderedEquals([5, 11, 12]));
    expect(
      store.pendingReview.every((p) => p.status == PropertyStatus.enVerification),
      isTrue,
    );
    expect(all.where((p) => p.status == PropertyStatus.vendu), hasLength(1));

    // Chaque bien a ses photos embarquées et l'un des deux annonceurs.
    for (final p in all) {
      expect(p.photos, isNotEmpty, reason: p.title);
      expect(p.photos.every((s) => s.startsWith('assets/showcase/')), isTrue);
      expect([MockStore.ayaId, MockStore.koffiId], contains(p.collaborator.id));
    }
    expect(all.expand((p) => p.photos).toSet(), hasLength(29));
  });

  test('le prix au m² est dérivé du prix et de la superficie', () {
    final terrain = MockStore.instance.properties.firstWhere((p) => p.id == 8);
    expect(terrain.pricePerM2, 45000);
  });

  test('le filtre « Vérifié ACD » écarte les dossiers en cours', () {
    const filter = PropertyFilter(
      documentType: DocumentType.acd,
      verifiedOnly: true,
    );
    final results = MockStore.instance.properties.where(filter.matches);
    expect(results.map((p) => p.id), containsAll([2, 3, 8]));
    // ACD encore en cours de contrôle.
    expect(results.any((p) => p.id == 6), isFalse);
    // Vérifié, mais c'est un Titre Foncier.
    expect(results.any((p) => p.id == 1), isFalse);
  });

  test('les fourchettes de prix et de surface filtrent les biens', () {
    const filter = PropertyFilter(maxPrice: 25000000, minSurface: 500);
    final ids = MockStore.instance.properties
        .where(filter.matches)
        .map((p) => p.id)
        .toList();
    // Terrain 500 m² à 22,5 M et terrain 1 000 m² à 12 M.
    expect(ids, unorderedEquals([8, 10]));
  });

  test('tous les critères partent en paramètres de requête', () {
    const filter = PropertyFilter(
      kind: PropertyKind.terrain,
      commune: 'Cocody',
      documentType: DocumentType.acd,
      verifiedOnly: true,
      query: '  lagune ',
      favoritesOnly: true,
      minPrice: 1000000,
      maxPrice: 25000000,
      minSurface: 300,
      maxSurface: 1000,
    );
    expect(filter.toQueryParameters(), {
      'kind': 'terrain',
      'commune': 'Cocody',
      'document_type': 'acd',
      'verified_only': true,
      'min_price': 1000000,
      'max_price': 25000000,
      'min_surface': 300,
      'max_surface': 1000,
      'q': 'lagune',
      'favorites_only': true,
    });
    // Un filtre vide n'envoie aucun paramètre.
    expect(const PropertyFilter().toQueryParameters(), isEmpty);
  });
}

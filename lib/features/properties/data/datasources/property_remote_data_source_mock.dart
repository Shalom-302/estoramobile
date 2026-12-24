import '../../../../core/error/exceptions.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../domain/entities/property.dart';
import '../../domain/entities/property_filter.dart';
import 'property_remote_data_source.dart';

/// Implémentation SIMULÉE : lit et modifie le [MockStore] en mémoire.
class PropertyRemoteDataSourceMock implements PropertyRemoteDataSource {
  final MockStore _store = MockStore.instance;

  @override
  Future<List<Property>> getProperties(PropertyFilter filter) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return _store.properties
        // L'acheteur ne voit que les biens publiés.
        .where((p) => p.status == PropertyStatus.publie)
        .where(filter.matches)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Property> getProperty(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _store.properties.firstWhere(
      (p) => p.id == id,
      orElse: () => throw const ServerException(
        message: 'Ce bien n\'est plus disponible.',
        statusCode: 404,
      ),
    );
  }

  @override
  Future<bool> toggleFavorite(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final index = _store.properties.indexWhere((p) => p.id == id);
    if (index < 0) {
      throw const ServerException(message: 'Bien introuvable.', statusCode: 404);
    }
    final updated = _store.properties[index]
        .copyWith(isFavorite: !_store.properties[index].isFavorite);
    _store.properties[index] = updated;
    return updated.isFavorite;
  }

  @override
  Future<void> reportProperty(int id, String reason, String? details) async {
    // Données simulées : on se contente d'accuser réception.
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
}

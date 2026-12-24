import '../../../../core/error/exceptions.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/dossier.dart';
import '../../domain/entities/property_draft.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/repositories/collaborator_repository.dart';
import 'collaborator_remote_data_source.dart';

/// Implémentation SIMULÉE de l'espace collaborateur (lit le [MockStore]).
class CollaboratorRemoteDataSourceMock implements CollaboratorRemoteDataSource {
  final MockStore _store = MockStore.instance;

  @override
  Future<List<String>> join({String? agencyName, String? zone}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final current = _store.currentUser;
    final roles = {...?current?.roles, 'collaborateur'}.toList()..sort();
    _store.currentUser = current?.copyWith(roles: roles);
    return roles;
  }

  @override
  Future<DashboardStats> getDashboard() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _store.dashboard;
  }

  @override
  Future<List<Property>> getMyProperties() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _store.myProperties
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<Dossier>> getDossiers() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _store.myDossiers
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Dossier> createDossier({
    required int propertyId,
    required String clientName,
    String? clientPhone,
    String? note,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final property = _store.properties.firstWhere(
      (p) => p.id == propertyId,
      orElse: () => throw const ServerException(
        message: 'Bien introuvable.',
        statusCode: 404,
      ),
    );
    final dossier = Dossier(
      id: _store.nextId(),
      clientName: clientName,
      clientPhone: clientPhone,
      propertyId: propertyId,
      propertyTitle: property.title,
      stage: DossierStage.contact,
      commissionAmount: 0,
      commissionStatus: CommissionStatus.estimee,
      note: note,
      createdAt: DateTime.now(),
    );
    _store.dossiers.add(dossier);
    return dossier;
  }

  @override
  Future<Dossier> updateDossierStage({
    required int dossierId,
    required DossierStage stage,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final index = _store.dossiers.indexWhere((d) => d.id == dossierId);
    if (index < 0) {
      throw const ServerException(
        message: 'Dossier introuvable.',
        statusCode: 404,
      );
    }
    final old = _store.dossiers[index];
    final updated = Dossier(
      id: old.id,
      clientName: old.clientName,
      clientPhone: old.clientPhone,
      propertyId: old.propertyId,
      propertyTitle: old.propertyTitle,
      stage: stage,
      commissionAmount: old.commissionAmount,
      commissionStatus: old.commissionStatus,
      note: old.note,
      createdAt: old.createdAt,
    );
    _store.dossiers[index] = updated;
    return updated;
  }

  @override
  Future<Property> createProperty(PropertyDraft draft) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final property = Property(
      id: _store.nextId(),
      title: draft.title,
      description: draft.description,
      kind: draft.kind,
      price: draft.price,
      areaM2: draft.areaM2,
      commune: draft.commune,
      quartier: draft.quartier,
      bedrooms: draft.bedrooms,
      bathrooms: draft.bathrooms,
      documentType: draft.documentType,
      // Un bien soumis n'est jamais publié directement : il passe d'abord
      // par la vérification EstoraCI.
      legalStatus: LegalStatus.enCours,
      status: PropertyStatus.enVerification,
      verificationNote: 'Dossier reçu, vérification en cours.',
      features: draft.features,
      createdAt: DateTime.now(),
      collaborator: _store.currentCollaborator,
    );
    _store.properties.add(property);
    return property;
  }

  @override
  Future<void> uploadPhoto({
    required int propertyId,
    required PickedPhoto photo,
    UploadProgress? onProgress,
  }) {
    // La photo reste sur l'appareil : en mode simulé, la fiche du bien
    // garde son illustration.
    return _fakeUpload(onProgress);
  }

  @override
  Future<void> uploadDocument({
    required int propertyId,
    required PickedDocument document,
    required String docType,
    UploadProgress? onProgress,
  }) {
    return _fakeUpload(onProgress);
  }

  /// Rien à envoyer en mode simulé : on imite la progression d'un envoi.
  Future<void> _fakeUpload(UploadProgress? onProgress) async {
    for (final fraction in const [0.3, 0.7, 1.0]) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      onProgress?.call(fraction);
    }
  }

  @override
  Future<List<SubscriptionPlan>> getPlans() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return MockStore.plans;
  }

  @override
  Future<List<Subscription>> getSubscriptions() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return [..._store.subscriptions]
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
  }

  @override
  Future<Subscription> requestSubscription({
    required String plan,
    String? paymentReference,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (_store.subscriptions.any((s) => s.isPending)) {
      throw const ServerException(
        message: 'Une demande d\'abonnement est déjà en cours de traitement.',
        statusCode: 403,
      );
    }
    final chosen = MockStore.plans.firstWhere(
      (p) => p.code == plan,
      orElse: () => throw const ServerException(
        message: 'Formule inconnue.',
        statusCode: 422,
      ),
    );
    final subscription = Subscription(
      id: _store.nextId(),
      plan: chosen.code,
      status: SubscriptionStatus.enAttente,
      amount: chosen.priceMonthly,
      paymentReference: paymentReference,
      requestedAt: DateTime.now(),
    );
    _store.subscriptions.add(subscription);
    return subscription;
  }
}

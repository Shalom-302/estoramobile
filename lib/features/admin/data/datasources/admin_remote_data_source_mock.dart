import '../../../../core/error/exceptions.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../../collaborator/domain/entities/subscription.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/admin_entities.dart';
import 'admin_remote_data_source.dart';
import 'mock_document_image.dart';

/// Implémentation SIMULÉE du back-office (lit et modifie le [MockStore]).
///
/// Les actions changent réellement l'état simulé : une annonce publiée ici
/// apparaît dans Explorer, un rôle modifié reste modifié jusqu'au
/// redémarrage de l'application.
class AdminRemoteDataSourceMock implements AdminRemoteDataSource {
  final MockStore _store = MockStore.instance;

  static const _notFound = ServerException(
    message: 'Élément introuvable.',
    statusCode: 404,
  );

  Future<void> _wait([int ms = 300]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  /// Comme le serveur : seul un administrateur passe. Après un redémarrage
  /// le magasin ne connaît plus l'utilisateur (la session vient du stockage
  /// de l'appareil) : on laisse alors passer, l'écran n'étant proposé
  /// qu'aux administrateurs.
  void _requireAdmin() {
    final user = _store.currentUser;
    if (user != null && !user.isAdmin) {
      throw const ServerException(
        message: 'Accès réservé à l\'administration EstoraCI.',
        statusCode: 403,
      );
    }
  }

  @override
  Future<List<Property>> getPendingProperties() async {
    await _wait();
    _requireAdmin();
    return [
      ..._store.pendingReview,
      ..._store.properties
          .where((p) => p.status == PropertyStatus.enVerification),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<List<PropertyDocumentInfo>> getDocuments(int propertyId) async {
    await _wait(250);
    _requireAdmin();
    return List.unmodifiable(_store.documentsOf(propertyId));
  }

  @override
  Future<DocumentContent> downloadDocument({
    required int propertyId,
    required int documentId,
  }) async {
    await _wait(400);
    _requireAdmin();
    final document = _store
        .documentsOf(propertyId)
        .where((d) => d.id == documentId)
        .firstOrNull;
    if (document == null) {
      throw const ServerException(
        message: 'Document introuvable.',
        statusCode: 404,
      );
    }
    return DocumentContent(
      bytes: mockDocumentImage,
      contentType: document.contentType,
    );
  }

  @override
  Future<Property> decideProperty(VerificationDecision decision) async {
    await _wait(500);
    _requireAdmin();
    if (!decision.publish && (decision.note ?? '').trim().isEmpty) {
      throw const ServerException(
        message: 'Un rejet doit être motivé par écrit.',
        statusCode: 403,
      );
    }
    Property apply(Property p) => p.copyWith(
          status:
              decision.publish ? PropertyStatus.publie : PropertyStatus.rejete,
          legalStatus: decision.legalStatus,
          replaceVerification: true,
          verificationNote: decision.note,
          verifiedAt: decision.legalStatus == LegalStatus.verifie
              ? DateTime.now()
              : null,
        );

    final queued =
        _store.pendingReview.indexWhere((p) => p.id == decision.propertyId);
    if (queued >= 0) {
      final updated = apply(_store.pendingReview.removeAt(queued));
      // Publiée : elle rejoint le catalogue. Rejetée : elle le quitte.
      if (decision.publish) _store.properties.add(updated);
      return updated;
    }
    final index =
        _store.properties.indexWhere((p) => p.id == decision.propertyId);
    if (index < 0) {
      throw const ServerException(message: 'Bien introuvable.', statusCode: 404);
    }
    return _store.properties[index] = apply(_store.properties[index]);
  }

  /// Toutes les demandes : celles des autres entreprises et celles faites
  /// pendant la session depuis l'espace pro (compte Aya Koné).
  List<AdminSubscription> get _allSubscriptions => [
        ..._store.adminSubscriptions,
        for (final s in _store.subscriptions)
          AdminSubscription(
            subscription: s,
            subscriberName: MockStore.aya.fullName,
            subscriberPhone: MockStore.aya.phone,
          ),
      ];

  @override
  Future<List<AdminSubscription>> getSubscriptions(
    SubscriptionStatus status,
  ) async {
    await _wait();
    _requireAdmin();
    return _allSubscriptions
        .where((s) => s.subscription.status == status)
        .toList()
      // Les plus anciennes d'abord, comme le serveur.
      ..sort(
        (a, b) =>
            a.subscription.requestedAt.compareTo(b.subscription.requestedAt),
      );
  }

  /// Remplace une demande dans la liste où elle se trouve.
  AdminSubscription _replaceSubscription(
    int id,
    Subscription Function(Subscription old) change,
  ) {
    final adminIndex =
        _store.adminSubscriptions.indexWhere((s) => s.id == id);
    if (adminIndex >= 0) {
      final old = _store.adminSubscriptions[adminIndex];
      return _store.adminSubscriptions[adminIndex] = AdminSubscription(
        subscription: change(old.subscription),
        subscriberName: old.subscriberName,
        subscriberPhone: old.subscriberPhone,
      );
    }
    final index = _store.subscriptions.indexWhere((s) => s.id == id);
    if (index < 0) throw _notFound;
    final updated = _store.subscriptions[index] = change(
      _store.subscriptions[index],
    );
    return AdminSubscription(
      subscription: updated,
      subscriberName: MockStore.aya.fullName,
      subscriberPhone: MockStore.aya.phone,
    );
  }

  @override
  Future<AdminSubscription> activateSubscription({
    required int id,
    required int months,
    String? adminNote,
  }) async {
    await _wait(500);
    _requireAdmin();
    return _replaceSubscription(id, (old) {
      if (!old.isPending) {
        throw const ServerException(
          message: 'Seule une demande en attente peut être activée.',
          statusCode: 403,
        );
      }
      final now = DateTime.now();
      return Subscription(
        id: old.id,
        plan: old.plan,
        status: SubscriptionStatus.active,
        amount: old.amount,
        paymentReference: old.paymentReference,
        requestedAt: old.requestedAt,
        activatedAt: now,
        expiresAt: now.add(Duration(days: 30 * months)),
        adminNote: adminNote,
      );
    });
  }

  @override
  Future<AdminSubscription> cancelSubscription({
    required int id,
    String? adminNote,
  }) async {
    await _wait(500);
    _requireAdmin();
    return _replaceSubscription(
      id,
      (old) => Subscription(
        id: old.id,
        plan: old.plan,
        status: SubscriptionStatus.annulee,
        amount: old.amount,
        paymentReference: old.paymentReference,
        requestedAt: old.requestedAt,
        activatedAt: old.activatedAt,
        expiresAt: old.expiresAt,
        adminNote: adminNote,
      ),
    );
  }

  @override
  Future<List<PropertyReport>> getReports(ReportStatus status) async {
    await _wait();
    _requireAdmin();
    return _store.reports.where((r) => r.status == status).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<PropertyReport> resolveReport({
    required int id,
    required ReportStatus status,
    required bool unpublish,
    String? resolutionNote,
  }) async {
    await _wait(500);
    _requireAdmin();
    final index = _store.reports.indexWhere((r) => r.id == id);
    if (index < 0) {
      throw const ServerException(
        message: 'Signalement introuvable.',
        statusCode: 404,
      );
    }
    final old = _store.reports[index];
    if (unpublish) {
      final p = _store.properties.indexWhere((x) => x.id == old.propertyId);
      if (p >= 0 && _store.properties[p].status == PropertyStatus.publie) {
        _store.properties[p] = _store.properties[p].copyWith(
          status: PropertyStatus.rejete,
          replaceVerification: true,
          verificationNote: resolutionNote ??
              'Annonce retirée à la suite d\'un signalement.',
        );
      }
    }
    return _store.reports[index] = PropertyReport(
      id: old.id,
      propertyId: old.propertyId,
      propertyTitle: old.propertyTitle,
      reason: old.reason,
      details: old.details,
      status: status,
      resolutionNote: resolutionNote,
      reporterName: old.reporterName,
      createdAt: old.createdAt,
    );
  }

  @override
  Future<List<Member>> getMembers({String? query}) async {
    await _wait();
    _requireAdmin();
    final q = (query ?? '').trim().toLowerCase();
    final list = q.isEmpty
        ? [..._store.members]
        : _store.members
            .where(
              (m) =>
                  m.name.toLowerCase().contains(q) ||
                  (m.phone ?? '').contains(q.replaceAll(' ', '')),
            )
            .toList();
    // Les plus récents d'abord, comme le serveur.
    return list..sort((a, b) => b.id.compareTo(a.id));
  }

  Member _replaceMember(int id, Member Function(Member old) change) {
    final index = _store.members.indexWhere((m) => m.id == id);
    if (index < 0) {
      throw const ServerException(
        message: 'Membre introuvable.',
        statusCode: 404,
      );
    }
    return _store.members[index] = change(_store.members[index]);
  }

  @override
  Future<Member> setMemberRole({
    required int id,
    required MemberRole role,
  }) async {
    await _wait(450);
    _requireAdmin();
    if (id == _store.currentUser?.id && role != MemberRole.admin) {
      throw const ServerException(
        message: 'Vous ne pouvez pas retirer votre propre accès admin.',
        statusCode: 403,
      );
    }
    return _replaceMember(
      id,
      (old) => Member(
        id: old.id,
        name: old.name,
        phone: old.phone,
        roles: [role.apiValue],
        // Un simple acheteur ne garde pas de certification.
        isCertified: role == MemberRole.user ? false : old.isCertified,
        isActive: old.isActive,
        joinedAt: old.joinedAt,
      ),
    );
  }

  @override
  Future<Member> setMemberCertification({
    required int id,
    required bool isCertified,
  }) async {
    await _wait(450);
    _requireAdmin();
    return _replaceMember(id, (old) {
      if (!old.canBeCertified) {
        throw const ServerException(
          message: 'Collaborateur introuvable.',
          statusCode: 404,
        );
      }
      return Member(
        id: old.id,
        name: old.name,
        phone: old.phone,
        roles: old.roles,
        isCertified: isCertified,
        isActive: old.isActive,
        joinedAt: old.joinedAt,
      );
    });
  }
}

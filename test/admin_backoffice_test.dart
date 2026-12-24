import 'package:estora/core/error/failures.dart';
import 'package:estora/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:estora/features/admin/data/datasources/admin_remote_data_source_mock.dart';
import 'package:estora/features/admin/data/datasources/mock_document_image.dart';
import 'package:estora/features/admin/data/models/admin_models.dart';
import 'package:estora/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:estora/features/admin/domain/entities/admin_entities.dart';
import 'package:estora/features/admin/domain/usecases/admin_usecases.dart';
import 'package:estora/features/auth/domain/entities/auth_user.dart';
import 'package:estora/features/collaborator/domain/entities/subscription.dart';
import 'package:estora/features/properties/domain/entities/property.dart';
import 'package:estora/shared/mock/mock_store.dart';
import 'package:flutter_test/flutter_test.dart';

const _admin = AuthUser(
  id: 1,
  phone: '2250700000001',
  fullName: 'Équipe EstoraCI',
  roles: ['admin'],
);

const _buyer = AuthUser(
  id: 4,
  phone: '2250700000004',
  fullName: 'Kouamé Yao',
  roles: ['user'],
);

void main() {
  group('modèles du back-office', () {
    test('un justificatif se lit depuis GetDocumentDetail', () {
      final doc = PropertyDocumentInfoModel.fromJson({
        'id': 7,
        'doc_type': 'piece_identite',
        'file_name': 'cni.jpg',
        'content_type': 'image/jpeg',
        'size_bytes': 860160,
        'created_time': '2026-12-20T10:00:00Z',
      });
      expect(doc.id, 7);
      expect(doc.typeLabel, 'Pièce d\'identité');
      expect(doc.isImage, isTrue);
      expect(doc.isPdf, isFalse);
      expect(doc.sizeLabel, '840 Ko');
      expect(doc.createdAt, isNotNull);
    });

    test('un PDF est reconnu et sa taille est en Mo', () {
      final doc = PropertyDocumentInfoModel.fromJson({
        'id': 8,
        'doc_type': 'titre_foncier',
        'file_name': 'tf.pdf',
        'content_type': 'application/pdf',
        'size_bytes': 2516582,
      });
      expect(doc.isPdf, isTrue);
      expect(doc.isImage, isFalse);
      expect(doc.sizeLabel, '2,4 Mo');
    });

    test('une demande d\'abonnement garde le demandeur et le retard', () {
      final item = AdminSubscriptionModel.fromJson({
        'id': 3,
        'plan': 'pro',
        'status': 'en_attente',
        'amount': 20000,
        'payment_reference': 'Wave 7F3K',
        'requested_at': '2026-12-18T09:00:00Z',
        'is_overdue': true,
        'subscriber_name': 'Nadia Ouattara',
        'subscriber_phone': '2250500000011',
      });
      expect(item.id, 3);
      expect(item.subscriberName, 'Nadia Ouattara');
      expect(item.subscription.isPending, isTrue);
      expect(item.subscription.isOverdue, isTrue);
      expect(item.subscription.amount, 20000);
    });

    test('un signalement inconnu reste « ouvert » et lisible', () {
      final report = PropertyReportModel.fromJson({
        'id': 5,
        'property_id': 12,
        'property_title': 'Terrain 500 m²',
        'reason': 'arnaque',
        'status': 'valeur_inconnue',
        'created_time': '2026-12-21 08:30:00',
      });
      expect(report.isOpen, isTrue);
      expect(report.reasonLabel, 'Soupçon d\'arnaque');
      expect(report.details, isNull);
    });

    test('un membre : rôle principal, certification et compte actif', () {
      final member = MemberModel.fromJson({
        'id': 9,
        'name': 'Aya Koné',
        'phone': '2250700000002',
        'roles': ['collaborateur'],
        'is_certified': true,
        'status': true,
      });
      expect(member.role, MemberRole.collaborateur);
      expect(member.canBeCertified, isTrue);
      expect(member.isCertified, isTrue);
      expect(member.isActive, isTrue);

      // Champs absents : jamais certifié par défaut, simple acheteur.
      final bare = MemberModel.fromJson({'id': 10, 'status': 0});
      expect(bare.isCertified, isFalse);
      expect(bare.role, MemberRole.user);
      expect(bare.canBeCertified, isFalse);
      expect(bare.isActive, isFalse);
    });

    test('la liste tolère une réponse paginée et les éléments malformés', () {
      final members = MemberModel.listFromJson({
        'items': [
          {'id': 1, 'name': 'A', 'roles': ['admin']},
          'pas un objet',
        ],
      });
      expect(members, hasLength(1));
      expect(members.single.isAdmin, isTrue);
    });
  });

  group('corps de la décision de vérification', () {
    test('publier', () {
      expect(
        verificationBody(
          const VerificationDecision(
            propertyId: 3,
            publish: true,
            legalStatus: LegalStatus.verifie,
          ),
        ),
        {'status': 'publie', 'legal_status': 'verifie'},
      );
    });

    test('rejeter avec un motif', () {
      expect(
        verificationBody(
          const VerificationDecision(
            propertyId: 3,
            publish: false,
            legalStatus: LegalStatus.nonVerifie,
            note: 'Titre illisible.',
          ),
        ),
        {
          'status': 'rejete',
          'legal_status': 'non_verifie',
          'note': 'Titre illisible.',
        },
      );
    });
  });

  group('règles vérifiées avant tout appel', () {
    late MockStore store;
    late AdminRepositoryImpl repository;

    setUp(() {
      store = MockStore.instance..currentUser = _admin;
      repository = AdminRepositoryImpl(AdminRemoteDataSourceMock());
    });

    test('un rejet sans motif est refusé', () async {
      final result = await DecidePropertyUseCase(repository).call(
        const VerificationDecision(
          propertyId: 11,
          publish: false,
          legalStatus: LegalStatus.enCours,
          note: '   ',
        ),
      );
      expect(result.isLeft(), isTrue);
      expect(result.getLeft().toNullable(), isA<ValidationFailure>());
      // L'annonce est toujours dans la file.
      expect(store.pendingReview.any((p) => p.id == 11), isTrue);
    });

    test('une annonce rejetée ne peut pas porter un titre vérifié', () async {
      final result = await DecidePropertyUseCase(repository).call(
        const VerificationDecision(
          propertyId: 11,
          publish: false,
          legalStatus: LegalStatus.verifie,
          note: 'Photos trompeuses.',
        ),
      );
      expect(result.getLeft().toNullable(), isA<ValidationFailure>());
    });

    test('retirer une annonce signalée exige un motif', () async {
      final result = await ResolveReportUseCase(repository).call(
        const ResolveReportParams(
          id: 41,
          status: ReportStatus.traite,
          unpublish: true,
        ),
      );
      expect(result.getLeft().toNullable(), isA<ValidationFailure>());
    });

    test('la durée d\'activation est bornée à 24 mois', () async {
      final result = await ActivateSubscriptionUseCase(repository).call(
        const SubscriptionDecisionParams(id: 32, months: 36),
      );
      expect(result.getLeft().toNullable(), isA<ValidationFailure>());
    });
  });

  group('back-office simulé', () {
    late MockStore store;
    late AdminRepositoryImpl repository;

    setUp(() {
      store = MockStore.instance..currentUser = _admin;
      repository = AdminRepositoryImpl(AdminRemoteDataSourceMock());
    });

    test('un compte non administrateur est refusé', () async {
      store.currentUser = _buyer;
      final result = await repository.getPendingProperties();
      expect(result.isLeft(), isTrue);
      expect(result.getLeft().toNullable()?.message, contains('administration'));
    });

    test('publier fait passer l\'annonce de la file au catalogue', () async {
      final before = (await repository.getPendingProperties()).getOrElse((_) => []);
      expect(before.any((p) => p.id == 12), isTrue);

      final result = await DecidePropertyUseCase(repository).call(
        const VerificationDecision(
          propertyId: 12,
          publish: true,
          legalStatus: LegalStatus.enCours,
          note: 'Attestation reçue, contrôle en cours.',
        ),
      );
      final published = result.toNullable();
      expect(published?.status, PropertyStatus.publie);
      expect(published?.verifiedAt, isNull);

      final after = (await repository.getPendingProperties()).getOrElse((_) => []);
      expect(after.any((p) => p.id == 12), isFalse);
      expect(
        store.properties.any(
          (p) => p.id == 12 && p.status == PropertyStatus.publie,
        ),
        isTrue,
      );
    });

    test('les justificatifs se listent et une image se télécharge', () async {
      final documents =
          (await repository.getDocuments(11)).getOrElse((_) => []);
      expect(documents, hasLength(3));
      expect(documents.where((d) => d.isPdf), hasLength(1));

      final image = documents.firstWhere((d) => d.isImage);
      final content = (await repository.downloadDocument(
        propertyId: 11,
        documentId: image.id,
      ))
          .toNullable();
      // Signature PNG : le fichier de démonstration est une vraie image.
      expect(content?.bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      expect(mockDocumentImage.length, greaterThan(500));
    });

    test('activer une demande la sort de la file d\'attente', () async {
      final activated = (await ActivateSubscriptionUseCase(repository).call(
        const SubscriptionDecisionParams(id: 32, months: 3),
      ))
          .toNullable();
      expect(activated?.subscription.status, SubscriptionStatus.active);
      expect(activated?.subscription.expiresAt, isNotNull);

      final pending =
          (await repository.getSubscriptions(SubscriptionStatus.enAttente))
              .getOrElse((_) => []);
      expect(pending.any((s) => s.id == 32), isFalse);

      // Une demande déjà activée ne s'active pas deux fois.
      final again = await ActivateSubscriptionUseCase(repository).call(
        const SubscriptionDecisionParams(id: 32),
      );
      expect(again.isLeft(), isTrue);
    });

    test('traiter un signalement peut retirer l\'annonce', () async {
      final result = await ResolveReportUseCase(repository).call(
        const ResolveReportParams(
          id: 41,
          status: ReportStatus.traite,
          unpublish: true,
          resolutionNote: 'Bien confirmé vendu par le vendeur.',
        ),
      );
      expect(result.toNullable()?.status, ReportStatus.traite);

      final property = store.properties.firstWhere((p) => p.id == 10);
      expect(property.status, PropertyStatus.rejete);
      expect(property.verificationNote, 'Bien confirmé vendu par le vendeur.');

      final open = (await repository.getReports(ReportStatus.ouvert))
          .getOrElse((_) => []);
      expect(open.any((r) => r.id == 41), isFalse);
    });

    test('un administrateur ne peut pas retirer son propre accès', () async {
      final result = await SetMemberRoleUseCase(repository).call(
        const SetMemberRoleParams(id: 1, role: MemberRole.user),
      );
      expect(result.isLeft(), isTrue);
      expect(result.getLeft().toNullable()?.message, contains('propre accès'));
    });

    test('rôle et certification d\'un membre', () async {
      // Un acheteur ne peut pas être certifié.
      final refused = await SetMemberCertificationUseCase(repository).call(
        const SetCertificationParams(id: 13, isCertified: true),
      );
      expect(refused.isLeft(), isTrue);

      final promoted = (await SetMemberRoleUseCase(repository).call(
        const SetMemberRoleParams(id: 13, role: MemberRole.collaborateur),
      ))
          .toNullable();
      expect(promoted?.role, MemberRole.collaborateur);

      final certified = (await SetMemberCertificationUseCase(repository).call(
        const SetCertificationParams(id: 13, isCertified: true),
      ))
          .toNullable();
      expect(certified?.isCertified, isTrue);

      final found =
          (await GetMembersUseCase(repository).call('awa')).getOrElse((_) => []);
      expect(found.single.isCertified, isTrue);
    });
  });
}

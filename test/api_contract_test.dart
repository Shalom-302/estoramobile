import 'package:dio/dio.dart';
import 'package:estora/core/config/app_environment.dart';
import 'package:estora/core/error/exceptions.dart';
import 'package:estora/core/network/api_envelope.dart';
import 'package:estora/core/network/auth_interceptor.dart';
import 'package:estora/core/network/dio_client.dart';
import 'package:estora/core/network/error_mapper.dart';
import 'package:estora/core/utils/api_date.dart';
import 'package:estora/core/utils/phone.dart';
import 'package:estora/features/auth/data/models/otp_models.dart';
import 'package:estora/features/auth/data/models/user_model.dart';
import 'package:estora/features/collaborator/data/models/collaborator_models.dart';
import 'package:estora/features/collaborator/domain/entities/property_draft.dart';
import 'package:estora/features/collaborator/domain/entities/subscription.dart';
import 'package:estora/features/properties/data/models/property_model.dart';
import 'package:estora/features/properties/domain/entities/property.dart';
import 'package:estora/features/visits/data/models/visit_model.dart';
import 'package:estora/features/visits/domain/entities/visit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fabrique une erreur Dio telle que le backend la produirait.
DioException _httpError(int status, dynamic body) {
  final request = RequestOptions(path: '/x');
  return DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: request, statusCode: status, data: body),
  );
}

void main() {
  group('enveloppe {code, msg, data}', () {
    test('un objet est déballé', () {
      final body = {
        'code': 200,
        'msg': 'Succès',
        'data': {'id': 3},
      };
      expect(isEnvelope(body), isTrue);
      expect(unwrapEnvelope(body), {'id': 3});
    });

    test('une liste et une valeur nulle sont déballées', () {
      expect(unwrapEnvelope({'code': 200, 'msg': 'ok', 'data': [1, 2]}), [1, 2]);
      expect(unwrapEnvelope({'code': 200, 'msg': 'ok', 'data': null}), isNull);
    });

    test('une réponse qui n\'est pas une enveloppe est laissée intacte', () {
      expect(unwrapEnvelope([1, 2]), [1, 2]);
      expect(unwrapEnvelope('texte'), 'texte');
      // Un objet métier qui aurait un champ `code` seul n'est pas déballé.
      expect(unwrapEnvelope({'code': 'pro', 'name': 'Pro'}),
          {'code': 'pro', 'name': 'Pro'});
    });

    test('l\'intercepteur remplace response.data par le contenu de data', () {
      final response = Response<dynamic>(
        requestOptions: RequestOptions(path: '/properties'),
        data: {
          'code': 200,
          'msg': 'Succès',
          'data': [
            {'id': 1},
          ],
        },
      );
      EnvelopeInterceptor().onResponse(response, ResponseInterceptorHandler());
      expect(response.data, [
        {'id': 1},
      ]);
    });

    test('le message d\'erreur vient de msg, puis de detail', () {
      expect(envelopeMessage({'code': 403, 'msg': ' Quota atteint. '}),
          'Quota atteint.');
      expect(envelopeMessage({'detail': 'Not Found'}), 'Not Found');
      expect(envelopeMessage({'code': 500, 'msg': ''}), isNull);
      expect(envelopeMessage('<html>'), isNull);
    });
  });

  group('traduction des erreurs HTTP', () {
    test('un 403 métier garde le message du serveur', () {
      final error = mapDioError(
        _httpError(403, {'code': 403, 'msg': '12 photos maximum par bien.'}),
      );
      expect(error, isA<ServerException>());
      expect((error as ServerException).message, '12 photos maximum par bien.');
      expect(error.statusCode, 403);
    });

    test('un 401 devient une session expirée, avec le message du serveur', () {
      final error = mapDioError(
        _httpError(401, {'code': 401, 'msg': 'Code incorrect.'}),
      );
      expect(error, isA<UnauthorizedException>());
      expect((error as UnauthorizedException).message, 'Code incorrect.');
    });

    test('sans message exploitable, un texte lisible est fourni', () {
      final error = mapDioError(_httpError(500, '<html>Bad Gateway</html>'));
      expect((error as ServerException).message, isNot(contains('html')));
      expect(error.message, isNotEmpty);
    });

    test('une coupure réseau est reconnue', () {
      final error = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(error, isA<NetworkException>());
    });
  });

  group('normalisation du numéro de téléphone', () {
    test('un numéro ivoirien local reçoit l\'indicatif 225', () {
      expect(normalizePhone('07 88 01 62 04'), '2250788016204');
      expect(normalizePhone('0700000004'), '2250700000004');
    });

    test('les formats internationaux sont conservés', () {
      expect(normalizePhone('+225 07 88 01 62 04'), '2250788016204');
      expect(normalizePhone('+33 6 12 34 56 78'), '33612345678');
      expect(normalizePhone('0033 6 12 34 56 78'), '33612345678');
      expect(normalizePhone('2250788016204'), '2250788016204');
      expect(normalizePhone('+1 (415) 555-2671'), '14155552671');
    });

    test('un numéro trop court, trop long ou vide est refusé', () {
      expect(normalizePhone(''), isNull);
      expect(normalizePhone('12345'), isNull);
      expect(normalizePhone('+1234567890123456'), isNull);
      expect(normalizePhone('abc'), isNull);
    });

    test('l\'affichage regroupe les chiffres ivoiriens par deux', () {
      expect(formatPhone('2250788016204'), '+225 07 88 01 62 04');
      expect(formatPhone('33612345678'), '+33612345678');
      expect(formatPhone(null), '');
    });
  });

  group('rôles de l\'utilisateur', () {
    test('les rôles sont lus dans roles[].name', () {
      final user = UserModel.fromJson({
        'id': 7,
        'x_id': 'abc',
        'full_name': 'Aya Koné',
        'phone': '2250700000002',
        'roles': [
          {'name': 'user'},
          {'name': 'Collaborateur'},
        ],
      });
      expect(user.id, 7);
      expect(user.roles, ['user', 'collaborateur']);
      expect(user.isCollaborator, isTrue);
      expect(user.isAdmin, isFalse);
      expect(user.roleLabel, 'Collaborateur immobilier');
      expect(user.needsProfile, isFalse);
    });

    test('un acheteur n\'a pas accès à l\'espace pro', () {
      final user = UserModel.fromJson({
        'id': 4,
        'phone': '2250700000004',
        'roles': [
          {'name': 'user'},
        ],
      });
      expect(user.isCollaborator, isFalse);
      expect(user.roleLabel, 'Acheteur');
      // Pas de nom : l'étape « Votre nom complet » doit s'afficher.
      expect(user.needsProfile, isTrue);
    });

    test('agent terrain et admin ouvrent l\'espace pro', () {
      expect(UserModel.parseRoles([{'name': 'agent_terrain'}]), ['agent_terrain']);
      final agent = UserModel.fromJson({
        'id': 3,
        'roles': [
          {'name': 'agent_terrain'},
        ],
      });
      final admin = UserModel.fromJson({
        'id': 1,
        'roles': [
          {'name': 'admin'},
        ],
      });
      expect(agent.isCollaborator, isTrue);
      expect(agent.roleLabel, 'Agent terrain');
      expect(admin.isAdmin, isTrue);
      expect(admin.isCollaborator, isTrue);
    });

    test('les formes inattendues sont tolérées', () {
      expect(UserModel.parseRoles(null), isEmpty);
      expect(UserModel.parseRoles('admin'), isEmpty);
      expect(UserModel.parseRoles(['admin', 'admin', '', 3]), ['admin']);
      expect(UserModel.parseRoles([{'name': null}, {}]), isEmpty);
    });

    test('le cache local redonne le même utilisateur', () {
      const user = UserModel(
        id: 2,
        phone: '2250700000002',
        fullName: 'Aya Koné',
        roles: ['user', 'collaborateur'],
      );
      expect(UserModel.fromJson(user.toJson()), user);
    });

    test('la réponse de verify-otp donne jetons et utilisateur', () {
      final session = OtpSessionModel.fromJson({
        'access_token': 'acc',
        'access_token_expire_time': '2026-12-24 10:00:00',
        'refresh_token': 'ref',
        'is_new_user': true,
        'needs_profile': true,
        'user': {
          'id': 12,
          'phone': '2250788016204',
          'full_name': null,
          'roles': [
            {'name': 'user'},
          ],
        },
      });
      expect(session.accessToken, 'acc');
      expect(session.refreshToken, 'ref');
      expect(session.user.id, 12);
      expect(session.user.needsProfile, isTrue);
    });
  });

  group('jeton de rafraîchissement', () {
    test('la valeur tournée est lue dans Set-Cookie', () {
      expect(
        parseRefreshCookie([
          'autre=1; Path=/',
          'estora_refresh_token=eyJ.abc.def; HttpOnly; Max-Age=7776000; Path=/',
        ]),
        'eyJ.abc.def',
      );
      expect(parseRefreshCookie(['estora_refresh_token="quoted"; Path=/']),
          'quoted');
    });

    test('absence de cookie = null', () {
      expect(parseRefreshCookie(null), isNull);
      expect(parseRefreshCookie(['session=1']), isNull);
      expect(parseRefreshCookie(['estora_refresh_token=; Max-Age=0']), isNull);
    });
  });

  group('dates de l\'API', () {
    final expected = DateTime.utc(2026, 1, 15, 14, 30);

    test('ISO 8601 avec fuseau', () {
      expect(parseApiDate('2026-01-15T14:30:00Z')!.toUtc(), expected);
      expect(parseApiDate('2026-01-15T15:30:00+01:00')!.toUtc(), expected);
    });

    test('format simple « AAAA-MM-JJ HH:MM:SS » (heure d\'Abidjan = UTC)', () {
      expect(parseApiDate('2026-01-15 14:30:00')!.toUtc(), expected);
      expect(parseApiDate('2026-01-15T14:30:00')!.toUtc(), expected);
    });

    test('le résultat est à l\'heure locale du téléphone', () {
      expect(parseApiDate('2026-01-15 14:30:00')!.isUtc, isFalse);
    });

    test('valeur absente ou illisible = null', () {
      expect(parseApiDate(null), isNull);
      expect(parseApiDate(''), isNull);
      expect(parseApiDate('hier'), isNull);
      expect(parseApiDate(12), isNull);
    });
  });

  group('modèles métier', () {
    test('un bien est lu selon GetPropertyDetail', () {
      final property = PropertyModel.fromJson({
        'id': 3,
        'title': 'Terrain 600 m²',
        'kind': 'terrain',
        'price': 21000000,
        'surface_m2': 600,
        'commune': 'Bingerville',
        'quartier': null,
        'description': null,
        'bedrooms': null,
        'bathrooms': null,
        'features': ['Bornage réalisé'],
        'document_type': 'acd',
        'legal_status': 'verifie',
        'status': 'publie',
        'price_per_m2': 35000,
        'photos': ['/api/v1/media/properties/3/ab12.jpg'],
        'is_favorite': true,
        'documents_count': 2,
        'verification_note': 'ACD contrôlé.',
        'verified_at': '2026-01-10 09:00:00',
        'created_time': '2026-01-05 08:00:00',
        'collaborator': {
          'id': 2,
          'name': 'Aya Koné',
          'agency_name': 'Koné Immobilier',
          'zone': null,
          'is_certified': true,
          'sales_count': 23,
          'whatsapp': '2250700000002',
        },
      });

      expect(property.id, 3);
      expect(property.areaM2, 600);
      expect(property.pricePerM2, 35000);
      expect(property.place, 'Bingerville');
      expect(property.isVerified, isTrue);
      expect(property.isFavorite, isTrue);
      expect(property.createdAt.toUtc(), DateTime.utc(2026, 1, 5, 8));
      expect(property.collaborator.fullName, 'Aya Koné');
      expect(property.collaborator.phone, '2250700000002');
      expect(property.collaborator.isCertified, isTrue);
      // Photo préfixée par l'ORIGINE de l'API : `/api/v1` n'est pas doublé.
      expect(
        property.photos.single,
        '${AppEnvironment.apiOrigin}/api/v1/media/properties/3/ab12.jpg',
      );
      expect(property.photos.single, isNot(contains('/api/v1/api/v1')));
    });

    test('l\'origine est extraite de l\'URL de base', () {
      expect(AppEnvironment.originOf('https://estora.kortex.sbs/api/v1'),
          'https://estora.kortex.sbs');
      expect(AppEnvironment.originOf('http://10.0.2.2:8003/api/v1'),
          'http://10.0.2.2:8003');
      expect(AppEnvironment.mediaUrl('https://cdn.test/a.jpg'),
          'https://cdn.test/a.jpg');
    });

    test('une liste de biens ignore les éléments malformés', () {
      expect(PropertyModel.listFromJson(null), isEmpty);
      expect(PropertyModel.listFromJson('x'), isEmpty);
      expect(PropertyModel.listFromJson([1, null]), isEmpty);
    });

    test('une visite lit kind, lieu et demandeur', () {
      final visit = VisitModel.fromJson({
        'id': 9,
        'property_id': 3,
        'property_title': 'Terrain 600 m²',
        'property_place': 'Féh Kessé, Bingerville',
        'kind': 'video_whatsapp',
        'scheduled_at': '2026-02-01T10:00:00Z',
        'note': null,
        'status': 'confirmee',
        'buyer_name': 'Serge',
        'buyer_phone': '33612345678',
      });
      expect(visit.id, 9);
      expect(visit.propertyId, 3);
      expect(visit.mode, VisitMode.videoWhatsapp);
      expect(visit.status, VisitStatus.confirmee);
      expect(visit.status.isClosed, isFalse);
      expect(visit.buyerName, 'Serge');
    });

    test('le tableau de bord n\'est certifié que si is_certified vaut true', () {
      final base = {
        'name': 'Aya Koné',
        'properties_published': 4,
        'properties_pending': 1,
        'properties_rejected': 0,
        'properties_sold': 2,
        'open_visits': 3,
        'commission_estimated': 4180000,
        'commission_validated': 2450000,
        'commission_paid': 0,
      };
      expect(DashboardStatsModel.fromJson({...base, 'is_certified': true}).isCertified,
          isTrue);
      expect(DashboardStatsModel.fromJson({...base, 'is_certified': false}).isCertified,
          isFalse);
      // Champ absent : jamais de badge par défaut.
      final stats = DashboardStatsModel.fromJson(base);
      expect(stats.isCertified, isFalse);
      expect(stats.publishedCount, 4);
      expect(stats.openVisits, 3);
    });

    test('une demande d\'abonnement en retard est signalée', () {
      final subscription = SubscriptionModel.fromJson({
        'id': 1,
        'plan': 'pro',
        'status': 'en_attente',
        'amount': 20000,
        'payment_reference': '',
        'requested_at': '2026-01-01 08:00:00',
        'activated_at': null,
        'expires_at': null,
        'is_overdue': true,
      });
      expect(subscription.status, SubscriptionStatus.enAttente);
      expect(subscription.isPending, isTrue);
      expect(subscription.isOverdue, isTrue);
      expect(subscription.paymentReference, isNull);

      final plan = SubscriptionPlanModel.fromJson({
        'code': 'premium',
        'name': 'Premium',
        'price_monthly': 50000,
        'max_active_listings': null,
        'description': 'Annonces illimitées.',
      });
      expect(plan.maxActiveListings, isNull);
      expect(plan.priceMonthly, 50000);
    });

    test('le doc_type envoyé suit le document foncier du bien', () {
      const titre = PickedDocument(docType: 'titre', fileName: 'acd.pdf');
      const plan = PickedDocument(docType: 'plan', fileName: 'plan.pdf');
      expect(titre.apiDocType(DocumentType.titreFoncier), 'titre_foncier');
      const piece = PickedDocument(docType: 'piece_identite', fileName: 'cni.jpg');
      expect(plan.apiDocType(DocumentType.titreFoncier), 'plan');
      expect(piece.apiDocType(DocumentType.titreFoncier), 'piece_identite');

      const big = PickedPhoto(fileName: 'a.jpg', sizeBytes: 11 * 1024 * 1024);
      expect(big.isTooLarge, isTrue);
    });
  });
}

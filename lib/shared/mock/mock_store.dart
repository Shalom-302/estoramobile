import '../../features/admin/domain/entities/admin_entities.dart';
import '../../features/auth/domain/entities/auth_user.dart';
import '../../features/collaborator/domain/entities/dashboard_stats.dart';
import '../../features/collaborator/domain/entities/dossier.dart';
import '../../features/collaborator/domain/entities/subscription.dart';
import '../../features/properties/domain/entities/property.dart';
import '../../features/visits/domain/entities/visit.dart';

/// « Base de données » en mémoire partagée par toutes les *datasources*
/// simulées (`AppEnvironment.useMockData == true`).
///
/// Un seul magasin pour toute l'app : un bien soumis par le collaborateur
/// apparaît ainsi dans « Mes biens », et un favori coché dans Explorer se
/// retrouve dans l'onglet Favoris. Les données sont perdues au redémarrage.
///
/// Les identifiants sont des ENTIERS, comme ceux du backend.
///
/// Jeu de données : biens fictifs mais réalistes de la région d'Abidjan.
class MockStore {
  MockStore._();

  static final MockStore instance = MockStore._();

  /// Identifiant du compte de démonstration « Aya Koné ».
  static const int ayaId = 2;

  /// Identifiant du compte de démonstration « Koffi Yao ».
  static const int koffiId = 3;

  /// Annonceuse certifiée de démonstration (numéro d'essai
  /// `07 00 00 00 02`). Le numéro WhatsApp est factice.
  static const aya = PropertyCollaborator(
    id: ayaId,
    fullName: 'Aya Koné',
    agencyName: 'Koné Immobilier',
    zone: 'Cocody, Riviera, Assinie',
    isCertified: true,
    salesCount: 23,
    phone: '2250700000002',
  );

  /// Second annonceur de démonstration (numéro d'essai `07 00 00 00 03`).
  static const koffi = PropertyCollaborator(
    id: koffiId,
    fullName: 'Koffi Yao',
    agencyName: 'Yao Foncier',
    zone: 'Bingerville, Grand-Bassam, Anyama',
    salesCount: 7,
    phone: '2250700000003',
  );

  /// Utilisateur connecté en mode simulé (`null` = personne, ou application
  /// redémarrée : la session vient alors du stockage de l'appareil).
  AuthUser? currentUser;

  /// Fiche publique du collaborateur connecté : Aya ou Koffi pour leur
  /// compte de démonstration, sinon une fiche NON certifiée au nom de
  /// l'utilisateur.
  PropertyCollaborator get currentCollaborator {
    final user = currentUser;
    if (user == null || user.id == ayaId) return aya;
    if (user.id == koffiId) return koffi;
    return PropertyCollaborator(
      id: user.id,
      fullName: user.displayName,
      phone: user.phone,
    );
  }

  static DateTime _daysAgo(int days) =>
      DateTime.now().subtract(Duration(days: days));

  /// Chemins des photos embarquées (`assets/showcase/<id>.jpg`), dans
  /// l'ordre d'affichage. Les crédits Unsplash sont listés côté backend
  /// (`seed_assets/showcase/CREDITS.md`).
  static List<String> _photos(List<String> ids) =>
      [for (final id in ids) 'assets/showcase/$id.jpg'];

  /// Catalogue : les 12 biens de la vitrine du backend (`showcase.py`),
  /// mêmes titres, prix, surfaces, équipements, descriptions, coordonnées
  /// et photos. Ici : 8 publiés et 1 vendu ; les 3 en attente de
  /// vérification sont dans [pendingReview].
  final List<Property> properties = [
    Property(
      id: 1,
      title: 'Villa contemporaine 5 pièces avec piscine',
      description:
          'Villa contemporaine sur deux niveaux, livrée en 2024, dans '
          'une voie privée de la Riviera Golf. Séjour double de 70 m² '
          'ouvert sur la terrasse et la piscine, cuisine équipée avec '
          'arrière-cuisine, quatre suites dont une suite parentale de '
          '45 m² avec dressing. Dépendance pour le personnel, forage, '
          'groupe électrogène de 60 kVA. À 5 minutes du Lycée '
          'français et de l\'ambassade des États-Unis.',
      kind: PropertyKind.maison,
      price: 450000000,
      areaM2: 800,
      commune: 'Cocody',
      quartier: 'Riviera Golf',
      bedrooms: 4,
      bathrooms: 5,
      documentType: DocumentType.titreFoncier,
      legalStatus: LegalStatus.verifie,
      status: PropertyStatus.publie,
      verifiedAt: _daysAgo(1),
      verificationNote: 'Titre Foncier contrôlé, aucune charge inscrite.',
      features: const [
        'Piscine',
        'Jardin paysager',
        'Garage 3 voitures',
        'Groupe électrogène',
        'Dépendance',
        'Gardiennage 24 h/24',
      ],
      photos: _photos(const [
        '1613977257363-707ba9348227',
        '1613977257365-aaae5a9817ff',
        '1631679706909-1844bbd07221',
        '1617228069096-4638a7ffc906',
        '1616594039964-ae9021a400a0',
      ]),
      isFavorite: true,
      documentsCount: 4,
      latitude: 5.3364,
      longitude: -3.9580,
      createdAt: _daysAgo(1),
      collaborator: aya,
    ),
    Property(
      id: 2,
      title: 'Villa d\'architecte avec piscine à débordement',
      description:
          'Villa d\'architecte les pieds dans la lagune, à 1 h 30 '
          'd\'Abidjan. Grandes baies vitrées, séjour cathédrale, '
          'quatre chambres avec salle d\'eau, piscine à débordement '
          'face au coucher du soleil. Ponton privé pour bateau. '
          'Idéale en résidence secondaire ou en location saisonnière.',
      kind: PropertyKind.maison,
      price: 380000000,
      areaM2: 1000,
      commune: 'Assinie-Mafia',
      quartier: 'Bord de lagune',
      bedrooms: 4,
      bathrooms: 4,
      documentType: DocumentType.acd,
      legalStatus: LegalStatus.verifie,
      status: PropertyStatus.publie,
      verifiedAt: _daysAgo(2),
      verificationNote: 'ACD contrôlé, bornage conforme au plan.',
      features: const [
        'Piscine à débordement',
        'Accès lagune',
        'Ponton privé',
        'Terrasse panoramique',
        'Climatisation',
      ],
      photos: _photos(const [
        '1580587771525-78b9dba3b914',
        '1583847268964-b28dc8f51f92',
        '1600489000022-c2086d79f9d4',
      ]),
      documentsCount: 3,
      latitude: 5.1290,
      longitude: -3.2870,
      createdAt: _daysAgo(2),
      collaborator: aya,
    ),
    Property(
      id: 3,
      title: 'Villa de standing 6 pièces, piscine et jardin',
      description:
          'Villa de standing aux lignes épurées, à 300 m de la '
          'lagune. Double séjour avec cheminée décorative, cuisine '
          'entièrement équipée, cinq chambres climatisées. Piscine de '
          '12 m, jardin arboré, garage fermé pour deux véhicules. '
          'Quartier résidentiel calme et sécurisé.',
      kind: PropertyKind.maison,
      price: 320000000,
      areaM2: 700,
      commune: 'Cocody',
      quartier: 'Riviera 4, M\'Badon',
      bedrooms: 5,
      bathrooms: 5,
      documentType: DocumentType.acd,
      legalStatus: LegalStatus.verifie,
      status: PropertyStatus.publie,
      verifiedAt: _daysAgo(3),
      verificationNote: 'ACD contrôlé, conforme au plan cadastral.',
      features: const [
        'Piscine',
        'Jardin',
        'Double séjour',
        'Cuisine équipée',
        'Garage 2 voitures',
        'Forage',
      ],
      photos: _photos(const [
        '1613490493576-7fde63acd811',
        '1598928506311-c55ded91a20c',
        '1556911220-bff31c812dba',
        '1616486029423-aaa4789e8c9a',
      ]),
      documentsCount: 3,
      latitude: 5.3260,
      longitude: -3.9480,
      createdAt: _daysAgo(4),
      collaborator: aya,
    ),
    Property(
      id: 4,
      title: 'Résidence haut standing avec piscine',
      description:
          'Résidence de plain-pied ouverte sur une piscine et un pool '
          'house, au cœur du Vallon. Volumes généreux, lumière '
          'traversante, quatre suites. Proche des commerces de la rue '
          'des Jardins.',
      kind: PropertyKind.maison,
      price: 275000000,
      areaM2: 900,
      commune: 'Cocody',
      quartier: 'Deux-Plateaux Vallon',
      bedrooms: 4,
      bathrooms: 4,
      documentType: DocumentType.titreFoncier,
      legalStatus: LegalStatus.verifie,
      status: PropertyStatus.publie,
      verifiedAt: _daysAgo(5),
      verificationNote: 'Titre Foncier contrôlé, aucune charge inscrite.',
      features: const [
        'Piscine',
        'Pool house',
        'Baies vitrées',
        'Domotique',
        'Parking 4 voitures',
      ],
      photos: _photos(const [
        '1706808849780-7a04fbac83ef',
        '1582268611958-ebfd161ef9cf',
        '1670589953882-b94c9cb380f5',
      ]),
      documentsCount: 4,
      latitude: 5.3720,
      longitude: -3.9990,
      createdAt: _daysAgo(6),
      collaborator: aya,
    ),
    Property(
      id: 6,
      title: 'Villa moderne 5 pièces en cité fermée',
      description:
          'Villa moderne dans une cité fermée et gardée de '
          'Bingerville. Séjour lumineux, quatre chambres, terrasse à '
          'l\'étage, jardin. À 20 minutes de la Riviera par le nouveau '
          'boulevard.',
      kind: PropertyKind.maison,
      price: 240000000,
      areaM2: 600,
      commune: 'Bingerville',
      quartier: 'Cité Feh Kessé',
      bedrooms: 4,
      bathrooms: 4,
      documentType: DocumentType.acd,
      legalStatus: LegalStatus.enCours,
      status: PropertyStatus.publie,
      verificationNote: 'Dossier ACD déposé, vérification en cours.',
      features: const [
        'Cité sécurisée',
        'Jardin',
        'Terrasse',
        'Garage',
        'Fibre optique',
      ],
      photos: _photos(const [
        '1686385798007-b14812307040',
        '1745761320791-5ae142edee8c',
        '1600596542815-ffad4c1539a9',
      ]),
      documentsCount: 2,
      latitude: 5.3560,
      longitude: -3.8850,
      createdAt: _daysAgo(8),
      collaborator: koffi,
    ),
    Property(
      id: 7,
      title: 'Villa familiale 4 pièces avec jardin',
      description:
          'Villa familiale au toit de tuiles, entourée d\'un jardin '
          'arboré, à 10 minutes à pied de la plage. Séjour, salle à '
          'manger, trois chambres, véranda. Quartier calme de '
          'Mockeyville.',
      kind: PropertyKind.maison,
      price: 95000000,
      areaM2: 500,
      commune: 'Grand-Bassam',
      quartier: 'Mockeyville',
      bedrooms: 3,
      bathrooms: 2,
      documentType: DocumentType.acd,
      legalStatus: LegalStatus.verifie,
      status: PropertyStatus.vendu,
      verifiedAt: _daysAgo(28),
      verificationNote: 'ACD contrôlé, bornage conforme au plan.',
      features: const [
        'Jardin',
        'Véranda',
        'Garage',
        'Proche plage',
      ],
      photos: _photos(const [
        '1688653802629-5360086bf632',
      ]),
      documentsCount: 3,
      latitude: 5.2110,
      longitude: -3.7420,
      createdAt: _daysAgo(30),
      collaborator: koffi,
    ),
    Property(
      id: 8,
      title: 'Terrain 500 m² en lotissement viabilisé',
      description:
          'Lot de 500 m² dans un lotissement approuvé, voies tracées '
          'et bornes posées. Eau et électricité en bordure. Terrain '
          'plat, prêt à bâtir, à 5 minutes du carrefour Feh Kessé.',
      kind: PropertyKind.terrain,
      price: 22500000,
      areaM2: 500,
      commune: 'Bingerville',
      quartier: 'Feh Kessé extension',
      documentType: DocumentType.acd,
      legalStatus: LegalStatus.verifie,
      status: PropertyStatus.publie,
      verifiedAt: _daysAgo(4),
      verificationNote: 'ACD contrôlé, bornage conforme au plan.',
      features: const [
        'Borné',
        'Voirie tracée',
        'Eau et électricité à proximité',
        'Lotissement approuvé',
      ],
      photos: _photos(const [
        '1747854805840-9be7d5e360e6',
        '1697627903173-e22b6e04734d',
      ]),
      documentsCount: 3,
      latitude: 5.3610,
      longitude: -3.8790,
      createdAt: _daysAgo(5),
      collaborator: koffi,
    ),
    Property(
      id: 9,
      title: 'Terrain 600 m² en angle, zone résidentielle',
      description:
          'Rare terrain d\'angle de 600 m² à la Palmeraie, sur voie '
          'bitumée. Clôturé, deux façades, constructible en R+2. '
          'Titre foncier définitif.',
      kind: PropertyKind.terrain,
      price: 90000000,
      areaM2: 600,
      commune: 'Cocody',
      quartier: 'Riviera Palmeraie',
      documentType: DocumentType.titreFoncier,
      legalStatus: LegalStatus.verifie,
      status: PropertyStatus.publie,
      verifiedAt: _daysAgo(2),
      verificationNote: 'Titre Foncier contrôlé, aucune charge inscrite.',
      features: const [
        'Angle de rue',
        'Clôturé',
        'Voie bitumée',
        'Titre foncier',
      ],
      photos: _photos(const [
        '1777268209440-296c2bb6facf',
      ]),
      isFavorite: true,
      documentsCount: 3,
      latitude: 5.3690,
      longitude: -3.9560,
      createdAt: _daysAgo(3),
      collaborator: aya,
    ),
    Property(
      id: 10,
      title: 'Terrain 1 000 m² vue lagune',
      description:
          'Terrain de 1 000 m² en pente douce vers la lagune, à 15 '
          'minutes du pont de Jacqueville. Attestation villageoise '
          'disponible, procédure d\'ACD à engager par l\'acquéreur.',
      kind: PropertyKind.terrain,
      price: 12000000,
      areaM2: 1000,
      commune: 'Jacqueville',
      quartier: 'Bord de lagune',
      documentType: DocumentType.attestationVillageoise,
      legalStatus: LegalStatus.enCours,
      status: PropertyStatus.publie,
      verificationNote: 'Attestation villageoise reçue, procédure d\'ACD non engagée.',
      features: const [
        'Vue lagune',
        'Accès piste',
        'Cocotiers',
      ],
      photos: _photos(const [
        '1626834478854-9b5aefd826fd',
        '1495107334309-fcf20504a5ab',
      ]),
      documentsCount: 2,
      latitude: 5.2050,
      longitude: -4.4230,
      createdAt: _daysAgo(9),
      collaborator: koffi,
    ),
  ];

  final List<Visit> visits = [
    Visit(
      id: 1,
      propertyId: 1,
      propertyTitle: 'Villa contemporaine 5 pièces avec piscine',
      propertyPlace: 'Riviera Golf, Cocody',
      mode: VisitMode.physique,
      scheduledAt: DateTime.now().add(const Duration(days: 2, hours: 3)),
      status: VisitStatus.confirmee,
    ),
  ];

  /// Demandes de visite REÇUES sur les biens des annonceurs.
  final List<Visit> receivedVisits = [
    Visit(
      id: 2,
      propertyId: 9,
      propertyTitle: 'Terrain 600 m² en angle, zone résidentielle',
      propertyPlace: 'Riviera Palmeraie, Cocody',
      mode: VisitMode.videoWhatsapp,
      scheduledAt: DateTime.now().add(const Duration(days: 1, hours: 2)),
      status: VisitStatus.demandee,
      buyerName: 'Serge N\'Guessan',
      buyerPhone: '33612345678',
    ),
    Visit(
      id: 3,
      propertyId: 3,
      propertyTitle: 'Villa de standing 6 pièces, piscine et jardin',
      propertyPlace: 'Riviera 4, M\'Badon, Cocody',
      mode: VisitMode.physique,
      scheduledAt: DateTime.now().add(const Duration(days: 3, hours: 5)),
      status: VisitStatus.confirmee,
      buyerName: 'Fatou Diallo',
      buyerPhone: '2250700000004',
    ),
    Visit(
      id: 4,
      propertyId: 8,
      propertyTitle: 'Terrain 500 m² en lotissement viabilisé',
      propertyPlace: 'Feh Kessé extension, Bingerville',
      mode: VisitMode.physique,
      scheduledAt: DateTime.now().add(const Duration(days: 2, hours: 1)),
      status: VisitStatus.demandee,
      buyerName: 'Awa Coulibaly',
      buyerPhone: '2250100000013',
    ),
  ];

  /// Dossiers clients. Les commissions estimées valent 3 % du prix du bien.
  final List<Dossier> dossiers = [
    Dossier(
      id: 1,
      clientName: 'Mariam Bamba',
      propertyId: 2,
      propertyTitle: 'Villa d\'architecte avec piscine à débordement',
      stage: DossierStage.notaire,
      commissionAmount: 11400000,
      commissionStatus: CommissionStatus.estimee,
      createdAt: _daysAgo(1),
    ),
    Dossier(
      id: 2,
      clientName: 'Serge N\'Guessan (Paris)',
      propertyId: 9,
      propertyTitle: 'Terrain 600 m² en angle, zone résidentielle',
      stage: DossierStage.offre,
      commissionAmount: 2700000,
      commissionStatus: CommissionStatus.estimee,
      createdAt: _daysAgo(2),
    ),
    Dossier(
      id: 3,
      clientName: 'Fatou Diallo',
      propertyId: 3,
      propertyTitle: 'Villa de standing 6 pièces, piscine et jardin',
      stage: DossierStage.visitePlanifiee,
      commissionAmount: 0,
      commissionStatus: CommissionStatus.estimee,
      createdAt: _daysAgo(0),
    ),
    Dossier(
      id: 4,
      clientName: 'Awa Coulibaly',
      propertyId: 8,
      propertyTitle: 'Terrain 500 m² en lotissement viabilisé',
      stage: DossierStage.visitePlanifiee,
      commissionAmount: 675000,
      commissionStatus: CommissionStatus.estimee,
      createdAt: _daysAgo(1),
    ),
    Dossier(
      id: 5,
      clientName: 'Jean-Marc Kouadio',
      propertyId: 7,
      propertyTitle: 'Villa familiale 4 pièces avec jardin',
      stage: DossierStage.vendu,
      commissionAmount: 2850000,
      commissionStatus: CommissionStatus.validee,
      createdAt: _daysAgo(26),
    ),
  ];

  /// Grille des formules (tarifs indicatifs), identique à celle du backend.
  static const plans = [
    SubscriptionPlan(
      code: 'essentiel',
      name: 'Essentiel',
      priceMonthly: 10000,
      maxActiveListings: 5,
      description: 'Jusqu\'à 5 annonces actives.',
    ),
    SubscriptionPlan(
      code: 'pro',
      name: 'Pro',
      priceMonthly: 20000,
      maxActiveListings: 20,
      description: 'Jusqu\'à 20 annonces actives.',
    ),
    SubscriptionPlan(
      code: 'premium',
      name: 'Premium',
      priceMonthly: 50000,
      description: 'Annonces illimitées.',
    ),
  ];

  /// Demandes d'abonnement du collaborateur (vide au départ).
  final List<Subscription> subscriptions = [];

  // -------------------------------------------------------------------
  // Back-office (compte administrateur de démonstration)
  // -------------------------------------------------------------------

  /// Annonces en attente de vérification au démarrage (3 des 12 biens de
  /// la vitrine). Celles soumises pendant la session vivent dans
  /// [properties].
  final List<Property> pendingReview = [
    Property(
      id: 5,
      title: 'Duplex moderne 4 pièces',
      description:
          'Duplex neuf à l\'architecture contemporaine, à deux pas du '
          'CHU d\'Angré. Séjour avec cuisine américaine, trois '
          'chambres autonomes, toit-terrasse aménageable. Finitions '
          'haut de gamme.',
      kind: PropertyKind.maison,
      price: 165000000,
      areaM2: 400,
      commune: 'Cocody',
      quartier: 'Angré 8e tranche',
      bedrooms: 3,
      bathrooms: 3,
      documentType: DocumentType.acd,
      legalStatus: LegalStatus.enCours,
      status: PropertyStatus.enVerification,
      features: const [
        'Toit-terrasse',
        'Balcons',
        'Cuisine américaine',
        'Parking 2 voitures',
      ],
      photos: _photos(const [
        '1721815693498-cc28507c0ba2',
        '1560185893-a55cbc8c57e8',
      ]),
      documentsCount: 2,
      latitude: 5.4010,
      longitude: -3.9760,
      createdAt: _daysAgo(2),
      collaborator: aya,
    ),
    Property(
      id: 11,
      title: 'Terrain de 2 hectares pour projet immobilier',
      description:
          'Parcelle de 2 hectares d\'un seul tenant, 80 m de façade '
          'sur la route d\'Assinie. Convient à un lotissement, un '
          'complexe hôtelier ou une exploitation agricole. Lettre '
          'd\'attribution.',
      kind: PropertyKind.terrain,
      price: 60000000,
      areaM2: 20000,
      commune: 'Bonoua',
      quartier: 'Route d\'Assinie',
      documentType: DocumentType.lettreAttribution,
      legalStatus: LegalStatus.enCours,
      status: PropertyStatus.enVerification,
      features: const [
        'Façade sur route',
        'Morcelable',
        'Terrain plat',
      ],
      photos: _photos(const [
        '1653663786108-21ca52a24171',
        '1494187570835-b188e7f0f26e',
      ]),
      documentsCount: 3,
      latitude: 5.2720,
      longitude: -3.5960,
      createdAt: _daysAgo(1),
      collaborator: koffi,
    ),
    Property(
      id: 12,
      title: 'Lot de 300 m² à petit prix',
      description:
          'Lot de 300 m² à Ebimpé, à 10 minutes du stade olympique. '
          'Zone en plein développement. Attestation villageoise, '
          'paiement échelonné possible sur 6 mois.',
      kind: PropertyKind.terrain,
      price: 6500000,
      areaM2: 300,
      commune: 'Anyama',
      quartier: 'Ebimpé',
      documentType: DocumentType.attestationVillageoise,
      legalStatus: LegalStatus.enCours,
      status: PropertyStatus.enVerification,
      features: const [
        'Proche stade olympique',
        'Accès piste',
        'Paiement échelonné possible',
      ],
      photos: _photos(const [
        '1760285878002-f471bbbee583',
      ]),
      documentsCount: 1,
      latitude: 5.4890,
      longitude: -4.0560,
      createdAt: _daysAgo(0),
      collaborator: koffi,
    ),
  ];

  /// Justificatifs par annonce. Une annonce absente de cette table reçoit
  /// un jeu par défaut (voir [documentsOf]).
  final Map<int, List<PropertyDocumentInfo>> _documents = {
    11: [
      PropertyDocumentInfo(
        id: 211,
        docType: 'lettre_attribution',
        fileName: 'lettre_attribution_bonoua.jpg',
        contentType: 'image/png',
        sizeBytes: 1843200,
        createdAt: _daysAgo(1),
      ),
      PropertyDocumentInfo(
        id: 212,
        docType: 'plan',
        fileName: 'plan_bornage.pdf',
        contentType: 'application/pdf',
        sizeBytes: 2516582,
        createdAt: _daysAgo(1),
      ),
      PropertyDocumentInfo(
        id: 213,
        docType: 'piece_identite',
        fileName: 'cni_vendeur.jpg',
        contentType: 'image/png',
        sizeBytes: 642048,
        createdAt: _daysAgo(1),
      ),
    ],
    5: [
      PropertyDocumentInfo(
        id: 221,
        docType: 'acd',
        fileName: 'acd_angre.pdf',
        contentType: 'application/pdf',
        sizeBytes: 3774873,
        createdAt: _daysAgo(3),
      ),
      PropertyDocumentInfo(
        id: 222,
        docType: 'piece_identite',
        fileName: 'passeport_proprietaire.jpg',
        contentType: 'image/png',
        sizeBytes: 915456,
        createdAt: _daysAgo(3),
      ),
    ],
    12: [
      PropertyDocumentInfo(
        id: 231,
        docType: 'attestation_villageoise',
        fileName: 'attestation_chefferie.jpg',
        contentType: 'image/png',
        sizeBytes: 1258291,
        createdAt: _daysAgo(0),
      ),
    ],
  };

  /// Justificatifs d'une annonce (jeu par défaut pour une annonce soumise
  /// pendant la session : son titre et un plan).
  List<PropertyDocumentInfo> documentsOf(int propertyId) {
    return _documents.putIfAbsent(
      propertyId,
      () => [
        PropertyDocumentInfo(
          id: propertyId * 10 + 1,
          docType: 'acd',
          fileName: 'document_foncier.jpg',
          contentType: 'image/png',
          sizeBytes: 1433600,
          createdAt: DateTime.now(),
        ),
        PropertyDocumentInfo(
          id: propertyId * 10 + 2,
          docType: 'plan',
          fileName: 'plan.pdf',
          contentType: 'application/pdf',
          sizeBytes: 2202009,
          createdAt: DateTime.now(),
        ),
      ],
    );
  }

  /// Demandes d'abonnement d'autres entreprises (vue administrateur).
  final List<AdminSubscription> adminSubscriptions = [
    AdminSubscription(
      subscription: Subscription(
        id: 31,
        plan: 'pro',
        status: SubscriptionStatus.enAttente,
        amount: 20000,
        paymentReference: 'Wave 7F3K-21A',
        requestedAt: _daysAgo(3),
        isOverdue: true,
      ),
      subscriberName: 'Koffi Yao',
      subscriberPhone: '2250700000003',
    ),
    AdminSubscription(
      subscription: Subscription(
        id: 32,
        plan: 'essentiel',
        status: SubscriptionStatus.enAttente,
        amount: 10000,
        paymentReference: 'Orange Money MP2411.0932',
        requestedAt: _daysAgo(0),
      ),
      subscriberName: 'Nadia Ouattara',
      subscriberPhone: '2250500000011',
    ),
    AdminSubscription(
      subscription: Subscription(
        id: 33,
        plan: 'premium',
        status: SubscriptionStatus.active,
        amount: 50000,
        paymentReference: 'Virement SGCI 004512',
        requestedAt: _daysAgo(18),
        activatedAt: _daysAgo(17),
        expiresAt: DateTime.now().add(const Duration(days: 13)),
        adminNote: 'Paiement reçu par virement.',
      ),
      subscriberName: 'Résidences Akwaba SARL',
      subscriberPhone: '2250100000021',
    ),
  ];

  /// Signalements d'annonces.
  final List<PropertyReport> reports = [
    PropertyReport(
      id: 41,
      propertyId: 10,
      propertyTitle: 'Terrain 1 000 m² vue lagune',
      reason: 'indisponible',
      details:
          'J\'ai appelé le vendeur : il dit que le terrain est déjà vendu '
          'depuis deux semaines.',
      status: ReportStatus.ouvert,
      reporterName: 'Fatou Diallo',
      createdAt: _daysAgo(1),
    ),
    PropertyReport(
      id: 42,
      propertyId: 8,
      propertyTitle: 'Terrain 500 m² en lotissement viabilisé',
      reason: 'informations_fausses',
      details: 'La surface annoncée ne correspond pas au bornage sur place.',
      status: ReportStatus.ouvert,
      reporterName: 'Serge N\'Guessan',
      createdAt: _daysAgo(2),
    ),
    PropertyReport(
      id: 43,
      propertyId: 3,
      propertyTitle: 'Villa de standing 6 pièces, piscine et jardin',
      reason: 'autre',
      details: 'Photos floues.',
      status: ReportStatus.rejete,
      resolutionNote: 'Photos conformes au bien visité par notre agent.',
      reporterName: 'Awa Coulibaly',
      createdAt: _daysAgo(9),
    ),
  ];

  /// Membres (vue administrateur) : les comptes de démonstration et
  /// quelques autres.
  final List<Member> members = [
    Member(
      id: 1,
      name: 'Équipe EstoraCI',
      phone: '2250700000001',
      roles: const ['admin'],
      joinedAt: _daysAgo(60),
    ),
    Member(
      id: ayaId,
      name: 'Aya Koné',
      phone: '2250700000002',
      roles: const ['collaborateur'],
      isCertified: true,
      joinedAt: _daysAgo(45),
    ),
    Member(
      id: koffiId,
      name: 'Koffi Yao',
      phone: '2250700000003',
      roles: const ['agent_terrain'],
      joinedAt: _daysAgo(30),
    ),
    Member(
      id: 4,
      name: 'Fatou Diallo',
      phone: '2250700000004',
      roles: const ['user'],
      joinedAt: _daysAgo(12),
    ),
    Member(
      id: 11,
      name: 'Nadia Ouattara',
      phone: '2250500000011',
      roles: const ['collaborateur'],
      joinedAt: _daysAgo(8),
    ),
    Member(
      id: 12,
      name: 'Serge N\'Guessan',
      phone: '33612345678',
      roles: const ['user'],
      joinedAt: _daysAgo(5),
    ),
    Member(
      id: 13,
      name: 'Awa Coulibaly',
      phone: '2250100000013',
      roles: const ['user'],
      joinedAt: _daysAgo(2),
    ),
  ];

  /// Vrai si [property] appartient au collaborateur connecté.
  /// L'administrateur voit tous les biens.
  bool _owns(Property property) {
    if (currentUser?.isAdmin ?? false) return true;
    return property.collaborator.id == currentCollaborator.id;
  }

  /// Biens du collaborateur connecté, tous statuts confondus (les annonces
  /// encore dans la file de vérification comprises).
  List<Property> get myProperties =>
      [...properties, ...pendingReview].where(_owns).toList();

  Set<int> get _myPropertyIds => {for (final p in myProperties) p.id};

  /// Demandes de visite reçues sur les biens du collaborateur connecté.
  List<Visit> get myReceivedVisits {
    final ids = _myPropertyIds;
    return receivedVisits.where((v) => ids.contains(v.propertyId)).toList();
  }

  /// Dossiers clients du collaborateur connecté.
  List<Dossier> get myDossiers {
    final ids = _myPropertyIds;
    return dossiers.where((d) => ids.contains(d.propertyId)).toList();
  }

  int _count(PropertyStatus status) =>
      myProperties.where((p) => p.status == status).length;

  int _commission(CommissionStatus status) => myDossiers
      .where((d) => d.commissionStatus == status && !_abandoned(d))
      .fold(0, (sum, d) => sum + d.commissionAmount);

  static bool _abandoned(Dossier d) => d.stage == DossierStage.abandonne;

  /// Chiffres du tableau de bord, dérivés des listes ci-dessus pour le
  /// collaborateur connecté.
  DashboardStats get dashboard => DashboardStats(
        name: currentCollaborator.fullName,
        isCertified: currentCollaborator.isCertified,
        publishedCount: _count(PropertyStatus.publie),
        pendingCount: _count(PropertyStatus.enVerification),
        rejectedCount: _count(PropertyStatus.rejete),
        soldCount: _count(PropertyStatus.vendu),
        openVisits: myReceivedVisits.where((v) => !v.status.isClosed).length,
        commissionEstimated: _commission(CommissionStatus.estimee),
        commissionValidated: _commission(CommissionStatus.validee),
        commissionPaid: _commission(CommissionStatus.payee),
      );

  int _sequence = 100;

  /// Identifiant unique (entier, comme côté serveur) pour les éléments
  /// créés pendant la session.
  int nextId() => _sequence++;
}

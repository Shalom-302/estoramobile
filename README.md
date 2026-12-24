# EstoraCI — application mobile (Flutter)

Achat et vente de terrains et de maisons vérifiés en Côte d'Ivoire. L'app
sert deux profils : l'**acheteur** (local ou diaspora) et le **collaborateur
immobilier** (apporteur d'affaires, agent terrain).

Même architecture que l'app Faith Social : Clean Architecture par feature,
Riverpod, Dio, fpdart, go_router.

## Lancer l'app

```bash
flutter pub get
flutter run
```

Par défaut l'app tourne **sans backend**, sur des données de démonstration
(biens fictifs à Bingerville, Cocody, Assinie et Songon).

### Connexion : numéro WhatsApp + code, sans mot de passe

1. L'utilisateur saisit son numéro WhatsApp (`07 00 00 00 00` ; `+225` par
   défaut, indicatif explicite pour la diaspora : `+33…`, `+1…`).
2. Il reçoit un code à 6 chiffres sur WhatsApp et le saisit (bouton
   « Renvoyer le code » après le délai indiqué par le serveur).
3. À la première connexion seulement, il indique son nom complet.

Il n'y a ni e-mail, ni mot de passe, ni écran d'inscription : le compte est
créé au premier code validé.

**Numéros de démonstration** (mode simulé, n'importe quel code à 6 chiffres
est accepté, l'écran suggère `123456`) :

| Numéro           | Rôle                    |
|------------------|-------------------------|
| `07 00 00 00 01` | Administrateur          |
| `07 00 00 00 02` | Collaboratrice certifiée (Aya Koné) |
| `07 00 00 00 03` | Agent terrain           |
| `07 00 00 00 04` | Acheteur                |

Tout autre numéro crée un nouveau compte acheteur (étape « nom complet »).
L'écran de connexion propose ces numéros avec un bouton « Utiliser ».

### Espace Administration (rôle `admin`)

Un administrateur voit un sixième onglet, « Admin », avec quatre files de
travail : annonces à vérifier (photos, justificatifs, publication ou rejet
motivé), abonnements à activer, signalements à traiter, membres (rôle et
certification). En mode démonstration, connectez-vous avec `07 00 00 00 01`.

Sur le serveur réel, un numéro administrateur peut avoir un code d'accès fixe
(`ADMIN_ACCESS_CODES` côté API) : il se connecte par le même écran, sans
recevoir de message WhatsApp.

Les justificatifs image s'ouvrent dans l'application. Les PDF sont listés
(nom, taille) mais se consultent depuis un ordinateur.

## Passer des données simulées à l'API réelle

Deux réglages, sans toucher au code, via `--dart-define` :

- `USE_MOCK=false` : les providers injectent les `*RemoteDataSourceImpl`
  (Dio) à la place des `*Mock`. Par défaut `USE_MOCK` vaut `true`.
- `API_BASE_URL=…` : URL de base, **préfixe `/api/v1` compris**. Sans elle,
  `lib/core/config/app_environment.dart` choisit selon `current` :
  `http://10.0.2.2:8003/api/v1` en dev (émulateur Android → backend
  `estorabackend` sur le port 8003), `https://estora.kortex.sbs/api/v1` en
  production.

```bash
# Émulateur Android + backend local
flutter run --dart-define=USE_MOCK=false

# Vrai téléphone : adresse IP de la machine qui héberge le backend
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://192.168.1.20:8003/api/v1
```

Android bloque le HTTP non chiffré par défaut : pour tester en `dev`, ajoutez
`android:usesCleartextTraffic="true"` à la balise `<application>` de
`android/app/src/main/AndroidManifest.xml`, ou servez l'API en HTTPS.

## Construire l'APK de release

```bash
# APK branché sur l'API de production
flutter build apk --release --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://estora.kortex.sbs/api/v1

# APK de démonstration (données simulées, fonctionne sans backend)
flutter build apk --release
```

Le fichier produit est `build/app/outputs/flutter-apk/app-release.apk`. Il
s'installe directement sur un téléphone Android (autoriser les « sources
inconnues »).

**Signature.** Comme dans le projet FAITH, la release est signée avec la clé de
debug de la machine de build : suffisant pour une distribution par fichier APK
depuis une source unique. Deux conséquences à connaître : toutes les mises à
jour doivent être construites sur la même machine (sinon Android refuse
d'installer par-dessus l'ancienne version), et le Play Store n'accepte pas
cette clé. Pour passer à une clé dédiée, créer `android/key.properties`
(`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) : le build l'utilise
automatiquement, et le fichier n'est jamais versionné.

## Architecture

```
lib/
├── main.dart, app.dart
├── core/            config (environnement, thème), constants, error,
│                    network (Dio, enveloppe, intercepteur JWT + refresh,
│                    error_mapper),
│                    providers, routing (go_router), storage, usecase, utils
├── shared/          widgets communs, mock/mock_store.dart (données de démo)
└── features/
    ├── auth/          splash, accueil, connexion WhatsApp (numéro, code, nom)
    ├── properties/    Explorer, Favoris, détail d'un bien
    ├── visits/        demande de visite (sur place / vidéo WhatsApp), mes visites
    ├── collaborator/  ouverture de l'espace pro, tableau de bord, dossiers,
    │                  abonnement, ajout de bien en 5 étapes (photos incluses)
    ├── navigation/    barre à 5 onglets
    └── profile/       profil et déconnexion
```

Chaque feature suit le même découpage :

- `domain/` : entités, contrat du repository, use cases (aucune dépendance Flutter) ;
- `data/` : modèles JSON, datasources (API réelle + version simulée), repository ;
- `presentation/` : providers (injection), contrôleurs Riverpod, écrans, widgets.

Les erreurs ne traversent jamais les couches sous forme d'exception : les
repositories renvoient un `Either<Failure, T>` (`core/network/error_mapper.dart`).

## Contrat d'API (préfixe `/api/v1`)

Source de vérité : `estorabackend/backend/app/client/`. Trois règles
transverses, traitées une fois pour toutes dans `lib/core/network/` :

- **Enveloppe.** Toute réponse JSON est `{"code", "msg", "data"}`.
  `EnvelopeInterceptor` retire l'enveloppe : les datasources lisent
  directement `data`. En cas d'erreur, `msg` (en français) est affiché tel
  quel à l'utilisateur.
- **Session.** `Authorization: Bearer <access_token>`. Sur un 401,
  `AuthInterceptor` appelle `POST /auth/refresh` une seule fois pour toutes
  les requêtes en attente, puis les rejoue. Le jeton de rafraîchissement est
  gardé dans le stockage chiffré et envoyé dans l'en-tête
  `Cookie: estora_refresh_token=…` ; la valeur renouvelée est lue dans
  `Set-Cookie`. Si le rafraîchissement est refusé, l'utilisateur est renvoyé
  à la connexion.
- **Types.** Identifiants entiers. Dates en ISO 8601 ou
  `AAAA-MM-JJ HH:MM:SS` (`core/utils/api_date.dart` lit les deux). Photos
  renvoyées en chemins (`/api/v1/media/…`), préfixés par l'ORIGINE de l'API.

| Méthode | Chemin | Usage |
|---------|--------|-------|
| POST | `/auth/whatsapp/request-otp` `{phone}` | envoi du code |
| POST | `/auth/whatsapp/verify-otp` `{phone, code}` | connexion (jetons + utilisateur) |
| GET / PATCH | `/auth/me` | profil / nom complet |
| POST | `/auth/refresh`, `/auth/logout` | renouvellement, déconnexion |
| GET | `/properties` (`kind`, `commune`, `document_type`, `verified_only`, `min_price`, `max_price`, `min_surface`, `max_surface`, `q`, `favorites_only`) | recherche, filtrée par le serveur |
| GET | `/properties/{id}` | détail |
| POST | `/properties` | création d'un bien (collaborateur) |
| POST | `/properties/{id}/photos` | photo (multipart `file` ; JPG, PNG, WEBP ; 10 Mo) |
| POST | `/properties/{id}/documents` | justificatif (multipart `file` + `doc_type`) |
| POST | `/properties/{id}/favorite`, `/properties/{id}/report` | favori, signalement |
| GET / POST | `/visits` (`received=true` côté collaborateur) | visites / demande |
| PUT | `/visits/{id}/status` | confirmer, clôturer, annuler |
| POST | `/collaborator/join` | ouvrir son espace pro |
| GET | `/collaborator/dashboard`, `/collaborator/properties` | tableau de bord, mes biens |
| GET / POST | `/collaborator/dossiers` · PUT `/collaborator/dossiers/{id}/stage` | dossiers clients |
| GET | `/collaborator/plans` | formules (tarifs indicatifs) |
| GET / POST | `/collaborator/subscriptions` | abonnement (activation sous 48 h) |

Rôles, lus dans `user.roles[].name` : `user` (acheteur), `collaborateur`,
`agent_terrain`, `admin`.

## Vérifications

```bash
flutter analyze   # analyse statique
flutter test      # enveloppe, erreurs, numéros, rôles, dates, modèles,
                  # rafraîchissement du jeton, filtres
```

## Limites connues du MVP

- Thème clair uniquement.
- En mode simulé, les photos choisies ne sont pas affichées (rien n'est
  envoyé) : la fiche du bien garde son illustration.
- Les justificatifs annexes (plan, pièce d'identité) partent avec
  `doc_type=autre` : l'API n'accepte que les types de documents fonciers.
- Le paiement de l'abonnement se fait hors application ; l'app envoie la
  demande et, si besoin, la référence du paiement.
- Les numéros WhatsApp des données de démonstration sont factices.

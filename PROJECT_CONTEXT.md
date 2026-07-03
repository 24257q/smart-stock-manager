# Smart Stock Manager — PROJECT CONTEXT

Document de référence du projet Smart Stock Manager.  
Dernière mise à jour : 2026-07-03 (Phase E — validation complète).

---

## 1. Project overview

**Smart Stock Manager** est une application full-stack de gestion de stocks multi-entreprise.

| Couche | Technologie | Dossier |
|--------|-------------|---------|
| Backend | Java 21, Spring Boot 3.3.5, Maven, PostgreSQL, Flyway, JWT | `backend/` |
| Frontend | Flutter (Dart), Provider, GoRouter, Dio | `mobile/` |

**Objectif métier :** gérer l'authentification, les entreprises, utilisateurs, catégories, produits, entrepôts, niveaux de stock, mouvements (IN/OUT/TRANSFER/ADJUSTMENT), alertes stock bas, scan code-barres et prévisions de consommation.

**URL API attendue (Windows desktop / Linux desktop) :** `http://localhost:8080/api`  
**Ne pas utiliser** `http://10.0.2.2:8080/api` sur desktop — réservé à l'émulateur Android.

---

## 2. Backend architecture

### Structure des packages

```
backend/src/main/java/com/example/stockmanager/
├── auth/           → AuthController, AuthService, LoginRequest, RegisterRequest, AuthResponse
├── company/        → CRUD entreprises (SUPER_ADMIN only)
├── user/           → CRUD utilisateurs + rôles
├── category/       → CRUD catégories
├── product/        → CRUD produits + recherche barcode
├── warehouse/      → CRUD entrepôts
├── stock/          → Lecture stocks + logique métier mouvements
├── movement/       → IN, OUT, TRANSFER, ADJUSTMENT, historique
├── alert/          → Alertes LOW_STOCK automatiques
├── forecast/       → Prévision basée sur sorties 30 jours
├── common/         → ApiResponse, exceptions, CurrentUserService, GlobalExceptionHandler
└── config/         → SecurityConfig, JwtService, JwtAuthenticationFilter, OpenApiConfig
```

### Couches

Controller → Service → Repository → Entity (JPA/Hibernate).

### Entités JPA

| Entité | Table Flyway | Description |
|--------|--------------|-------------|
| Company | V1 | Entreprise |
| User | V2 | Utilisateur (rôle enum, company_id nullable pour SUPER_ADMIN) |
| Category | V3 | Catégorie produit |
| Product | V4 | Produit (barcode, minThreshold, etc.) |
| Warehouse | V5 | Entrepôt |
| Stock | V6 | Quantité par produit + entrepôt (unique product/warehouse) |
| StockMovement | V7 | Historique mouvements |
| Alert | V8 | Alertes (type LOW_STOCK) |

### Migrations Flyway

8 migrations : `V1__create_companies_table.sql` … `V8__create_alerts_table.sql`  
`ddl-auto: validate` — le schéma est géré uniquement par Flyway.

### Sécurité JWT

1. **Register** `POST /api/auth/register` — premier user → `SUPER_ADMIN` ; suivants → création company + `COMPANY_ADMIN`.
2. **Login** `POST /api/auth/login` → `accessToken` (JWT Bearer, 24 h par défaut).
3. **Me** `GET /api/auth/me` — profil utilisateur courant.
4. Filtre `JwtAuthenticationFilter` : lit `Authorization: Bearer {token}`, charge l'utilisateur.
5. Claims JWT : `userId`, `companyId`, `role`, subject = email.
6. Endpoints publics : `/api/auth/**`, Swagger, OPTIONS.

### Rôles

`SUPER_ADMIN`, `COMPANY_ADMIN`, `STOCK_MANAGER`, `INVENTORY_EMPLOYEE`, `AUDITOR`

| Rôle | Mouvements stock | ADJUSTMENT | Suppression | Notes |
|------|------------------|------------|-------------|-------|
| SUPER_ADMIN | Oui | Oui | Oui | Doit passer `?companyId=` sur les listes |
| COMPANY_ADMIN | Oui | Oui | Oui | Scope company JWT |
| STOCK_MANAGER | Oui | Oui | Oui | |
| INVENTORY_EMPLOYEE | IN/OUT/TRANSFER | Non | Non | |
| AUDITOR | Non (lecture) | Non | Non | `assertCanModify()` bloque |

### Multi-tenant

- `CurrentUserService` résout le `companyId` depuis le JWT (jamais depuis le body).
- SUPER_ADMIN sans company : listes (`/products`, `/categories`, `/stocks`, `/alerts`, etc.) exigent `?companyId=`.
- Isolation stricte entre entreprises pour les utilisateurs company-scoped.

### Tests backend

10 fichiers de test (unitaires + intégration Testcontainers/embedded PostgreSQL).  
Commande : `cd backend && mvn test`

---

## 3. Frontend architecture

### Structure Flutter

```
mobile/lib/
├── main.dart / app.dart
├── core/
│   ├── auth/                       → RolePermissions, dashboard_navigation, validations
│   ├── config/api_config.dart      → baseUrl
│   ├── constants/app_constants.dart
│   ├── network/                    → ApiClient, ApiResponse, ApiException
│   ├── routing/app_router.dart     → GoRouter + auth + route guards
│   └── storage/token_storage.dart  → flutter_secure_storage (JWT)
├── models/                         → modèles Dart (+ app_role.dart)
├── services/                       → services API (+ user_service, auth register)
├── providers/                      → AuthProvider, DashboardProvider, StockProvider
├── screens/                        → auth, dashboard, CRUD, mouvements, users, etc.
└── widgets/                        → guards (PermissionGuard, MovementGuard), UI communs
```

### State management

- **Provider** : `AuthProvider`, `DashboardProvider`, `StockProvider`.
- La plupart des écrans CRUD utilisent des services locaux + `setState` (pas de provider dédié).

### ApiClient

- Base URL : `ApiConfig.baseUrl` = `http://localhost:8080/api`
- Dio avec intercepteur JWT (`flutter_secure_storage`)
- Parse enveloppe `{ success, message, data, errors }`
- Messages d'erreur en français (timeout, connexion, etc.)

### Authentification Flutter

1. `SplashScreen` → `AuthProvider.checkAuth()` → `/auth/me`
2. Token stocké via `TokenStorage` ; 401 → clear token
3. `LoginScreen` → login → redirect `/dashboard` (SUPER_ADMIN rejeté avec message français)
4. `RegisterCompanyScreen` → `POST /auth/register` avec `companyName` → **sans** sauvegarde de token → retour login
5. `SettingsScreen` → logout → `/login`
6. Permissions UI via `RolePermissions` + guards sur routes et actions

### Dépendances clés (pubspec.yaml)

`dio`, `go_router`, `provider`, `flutter_secure_storage`, `intl`, `mobile_scanner`

---

## 4. Database setup

### Configuration par défaut (application.yml)

| Paramètre | Valeur |
|-----------|--------|
| Host | localhost |
| Port | 5432 |
| Database | stockmanager |
| User | stockmanager |
| Password | stockmanager |

Variables optionnelles : `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `JWT_SECRET`, `SERVER_PORT`.

### Docker Compose (recommandé)

À la racine du projet :

```bash
docker compose up -d
```

Service `postgres:16-alpine`, port `5432`, volume `postgres_data`.

---

## 5. How to run backend on Windows

```powershell
cd C:\Users\vali_inejih\Desktop\SMART
docker compose up -d

cd backend
mvn clean compile
mvn spring-boot:run
```

Prérequis : Java 21, Maven 3.9+, Docker (ou PostgreSQL local configuré).

API : `http://localhost:8080`  
Swagger : `http://localhost:8080/swagger-ui.html`

**Premier compte (bootstrap) :**

```json
POST http://localhost:8080/api/auth/register
{
  "email": "super@admin.com",
  "password": "password123",
  "firstName": "Super",
  "lastName": "Admin"
}
```

**Compte entreprise (recommandé pour l'app Flutter) :**

```json
POST http://localhost:8080/api/auth/register
{
  "email": "admin@company.com",
  "password": "password123",
  "firstName": "Admin",
  "lastName": "Company",
  "companyName": "Ma Société"
}
```

---

## 6. How to run Flutter on Windows

```powershell
cd C:\Users\vali_inejih\Desktop\SMART\mobile
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

### Prérequis Windows desktop

- Flutter SDK avec support Windows activé (`flutter config --enable-windows-desktop`)
- **Visual Studio** avec workload **Desktop development with C++**
- **Developer Mode** activé (Paramètres Windows)
- Backend démarré sur `localhost:8080`

### Configuration API

Fichier `mobile/lib/core/config/api_config.dart` :

```dart
static const String baseUrl = 'http://localhost:8080/api';
```

Correct pour Windows desktop. Pour Android emulator plus tard : `http://10.0.2.2:8080/api`.

### Plateformes présentes dans le projet

Dossiers `windows/`, `linux/`, `android/`, `ios/`, `macos/` — projet multi-plateforme Flutter.

---

## 7. Main features implemented

| Module | Backend | Flutter | Notes |
|--------|---------|---------|-------|
| Login / logout | ✅ | ✅ | SUPER_ADMIN bloqué côté app |
| Register company | ✅ | ✅ | `/register-company`, pas de token auto |
| User management | ✅ | ✅ | COMPANY_ADMIN : list/create/edit/delete |
| Dashboard | ✅ | ✅ | Nav conditionnelle par rôle |
| Categories CRUD | ✅ | ✅ | COMPANY_ADMIN only (UI) |
| Products CRUD | ✅ | ✅ | COMPANY_ADMIN + STOCK_MANAGER |
| Warehouses CRUD | ✅ | ✅ | COMPANY_ADMIN only (UI) |
| Stocks list | ✅ | ✅ | StockProvider |
| Stock IN / OUT / TRANSFER | ✅ | ✅ | Guards + backend roles |
| Stock ADJUSTMENT | ✅ | ✅ | COMPANY_ADMIN + STOCK_MANAGER only |
| Movement history | ✅ | ✅ | Lecture tous rôles supportés |
| Alerts | ✅ | ✅ | Marquer lu sauf AUDITOR |
| Barcode scanner | ✅ | ✅ | Manuel desktop ; caméra mobile |
| Forecast / Prévision | ✅ | ✅ | Lecture seule OK pour AUDITOR |
| Companies CRUD | ✅ | ❌ | API SUPER_ADMIN only |
| Role-based UI guards | ✅ | ✅ | PermissionGuard, MovementGuard, routes |
| Presentation UI | — | ✅ | Material 3, EmptyView, ErrorView, ForbiddenAccessView |

---

## 8. Main API endpoints

### Utilisés par Flutter

| Méthode | Endpoint | Service Flutter |
|---------|----------|-----------------|
| POST | `/auth/login` | AuthService |
| POST | `/auth/register` | AuthService (register company, no token saved) |
| GET | `/auth/me` | AuthService |
| GET/POST/PUT/DELETE | `/users` | UserService (COMPANY_ADMIN) |
| GET | `/products` | ProductService |
| GET | `/products/{id}` | ProductService |
| GET | `/products/barcode/{code}` | ProductService |
| POST | `/products` | ProductService |
| PUT | `/products/{id}` | ProductService |
| DELETE | `/products/{id}` | ProductService |
| GET | `/categories` | CategoryService |
| GET | `/categories/{id}` | CategoryService |
| POST | `/categories` | CategoryService |
| PUT | `/categories/{id}` | CategoryService |
| DELETE | `/categories/{id}` | CategoryService |
| GET | `/warehouses` | WarehouseService |
| GET | `/warehouses/{id}` | WarehouseService |
| POST | `/warehouses` | WarehouseService |
| PUT | `/warehouses/{id}` | WarehouseService |
| DELETE | `/warehouses/{id}` | WarehouseService |
| GET | `/stocks` | StockService |
| GET | `/stocks/low` | StockService (dashboard) |
| GET | `/stocks/product/{productId}` | StockService |
| GET | `/stocks/warehouse/{warehouseId}` | StockService |
| POST | `/movements/in` | MovementService |
| POST | `/movements/out` | MovementService |
| POST | `/movements/transfer` | MovementService |
| POST | `/movements/adjustment` | MovementService |
| GET | `/movements/history` | MovementService |
| GET | `/alerts` | AlertService |
| GET | `/alerts/unread` | AlertService |
| PUT | `/alerts/{id}/read` | AlertService |
| GET | `/forecasts/products/{productId}` | ForecastService |

### Backend only (non consommés par Flutter)

| Méthode | Endpoint | Accès |
|---------|----------|-------|
| GET/POST/PUT/DELETE | `/companies` | SUPER_ADMIN |

Paramètres query optionnels côté backend (non envoyés par Flutter sauf besoin SUPER_ADMIN) : `companyId`, `search` (products), filtres history (`productId`, `warehouseId`, `type`, dates, `userId`).

---

## 9. Flutter routes

| Route | Écran |
|-------|-------|
| `/splash` | SplashScreen (vérif auth) |
| `/login` | LoginScreen |
| `/register-company` | RegisterCompanyScreen (public) |
| `/dashboard` | DashboardScreen |
| `/users` | UserListScreen (COMPANY_ADMIN) |
| `/users/new` | UserFormScreen |
| `/users/:id/edit` | UserFormScreen |
| `/products` | ProductListScreen |
| `/products/new?barcode=` | ProductFormScreen (création) |
| `/products/:id` | ProductDetailScreen |
| `/products/:id/edit` | ProductFormScreen (édition) |
| `/products/:id/forecast` | ProductForecastScreen |
| `/categories` | CategoryListScreen |
| `/categories/new` | CategoryFormScreen |
| `/categories/:id/edit` | CategoryFormScreen |
| `/warehouses` | WarehouseListScreen |
| `/warehouses/new` | WarehouseFormScreen |
| `/warehouses/:id/edit` | WarehouseFormScreen |
| `/stocks` | StockListScreen |
| `/movements/in` | StockInFormScreen |
| `/movements/out` | StockOutFormScreen |
| `/movements/transfer` | StockTransferFormScreen |
| `/movements/adjustment` | StockAdjustmentFormScreen |
| `/movements/history` | MovementHistoryScreen |
| `/scanner/barcode` | BarcodeScannerScreen |
| `/alerts` | AlertsScreen |
| `/settings` | SettingsScreen |

**Redirect GoRouter :** non authentifié → `/login` ; authentifié sur `/login` → `/dashboard`.  
**Guards :** routes formulaires et mouvements protégées par `PermissionGuard` / `MovementGuard` → `ForbiddenAccessView` si rôle insuffisant.

---

## 9b. Roles and permissions (Flutter UI matrix)

Aligné avec `RolePermissions` et le backend.

| Capability | COMPANY_ADMIN | STOCK_MANAGER | INVENTORY_EMPLOYEE | AUDITOR |
|------------|:-------------:|:-------------:|:------------------:|:-------:|
| Manage users | ✅ | ❌ | ❌ | ❌ |
| Manage categories | ✅ | ❌ | ❌ | ❌ |
| Manage warehouses | ✅ | ❌ | ❌ | ❌ |
| Manage products | ✅ | ✅ | ❌ | ❌ |
| IN / OUT / TRANSFER | ✅ | ✅ | ✅ | ❌ |
| ADJUSTMENT | ✅ | ✅ | ❌ | ❌ |
| View stocks / history / forecast | ✅ | ✅ | ✅ | ✅ |
| View alerts | ✅ | ✅ | ✅ | ✅ |
| Mark alert read | ✅ | ✅ | ✅ | ❌ |
| Barcode lookup | ✅ | ✅ | ✅ | ✅ |

**SUPER_ADMIN :** connexion refusée dans l'app — message : utiliser un compte **COMPANY_ADMIN**.

---

## 10. Important configuration notes

1. **ApiConfig** : `http://localhost:8080/api` pour Windows/Linux desktop.
2. **JWT** : clé par défaut dans `application.yml` — à changer en production (`JWT_SECRET`).
3. **SUPER_ADMIN + Flutter** : l'app ne passe jamais `companyId` ; utiliser un compte `COMPANY_ADMIN` pour les tests Flutter.
4. **Barcode API** : backend retourne `{ product, stocks }` ; `ProductService.findByBarcode` extrait `data.product` — corrigé.
5. **Scanner** : `mobile_scanner` actif uniquement sur iOS/Android ; Windows affiche saisie manuelle.
6. **Nom app** : `AppConstants.appName` = `SMART Stock` ; dashboard titre = `Smart Stock Manager`.
7. **CORS** : `http://localhost:*,http://127.0.0.1:*` — OK pour Flutter desktop.
8. **Token storage** : `flutter_secure_storage` (Windows/Linux/macOS/iOS/Android supportés).

---

## 11. Known issues / limitations

### À connaître pour la démo

| Issue | Impact | Mitigation |
|-------|--------|------------|
| SUPER_ADMIN sans companyId | Listes API vides / 400 | Utiliser COMPANY_ADMIN dans Flutter |
| Premier register sur DB vide | Crée SUPER_ADMIN (sans company) | Register avec `companyName` ou écran « Créer une entreprise » |
| Dashboard = 5 requêtes | Latence réseau | Acceptable pour démo |
| Companies CRUD | Non dans Flutter | Swagger / API SUPER_ADMIN |
| Pas de tests d'intégration Flutter live | Régressions UI possibles | Checklist manuelle Windows avant démo |

### Modérés

| Issue | Impact |
|-------|--------|
| App name incohérent (`SMART Stock` vs titre dashboard) | Cosmétique |
| Android : ApiConfig localhost | Changer pour `10.0.2.2` ou IP LAN |

### Windows

| Risque | Note |
|--------|------|
| Visual Studio C++ manquant | `flutter run -d windows` échouera |
| Backend non démarré | Erreur « Impossible de joindre le serveur » |
| PostgreSQL absent | Backend ne démarre pas (Flyway connection refused) |

### Android / phone (futur — non corrigé)

| Risque | Fix futur |
|--------|-----------|
| ApiConfig localhost | Utiliser `10.0.2.2` (émulateur) ou IP LAN (téléphone) |
| Permissions caméra | AndroidManifest pour `mobile_scanner` |
| Android SDK | Requis (`flutter doctor` Android toolchain) |

---

## 12. Manual testing checklist

### Prérequis

- [ ] PostgreSQL up (`docker compose up -d`)
- [ ] Backend running (`mvn spring-boot:run`)
- [ ] Compte **COMPANY_ADMIN** créé via `/api/auth/register` avec `companyName`
- [ ] Flutter app lancée (`flutter run -d windows` ou `-d linux`)

### Auth

- [ ] Login avec email/mot de passe valides → dashboard
- [ ] Login invalide → message d'erreur français
- [ ] SUPER_ADMIN → message français, connexion refusée
- [ ] « Créer une entreprise » → register → retour login (pas de token auto)
- [ ] Splash avec token valide → dashboard direct
- [ ] Splash sans token → login
- [ ] Déconnexion depuis Paramètres → login

### Rôles (après création des utilisateurs)

- [ ] COMPANY_ADMIN : voit Utilisateurs, CRUD complet autorisé
- [ ] STOCK_MANAGER : pas Utilisateurs ; URL `/users` → accès interdit
- [ ] INVENTORY_EMPLOYEE : mouvements sans ajustement ; URL adjustment → interdit
- [ ] AUDITOR : lecture seule ; pas de mouvements ; pas marquer alerte lue

### CRUD

- [ ] Créer catégorie → visible dans liste
- [ ] Créer entrepôt → visible dans liste
- [ ] Créer produit (avec barcode) → visible dans liste
- [ ] Modifier produit → changements persistés
- [ ] Supprimer produit → disparaît de la liste

### Stocks & mouvements

- [ ] Entrée stock (IN) → stock visible dans `/stocks`
- [ ] Sortie stock (OUT) → quantité diminue
- [ ] Transfert entre 2 entrepôts
- [ ] Ajustement (COMPANY_ADMIN / STOCK_MANAGER)
- [ ] Historique filtré par type

### Alertes & prévision

- [ ] OUT jusqu'en dessous du `minThreshold` → alerte LOW_STOCK
- [ ] Alertes visibles ; marquer comme lue
- [ ] Prévision produit après sorties (30 jours)

### Scanner

- [ ] Windows : saisie manuelle barcode → trouve produit ou propose création
- [ ] (Mobile) Caméra scan → navigation produit

### Dashboard

- [ ] Compteurs produits, catégories, entrepôts, stocks faibles, alertes cohérents

---

## 13. Presentation demo scenario

Durée estimée : 10–15 minutes.

1. **Setup** : PostgreSQL + backend + `flutter run -d windows` (`localhost:8080/api`).
2. **Login** : compte COMPANY_ADMIN (créé via « Créer une entreprise » ou register API).
3. **Dashboard** : présenter les compteurs et navigation par sections (Gestion, Mouvements, Suivi intelligent).
4. **Données de base** :
   - Créer catégorie « Électronique »
   - Créer entrepôt « Entrepôt Central »
   - Créer produit « Câble USB-C » (barcode, minThreshold = 10)
5. **Stock IN** : +50 unités → montrer liste stocks.
6. **Stock OUT** : -45 unités → stock = 5 → alerte stock bas.
7. **Alertes** : ouvrir écran alertes, marquer comme lue.
8. **Scanner** : saisir barcode manuellement (desktop) → fiche produit.
9. **Prévision** : ouvrir prévision depuis fiche produit → expliquer calcul 30 jours (pas ML).
10. **Transfert** : créer 2e entrepôt, transférer une partie du stock.
11. **Historique** : filtrer par type OUT.
12. **Paramètres** : profil utilisateur + déconnexion.

---

## 14. Next recommended steps (post Phase E)

1. **Passer la checklist manuelle Windows** une fois (`FINAL_VALIDATION_REPORT.md`).
2. **Endpoint dashboard summary** backend (optionnel).
3. **Tests Flutter d'intégration** avec mock API ou testcontainers.
4. **Android** : ApiConfig par plateforme, permissions caméra.
5. **Production** : `JWT_SECRET`, HTTPS, secrets hors repo.

---

## Validation results (Phase E — 2026-07-03)

| Commande | Résultat |
|----------|----------|
| `mvn clean compile` | ✅ BUILD SUCCESS (84 fichiers Java) |
| `mvn test` | ✅ 36 tests, 0 échecs |
| `flutter clean && pub get` | ✅ OK |
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ 30/30 passed |
| `flutter build linux --debug` | ✅ OK |
| `flutter run -d windows` | ⚠️ Non exécuté (hôte Linux) |
| API E2E smoke (curl) | ✅ Register → CRUD → mouvements → alertes → forecast → barcode → rôles |

Rapports de validation :

- **`LINUX_TEST_REPORT.md`** — validation complète Linux (2026-07-03)
- **`FINAL_VALIDATION_REPORT.md`** — validation Phase E (CI / Windows notes)

**Verdict Linux :** Prêt pour démo (PostgreSQL + backend + `flutter run -d linux` + compte COMPANY_ADMIN).

### Windows desktop checklist

```powershell
flutter doctor -v
flutter devices
flutter run -d windows
```

Si échec Windows : Visual Studio (Desktop C++), Developer Mode, `flutter config --enable-windows-desktop`.

# Smart Stock Manager — Auth & Roles Implementation Plan

Document d'analyse et plan d'implémentation.  
**Aucun code métier modifié lors de la rédaction.**  
Date : 2026-07-03.

---

## 1. Current auth architecture

### Backend

| Composant | Rôle |
|-----------|------|
| `SecurityConfig` | Stateless JWT ; `/api/auth/**` public ; tout le reste authentifié |
| `JwtAuthenticationFilter` | Lit `Authorization: Bearer`, charge `User` par email |
| `JwtService` | Génère/valide JWT ; claims : `userId`, `companyId`, `role`, subject = email |
| `AuthController` | `register`, `login`, `me` |
| `AuthService` | Bootstrap SUPER_ADMIN (1er user) ou company + admin ; login ; profil |
| `CurrentUserService` | Scope company, `assertCanModify`, `assertCanDelete`, rôles |
| `User` entity | JPA, implémente `UserDetails`, `ROLE_{enum}` |
| `UserController` | CRUD users — `@PreAuthorize(SUPER_ADMIN \| COMPANY_ADMIN)` |
| `CompanyController` | CRUD companies — `@PreAuthorize(SUPER_ADMIN)` only |

**Flux JWT :**

1. Login/Register → `AuthResponse { accessToken, tokenType, expiresIn, user }`
2. Requêtes protégées → header Bearer
3. Multi-tenant : `companyId` dans JWT ; listes filtrent par company (SUPER_ADMIN exige `?companyId=`)

### Flutter

| Composant | Rôle |
|-----------|------|
| `AuthService` | `login` (sauve token), `me`, `logout` |
| `TokenStorage` | `flutter_secure_storage`, clé `auth_token` |
| `AuthProvider` | `currentUser`, login/logout/checkAuth ; **rejette SUPER_ADMIN** |
| `UserModel` | Parse `role` en `String` depuis JSON |
| `ApiClient` | Injecte Bearer ; 401 → clear token |
| `GoRouter` | Redirect : non auth → `/login` ; auth sur `/login` → `/dashboard` |
| `LoginScreen` | Seul écran public (hors splash) |

**Token :** sauvegardé après `login` dans `TokenStorage` ; **pas** de register Flutter actuellement.

---

## 2. Current backend endpoints

### Auth (public)

| Méthode | Route | Description |
|---------|-------|-------------|
| POST | `/api/auth/register` | Inscription (bootstrap ou company) |
| POST | `/api/auth/login` | Connexion → JWT |
| GET | `/api/auth/me` | Profil courant (auth requis) |

### Users (SUPER_ADMIN ou COMPANY_ADMIN)

| Méthode | Route | Description |
|---------|-------|-------------|
| GET | `/api/users` | Liste (`?companyId=` pour SUPER_ADMIN) |
| GET | `/api/users/{id}` | Détail |
| POST | `/api/users` | Création |
| PUT | `/api/users/{id}` | Mise à jour (role, active, password optionnel) |
| DELETE | `/api/users/{id}` | Suppression (pas soi-même) |

### Companies (SUPER_ADMIN only — hors scope Flutter par défaut)

| Méthode | Route |
|---------|-------|
| GET/POST/PUT/DELETE | `/api/companies`, `/api/companies/{id}` |

### Métier (auth requis, permissions par service)

Products, categories, warehouses, stocks, movements, alerts, forecasts — voir matrice section 8.

---

## 3. Current Flutter auth architecture

```
SplashScreen → checkAuth (/auth/me) → Dashboard ou Login
LoginScreen → login → token + UserModel → Dashboard
SettingsScreen → logout → Login
```

- **Role connu :** oui, via `auth.currentUser?.role` (affiché dashboard/settings).
- **Helpers permissions :** non — aucun `canManageX` / `isReadOnly`.
- **Guards UI :** aucun — tous les boutons visibles pour tous les rôles connectés.
- **Routes admin :** inexistantes (`/users`).
- **Register :** inexistant.
- **UserService Flutter :** inexistant.

---

## 4. Problems found

### Naming

| Attendu (brief utilisateur) | Réel (code backend) |
|------------------------------|---------------------|
| INVENTORY_MANAGER | **STOCK_MANAGER** |

Le plan Flutter doit utiliser **`STOCK_MANAGER`** (valeur API). Alias documentaire possible : « responsable stock ».

### Fonctionnel

| # | Problème | Impact |
|---|----------|--------|
| P1 | Pas d'écran register | Impossible d'onboarder une entreprise depuis l'app |
| P2 | Pas de gestion utilisateurs Flutter | Admin doit utiliser Swagger |
| P3 | Aucun garde UI par rôle | AUDITOR/INVENTORY_EMPLOYEE voient actions interdites → erreurs API |
| P4 | SUPER_ADMIN bloqué au login | Correct pour l'instant ; pas de sélection company |
| P5 | Register backend retourne un token | Auto-login possible mais brief demande redirect login |
| P6 | Bootstrap : 1er register = SUPER_ADMIN sans company | Écran « Créer entreprise » doit exiger DB déjà initialisée ou gérer message d'erreur |
| P7 | Pas de route publique `/register-company` | Router redirige tout vers `/login` |
| P8 | `AuthService` sans `register()` | À ajouter Phase B |
| P9 | Password reset | Pas d'endpoint dédié ; **PUT `/api/users/{id}`** avec `password` suffit pour admin |
| P10 | Activate/deactivate | **Supporté** via champ `active` dans `UserRequest` |

### Sécurité (production future)

- Register public permet encore bootstrap SUPER_ADMIN si base vide.
- JWT secret par défaut faible (hors scope auth UI, noter pour prod).

---

## 5. Target professional flow

### A. Public screens

| Écran | Route | Backend |
|-------|-------|---------|
| Login | `/login` | POST `/api/auth/login` |
| Register Company | `/register-company` | POST `/api/auth/register` |

### B. Register Company

**Champs UI :**

- Nom entreprise (`companyName`) — requis
- Prénom admin (`firstName`)
- Nom admin (`lastName`)
- Email admin (`email`)
- Mot de passe (`password`)
- Confirmer mot de passe (validation client uniquement)

**Champs optionnels backend (non requis Phase B) :** `companyEmail`, `companyPhone`, `companyAddress`

**Payload register (company déjà existante en DB) :**

```json
{
  "email": "admin@demo.com",
  "password": "password123",
  "firstName": "Jean",
  "lastName": "Dupont",
  "companyName": "Ma Société"
}
```

→ Crée company + user `COMPANY_ADMIN` (défaut).

**Après succès :**

1. Message succès (SnackBar ou dialog) : « Entreprise créée. Connectez-vous. »
2. **Ne pas** appeler `saveToken` si register retourne token (redirect login propre).
3. `context.go('/login')`

**Edge case bootstrap :** si backend répond que first user must be SUPER_ADMIN, afficher : « Installation initiale requise. Contactez l'administrateur système. »

### C. Authenticated screens (tous rôles lecture sauf restrictions)

Dashboard, Products, Categories, Warehouses, Stocks, Movements, Alerts, Forecast, Scanner, Settings.

### D. Admin-only screens

| Écran | Route | Visible si |
|-------|-------|------------|
| User list | `/users` | `canManageUsers` |
| Add user | `/users/new` | `canManageUsers` |
| Edit user | `/users/:id/edit` | `canManageUsers` |

**SUPER_ADMIN :** exclu Phase C (pas de company context / pas de companyId UI).

### E. User Management (endpoints existants)

| Action | Endpoint | Notes |
|--------|----------|-------|
| Lister | GET `/api/users` | COMPANY_ADMIN : company auto |
| Créer | POST `/api/users` | `password` requis ; `companyId` omis pour COMPANY_ADMIN |
| Éditer rôle / actif | PUT `/api/users/{id}` | `role`, `active` |
| Reset password admin | PUT `/api/users/{id}` | `password` non blank |
| Supprimer | DELETE `/api/users/{id}` | Interdit sur soi-même |

**Rôles assignables par COMPANY_ADMIN :** `COMPANY_ADMIN`, `STOCK_MANAGER`, `INVENTORY_EMPLOYEE`, `AUDITOR` (pas `SUPER_ADMIN`).

### F. Role-based UI (frontend guards)

Backend = source de vérité. Frontend = hide/disable + messages FR.

Message générique forbidden : « Action non autorisée pour votre rôle. »

---

## 6. Backend changes needed

### Phase actuelle : **aucune modification obligatoire**

Tous les endpoints nécessaires existent déjà :

- Register company + admin → `POST /api/auth/register`
- User CRUD → `/api/users`
- Active / password → `UserRequest` sur PUT

### Propositions séparées (optionnel, après approbation distincte)

| Proposition | Raison |
|-------------|--------|
| `POST /api/auth/register-company` alias documenté | Clarité API commerciale (wrapper même logique) |
| Désactiver bootstrap SUPER_ADMIN via register public en prod | Sécurité vente SaaS |
| `POST /api/users/{id}/reset-password` | UX admin (redondant avec PUT) |
| Endpoint « change own password » | Self-service (n'existe pas) |

**Ne pas implémenter** sans demande explicite.

---

## 7. Flutter changes needed

### Phase A — Role helpers (foundation)

**Fichiers :**

- `lib/models/user_model.dart` — enum `AppRole` + parsing robuste
- `lib/providers/auth_provider.dart` — getters permission (liste section 8)
- `lib/core/auth/role_permissions.dart` (nouveau) — logique pure testable

**Retirer ou adapter :** garde `_rejectSuperAdmin` — conserver (SUPER_ADMIN non supporté).

### Phase B — Register Company

**Fichiers :**

- `lib/services/auth_service.dart` — `registerCompany(...)` → POST `/auth/register` **sans** saveToken
- `lib/screens/auth/register_company_screen.dart` (nouveau)
- `lib/screens/auth/login_screen.dart` — lien « Créer une entreprise »
- `lib/core/routing/app_router.dart` — route `/register-company` + redirect public

### Phase C — User Management

**Fichiers :**

- `lib/models/user_model.dart` — réutiliser / étendre si besoin DTO write
- `lib/services/user_service.dart` (nouveau)
- `lib/screens/users/user_list_screen.dart` (nouveau)
- `lib/screens/users/user_form_screen.dart` (nouveau create/edit)
- `lib/core/routing/app_router.dart` — routes `/users`, `/users/new`, `/users/:id/edit`
- `lib/screens/dashboard/dashboard_screen.dart` — nav « Utilisateurs » si `canManageUsers`
- `lib/screens/settings/settings_screen.dart` — lien admin optionnel

### Phase D — Role-based UI guards

Appliquer `context.watch<AuthProvider>()` ou extension `auth.canX` sur :

| Fichier | Actions à garder |
|---------|------------------|
| `dashboard_screen.dart` | Nav buttons par permission |
| `product_list_screen.dart` | FAB, edit, scanner→create |
| `product_form_screen.dart` | Save, delete |
| `product_detail_screen.dart` | Edit |
| `category_list_screen.dart` | FAB, delete, edit |
| `category_form_screen.dart` | Save, delete |
| `warehouse_list_screen.dart` | FAB, delete, edit |
| `warehouse_form_screen.dart` | Save, delete |
| `stock_list_screen.dart` | FAB movements, adjustment icons |
| `stock_*_form_screen.dart` | Submit (route guard ou disabled) |
| `stock_adjustment_form_screen.dart` | Submit |
| `alerts_screen.dart` | Mark as read (AUDITOR → hide) |
| `barcode_scanner_screen.dart` | « Créer produit » si not `canManageProducts` |
| `settings_screen.dart` | Links categories/warehouses admin |

**Router (optionnel Phase D+) :** redirect si route interdite → dashboard + SnackBar.

### Phase E — Validation

```bash
# Backend
cd backend && mvn clean compile && mvn test

# Flutter
cd mobile && flutter clean && flutter pub get && flutter analyze && flutter test
flutter run -d windows   # si disponible
```

---

## 8. Role permission matrix

Alignée sur le **code backend réel** + tests `RoleSecurityIntegrationTest`.

| Permission | SUPER_ADMIN | COMPANY_ADMIN | STOCK_MANAGER | INVENTORY_EMPLOYEE | AUDITOR |
|------------|:-----------:|:-------------:|:-------------:|:------------------:|:-------:|
| Login Flutter | ❌ blocked | ✅ | ✅ | ✅ | ✅ |
| Read lists (products, stocks, etc.) | ⚠️ needs companyId | ✅ | ✅ | ✅ | ✅ |
| Manage categories | ✅* | ✅ | ❌ | ❌ | ❌ |
| Manage warehouses | ✅* | ✅ | ❌ | ❌ | ❌ |
| Manage products (CRUD) | ✅* | ✅ | ✅ | ❌ | ❌ |
| Delete resources | ✅* | ✅ | ✅** | ❌ | ❌ |
| Movements IN/OUT/TRANSFER | ✅* | ✅ | ✅ | ✅ | ❌ |
| Movement ADJUSTMENT | ✅* | ✅ | ✅ | ❌ | ❌ |
| Mark alert read | ✅* | ✅ | ✅ | ✅ | ❌ |
| View forecast / history | ✅* | ✅ | ✅ | ✅ | ✅ |
| Manage users | ✅* | ✅ | ❌ | ❌ | ❌ |
| Manage companies API | ✅ | ❌ | ❌ | ❌ | ❌ |

\* SUPER_ADMIN hors scope Flutter Phase A–D.  
\** INVENTORY_EMPLOYEE : `assertCanDelete` bloque toute suppression.

### Mapping Flutter helpers (Phase A)

```dart
// AppRole: SUPER_ADMIN, COMPANY_ADMIN, STOCK_MANAGER, INVENTORY_EMPLOYEE, AUDITOR

isSuperAdmin          → role == SUPER_ADMIN
isCompanyAdmin        → role == COMPANY_ADMIN
isInventoryManager    → role == STOCK_MANAGER   // NOT INVENTORY_MANAGER
isInventoryEmployee   → role == INVENTORY_EMPLOYEE
isAuditor             → role == AUDITOR

isReadOnly            → isAuditor
canManageUsers        → isCompanyAdmin          // exclude SUPER_ADMIN in Flutter
canManageCategories   → isCompanyAdmin
canManageWarehouses   → isCompanyAdmin
canManageProducts     → isCompanyAdmin || isInventoryManager
canPerformStockMovements → !isAuditor && !isReadOnly
canAdjustStock        → isCompanyAdmin || isInventoryManager
canMarkAlertsRead     → !isAuditor
canViewReports        → true for all logged-in (forecast, history read OK)
canDeleteResources    → !isAuditor && !isInventoryEmployee
```

---

## 9. Exact files to modify

### Phase A

| File | Action |
|------|--------|
| `mobile/lib/models/app_role.dart` | **Create** enum + fromString |
| `mobile/lib/models/user_model.dart` | Add `AppRole get appRole` |
| `mobile/lib/core/auth/role_permissions.dart` | **Create** extension/helpers |
| `mobile/lib/providers/auth_provider.dart` | Add permission getters delegating to helpers |
| `mobile/test/role_permissions_test.dart` | **Create** unit tests matrix |

### Phase B

| File | Action |
|------|--------|
| `mobile/lib/services/auth_service.dart` | Add `registerCompany` |
| `mobile/lib/screens/auth/register_company_screen.dart` | **Create** |
| `mobile/lib/screens/auth/login_screen.dart` | Link register |
| `mobile/lib/core/routing/app_router.dart` | Public route + redirect |

### Phase C

| File | Action |
|------|--------|
| `mobile/lib/services/user_service.dart` | **Create** |
| `mobile/lib/screens/users/user_list_screen.dart` | **Create** |
| `mobile/lib/screens/users/user_form_screen.dart` | **Create** |
| `mobile/lib/core/routing/app_router.dart` | User routes |
| `mobile/lib/screens/dashboard/dashboard_screen.dart` | Admin nav |
| `mobile/lib/screens/settings/settings_screen.dart` | Optional admin link |

### Phase D

All screens listed in section 7 Phase D + optional `lib/widgets/permission_gate.dart`.

### Non modifiés (sauf imports)

- `ApiConfig.baseUrl` — reste `http://localhost:8080/api`
- `ApiClient` — pas de changement contrat
- Backend — pas de changement Phase A–D
- Login flow token storage — intact
- Dashboard counters, CRUD services existants — comportement préservé

---

## 10. Manual test checklist

### Register Company (Phase B)

- [ ] Lien « Créer une entreprise » visible sur login
- [ ] Validation : mots de passe différents → erreur client
- [ ] Register OK → message succès → redirect login (pas de session auto)
- [ ] Login avec nouveau COMPANY_ADMIN → dashboard OK
- [ ] Email déjà utilisé → message backend affiché

### User Management (Phase C)

- [ ] Nav « Utilisateurs » visible COMPANY_ADMIN seulement
- [ ] Liste users de la company
- [ ] Créer INVENTORY_EMPLOYEE → login OK
- [ ] Éditer rôle → STOCK_MANAGER
- [ ] Désactiver user (`active: false`) → login refusé
- [ ] Reset password via edit → nouveau login OK
- [ ] STOCK_MANAGER ne voit pas menu Utilisateurs

### Role guards (Phase D)

- [ ] AUDITOR : pas de FAB, pas edit/delete, pas mouvements, pas mark alert
- [ ] INVENTORY_EMPLOYEE : mouvements IN/OUT/TRANSFER OK ; pas adjustment ; pas product CRUD
- [ ] STOCK_MANAGER : products CRUD OK ; pas categories/warehouses admin ; adjustment OK
- [ ] COMPANY_ADMIN : tout sauf SUPER_ADMIN features

### Non-régression

- [ ] Login/logout existant
- [ ] Token persist splash → dashboard
- [ ] Dashboard counters
- [ ] Products/Categories/Warehouses CRUD (COMPANY_ADMIN)
- [ ] Movements + history
- [ ] Alerts + forecast
- [ ] Barcode manual lookup
- [ ] SUPER_ADMIN toujours rejeté à login

---

## 11. Risks and rollback plan

### Risks

| Risque | Mitigation |
|--------|------------|
| Casser login | Phase A sans changer login ; tests manuels après chaque phase |
| Register sur DB vide → SUPER_ADMIN | Message FR + doc install ; optional backend flag later |
| Guards UI incomplets | Matrice testée ; backend bloque anyway |
| Confusion STOCK_MANAGER vs INVENTORY_MANAGER | Enum + labels FR « Responsable stock » |
| User delete accident | Confirm dialog ; backend interdit self-delete |
| Route `/users` accessible par URL | Redirect Phase D si `!canManageUsers` |

### Rollback

| Phase | Rollback |
|-------|----------|
| A | Revert `app_role.dart`, `role_permissions.dart`, AuthProvider getters |
| B | Remove register screen + route ; revert AuthService.register |
| C | Remove user screens + UserService + routes |
| D | Revert UI conditionals (grep `canManage`, `isReadOnly`) |

Chaque phase = commit séparé recommandé.

---

## 12. Implementation phases summary (after approval)

```
Phase A → Role helpers + tests        (no UI change visible)
Phase B → Register Company screen
Phase C → User Management screens
Phase D → Role-based UI guards
Phase E → mvn test + flutter analyze/test
```

**Recommended first phase after approval : Phase A**

Rationale : foundation testable without UI risk ; enables Phase D with consistent logic.

---

## Appendix — Login response shape

```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "accessToken": "eyJ...",
    "tokenType": "Bearer",
    "expiresIn": 86400000,
    "user": {
      "id": 2,
      "companyId": 1,
      "companyName": "Ma Société",
      "email": "admin@demo.com",
      "firstName": "Jean",
      "lastName": "Dupont",
      "role": "COMPANY_ADMIN",
      "active": true,
      "createdAt": "...",
      "updatedAt": "..."
    }
  }
}
```

Flutter : token → `TokenStorage` ; user → `AuthProvider.currentUser.role`.

---

## Appendix — Register request (company)

`RegisterRequest` backend fields :

| Field | Required for company register |
|-------|-------------------------------|
| email | ✅ |
| password | ✅ (min 6) |
| firstName | ✅ |
| lastName | ✅ |
| companyName | ✅ |
| role | ❌ (default COMPANY_ADMIN) |
| companyEmail/Phone/Address | ❌ optional |

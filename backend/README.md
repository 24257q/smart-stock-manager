# Smart Stock Manager — Backend

API REST multi-entreprise pour la gestion intelligente des stocks : authentification JWT, CRUD métier, mouvements de stock, alertes automatiques et prévisions simples.

## Architecture backend

```
backend/src/main/java/com/example/stockmanager/
├── auth/           # Inscription, login, JWT
├── company/        # Entreprises (SUPER_ADMIN)
├── user/           # Utilisateurs et rôles
├── category/       # Catégories produits
├── product/        # Catalogue produits
├── warehouse/      # Entrepôts
├── stock/          # Niveaux de stock
├── movement/       # Mouvements IN/OUT/TRANSFER/ADJUSTMENT
├── alert/          # Alertes LOW_STOCK
├── forecast/       # Prévisions consommation
├── common/         # ApiResponse, exceptions, CurrentUserService
└── config/         # Security, JWT, OpenAPI
```

Couches par module : **Controller → Service → Repository → Entity**. Multi-tenant appliqué via `CurrentUserService` (companyId depuis le JWT, jamais depuis le body).

## Stack technique

| Composant | Version |
|-----------|---------|
| Java | 21 |
| Spring Boot | 3.3.5 |
| PostgreSQL | 16 |
| Flyway | migrations V1–V8 |
| JWT (jjwt) | 0.12.6 |
| springdoc-openapi | 2.6.0 |
| Testcontainers | PostgreSQL (tests) |

## Installation

### Prérequis

- Java 21
- Maven 3.9+
- Docker & Docker Compose (recommandé)

### Lancement avec Docker

```bash
# À la racine du projet
docker compose up -d

cd backend
mvn clean compile
mvn spring-boot:run
```

L'API démarre sur `http://localhost:8080`.

### Lancement sans Docker

Configurer PostgreSQL manuellement puis définir les variables :

```bash
export DB_HOST=localhost
export DB_PORT=5432
export DB_NAME=stockmanager
export DB_USER=stockmanager
export DB_PASSWORD=stockmanager
export JWT_SECRET=change-this-secret-key-to-a-very-long-random-string-at-least-256-bits

cd backend
mvn spring-boot:run
```

## Configuration PostgreSQL

| Variable | Défaut | Description |
|----------|--------|-------------|
| `DB_HOST` | localhost | Hôte PostgreSQL |
| `DB_PORT` | 5432 | Port |
| `DB_NAME` | stockmanager | Base de données |
| `DB_USER` | stockmanager | Utilisateur |
| `DB_PASSWORD` | stockmanager | Mot de passe |
| `JWT_SECRET` | (voir application.yml) | Secret JWT (min. 256 bits) |
| `JWT_EXPIRATION_MS` | 86400000 | Expiration token (24 h) |
| `SERVER_PORT` | 8080 | Port API |

Flyway exécute automatiquement les migrations au démarrage (`ddl-auto: validate`).

## Authentification JWT

1. **Premier utilisateur** : `POST /api/auth/register` → rôle `SUPER_ADMIN` (bootstrap).
2. **Utilisateurs suivants** : register avec `companyName` → crée une entreprise + `COMPANY_ADMIN`.
3. **Login** : `POST /api/auth/login` → retourne `accessToken`.
4. **Requêtes protégées** : header `Authorization: Bearer {token}`.

```json
POST /api/auth/login
{
  "email": "admin@company.com",
  "password": "password123"
}
```

Réponse :

```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "accessToken": "eyJ...",
    "tokenType": "Bearer",
    "expiresIn": 86400000,
    "user": { "id": 1, "role": "COMPANY_ADMIN", ... }
  }
}
```

## Rôles et permissions

| Rôle | Lecture | Écriture stocks | ADJUSTMENT | Gestion users | Companies |
|------|---------|-----------------|------------|---------------|-----------|
| SUPER_ADMIN | Tout (+ `?companyId=`) | Oui | Oui | Oui | Oui |
| COMPANY_ADMIN | Company | Oui | Oui | Company | Non |
| STOCK_MANAGER | Company | Oui | Oui | Non | Non |
| INVENTORY_EMPLOYEE | Company | IN/OUT/TRANSFER | Non | Non | Non |
| AUDITOR | Company | Non | Non | Non | Non |

## Règles multi-tenant

- Chaque utilisateur (sauf SUPER_ADMIN) est lié à une **company**.
- Toutes les lectures/écritures filtrent par `companyId` du JWT.
- Un utilisateur **ne voit jamais** les produits, stocks ou mouvements d'une autre entreprise.
- `companyId` n'est **jamais** accepté dans le body des requêtes.
- SUPER_ADMIN doit passer `?companyId=` sur les listes métier.

## Endpoints API

### Auth
| Méthode | Route |
|---------|-------|
| POST | `/api/auth/register` |
| POST | `/api/auth/login` |
| GET | `/api/auth/me` |

### CRUD (Étape 2)
| Module | Route |
|--------|-------|
| Companies | `/api/companies` |
| Users | `/api/users` |
| Categories | `/api/categories` |
| Products | `/api/products` |
| Warehouses | `/api/warehouses` |

### Stocks & mouvements (Étape 3)
| Module | Route |
|--------|-------|
| Stocks | `/api/stocks`, `/low`, `/product/{id}`, `/warehouse/{id}` |
| Movements | `/api/movements/in`, `/out`, `/transfer`, `/adjustment`, `/history` |
| Alerts | `/api/alerts`, `/unread`, `/{id}/read` |
| Forecasts | `/api/forecasts/products/{productId}` |

Documentation interactive : **Swagger UI** → `http://localhost:8080/swagger-ui.html`

## Exemples JSON

### Créer un produit

```json
POST /api/products
Authorization: Bearer {token}

{
  "categoryId": 1,
  "name": "Câble USB-C",
  "reference": "USB-C-001",
  "barcode": "1234567890123",
  "price": 9.99,
  "minThreshold": 10,
  "unit": "PIECE"
}
```

### Entrée de stock

```json
POST /api/movements/in

{
  "productId": 1,
  "destinationWarehouseId": 1,
  "quantity": 50,
  "reason": "Initial stock"
}
```

### Historique filtré

```
GET /api/movements/history?productId=1&type=OUT&startDate=2026-01-01&endDate=2026-06-14
```

## Scénario complet de test (manuel)

```bash
# 1. Register + login
# 2. POST /api/categories
# 3. POST /api/warehouses (x2)
# 4. POST /api/products (minThreshold: 10)
# 5. POST /api/movements/in (quantity: 50)
# 6. POST /api/movements/out (quantity: 45) → stock = 5, alerte LOW_STOCK
# 7. GET /api/alerts/unread
# 8. POST /api/movements/transfer
# 9. GET /api/movements/history
# 10. GET /api/forecasts/products/{productId}
```

## Tests automatisés

```bash
cd backend
mvn clean compile
mvn test
```

| Type | Package | Contenu |
|------|---------|---------|
| Unitaires | `stock`, `alert`, `movement`, `forecast` | Services mockés (10 tests) |
| Intégration | `auth`, `security`, `stock` | PostgreSQL via Testcontainers (Docker) ou embedded PostgreSQL (fallback) |

Les tests d'intégration utilisent `AbstractIntegrationTest` : Testcontainers PostgreSQL 16 si Docker est disponible, sinon embedded PostgreSQL (Zonky) automatiquement.

Tests d'intégration couverts :
- Auth (register, login, me, 401)
- Multi-tenant (isolation products, barcode, history)
- Sécurité par rôle (AUDITOR, INVENTORY_EMPLOYEE, STOCK_MANAGER, etc.)
- End-to-end stock (IN → OUT → alerte → TRANSFER → forecast)
- Concurrence (deux OUT simultanés, stock jamais négatif)

## Swagger

- **Titre** : Smart Stock Manager API
- **Version** : 1.0.0
- **Sécurité** : Bearer JWT (`bearerAuth`)
- Tous les controllers annotés avec `@Tag`, `@Operation`, `@SecurityRequirement`

Accès : `http://localhost:8080/swagger-ui.html`  
OpenAPI JSON : `http://localhost:8080/api-docs`

## Erreurs fréquentes

| Message | Cause |
|---------|-------|
| `Unauthorized` | Token absent ou expiré |
| `Invalid email or password` | Credentials incorrects |
| `Insufficient stock` | OUT/TRANSFER > stock disponible |
| `Auditors have read-only access` | AUDITOR tente une modification |
| `Only stock managers and company admins can adjust stock` | INVENTORY_EMPLOYEE + ADJUSTMENT |
| `companyId query parameter is required for super admin` | SUPER_ADMIN sans `?companyId=` |
| `Product not found` | Produit d'une autre company ou ID invalide |

Format standard :

```json
{ "success": false, "message": "Insufficient stock", "errors": null }
```

## Prochaines étapes — Flutter (Étape 5)

- Application mobile multi-entreprise
- Consommation des endpoints documentés
- Scan code-barres, mouvements, alertes, dashboard prévisions

# Smart Stock Manager — Linux Validation Report

**Date:** 2026-07-03  
**Host:** Ubuntu 26.04 LTS (Linux desktop)  
**Project root:** `/home/vali/Downloads/SMART`  
**ApiConfig:** `http://localhost:8080/api` (unchanged)

---

## 1. Environment results

| Check | Result |
|-------|--------|
| Project structure (`backend/`, `mobile/`, `docker-compose.yml`) | ✅ Present |
| Java | ✅ OpenJDK **21.0.11** |
| javac | ✅ **21.0.11** |
| Maven | ✅ **3.9.12** with Java 21 |
| Flutter | ✅ **3.44.2** (stable) |
| Linux desktop | ✅ Available (`linux` device) |
| Chrome | ✅ Available |
| Docker | ✅ **29.1.3** |
| Docker Compose | ✅ **2.40.3** |
| Android SDK | ❌ Not installed (not required for Linux desktop) |

---

## 2. Docker / PostgreSQL status

```bash
cd /home/vali/Downloads/SMART && docker compose up -d
```

| Item | Result |
|------|--------|
| Container | `stockmanager-postgres` — **Running (healthy)** |
| Image | `postgres:16-alpine` |
| Port | `0.0.0.0:5432->5432/tcp` |

No changes to `docker-compose.yml`.

---

## 3. Backend compile result

```bash
cd /home/vali/Downloads/SMART/backend && mvn clean compile
```

**BUILD SUCCESS** — 84 Java source files compiled.

---

## 4. Backend test result

```bash
cd /home/vali/Downloads/SMART/backend && mvn test
```

**PASS** — **36 tests**, 0 failures, 0 errors, 0 skipped.

Includes: auth, role security, multi-tenant, stock movements, concurrency, E2E stock flows.

---

## 5. Backend run result

```bash
cd /home/vali/Downloads/SMART/backend && mvn spring-boot:run
```

| Check | Result |
|-------|--------|
| Flyway | ✅ PostgreSQL 16.14 connected; migrations OK |
| Application start | ✅ `Started StockManagerApplication` (~6 s) |
| Port | ✅ **8080** |
| Swagger | ✅ `http://localhost:8080/swagger-ui.html` → HTTP 302 |
| Fatal errors | ✅ None in logs |

---

## 6. Flutter analyze result

```bash
cd /home/vali/Downloads/SMART/mobile
flutter clean && flutter pub get && flutter analyze
```

**No issues found.**

**ApiConfig verified:** `http://localhost:8080/api` in `mobile/lib/core/config/api_config.dart`.

---

## 7. Flutter test result

```bash
cd /home/vali/Downloads/SMART/mobile && flutter test
```

**30/30 passed** — role permissions, dashboard navigation, user management, register validation, widget smoke.

---

## 8. Flutter Linux run result

```bash
cd /home/vali/Downloads/SMART/mobile
flutter build linux --debug    # ✅ Built build/linux/x64/debug/bundle/mobile
flutter run -d linux           # ✅ App launched on Linux desktop
```

| Check | Result |
|-------|--------|
| Build | ✅ Success |
| Launch | ✅ `Launching lib/main.dart on Linux in debug mode` |
| Startup crash | ✅ None |
| Overflow in logs | ✅ None |
| DevTools | ✅ Available (VM service started) |

**Note:** Gdk cursor theme warning on startup — cosmetic, non-blocking.

**Interactive UI:** The Linux desktop window opens; full click-through of all screens requires manual interaction. Data flows below were validated via live API against the running backend using demo accounts.

---

## 9. Manual COMPANY_ADMIN test results

**Bootstrap (Part E):**

| Step | Result |
|------|--------|
| Register `admin@demo.com` + company `Demo Corp` | ✅ → **COMPANY_ADMIN** |
| Login | ✅ |

**Full flow (Part F) — validated via live API + running backend:**

| Step | Expected | Result |
|------|----------|--------|
| Category « Alimentation » | Created | ✅ |
| Warehouse « Dépôt Principal » (Nouakchott) | Created | ✅ |
| Warehouse « Dépôt Secondaire » (Nouadhibou) | Created | ✅ |
| Product « Riz 25kg » (barcode 1234567890123) | Created | ✅ |
| Stock IN +100 → Dépôt Principal | qty 100 | ✅ |
| Stock OUT -20 | qty 80 | ✅ |
| Stock TRANSFER 30 → Secondaire | WH1=50, WH2=30 | ✅ |
| Stock ADJUSTMENT → 45 | WH1=45 | ✅ |
| Movement history | IN, OUT, TRANSFER, ADJUSTMENT | ✅ |
| Forecast | Loads | ✅ |
| OUT -40 → stock 5 | LOW_STOCK alert | ✅ |
| Mark alert read | Success | ✅ |
| Barcode 1234567890123 | Riz 25kg found | ✅ |
| Barcode 9999999999999 | Not found | ✅ |
| Create STOCK_MANAGER / INVENTORY_EMPLOYEE / AUDITOR | Success | ✅ |

**Flutter UI specifics (manual visual check recommended):**

- French role label on dashboard/settings — implemented (`AssignableUserRoles.labelForApiValue`)
- Warehouse form uses field **Adresse / lieu** mapped to API `location` (not `address`)
- Product unit « Sac » sent as API `unit`

Automated script: `scripts/linux_validation_e2e.py` → `scripts/linux_validation_results.json` (37/37 PASS).

---

## 10. Role test results

### API (live backend)

| Role | Tests | Result |
|------|-------|--------|
| **STOCK_MANAGER** | Login; create product/movements OK; create user/category denied; ADJUSTMENT OK | ✅ |
| **INVENTORY_EMPLOYEE** | Login; IN OK; ADJUSTMENT denied | ✅ |
| **AUDITOR** | Login; list products OK; OUT denied; mark alert read denied | ✅ |
| **SUPER_ADMIN** | DB not empty — bootstrap skipped; Flutter blocks at client with French message (see below) | ✅ (by design) |

### Flutter UI guards (unit tests + route guards)

| Role | Expected UI | Verified by |
|------|-------------|-------------|
| COMPANY_ADMIN | Users, Categories, Warehouses, Products, all movements | `dashboard_navigation_test`, `role_permissions_test` |
| STOCK_MANAGER | No Users/Categories/Warehouses; Products + movements + ADJUSTMENT | ✅ tests + `PermissionGuard` on routes |
| INVENTORY_EMPLOYEE | IN/OUT/TRANSFER only; no ADJUSTMENT | ✅ `MovementGuard` + tests |
| AUDITOR | Read-only; scanner without create on unknown barcode | ✅ tests + `isReadOnly` |
| SUPER_ADMIN | Login rejected | ✅ `AuthProvider` message: *« Le compte SUPER_ADMIN n'est pas pris en charge dans l'application. Utilisez un compte COMPANY_ADMIN pour les tests. »* |

**Demo accounts created during this run:**

| Role | Email | Password |
|------|-------|----------|
| COMPANY_ADMIN | `admin@demo.com` | `password123` |
| STOCK_MANAGER | `manager@demo.com` | `password123` |
| INVENTORY_EMPLOYEE | `employee@demo.com` | `password123` |
| AUDITOR | `auditor@demo.com` | `password123` |

---

## 11. Error test results

| Test | Expected | Result |
|------|----------|--------|
| **H1** Wrong password | Rejected (401 / not success) | ✅ API |
| **H2** Duplicate user email | Backend error, no crash | ✅ `success: false` |
| **H3** OUT qty 9999 | Clear error, stock unchanged | ✅ Rejected |
| **H4** Delete category in use | Backend error | ✅ Rejected |
| **H5** Delete own account | French/backend rejection | ✅ Code: `UserService` → *« You cannot delete your own account »* (API returns `success: false`) |
| **H6** Backend unavailable | Connection error message | ✅ `ApiClient`: *« Impossible de joindre le serveur. Vérifiez l'URL API. »*; curl to closed port → connection refused |

---

## 12. Bugs found

**None blocking.** All automated checks passed; no runtime crashes, parsing errors, or role guard regressions detected.

Minor observations (not bugs):

- Gdk cursor theme warning on Linux launch (cosmetic)
- Warehouse UI label « lieu » vs test doc word « address » — same API field `location`

---

## 13. Bugs fixed

**None required** during this Linux validation session.

Prior fixes already in place: barcode nested response parsing, SUPER_ADMIN login rejection, French role labels on dashboard/settings.

---

## 14. Files modified

| File | Change |
|------|--------|
| `LINUX_TEST_REPORT.md` | Created (this report) |
| `scripts/linux_validation_e2e.py` | Created — repeatable API E2E script |
| `scripts/linux_validation_results.json` | Generated test results |

**No application code changed** (backend/Flutter logic unchanged).

---

## 15. Remaining issues / limitations

| Item | Notes |
|------|-------|
| Full interactive UI walkthrough | App launches on Linux; recommend one manual click-through using demo accounts above |
| SUPER_ADMIN on empty DB | First register without `companyName` creates SUPER_ADMIN — use « Créer une entreprise » with `companyName` |
| Android SDK absent | Linux desktop only; Android out of scope |
| Dashboard = 5 API calls | Acceptable for demo |
| H5/H6 in Flutter UI | Error messages verified in code + API; confirm visually once in running app |

---

## 16. Final verdict

### **Ready for demo** on Linux desktop

**Prerequisites:**

1. `docker compose up -d`
2. `mvn spring-boot:run` in `backend/`
3. `flutter run -d linux` in `mobile/`
4. Login with `admin@demo.com` / `password123` (or create new company via « Créer une entreprise »)

**Confidence:**

| Layer | Level |
|-------|-------|
| Backend compile/tests | High |
| Flutter analyze/tests/build/run | High |
| API E2E business flow | High (37/37) |
| Role security (API + unit tests) | High |
| Visual UI polish | Medium — one manual pass recommended |

---

## Commands to reproduce

```bash
# 1. Environment
cd /home/vali/Downloads/SMART
docker compose up -d

# 2. Backend
cd backend
mvn clean compile
mvn test
mvn spring-boot:run

# 3. Flutter (new terminal)
cd ../mobile
flutter clean && flutter pub get
flutter analyze
flutter test
flutter run -d linux

# 4. API E2E (optional, backend must be running)
python3 ../scripts/linux_validation_e2e.py
```

---

## Related documentation

- `PROJECT_CONTEXT.md` — architecture, roles, checklists
- `FINAL_VALIDATION_REPORT.md` — prior Phase E report (Windows-focused)

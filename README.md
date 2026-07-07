# Smart Stock Manager

## Quick run (Windows)

**If something fails, run diagnostics first:**
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1 -Target check
```

**Start everything (recommended):**
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1
```

This starts PostgreSQL (port **5433**), backend in a new window, then Flutter in **Chrome**.

### Manual run (3 terminals)

```powershell
# Terminal 1 — Database (required first)
docker compose up -d

# Terminal 2 — Backend (wait for DB ready)
cd backend
mvn spring-boot:run

# Terminal 3 — Flutter (use Chrome on Windows)
cd ..\mobile
flutter pub get
flutter run -d chrome
```

## Common errors

### Backend: `authentification par mot de passe echouee` / password authentication failed

**Cause:** Local PostgreSQL already uses port 5432. Docker now maps to **5433** and `application.yml` defaults to `DB_PORT=5433`.

**Fix:** Use `docker compose up -d` from this project (not a standalone postgres on 5432).

### Flutter Windows: `Cannot open include file: 'atlstr.h'`

**Cause:** Missing Visual Studio ATL component.

**Fix (choose one):**
1. Open **Visual Studio Installer** → Modify **Build Tools** → check **C++ ATL for latest v143 build tools** → Install → retry `flutter run -d windows`
2. Or use Chrome: `flutter run -d chrome` or `.\scripts\run.ps1 -Device chrome`

### Flutter login: SUPER_ADMIN not supported

**Cause:** First account on empty DB becomes SUPER_ADMIN.

**Fix:** Use **Creer une entreprise** with a **different email** to get a COMPANY_ADMIN account.

### Maven: SSL / certificate errors on `mvn test` or `mvn clean`

**Cause:** Network/proxy SSL issue downloading Maven plugins.

**Fix:** `mvn compile` and `mvn spring-boot:run` usually work if dependencies are cached. For tests, fix Java trust store or corporate proxy settings.

## URLs

- API: http://localhost:8080/api
- Swagger: http://localhost:8080/swagger-ui.html

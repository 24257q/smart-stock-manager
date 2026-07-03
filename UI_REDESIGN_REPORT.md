# Smart Stock Manager — UI Redesign Report

**Date:** 2026-07-03  
**Scope:** Flutter UI/UX only — no backend, API, auth, or role logic changes.

---

## 1. Design goals

- Modern SaaS / inventory management look
- Professional, clean, business-oriented (not playful)
- Consistent spacing, typography, colors, and shadows
- Responsive Linux desktop layout (max-width forms, grid dashboard)
- Preserve all existing features and role-based guards

---

## 2. Color palette

| Token | Hex | Usage |
|-------|-----|--------|
| Primary | `#3730A3` | Buttons, accents, brand gradient |
| Primary light | `#6366F1` | Focus, highlights |
| Secondary | `#0D9488` | Success actions, transfers |
| Accent | `#F59E0B` | Warnings, low stock |
| Danger | `#DC2626` | Errors, delete, rupture |
| Success | `#059669` | Active status, OK stock |
| Background | `#F8FAFC` | Scaffold background |
| Surface | `#FFFFFF` | Cards, inputs |
| Text primary | `#0F172A` | Headings, body |
| Text secondary | `#64748B` | Subtitles, labels |
| Border | `#E2E8F0` | Card/input borders |

Stat card accents: blue, purple, teal, orange, red (see `AppColors.stat*`).

---

## 3. Typography & spacing

**Typography:** Material 3 text theme with Roboto — headline 28/22px bold, titles 18/16px semibold, body 16/14px.

**Spacing (`AppSpacing`):**
- xs 4, sm 8, md 16, lg 24, xl 32, xxl 48
- Page padding: 24px
- Card radius: 16px
- Button/input radius: 12px
- Max form width: 560px
- Max login width: 480px
- Max content width: 1200px
- Split layout breakpoint: 900px

---

## 4. Files created

| File | Purpose |
|------|---------|
| `lib/core/theme/app_colors.dart` | Color tokens |
| `lib/core/theme/app_spacing.dart` | Layout constants |
| `lib/core/theme/app_theme.dart` | Material 3 theme |
| `lib/widgets/app_card.dart` | Reusable card container |
| `lib/widgets/dashboard_stat_card.dart` | Dashboard KPI cards |
| `lib/widgets/navigation_tile.dart` | Dashboard nav tiles |
| `lib/widgets/section_header.dart` | Section titles |
| `lib/widgets/info_banner.dart` | Info/error/success banners |
| `lib/widgets/form_screen_layout.dart` | Centered scrollable forms |
| `lib/widgets/list_item_card.dart` | List row cards |
| `lib/widgets/status_badge.dart` | Role/status badges |
| `UI_REDESIGN_REPORT.md` | This document |

---

## 5. Files modified

| File | Changes |
|------|---------|
| `lib/app.dart` | Wired `AppTheme.light()` |
| `lib/widgets/app_button.dart` | Variants (primary/outlined/danger), icons, `DangerButton` |
| `lib/widgets/app_text_field.dart` | Prefix icons, password toggle |
| `lib/widgets/empty_view.dart` | Modern empty state |
| `lib/widgets/loading_view.dart` | Styled spinner |
| `lib/widgets/error_view.dart` | Styled error state |
| `lib/widgets/forbidden_access_view.dart` | Card layout, styled lock |
| `lib/screens/auth/login_screen.dart` | Full redesign, split layout |
| `lib/screens/auth/register_company_screen.dart` | Form card layout |
| `lib/screens/splash_screen.dart` | Brand gradient splash |
| `lib/screens/dashboard/dashboard_screen.dart` | Header, stat grid, nav tiles |
| `lib/screens/settings/settings_screen.dart` | Profile card, nav tiles |
| `lib/screens/products/product_list_screen.dart` | ListItemCard rows |
| `lib/screens/products/product_form_screen.dart` | FormScreenLayout, InfoBanner |
| `lib/screens/categories/category_list_screen.dart` | ListItemCard rows |
| `lib/screens/warehouses/warehouse_list_screen.dart` | ListItemCard rows |
| `lib/screens/users/user_list_screen.dart` | ListItemCard + badges |
| `lib/screens/stocks/stock_list_screen.dart` | InfoBanner, ListItemCard |
| `lib/screens/alerts/alerts_screen.dart` | StatusBadge, AppButton |
| `lib/screens/movements/stock_*_form_screen.dart` (×4) | FormScreenLayout, InfoBanner |

**Unchanged:** `api_config.dart`, providers, services, guards, routing logic.

---

## 6. Screens redesigned

| Screen | Level |
|--------|-------|
| Login | Full redesign |
| Register company | Full polish |
| Splash | Full redesign |
| Dashboard | Full redesign |
| Settings | Full polish |
| Product list / form | Polished |
| Category list | Polished |
| Warehouse list | Polished |
| User list | Polished |
| Stock list | Polished |
| Alerts | Polished |
| Movement forms (IN/OUT/TRANSFER/ADJUST) | Polished |
| Category/warehouse/user forms | Theme inherits (global inputs) |
| Product detail, forecast, scanner, history | Theme inherits |

---

## 7. Components added

- `AppCard`, `DashboardStatCard`, `NavigationTile`, `SectionHeader`
- `InfoBanner` (info / error / success / warning)
- `FormScreenLayout`, `ListItemCard`, `StatusBadge`
- `AppButton` variants + `DangerButton`

---

## 8. Validation results

| Command | Result |
|---------|--------|
| `flutter clean && pub get` | OK |
| `flutter analyze` | **No issues found** |
| `flutter test` | **30/30 passed** |
| `flutter build linux --debug` | **Built successfully** |

Role permission tests unchanged and passing — guards preserved.

---

## 9. Remaining UI improvement suggestions

1. Polish **product detail**, **forecast**, **scanner**, **movement history** with `ListItemCard` / `AppCard` (currently inherit global theme only).
2. Polish **category/warehouse/user forms** with `FormScreenLayout` wrapper (same pattern as product/movement forms).
3. Add subtle **hover** states on Linux desktop for `NavigationTile` (MouseRegion).
4. Optional **dark mode** theme (`AppTheme.dark()`).
5. Custom **app icon** and splash asset for branded builds.
6. Replace raw `Card` in alerts list with `AppCard` for full shadow consistency.

---

## 10. Screenshot instructions

To capture before/after visuals on Linux:

```bash
cd /home/vali/Downloads/SMART/mobile
flutter run -d linux
```

Then capture:
1. Login (narrow and wide window ≥900px for split layout)
2. Dashboard with stats loaded
3. Product list with data
4. Stock movement form
5. Settings / forbidden access (login as AUDITOR, navigate to restricted route)

Use OS screenshot tool or `gnome-screenshot -w` while app window is focused.

---

## Role guards preserved

No changes to:
- `RolePermissions`, `DashboardNavigation`
- `PermissionGuard`, `MovementGuard`, `ManageUsersGuard`
- `ForbiddenAccessView` message and redirect behavior
- `AuthProvider` login / SUPER_ADMIN rejection

# Southwest Farmers Customer App — Master Project Document

> **Single Source of Truth:** This file records **all strict rules, Figma design tokens, screen inventory, API contracts, Figma-vs-API gaps, the phased Riverpod implementation plan, and a running work log** of everything done in this project. Every change and decision is logged here.

---

## 1. STRICT PROJECT RULES (Non-Negotiable)

1. **Strictly follow Figma — ZERO self-decisions:**
   - Source file: `https://www.figma.com/design/qvPaxuIaDzoSJTueZAc4qS/Southwest--Copy-?node-id=0-1`
   - File Key: `qvPaxuIaDzoSJTueZAc4qS`
   - Every screen MUST match its exact Figma layout, colors, typography, spacing, radii, icons, imagery, and copy from `get_design_context` + screenshot.
   - Never invent missing UI states, change copy, substitute colors, approximate shader/asset treatments, or guess unresolved business rules without asking the user first.
2. **Ask whenever a screen needs a missing, ambiguous, or conflicting API:**
   - If a Figma screen requires an endpoint that does not exist in `openapi.yaml` / Postman, requires missing request/response fields, conflicts with API auth rules, or depends on an unapproved business rule — **document it in Section 5 ("API Gaps & Pending Decisions") and ask the user what to do before implementing it.**
3. **Architecture & State Management:**
   - **State Management:** **Riverpod** (`flutter_riverpod`) — mandatory per user requirement.
   - **Networking:** `dio` targeting the configured base URL, with interceptors for Bearer token, `X-App-Version`, `X-App-Platform`, `X-Request-Id`, `Retry-After`, and `ErrorEnvelope` (`error_code` parsing).
   - **Secure Storage:** `flutter_secure_storage` for the 30-day Bearer token (never log tokens or OTPs).
   - **Routing:** `go_router` *(approved 2026-12-28)*.
- **Approved Packages:** `flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage`, `flutter_svg`, `uuid`, `geolocator`, `permission_handler`, `mobile_scanner`, `url_launcher`.
4. **Asset Rules:**
   - Every static Figma image/SVG used must be downloaded locally into `assets/` and declared in `pubspec.yaml`. Never leave temporary Figma asset URLs in code.
5. **Single Document Rule:**
   - All completed work, decisions, approvals, and phase status updates are recorded in **this single file (`PROJECT_DOC.md`)**.

---

## 2. Project & API Reference

| Item | Value |
| :--- | :--- |
| **Flutter Project** | `south_west` (SDK `^3.13.5`, currently fresh starter `lib/main.dart`) |
| **Production Base URL** | `https://southwest-farmers-store-production-001.up.railway.app/api/v1` |
| **Local Spec Base URL** | `http://127.0.0.1:8000/api/v1` (in `openapi.yaml`) |
| **API Docs Portal** | `https://southwest-farmers-store-production-001.up.railway.app/api-docs` (behind Store POS login) |
| **OpenAPI Spec** | [openapi.yaml](./openapi.yaml) *(`v1.14.0`, synced 2026-12-30 — Railway URL first, 38 request bodies, `Address.instructions`, `/catering/products` `per_page` max `50` & unpriced filter note)* |
| **Postman Collection** | [SouthwestFarmers_API_v1.postman_collection.json](./SouthwestFarmers_API_v1.postman_collection.json) *(synced 2026-12-30 — 16 newly documented request bodies incl. `Address.instructions`; note: still uses per-request `Authorization: Bearer {{token}}` headers rather than collection-level auth)* |
| **Auth Scheme** | `BearerAuth` (Sanctum, 30-day tokens) — password, phone OTP, and email OTP |
| **OTP Testing Mode** | Active on Railway — OTP send responses include `test_code` (`meta.otp_test_mode: true`) |
| **Rate Limits** | `120/min` general · `10/min` sign-in · OTP `3 per 10 min` (30s resend cooldown, 15m send lock, 30m verify lock) |
| **Error Codes** | **52 error codes** — **always branch on `error_code`, never `message`** |

### Required / Special HTTP Headers (from `/api-docs` Guide)
- `Accept: application/json`
- `Authorization: Bearer <token>` (required on protected routes; also required on `PUT /cart/substitution-preference` and `POST /recipes/{id}/add-to-cart`)
- `X-App-Version` & `X-App-Platform` (triggers `426 APP_UPDATE_REQUIRED` force-update)
- `X-Request-Id` (optional, max 64 chars `[A-Za-z0-9._-]`)
- `Idempotency-Key` (UUID v4 per checkout tap on `POST /orders`; reuse on retry)
- `If-None-Match` (`ETag` / `304` polling on `GET /orders/{id}/status`)

---

## 3. Extracted Figma Design Tokens (Initial Pass)

> Pulled directly via `get_variable_defs` and `get_design_context` on `5:10583`, `5:10594`, `5:10689`, and `5:11939`. Additional tokens will be added strictly from Figma as each phase is inspected.

### Colors
| Token / Usage | Hex | Source Node |
| :--- | :--- | :--- |
| Splash / Auth Yellow Background | `#FEF397` | `5:10583`, `5:10594` |
| Onboarding Dark Olive Heading | `#313221` | `5:10594` |
| Tile Accent Yellow | `#FDE35B` | `5:10594` |
| Tile Accent Coral | `#DF7770` | `5:10594` |
| `Southwest/Color/Action primary accessible` | `#007D2C` | `5:11939` |
| `Southwest/Color/Text link accessible` | `#007D2C` | `5:11939` |
| Auth Legal Link Green | `#219653` | `5:10594` |
| `Southwest/Color/Text on action` | `#FFFFFF` | `5:11939` |
| `Southwest/Color/Text secondary accessible` | `#2E2E33` | `5:11939` |
| `Backgrounds/Primary` / `Tertiary` / `Grays/White` | `#FFFFFF` | `5:10594`, `5:11939` |
| `Labels/Primary` / `Grays/Black` | `#000000` | `5:10594`, `5:11939` |
| `Labels/Secondary` | `#3C3C4399` | `5:11939` |
| `Labels - Vibrant/Secondary` | `#727272` | `5:11939` |
| `Labels - Vibrant - Controls/Primary` | `#1A1A1A` | `5:11939` |
| `Labels - Vibrant/Quaternary` | `#D9D9D9` | `5:11939` |
| `Grays/Gray 2` | `#AEAEB2` | `5:10689` |
| `Grays/Gray 5` | `#E5E5EA` | `5:11939` |
| `Fills/Tertiary` | `#7676801F` | `5:10594` |
| `Fills - Vibrant/Tertiary` | `#EDEDED` | `5:11939` |
| `Fills/Secondary` (search bar pill) | `#78788029` | `398:84122` |
| Store Card Border | `#E5E5EB` | `398:84122` |
| Outline Pill Button Border | `#C7C7CC` | `398:84122` |
| Pickup Available Banner Background | `#ECF6EA` | `398:84122` |

### Typography & Geometry (observed so far)
- **Fonts:** `Inter` (Bold 24px/1.1, Bold 20px/1.1, Medium 12px/1.1, Regular 12px/1.1), `SF Pro` (Bold 17px/22px `-0.43`, Regular 15px/20px `-0.23`).
- **Radii:** Pill buttons `1000px`, Auth bottom sheet top corners `24px`, Photo mosaic tiles `27px`, iOS home indicator bar `10px`.
- **Standard Mobile Canvas:** `402×874` (some older screens `393×852`).

---

## 4. Complete Figma File Structure

### Top-Level Pages (6)
1. `0:1` — **Customer Screens** *(26 sections + 5 multi-row frames)*
2. `30:3550` — **Ipad** *(kitchen employee / staff-side screens — separate from Customer App API; no endpoints in `openapi.yaml` v1.14.0)*
3. `398:5482` — **Integration Notes** *(Marketplace providers + pending PO/Legal approvals)*
4. `406:8814` — **Components / Design System** *(Buttons, Text Fields, Search, Page Control, Rating, Banners, Icons)*
5. `406:8815` — **Developer Notes** *(QA handoff, accessibility requirements, prototype paths, known clone blockers, deprecated screen `5:14924`)*
6. `406:8816` — **Business Rules** *(Verified math, unresolved financial fixtures, loyalty rules, conditional product info, store/scheduling rules)*

### Customer Screens Sections (26 sections + 5 multi-row frames)
| Section / Frame | Node ID | Screens |
| :--- | :--- | :---: |
| Onboarding Flow | `5:10582` | 43 |
| Categories Flow | `5:11321` | 3 |
| Home and search screen flow | `5:11720` | 9 |
| Order Flow | `5:12580` | 32 |
| Reward flow | `5:13774` | 10 |
| Accounts flow | `5:14275` | 14 |
| Cart Flow | `5:14739` | 11 |
| Kitchen Customization & Substitution Flow | `251:4256` | 5 |
| Catering Order Flow | `261:4358` | 13 |
| Payment, Fees, Tax & Checkout Flow | `275:4698` | 12 |
| Favorites / Saved Items | `396:29985` | 4 |
| Back-in-Stock / Notify Me | `396:29986` | 5 |
| Push permission & notification preferences | `396:29987` | 4 |
| Conditional product information | `396:29988` | 2 |
| Store Locator / Store Details | `396:29989` | 4 |
| Mixed grocery + kitchen scheduling | `396:29990` | 4 |
| Substitution contact & action-required alerts | `396:29991` | 6 |
| Change Store / inventory & price review | `396:29992` | 3 |
| Digital weekly ad / specials *(multi-row frame)* | `411:27129` | 2 rows |
| Shared household lists *(multi-row frame)* | `411:26520` | 2 rows |
| Shopping Lists *(multi-row frame)* | `411:25461` | 3 rows |
| Aisle / in-store product location *(multi-row frame)* | `411:25060` | 2 rows |
| Barcode scanner *(multi-row frame)* | `411:24403` | 3 rows |
| Building CouponsFlow | `420:8460` | 6 |
| Building RecipeFlow | `420:8461` | 5 |
| Building HistoryFlow | `422:8463` | 4 |
| Building ReorderFlow | `422:8464` | 4 |
| Building StoreFlow | `422:8465` | 4 |
| Building CurbsideFlow | `422:8466` | 5 |
| Building LoyaltyFlow | `422:8467` | 4 |
| Building NotificationsFlow | `422:8468` | 6 |

---

## 5. API Gaps, Conflicts & Pending Decisions (ASK USER BEFORE BUILDING!)

> [!CAUTION]
> **These Figma screens/features CANNOT be built strictly against the current API without your decision.** Do NOT invent fake endpoints or silently drop features.

| # | Figma Feature / Screen(s) | Node ID(s) | Issue / Missing API | Decision Needed |
| :-: | :--- | :--- | :--- | :--- |
| **G1** | **Social Sign-in (Apple / Google / Facebook)** | `234:4100`, `234:4159`, `234:4218`, `234:4277`, `5:10689`, `5:10692`, `5:10699` | **NO** `/auth/social`, Apple, Google, or Facebook OAuth endpoints in API v1.14.0. | **PENDING CLIENT (2026-12-30, `Q7`):** User will confirm v1 login methods directly with the client and share with backend personally. Omitted in app for now. |
| **G2** | **Splash Shader Effects** | `5:10583` (`5:10591`, `5:10592`) | Uses 2 Figma WebGPU `ShaderEffect` lens-distortion filters (`@figma/expressive-components`). Flutter mobile does not run WebGPU/HTML-in-Canvas npm packages natively. | **APPROVED (2026-12-28):** Rendered with native Flutter `ImageFiltered` blur + rotation + opacity on the downloaded PNGs. |
| **G3** | **Rewards & Loyalty (14 screens)** | `5:13774` (10), `422:8467` (4) | **ZERO** `/rewards`, `/loyalty`, points, milestones, birthday reward, or redemption endpoints in API v1.14.0. | **CONFIRMED NOT IN V1 (2026-12-29):** User decision: **KEEP the Rewards tab** in the bottom nav bar as a placeholder so it can be wired once backend ships loyalty endpoints in a future release. |
| **G4** | **Saved Payment Methods / Card Tokenization / Apple Pay & Google Pay** | `290:5179`, `275:4699–4897`, `275:5481` | **ZERO** `/payment-methods`, card CRUD, Stripe SetupIntent, or wallet token endpoints in API v1.14.0. | **PENDING CLIENT (2026-12-30, `Q7`):** User will confirm v1 payment methods directly with the client and share with backend personally. |
| **G5** | **Guest Checkout** | `324:5215`, `328:5265`, `333:5439` | `/cart`, `/checkout/quote`, and `/orders` all require `BearerAuth` — guest checkout endpoints do not exist (only `GET /home` and catalog allow guests). | **PENDING CLIENT (2026-12-30, `Q7`):** User will confirm v1 priority directly with the client and share with backend personally. |
| **G6** | **Marketplace Integrations (Uber Eats / DoorDash / Instacart / Grubhub)** | `336:5294`, `398:5483` | **NO** marketplace/provider tracking or deep-link fields/endpoints in API v1.14.0. | **CONFIRMED NOT IN V1 (2026-12-29):** Aggregator has not been chosen yet. Defer. |
| **G7** | **Shared Household Lists** | `411:26520` | **NO** share/invite/members endpoints on `/lists` in API v1.14.0. | **SPEC SENT (`Q5`, 2026-12-30):** Invite by email with owner-chosen role (`view` or `edit`) → matching account gets in-app notification → Accept/Decline. Accepted `view` = read-only; `edit` = view/add/edit/remove items. **Owner only** = buy / add to cart / check out, rename, delete, manage members. |
| **G8** | **Saved For Later (Cart)** | `255:4429` | **NO** `/cart/saved-for-later` endpoint in API v1.14.0. | **SPEC SENT (`Q4`, 2026-12-30):** **Across all stores** (wish list persists across store switches; check stock/price at active store when moving back to cart). |
| **G9** | **Aisle / In-Store Product Location** | `411:25060` | Must verify live `GET /products/{id}` response includes `aisle` / location fields. | **RESOLVED (2026-12-28):** `openapi.yaml` `Product` schema includes `bin_location` (*"Store shelf location from store_stocks"*). |
| **G10** | **Tip & Promo + Reward Stacking** | `275:4963`, `275:5029` | `POST /orders` has no `tip` field in API v1.14.0. | **SPEC SENT (`Q6`, 2026-12-30):** Optional `tip` (`>= 0`, 2 decimals) on `POST /checkout/quote` and `POST /orders`, returned as `totals.tip` and **included in `totals.total`**. |
| **G11** | **Mixed Grocery + Kitchen Scheduling** | `396:29990` (4 screens) | Need to verify how API computes common vs. split fulfillment times. | **RESOLVED (2026-12-29):** One order and one pickup/delivery slot; no split orders at the moment. |
| **G12** | **Incomplete Figma Screens & Approvals** | `281:6235`, `281:6301`, `264:5158`, `398:5511`, `398:5512` | Per `Developer Notes`: *Cancel Order Reason* & *Report an Issue* are payment-screen clones; *Catering Reschedule* shows ordinary delivery options; *"Southwest chill/chili bowl"* & *Health Data Notice* await PO/Legal approval. | **PARTIAL (2026-12-28):** Legal/Health Data Notice links open `LegalPlaceholderScreen` (`/legal/:slug`). Other items still pending before Phases 4/5/8. |
| **G13** | **Undocumented Request Bodies (11+ endpoints)** | Multiple | Previously *"No request body"* in `openapi.yaml` v1.13.0 and `/api-docs`. | **RESOLVED (2026-12-29, API v1.14.0):** All listed endpoints now documented, plus 4 more (`POST /cart/switch-store`, `POST /cart/switch-store/preview`, `POST /favorites/add-to-cart`, `POST /lists/{id}/add-to-cart`). `Address` delivery instructions field is **`instructions`** (text, max 500) — **wired into app**. Pull updated `openapi.yaml` from backend repo `docs/api`. |
| **G14** | **iPad Layouts (`30:3550`)** | `30:3550` | Confirmed by user (2026-12-31): kitchen employee / staff-side screens, NOT customer-app iPad layouts. | **OUT OF CUSTOMER APP SCOPE (2026-12-31):** Zero staff/kitchen/POS endpoints exist in `openapi.yaml` (`v1.14.0`). Requires a separate scope & APIs if built (sheet rows #53–57 / #108 / #110). |
| **G15** | **Appearance (Light/Dark Mode)** | `290:5287` | Need to confirm if Dark Mode tokens exist in Figma or only Light Mode is designed. | Check/confirm before implementing Appearance toggle. |
| **G16** | **Figma MCP Starter Plan Tool Limit** | All remaining Phase 2+ screens | `figma_figma` MCP returned Starter plan rate-limit error after pulling `398:84122`. | **Screenshots provided for Phases 2, 3 & 4 (complete)!** Needed for Phase 5+ screens unless Figma MCP resets/upgrades. |
| **G17** | **Dietary & Brand Filters + Product Rating** | `245:4159`, `5:11939`, `242:4032`, `5:12143` | `GET /search` and `GET /categories/{id}/products` do not accept `dietary` or `brand` query params, and `Product` schema omits `rating`. | **SPEC SENT (`Q1`/`Q2`, 2026-12-30):** Backend/store owns real tags & brands and should expose a per-store facets endpoint (`?brand=&dietary=` on search/category + fields on Product). Product rating = **`rating: { average, count }` only** (no reviews screen/endpoints). |
| **G18** | **Store Map / Directions Link URL** | `398:84216`, `398:84293` | `Store` schema returns `latitude`, `longitude`, `address`, and `phone` — no `map_url` field. | **RESOLVED (2026-12-29):** Approved by user to pin exact `latitude`/`longitude` via `url_launcher` (`geo:` on Android, `maps.apple.com` on iOS, Google Maps HTTPS fallback, clipboard fallback). Also wired `tel:` dialer for `Call store`. |
| **G19** | **Barcode Lookup Response Shape** | `411:24403` | `GET /products/barcode/{code}` returns generic `SuccessEnvelope` in `openapi.yaml`. | **RESOLVED (2026-12-30):** Backend confirmed `200` returns **one single product** (same shape as `GET /products/{id}`, never a list). Unknown code = `404 PRODUCT_NOT_FOUND`; malformed code = `422`; `store_id` required (`422` without it). |
| **G20** | **Unpriced `$0` Kitchen & Catering Items** | `5:11720`, `251:4256`, `261:4358` | Previously `/home`, `/kitchen-menu`, and `/catering/products` returned `$0` unpriced items. | **RESOLVED (2026-12-30):** Fixed & live-verified on Railway — `GET /catering/products?store_id=17&per_page=50` returns **4 priced items only** (`meta.total: 4`, `last_page: 1`). Temporary client-side `price <= 0` filter removed from `phase5_repository.dart`. |
| **G21** | **Missing Catering Product Fields** | `261:4358` (`Catering - Landing`, `Catering - Product Detail`) | `GET /catering/products` only returns `{ id, name, price, image, serves_min, serves_max, catering_only, advance_notice_days }`. Missing Figma fields: `category`, `description`, `images[]`, `serving_sizes[]`, `min_order_quantity`, `customizable`/`option_groups[]`, veg/dietary badge, `compare_at_price`, `rating`, `special_instructions`. | **SPEC SENT (`Q3`, 2026-12-30):** Hidden in UI for now. Requested all visible Figma fields (`compare_at_price` & `rating` nullable until warehouse data exists; `option_groups` matching `/kitchen-menu` shape). |
| **G22** | **`/catering/products` `per_page` Cap** | `261:4358` | `GET /catering/products?store_id=17&per_page=100` returns `422 Unprocessable Entity`. | **RESOLVED (2026-12-30):** Confirmed max `per_page` is **`50`** (default `20`; `51+` returns `422`). Updated `phase5_repository.dart` to use `per_page: 50`. |
| **G23** | **Recipes Empty on Production + Sample Shape** | `420:8461` | Live `GET /recipes?store_id=17` returns `total: 0` (store data task, not API bug). | **SHAPE RESOLVED (2026-12-30):** Sample `GET /recipes/{slug}` received: `{ id, title, slug, image, prep_minutes, serves, steps[], ingredients[{ id, product_id, label, quantity_text }] }`. No `substitutes` field today. Updated `RecipeModel` & `RecipeDetailScreen` steps. |
| **G24** | **Coupons & Weekly Specials Empty on Production** | `420:8460`, `411:27129` | Live `GET /coupons?store_id=17` returns `total: 0` and `GET /weekly-specials?store_id=17` returns `[]` (store data tasks). | **SHAPE RESOLVED (2026-12-30):** Coupons use `{ id, store_id, name, code, type ("percentage"|"fixed"), value, start_date, end_date, clipped }`. Weekly Specials return plain array of normal Product + `{ compare_at_price, sale_price, ends_at }` (`regular_price`, `category`, `sold_out`, `is_expired`, `terms` don't exist). Updated `phase6_models.dart`. |
| **G25** | **Curbside `plate_last4` Required by API** | `422:8466` | `PUT /orders/{id}/curbside` requires `plate_last4` (exactly 4 chars), while Figma `Curbside Pickup` screenshot only shows Make & model, Color, and optional Spot. | **WIRED (2026-12-30):** Added `License plate (last 4)` input with 4-char validation so the live API call succeeds; mention in end-of-day backend message if client wants it optional. |
| **G26** | **Phase 8 Order/Reorder Response Shapes** | `5:12580`, `422:8464` | `GET /orders`, `GET /orders/{id}`, `GET /orders/{id}/status`, `POST /orders/{id}/reorder/preview`, and `POST /orders/{id}/reorder` return generic `SuccessEnvelope` in `openapi.yaml`. | **ASK BACKEND (2026-12-30):** Models parse defensively from documented fields (`OrderScheduleAndDelivery`, `selected_options`, `totals`, etc.); add to end-of-day message to confirm exact field names on a sample order & reorder preview. |
| **G27** | **`GET /cart` Omits `substitution_preference` + Pickup Slots Boolean Format** | `5:14739`, `396:29990` | Live device testing caught: (1) `GET /stores/{id}/pickup-slots?cart_has_kitchen=true` returns **`422`** (`cart_has_kitchen=1` returns **`200`**); (2) `CartData` in `GET /cart` omits `substitution_preference`, so refreshing cart reset radio buttons back to `allow_all`. | **WORKAROUND LIVE (2026-12-30):** App sends `1`/`0` for `cart_has_kitchen`, preserves selected substitution preference optimistically across refreshes, and sets `persist: false` + auto-dismiss on all `"View cart"` SnackBars. Report both to backend in end-of-day message. |
| **G28** | **Notification Preferences Granularity** | `396:29987`, `422:8468` | Figma shows separate Email/Push channel toggles and `Order status`/`Order issues` split, plus a `Rewards` filter tab. API `PUT /me/notification-preferences` only supports `{ order_updates, promotions, stock_alerts, support }`. | **WIRED (2026-12-30):** App wires the 4 real API switches + real OS `Permission.notification` status & `Open settings`, and omits `Rewards` filter tab (**G3**). Note FCM device token registration (`POST /devices`) awaits client Firebase config. |

### Backend Team Action List (After 2026-12-30 Q1–Q7 Reply)
1. **Q1 — Dietary & brand filters (`G17`):** Backend/store defines real tags & brands; add per-store facets endpoint (`brands`, `dietary`), accept `?brand=&dietary=` on `/search` & `/categories/{id}/products`, and return `brand` & `dietary[]` on products.
2. **Q2 — Product rating (`G17`):** Add **`rating: { average, count }`** (out of 5) only on `GET /products/{id}` (no reviews screen or `POST /reviews` endpoint needed).
3. **Q3 — Extra catering fields (`G21`):** Add `category`, `description`, `images[]`, `serving_sizes[]`, `min_order_quantity`, `customizable`, `option_groups[]` (matching `/kitchen-menu`), veg/dietary indicator, nullable `compare_at_price` & `rating`, and confirm `special_instructions` support for catering cart/order items.
4. **Q4 — Saved for later (`G8`):** Build **cross-store** saved-for-later endpoints (save cart line, list, move to cart for active `store_id`, delete).
5. **Q5 — Shared household lists (`G7`):** Invite by **email** with owner-chosen permission (**`view`** or **`edit`**) → matching user gets in-app notification → Accept/Decline. `view` = read-only; `edit` = view/add/edit/remove items; **owner only** = buy/checkout list, rename, delete, manage members.
6. **Q6 — Driver tip (`G10`):** Add optional `tip` (`>= 0`, 2 decimals) to `POST /checkout/quote` and `POST /orders`, returned as `totals.tip` and **included in `totals.total`** (+ optional preset options from API).
7. **Q7 — v1 Client Priorities (`G1`, `G4`, `G5`):** User will confirm payments/saved cards/wallets, social sign-in, and guest checkout directly with the client and share with backend personally.
8. **Store 17 Live Data (non-API tasks):** Store 17 currently has no live recipes, coupons, weekly specials, kitchen menu options/prep times/images/hours, or open catering slots.

---

## 6. Phased Implementation Plan (Riverpod + Strict Figma)

> Before implementing each phase, we pull `get_design_context` + screenshot for every frame in that phase, download its exact static assets locally, verify its API contract, and ask the user about any gap in Section 5.

| Phase | Module | Figma Section(s) / Key Nodes | API Endpoints | Known Blockers to Resolve First | Status |
| :---: | :--- | :--- | :--- | :--- | :---: |
| **0** | **Foundation** | Tokens (`406:8814`, `5:11939`, `5:10594`) | `GET /app/config`, Dio client, Riverpod setup, `go_router`, `flutter_secure_storage`, 52 `error_code` mapper | Approved (G2 resolved) | **Done** |
| **1** | **Splash, Onboarding & Auth** | `5:10582` (`5:10583`, `5:10594`, `5:10668`, `5:10704`, `5:11010`, `5:11136`, `5:11214`) | `POST /auth/check`, `/auth/login`, `/auth/register`, `/auth/otp/send`, `/auth/otp/verify`, `/auth/logout`, `GET /me` | G1/G2/G12 resolved | **Done** |
| **2** | **Store Locator & Location / Addresses** | `396:29989`, `422:8465`, `5:10582` location nodes (`238:3965–238:4274`) | `GET /stores`, `GET /stores/{id}`, `POST /location/resolve`, `GET /stores/{id}/pickup-slots`, `GET /stores/{id}/catering-slots`, `/addresses` CRUD | All 9 Phase 2 screens built + live GPS (`geolocator` + `permission_handler`) + Directions/Call (`url_launcher`, **G18**) + `instructions` max 500 wired (**G13**). | **Done** |
| **3** | **Navigation Shell & Home** | `5:11720` (`5:11721`, `5:11939`) | `GET /home?store_id=`, `GET /categories` | Floating 4-tab shell (**Home · Categories · Orders · Rewards**). Rewards confirmed not in v1 (**G3**). | **Done** |
| **4** | **Catalog, Search, Filters, Barcode & Product Detail** | `5:11321`, `5:11720` (`5:12334–5:12143`), `411:24403`, `396:29988` | `GET /categories`, `/categories/{id}/products`, `/products/{id}`, `/products/barcode/{code}`, `/search`, `/search/suggest`, `/search/popular`, `/search/history` | All Phase 4 screens built. Dietary/brand/rating confirmed unavailable (**G17**). Waiting on barcode `200` shape (**G19**). Cart add (Phase 7) & Save-to-list (Phase 9) show honest phase notices. | **Done** |
| **5** | **Kitchen Customization, Catering & Recipes** | `251:4256`, `261:4358`, `420:8461` | `GET /kitchen-menu`, `/kitchen-menu/categories`, `/catering/products`, `/stores/{id}/catering-slots`, `/recipes`, `/recipes/{slug}` | Built browse/customize/availability/scheduler/recipes screens (client-side `price > 0` filter for **G20**, missing Catering fields hidden per **G21**). **Deferred to Phases 7 & 8 per user decision:** `Cart - Order Review + Substitution`, `Cart - Items + Substitution`, `Substitute Approval`, `Catering - Order Review`, `Catering - Order Review (Rush)`, `Catering - Order Confirmed`, `Catering - My Catering Order`, `Catering - Reschedule Request/Pending/Approved/Declined` (will reuse `CateringDateTimePickerScreen` instead of `G12` delivery clone), `Catering - Cancel Order/Blocked`, and `Added to Cart` -> `View Cart`. | **Done** |
| **6** | **Coupons & Weekly Specials** | `420:8460`, `411:27129` | `GET /weekly-specials`, `/coupons`, `/coupons/{id}`, `/coupons/clipped`, `POST/DELETE /coupons/{id}/clip` | Built all Phase 6 browse/detail/clip/min-spend/conflict/specials screens. Live endpoints currently return empty (**G24**). `Cart · Savings Applied` & `Add to cart` wire in Phase 7. | **Done** |
| **7** | **Cart & Checkout** | `5:14739`, `275:4698`, `396:29990`, `396:29992` | `/cart` CRUD, `/cart/coupon`, `/cart/substitution-preference`, `/cart/switch-store(/preview)`, `POST /checkout/quote`, `GET /stores/{id}/pickup-slots`, `POST /recipes/{id}/add-to-cart` | Built Cart, Delivery/Pickup Options, Common Pickup Slot Picker (**G11**), Checkout Review (`POST /checkout/quote` + Promo code), Store Switch Preview/Confirm, and wired live Add-to-Cart across Product Detail, Kitchen Customize, Specials Detail, and Recipes. **Omitted pending backend:** Saved cards/Apple Pay/Google Pay (**G4**), Guest checkout (**G5** — sign-in gate shown), Marketplace (**G6**), Saved for later (**G8**), Driver Tip (**G10**), Reward credit (**G3**). Final `POST /orders` wires in Phase 8. | **Done** |
| **8** | **Orders, Tracking, Curbside, Reorder & Refunds** | `5:12580`, `422:8464`, `422:8466`, `396:29991` | `/orders` CRUD, `/active`, `/status` (ETag), `/receipt`, `/cancel`, `/reschedule`, `/substitution`, `/curbside`, `/arrived`, `/payment`, `/payment/retry`, `/refund`, `/reorder(/preview)`, `/pickup-rating`, `/rating` | Built `phase8` (18 `/orders*` endpoints), wired Orders tab + Checkout `POST /orders` (`Idempotency-Key` + `cod`/`card`), ETag polling, native Cancel Order sheet (replacing `G12` clone), Curbside 5-stage flow (+ `plate_last4` per **G25**), Reorder preview/added, Substitution review, Receipt PDF fetch, Refunds & Rating sheets. Skipped 4 marketplace tracking variants (**G6**). | **Done** |
| **9** | **Favorites, Lists, History & Stock Alerts** | `396:29985`, `396:29986`, `411:25461`, `411:26520`, `422:8463` | `/favorites`, `/recently-viewed`, `/lists` CRUD, `/stock-alerts` CRUD | Built `phase9` (18 operations across 11 paths): `FavoritesScreen` (with Undo + bulk add), `NotifyMeScreen`/`StockAlertsListScreen`, `ShoppingListsScreen`/`ShoppingListDetailScreen` (incl. `repeat_every_days` 7/14/30 + deferred `"Share a shop, later"` sheet), `RecentlyViewedScreen`, and wired live heart toggle on `ProductDetailSheet`. **`411:26520` Shared household lists kept for final phase** per user request (**G7 / Q5**). | **Done** |
| **10** | **Notifications & Push Devices** | `422:8468`, `396:29987` | `/notifications`, `/unread-count`, `/read-all`, `/{id}/read`, `DELETE /{id}`, `/devices`, `/me/notification-preferences` | Built `phase10` (9 operations across 8 paths): `NotificationsInboxScreen`, `NotificationDetailScreen`, `PushPermissionScreen`, and `NotificationPreferencesScreen` (real OS `Permission.notification` + 4 live API toggles per **G28**). FCM token registration ready for client Firebase config. | **Done** |
| **11** | **Account, Profile & Settings** | `5:14275` (`290:5137–292:5254`) | `GET/PUT /me`, `GET /account/export`, `POST /account/delete/otp`, `DELETE /account` | Built `ProfileScreen` (signed-in/guest/logout dialog; omitted **G4**/**G6**), `EditProfileScreen`, `AppearanceScreen` (Light default pending **G15**), `TermsPrivacyScreen`, `DeleteAccountScreen` (3-step OTP/password). Wired Profile button on `HomeScreen`. | **Done** |
| **12** | **Help, Support & Legal** | `5:14275` (`290:5316`, `290:5361`) | `/support/tickets`, `/support/contact`, `/help/topics`, `/help/articles`, `/legal`, `/legal/{slug}` | Built `HelpCenterScreen` (search, topics, `tel:`/`mailto:` contact), `SupportTicketsScreen`/`SupportTicketDetailScreen` (create/reply), and upgraded `/legal/:slug` to live `LegalContentScreen`. | **Done** |
| **13** | **Rewards & Loyalty** *(Blocked)* | `5:13774`, `422:8467` | **NONE** | **G3** (no backend loyalty endpoints exist yet) | Blocked |

*(Deprecated screen `5:14924` on `Developer Notes` will NOT be implemented.)*

---

## 7. Work Log

| Date | Phase | Summary of Work Completed |
| :--- | :---: | :--- |
| 2026-12-28 | Discovery | Reviewed all **109 endpoints** in `SouthwestFarmers_API_v1.postman_collection.json`. |
| 2026-12-28 | Discovery | Audited `openapi.yaml` (`v1.13.0`, OpenAPI `3.1.0`, 109/109 match, 32 schemas). Confirmed `PUT /cart/substitution-preference` and `POST /recipes/{id}/add-to-cart` require `BearerAuth`, `GET /home` allows guest or auth, and `DELETE /account` accepts password or 4-digit OTP. |
| 2026-12-28 | Discovery | Inspected live `/api-docs` portal (`https://southwest-farmers-store-production-001.up.railway.app/api-docs`): confirmed production base URL, OTP testing mode, 52 error codes (`error_code`-driven), `v1.14.0 Flows`, special headers (`X-App-Version`, `X-App-Platform`, `X-Request-Id`, `Idempotency-Key`, `If-None-Match`), and confirmed API Reference cards match `openapi.yaml`. |
| 2026-12-28 | Discovery | Inspected Figma file `qvPaxuIaDzoSJTueZAc4qS`: mapped all 6 pages, 26 Customer Screens sections + 5 multi-row frames, read `Integration Notes`, `Developer Notes`, `Business Rules`, and `Components / Design System`. |
| 2026-12-28 | Design Audit | Pulled `get_design_context` + `get_variable_defs` for `5:10583` (Onboarding), `5:10594` (Login/Signup), `5:10689` (Button), and `5:11939` (Marketplace/Home). Logged initial tokens & **15 API/design gaps (G1–G15)** into this master doc. |
| 2026-12-28 | Phase 0 | Installed `flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage`, `flutter_svg`, `uuid`. Built `core/config`, `core/constants`, `core/storage`, `core/network` (Dio + Bearer/Version/Platform/RequestId/401/426 interceptors + 52 `ApiErrorCodes`), `core/theme` (exact Figma colors, typography, radii), and `core/router` (`GoRouter` wired to Riverpod `authControllerProvider`). |
| 2026-12-28 | Phase 1 | Downloaded 16 exact Figma static assets locally (`assets/images/` & `assets/icons/`). Built `app_config` (`GET /app/config`), `auth` models & repository (all 6 `/auth/*` endpoints + `GET /me`), `AuthController` (Riverpod `Notifier`), and UI screens: `SplashScreen` (`5:10583`), `WelcomeScreen` (`5:10594`), `AuthEntryScreen` (`5:10668`/`5:10704`, no social buttons per G1), `PasswordLoginScreen`, `OtpVerificationScreen` (`5:11010`/`5:11136` error state + resend timer + test mode code pill), `SetupLoadingScreen` (`5:11214`), `LegalPlaceholderScreen` (G12), and temporary `HomePlaceholderScreen` with logout. |
| 2026-12-28 | Verification | Fixed import paths & Riverpod post-frame bootstrap call in `SplashScreen`. `flutter analyze` passed with **0 issues** and `flutter test` passed (**2/2 tests**). |
| 2026-12-28 | Phase 2 (Partial) | Downloaded `chevron_right.svg` and `store_location.svg` from Figma `398:84122`. Built full Phase 2 data & Riverpod layer: `StoreModel`, `LocationResolveModel`, `TimeSlotModel`, `StoreSlotsResponseModel`, `StoresRepository` (all 5 endpoints), `stores_providers.dart`, `AddressModel`, `AddressesRepository` (all 5 endpoints), `AddressesController` (`AsyncNotifier`). Built pixel-matched `StoresLocatorScreen` (`398:84122`, wired to `/stores`). Paused 8 remaining Phase 2 UI screens due to Figma MCP Starter plan limit (**G16**) rather than guessing designs. Confirmed `Product.bin_location` resolves **G9**. |
| 2026-12-28 | Phase 2 (Stores Complete) | User provided screenshot of all 4 **Store Locator / Store Details** screens (`398:84122`, `398:84216`, `398:84293`, `398:84370`). Built `StoreDetailScreen` (normal + holiday kitchen closed states) and `StoreSelectedScreen`, restored exact `"View store details"` button on `StoresLocatorScreen`, and wired routes `/stores`, `/stores/:id`, `/stores/:id/selected`. |
| 2026-12-29 | Phase 2 (Complete) | User provided screenshot of remaining 5 Phase 2 screens (`238:3965`, `238:4055`, `238:4159`, `238:4211`, `238:4274`). Built `AddressesListScreen` (+ delete confirmation dialog), `AddEditAddressScreen` (`delivery_instructions` kept in UI, omitted from payload pending **G13** confirmation), `OutsideServiceAreaScreen`, and `LocationPermissionScreen`. Wired routes `/addresses`, `/addresses/add`, `/addresses/edit`, `/location-permission`, `/outside-service-area`. |
| 2026-12-29 | Native Branding | Created trimmed, padded square `assets/images/app_icon.png` (`#FEF397`) and transparent safe-zone `assets/images/app_icon_foreground.png` from exact Figma `logo_southwest.png`. Generated **native splash screens** via `flutter_native_splash` (Android legacy + Android 12+ `values-v31`/`values-night-v31` + iOS `LaunchImage`) using `#FEF397`. Generated **all Android legacy (`mipmap-*`) + adaptive (`mipmap-anydpi-v26` + `drawable-*/ic_launcher_foreground.png` + `values/colors.xml`) + all 15 opaque iOS `AppIcon.appiconset` icons**. *(Note: `flutter_launcher_icons 0.9.3` failed on `build.gradle.kts`, so adaptive & iOS icons were rendered directly at exact densities.)* |
| 2026-12-29 | Build Fix | Switched `android/gradle/wrapper/gradle-wrapper.properties` from uncached `gradle-9.3.1-all.zip` (timed out downloading) to locally cached `gradle-9.7.1-bin.zip` (compatible with AGP `9.1.0`). |
| 2026-12-29 | Build Fix | Removed `flutter_native_splash` (`2.2.16`, missing Gradle `namespace` under AGP `9.1.0`) and `flutter_launcher_icons` (`0.9.3`) after generation completed; all generated Android & iOS icons and native splash assets remain intact. |
| 2026-12-29 | Phase 3 & 4 (Core) | User uploaded full screenshot of all 9 **Home and search screen flow** screens (`5:11721`, `5:11939`, `5:12334`, `5:12455`, `245:4159`, `242:4032`, `244:4225`, `245:4238`, `5:12143`). Built `catalog_models.dart`, `catalog_repository.dart`, `catalog_providers.dart`, `ProductCard`, `HomeShellScreen` (4-tab floating nav), `HomeScreen` (live `GET /home`), `SearchScreen` (idle/history/popular/suggest/results/no-results), `FiltersScreen`, `CategoryProductsScreen`, and `ProductDetailSheet` (with `bin_location`). Wired `/home`, `/search`, `/categories/:id`. Logged **G17** (dietary/brand filter params & rating field not in `openapi.yaml`). |
| 2026-12-29 | Bug Fix | Fixed `HomeScreen` **"Delivering to"** header to display the signed-in user's default saved delivery address from `addressesControllerProvider` (showing `"Add delivery address"` when empty, `"Sign in to add address"` for guests, and selected store name only in `Pickup` mode). Fixed `ProductCard` bottom overflow in `CategoryProductsScreen`, `SearchScreen`, and `HomeScreen` horizontal carousels by switching grids to `mainAxisExtent: 268`, widening image `aspectRatio` to `1.24`, and bumping carousel height to `256`. |
| 2026-12-29 | Phase 2 (GPS) | Added `geolocator` (`14.2.0`) and `permission_handler` (`13.1.1`) with Android (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`) and iOS (`NSLocationWhenInUseUsageDescription`) permissions. Wired `LocationPermissionScreen` to check GPS service state, request permission, fetch coordinates, call `POST /location/resolve`, and route to `/stores/:id/selected` or `/outside-service-area`. *(Note: On macOS iOS builds, ensure CocoaPods `Podfile` defines `PERMISSION_LOCATION=1` and `PERMISSION_CAMERA=1`.)* |
| 2026-12-29 | Phase 4 (Complete) | Added `mobile_scanner` (`7.5.1`) with Android (`CAMERA` + optional `uses-feature`) and iOS (`NSCameraUsageDescription`) permissions. Added `CatalogRepository.lookupByBarcode()` (`GET /products/barcode/{code}`). Built `BarcodeScannerScreen` (matching Figma `411:24403`: pre-permission, live camera scan with torch + guide overlay, manual entry, camera unavailable + Open Settings, loading, found, multiple matches, not found, lookup error retry, and honest Phase 9 save-to-list shell) and `ConditionalProductInfoScreen` (matching Figma `396:29988`: prepared food `Fresh Kitchen` + packaged replacement `Product details`). Wired `/barcode-scanner` and `/product-info` routes, barcode button in `SearchScreen`, and dietary/allergen info row in `ProductDetailSheet`. Logged **G18** (no store directions URL in `Store` schema — `url_launcher` skipped pending backend) and **G19** (barcode response shape confirmation), plus a Backend Team Action List covering **G13**, **G17**, **G18**, **G19**. |
| 2026-12-29 | Live API Probe | Verified public endpoints on production Railway API: `GET /stores` & `GET /stores/17` confirm no map/directions URL field (**G18**); `GET /search?store_id=17&q=FARMERS` with and without `dietary=vegan&brand=zzzz_nonexistent` both returned `total=2` (ignored) and `GET /products/2890?store_id=17` omits `rating` (**G17**); `GET /products/barcode/012345678905` confirmed `store_id` is **required** (`422` without it) and returns `404 PRODUCT_NOT_FOUND` with it (**G19**). Added `storeId == null` guard in `BarcodeScannerScreen`. Confirmed `POST /addresses` and `POST /lists` return `401` (require BearerAuth). |
| 2026-12-29 | Phase 2 (Maps & Call) | Added `url_launcher` (`6.3.3`) with Android `<queries>` (`https`, `geo`, `tel`) and iOS `LSApplicationQueriesSchemes` (`tel`, `maps`, `comgooglemaps`). Wired `StoreDetailScreen` **Directions** to pin exact `latitude`/`longitude` (`geo:` on Android, `maps.apple.com` on iOS, Google Maps HTTPS fallback, clipboard fallback) and **Call store** to launch `tel:` (clipboard fallback). Resolved **G18**. |
| 2026-12-29 | API v1.14.0 Sync | Logged backend v1.14.0 update: **G13** resolved (all request bodies documented + 4 extra endpoints; `Address.instructions` max 500 wired in `AddressModel` & `AddEditAddressScreen`), **G11** resolved (single order & single slot), **G3** & **G6** confirmed **not in v1**, **G10** (no `tip` field today), **G17** confirmed unavailable (only order ratings exist), **G1**/**G4**/**G5**/**G7**/**G8** pending backend v1 dates, **G19** still open (barcode `200` shape). Live-verified **G20** on Railway: `GET /home?store_id=17` and `GET /kitchen-menu?store_id=17` both return `0` unpriced `$0` items. |
| 2026-12-29 | Phase 5 (Complete) | Audited all 23/23 Phase 5 Figma screenshots. Live-probed `/kitchen-menu`, `/kitchen-menu/categories`, `/catering/products` (caught **38/42 `$0` items** still returned — **G20**, missing fields — **G21**, `per_page=100` `422` — **G22**), `/stores/17/catering-slots`, and `/recipes` (`total: 0` — **G23**). Built `phase5_models.dart`, `phase5_repository.dart`, `phase5_providers.dart`, `KitchenMenuScreen`, `KitchenCustomizeScreen`, `CateringLandingScreen`, `CateringProductDetailScreen`, `CateringDateTimePickerScreen`, and `recipes_screens.dart` (`RecipesListScreen`, `RecipeDetailScreen`, `RecipeSelectIngredientsScreen`, `RecipeSubstituteScreen`). Wired routes (`/kitchen`, `/kitchen/customize`, `/catering`, `/catering/detail`, `/catering/schedule`, `/recipes`, `/recipes/:slug`, `/recipes/select-ingredients`, `/recipes/substitute`), `HomeScreen` pills/tiles, and `ProductDetailSheet` `Customize` action. Documented deferred Cart/Order/Reschedule/Cancel screens for Phases 7 & 8 and kept **Rewards** tab (**G3**) for future. |
| 2026-12-29 | Phase 6 (Complete) | Audited all 12/12 Phase 6 Figma screenshots (`CouponsFlow` + `Weekly specials`). Probed live Railway: `GET /coupons?store_id=17` (`total: 0`) and `GET /weekly-specials?store_id=17` (`[]`) — logged **G24**. Built `phase6_models.dart`, `phase6_repository.dart`, `phase6_providers.dart`, `coupons_screens.dart` (`CouponsScreen`, `CouponDetailScreen`, `CouponMinSpendScreen`, `CouponConflictScreen`), and `weekly_specials_screens.dart` (`WeeklySpecialsScreen`, `SpecialDetailScreen`). Wired routes (`/coupons`, `/coupons/:id`, `/coupons/min-spend`, `/coupons/conflict`, `/weekly-specials`, `/weekly-specials/detail`) and Home quick tiles (`Coupons`, `Weekly ads`, `Recipes`). Also pre-declared Phase 7 `/cart/*` and `/checkout/quote` endpoint constants. |
| 2026-12-29 | Phase 7 (Complete) | Audited all 30/30 Phase 7 Figma screenshots (`Cart Flow`, `Payment/Fees/Tax/Checkout`, `Mixed scheduling`, `Change Store`). Built `phase7_models.dart`, `phase7_repository.dart` (12 endpoints), `cart_controller.dart`, `cart_screen.dart` (`CartScreen` + `StoreSwitchReviewScreen`), and `checkout_screens.dart` (`CheckoutDeliveryOptionsScreen`, `CheckoutPickupSlotsScreen`, `CheckoutReviewScreen`). Wired live Add-to-Cart on `ProductDetailSheet`, `KitchenCustomizeScreen`, `SpecialDetailScreen`, and `RecipeSelectIngredientsScreen` (`POST /recipes/{id}/add-to-cart`), plus live Cart icon badge on `HomeScreen`. Omitted unsupported Figma elements (**G3**, **G4**, **G5**, **G6**, **G8**, **G10**). Total integrated API endpoints: **51 / 109** (58 remaining). |
| 2026-12-29 | Build Fix | Fixed Android SDK `37` / `android-37.0` mismatch for `permission_handler_android` (`14.2.1`): configured `release(37) { minorApiLevel = 0 }` in both `android/build.gradle.kts` (subproject `finalizeDsl` override) and `android/app/build.gradle.kts` (keeping `targetSdk`/`minSdk` unchanged), and cleared stale asset intermediates. `flutter build apk --debug` succeeded (`app-debug.apk`). |
| 2026-12-30 | API v1.14.0 Sync | Replaced local `openapi.yaml` (`1.13.0` → `1.14.0`, 38 request bodies, `Address.instructions`, Railway server first, `/catering/products` `per_page` max `50`) and `SouthwestFarmers_API_v1.postman_collection.json` (16 new request bodies). Live-verified `GET /catering/products?store_id=17&per_page=50` returns 4 priced items only (`meta.total: 4`). Resolved **G19**, **G20**, **G22**, and **G23**/**G24** shapes. Updated `phase5_repository.dart` (removed `$0` filter, `per_page: 50`), `phase5_models.dart` (`serves`, `steps`, `label`, `quantity_text`), `recipes_screens.dart` (display `steps`), `phase6_models.dart` (`type`, `start_date`/`end_date`, `clipped`, `WeeklySpecial.productId` fallback), `phase7_models.dart` (`StoreSwitchPreviewModel` using `lines[]` + `totals` + ETA/open fields, `CheckoutQuoteModel` using `eta_minutes_min/max`, `fulfillment`, `payment_methods`), and `phase7_repository.dart` (fixed `switchStore`/`previewSwitchStore` request bodies to `to_store_id`/`address_id`/`confirm`/`make_home_store`). Pending user answers to backend **Q1–Q7**. |
| 2026-12-30 | Phase 8 (Complete) | Audited all 47/47 Phase 8 Figma screenshots (`Order Flow`, `ReorderFlow`, `CurbsideFlow`, `Substitution alerts`). Added 17 `/orders*` endpoint constants (18 operations). Built `phase8_models.dart`, `phase8_repository.dart` (`Idempotency-Key` UUID v4 on `POST /orders`, `If-None-Match`/`ETag` `304` polling, PDF receipt bytes), `orders_providers.dart`, `orders_tab_screen.dart` (empty/guest/offline/search/active/upcoming catering/history), `order_detail_screens.dart` (`OrderConfirmedScreen`, `OrderStatusScreen`, `OrderDetailScreen`, `OrderReceiptScreen`, `RefundStatusScreen`, native Cancel Order sheet replacing **G12** clone, Rating/Pickup Rating sheet), `reorder_screens.dart`, `curbside_screens.dart` (all 5 stages + `tel:` dialer + `plate_last4` field per **G25**), and `substitution_screens.dart`. Wired `Orders` tab in `HomeShellScreen`, real `POST /orders` (`cod`/`card` + `url_launcher` HPP) in `CheckoutReviewScreen`, and all routes in `app_router.dart`. Skipped 4 marketplace tracking cards (**G6**). Total integrated API endpoints: **69 / 109** (40 remaining). |
| 2026-12-30 | Bug Fixes | Fixed 3 live-device issues: (1) `stores_repository.dart` now sends `cart_has_kitchen` as `1`/`0` (verified `true` → `422`, `1` → `200` on Railway); (2) `CartModel` + `phase7_repository.dart` + `cart_controller.dart` preserve `substitution_preference` optimistically (with rollback on error) since `GET /cart` omits it; (3) all 4 `"View cart"` SnackBars now set `persist: false`, `duration: 3s`, `floating`, clear prior SnackBars, and hide on tap (`CartScreen` also clears SnackBars on entry). Logged **G27**. |
| 2026-12-30 | Phase 9 (Complete) | Audited all Phase 9 Figma screenshots (`Favorites`, `Back-in-Stock / Notify Me`, `Shopping Lists`, `HistoryFlow`; kept `411:26520` Shared household lists for final phase per user request). Added 11 paths (18 operations) to `api_endpoints.dart`. Built `phase9_models.dart`, `phase9_repository.dart`, `phase9_providers.dart`, `favorites_screen.dart`, `stock_alerts_screens.dart`, `shopping_lists_screens.dart`, and `recently_viewed_screen.dart`. Wired live heart toggle on `ProductDetailSheet` and all routes in `app_router.dart`. Total integrated API endpoints: **87 / 109** (22 remaining). |
| 2026-12-30 | Phase 10 (Complete) | Audited all 10/10 Phase 10 Figma screenshots (`NotificationsFlow`, `Push permission & notification preferences`). Added 8 paths (9 operations) to `api_endpoints.dart`. Built `phase10_models.dart`, `phase10_repository.dart`, `phase10_providers.dart`, `notifications_screens.dart`, and `notification_preferences_screens.dart` (real `Permission.notification` + `openAppSettings()` + 4 API toggles per **G28**). Wired routes in `app_router.dart`. Total integrated API endpoints: **96 / 109** (13 remaining). |
| 2026-12-30 | Phases 11 & 12 (Complete) | Audited all 14/14 `Accounts flow` (`5:14275`) Figma screenshots. Added 8 paths (9 ops) for Support/Help/Legal (`me`, `accountExport`, `accountDeleteOtp`, `account` already defined). Built `phase11_models.dart`, `phase11_repository.dart`, `phase11_providers.dart`, `profile_screens.dart`, and `support_legal_screens.dart`. Wired `HomeScreen` profile button → `/profile`, upgraded `/legal/:slug` to live `LegalContentScreen`, and registered all routes in `app_router.dart`. **ALL 109 / 109 API endpoints integrated!** Only **Phase 13 (Rewards, G3)** and **Shared household lists (`411:26520`, G7)** remain blocked on backend. |
| 2026-12-30 | Final Audit & Polish | Verified `0` missing and `0` unused endpoints out of `109` in `openapi.yaml` (`v1.14.0`). Replaced all 8 stale "Phase X" UI notices with live actions (`Add to cart`, `Favorites` heart, `Open shopping lists`, `Notify me`, `Manage notification preferences`, catering cart/checkout handoff). Added **Retry payment** (`POST /orders/{id}/payment/retry`) on failed/unpaid card orders and qty `-`/`+` stepper (`PUT /lists/{id}/items/{itemId}`) on shopping list items. Deleted unused `home_placeholder_screen.dart` & `legal_placeholder_screen.dart`. |
| 2026-12-31 | Bug Fix (Store Mismatch) | Fixed `CART_STORE_MISMATCH` Flutter bug: (1) added unfiltered `allStoresProvider` so Store Locator search queries never hijack `effectiveStoreIdProvider`; (2) `effectiveStoreIdProvider` now adopts the active backend cart's `store_id` when `selectedStoreProvider` is `null` (e.g. after app restart); (3) `HomeScreen` header name now resolves from `effectiveStoreIdProvider`; (4) `StoreDetailScreen` & `LocationPermissionScreen` route through `/cart/switch-store` preview/confirm when switching stores with a non-empty cart. |
| 2026-12-31 | iOS & Android Compatibility | Updated `android/app/src/main/AndroidManifest.xml` (`INTERNET`, `POST_NOTIFICATIONS`, `allowBackup="false"`, `android:label="Southwest Farmers"`, `mailto:` `<queries>`), `ios/Runner/Info.plist` (`CFBundleDisplayName` = `Southwest Farmers`, `mailto` in `LSApplicationQueriesSchemes`, `ITSAppUsesNonExemptEncryption=false`), `store_detail_screen.dart` (`defaultTargetPlatform` instead of `dart:io` `Platform`), `curbside_screens.dart` & `support_legal_screens.dart` (sanitized `tel:`/`mailto:` launching + clipboard fallbacks). Confirmed all 5 native plugins support Swift Package Manager (iOS 13.0 max vs deployment target 15.0) and `minSdk 24`, and `Icon-App-1024x1024@1x.png` has no alpha channel. Remaining manual store-publishing tasks: real bundle/application ID, release signing keystore, and macOS iOS build test. |

# LMD Android app — go-live notes (Nov 2026)

Last Minutes Deal | Confidential

Flutter, Android only. Package `com.twwios.lmd`, version **1.2.0+97** (raise the build number if Play Console already has 97 or higher).

The new design is applied on top of the existing code: every old screen, route and API call is kept (OTP screens stay but are hidden). New features: Join travel (community trips), Moments, Trip ideas, Travox assistant, Google login.

## 1. Before building (one time)
1. **Restore your signing key** — not included in this zip for safety:
   - `android/key.properties` and `android/app/upload-keystore.jks` (the same upload key used for the live Play Store app).
   - Without them the build falls back to a debug key and Play Console will reject the upload.
2. Google login: in Google Cloud (same project as the back end's `GOOGLE_CLIENT_ID`) make sure an **Android OAuth client** exists for `com.twwios.lmd` with the SHA-1 of **both** the upload key and the Play App Signing key (Play Console → Setup → App signing).
3. `flutter pub get` then `flutter analyze` — fix anything it reports (the code was reviewed by hand; no Flutter SDK was available here).

## 2. Build
```bash
flutter build appbundle --release
# output: build/app/outputs/bundle/release/app-release.aab → upload to Play Console
```
Defaults are production. Optional `--dart-define`s:

| Define | Default | Use |
|---|---|---|
| `API_BASE` | `https://api.lastminutessdeal.com/lmd/api/v1` | Back end |
| `GOOGLE_WEB_CLIENT_ID` | LMD web OAuth client | Must equal back-end `GOOGLE_CLIENT_ID` |
| `PAYMENT_ENV` | `live` | `sandbox` for test builds |
| `OTP_LOGIN` | `false` | `true` when SMS OTP is switched on |
| `DEMO` | `false` | `true` = sample data, no back end |

Test build: `flutter run --dart-define=PAYMENT_ENV=sandbox --dart-define=API_BASE=<staging>/lmd/api/v1`

## 3. What is where
| Path | What |
|---|---|
| `lib/app/theme.dart`, `lib/widgets/ui.dart`, `shell.dart` | New design system, floating bottom bar, Travox button |
| `lib/screens/home.dart`, `search.dart`, `near.dart`, `hotel*.dart` | Home, search with filters, Near me, hotel and room variants (free cancellation, taxes at hotel, rooms left, occupancy) |
| `lib/screens/community.dart` | Join travel list, trip page, new trip, Moments |
| `lib/screens/explore.dart` | Trip ideas |
| `lib/widgets/triplanner.dart` | Travox (plans, trips, moments, bookings) |
| `lib/screens/auth.dart` | Google login (`POST /auth/customer/google-app`) |
| `lib/data/api.dart` | All API calls (old + new) |
| `NEW_DESIGN.md` | Screen ↔ API table |

Payments: Nuitée hotels — guest pays Nuitée directly (Nuitée payment form, PAYMENT_ENV=live); partners — Cashfree or pay at hotel; FX-Port and others — Cashfree. The back end decides per hotel.

## 4. Release checklist
- [ ] Signing key restored, `flutter analyze` clean, release AAB builds.
- [ ] Google login works on a release build installed from Play internal testing.
- [ ] One test booking each: partner (Cashfree + pay at hotel), Nuitée, FX-Port; cancel one.
- [ ] Join a trip, add a moment, open a Trip idea, ask Travox for a plan.
- [ ] Play listing: new screenshots, "What's new", privacy policy `https://lastminutessdeal.com/policy/privacy`, Data safety form updated (location, account email).

## Currencies and languages (added)
- Currency picker lists every world currency (`GET /app/currencies`); `money()` in `lib/services/format.dart` converts INR prices for display. Payment stays INR.
- Language picker lists 59 languages (`GET /app/languages`); hotel content from Nuitée and Travox replies follow the chosen language. App menu/button text is English (Flutter has no automatic translation; add ARB translation files later if needed).

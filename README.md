# Last Minutes Deal – Flutter app (Android, iOS, tablets, web)

The same app as the website, end to end: same screens, same flow, same data, same back end.
One project, responsive: phones (bottom tabs), tablets and large screens (side rail, 2–4 column grids, filter sidebar,
hotel page with price card, Triplanner as a corner pop-up).

Design reference: the website design canvas (https://claude.ai/artifact/1HaMQN4JZVzgPivpHcoG9b) and the
`design-reference/` images in the website package. Colours, fonts and words match the website.

## 1. Run it (10 minutes)

```bash
bash tool/setup.sh        # once: adds android/ ios/ web/ folders, permissions, app name
flutter run               # demo data, no back end needed
```
Flutter 3.22+ (Dart 3.4+). With demo data every screen works: search, filters, map, hotel, rooms, checkout with
payment (demo button), trips, cancel, login, partner form, Triplanner.

> This code was written without a Flutter SDK available, so it has not been compiled yet. Run `flutter analyze`
> first; fix any small API differences of the package versions you get (pubspec uses current stable versions).

## 2. Go live

```bash
flutter build appbundle --release \
  --dart-define=DEMO=false \
  --dart-define=API_BASE=https://api.your-server.com/api \
  --dart-define=PAYMENT_ENV=live \
  --dart-define=SITE_URL=https://lastminutessdeal.com
```
- `API_BASE` = your Node.js back end with `lmd-backend-addon` mounted at `/api` (same as the website).
- No keys in the app. Nuitée, Claude, Razorpay secret and partner API keys stay on the back end.
- Then delete `lib/data/demo.dart` and its two uses in `lib/data/api.dart`.
- Play Store: set the app icon (e.g. `flutter_launcher_icons`), signing key, version in `pubspec.yaml`.

## 3. How it is built

| Folder | What is inside |
|---|---|
| `lib/app/` | `config.dart` (settings), `theme.dart` (brand colours, fonts), `responsive.dart` (phone / tablet / desktop), `router.dart` (same addresses as the website) |
| `lib/data/api.dart` | **The only file that calls the server.** Same endpoints as the website (`/where`, `/nearby`, `/search`, `/hotels/:id`, `/prebook`, `/book`, `/bookings`, `/triplanner` …). |
| `lib/data/demo.dart` | Demo data with the real response shapes. Delete at go-live. |
| `lib/state/app_state.dart` | Location, dates, rooms and guests, currency, language, wishlist, login, booking in progress (saved on the device) |
| `lib/services/` | `location.dart` (GPS → `/api/where`, IP fallback on the back end), `format.dart` (money, dates) |
| `lib/widgets/` | Buttons, chips, cards, grids, endless lists, map (OpenStreetMap), payment, Triplanner, page ending and footer, app frame |
| `lib/screens/` | Home, Search, Near me, Hotel (+ room, photos, reviews, amenities, map), pickers (dates, guests, currency/language), Checkout, Confirmed, Trips, Booking, Account (OTP), Mission, About, Partner, Help, Contact, Guide, Policies, Getaways, Destinations |

### Screens and addresses (same as the website)
`/` · `/search?place&lat&lng&for&filters&maxPrice&sort` · `/near` · `/near/:need` · `/hotel/:id` (+ `/room/:roomId`, `/photos`, `/reviews`, `/amenities`, `/map`)
· `/calendar` · `/guests` · `/locale` · `/checkout` · `/confirmed/:id` · `/trips` · `/trips/:id` · `/account` · `/getaways` · `/destinations`
· `/mission` · `/about` · `/partner` · `/help` · `/contact` · `/guide` · `/policy/:slug`

### Payments (chosen by the back end per room)
`POST /api/prebook` returns `paymentProvider`:
- `nuitee` → Nuitée payment SDK in a WebView; the app catches the return address `SITE_URL/checkout/complete?...` and calls `/api/book`.
- `razorpay` → native Razorpay checkout (`razorpay_flutter`), returns paymentId + signature to `/api/book`.
- `payAtHotel` → nothing charged online.
Check the Nuitée SDK script URL and option names in `lib/widgets/payment.dart` against the current Nuitée docs.

### Triplanner (AI assistant)
Robot button on every screen (not on checkout). Chat shows only "Ask me anything". Sends `{messages, context}` to
`POST /api/triplanner`; draws the reply blocks: hotels, rooms with Book, payment, booking, my bookings, links.
Applies `state` (dates, guests, currency, place) to the app.

### New hotel suppliers
Nothing to change in the app. The back end adds suppliers (`lmd-backend-addon/src/suppliers`) and returns them in
the same shapes; the app shows and books them like any other stay.

## 4. Brand rules
Buttons berry gradient `#C92D63 → #B71D53 → #A3164B`, strong text `#960F47`, light glossy pink headers, white pages.
Inter for text, headings mix Poppins 600 with Playfair Display italic. Say "Live deal" and "sustainable"; no discounts,
coupons or "% off"; never hardcode prices or counts. Support: info@twwios.com · +91 90674 44400.
# Lmd_flutter_improved_final

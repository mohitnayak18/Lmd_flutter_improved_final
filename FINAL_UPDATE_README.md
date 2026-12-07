# Flutter UI refinement
Base: LMD_Flutter_Compact_Home.zip. Full Flutter source, not a backend release.
- Home retains original Lato theme, compact category grid, Homestay & B&B selector, original branding sections and three visible discovery rows. Continue search already removed in base; upcoming confirmed booking retained.
- Animated black hotel icon only on property detail / room loading; home uses passive placeholders.
- Hotel review retry and mounted guards; homepage no invented rating when missing. Amenities compact grid; raw boolean house-rule entries suppressed (backend must supply meaningful policy labels; verify required policies before release).
- City cards separate image and text; no overlapping price chip. Existing supplier image source retained.
- Removed large debug search payload logging; no claim of measured API latency improvement.
Pending: Flutter SDK unavailable here; run flutter pub get, flutter analyze, flutter test and staging build. Verify review endpoint payloads and supplier response times; regional coverage must be enforced on backend and destination lists, not merely UI. Checkout layout and full travel recommendation logic remain as in base; verify on devices. Do not deploy with live payment credentials for testing.

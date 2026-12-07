#!/usr/bin/env bash
# One-time setup: adds the Android / iOS / web platform folders and the permissions the app needs.
# Run from the project folder:  bash tool/setup.sh
set -e
flutter create --org com.lastminutesdeal --project-name lmd_app --platforms android,ios,web .
flutter pub get

# ---- Android: permissions, app name, links (tel:, mailto:, maps) ----
M=android/app/src/main/AndroidManifest.xml
if ! grep -q ACCESS_FINE_LOCATION "$M"; then
  sed -i.bak 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <application#' "$M"
  sed -i.bak 's#android:label="lmd_app"#android:label="Last Minutes Deal"#' "$M"
  sed -i.bak 's#</manifest>#    <queries>\n        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>\n        <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>\n        <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="mailto"/></intent>\n    </queries>\n</manifest>#' "$M"
  rm -f "$M.bak"
fi
# Razorpay and WebView need minSdk 21+
G=android/app/build.gradle; [ -f "$G" ] || G=android/app/build.gradle.kts
sed -i.bak 's/minSdk = flutter.minSdkVersion/minSdk = 23/; s/minSdkVersion flutter.minSdkVersion/minSdkVersion 23/' "$G" && rm -f "$G.bak"

# ---- iOS: location permission text, app name ----
P=ios/Runner/Info.plist
if ! grep -q NSLocationWhenInUseUsageDescription "$P"; then
  /usr/libexec/PlistBuddy -c "Add :NSLocationWhenInUseUsageDescription string 'Your location is used to show last minute stays near you.'" "$P" 2>/dev/null || \
  sed -i.bak 's#<dict>#<dict>\n\t<key>NSLocationWhenInUseUsageDescription</key>\n\t<string>Your location is used to show last minute stays near you.</string>#' "$P"
  /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName 'Last Minutes Deal'" "$P" 2>/dev/null || true
  rm -f "$P.bak"
fi
echo "Done. Run:  flutter run   (demo data)  or see README.md for live settings."

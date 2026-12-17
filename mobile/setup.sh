#!/usr/bin/env bash
# One-time setup: generates the android/ and ios/ folders (lib/ is kept), adds the
# permissions the app needs, and fetches packages. Safe to run again.
set -e
cd "$(dirname "$0")"
flutter create . --org com.kelvinharianto --project-name jobhunt --platforms android,ios

MANIFEST=android/app/src/main/AndroidManifest.xml
# Android blocks plain HTTP by default; during development the APIs run on http://10.0.2.2.
if ! grep -q usesCleartextTraffic "$MANIFEST"; then
  sed -i.bak 's/<application/<application android:usesCleartextTraffic="true"/' "$MANIFEST" && rm -f "$MANIFEST.bak"
fi
# Microphone (voice messages to Friday) and notifications (Android 13+).
for perm in RECORD_AUDIO POST_NOTIFICATIONS; do
  if ! grep -q "android.permission.$perm" "$MANIFEST"; then
    sed -i.bak "s#<application#<uses-permission android:name=\"android.permission.$perm\"/>\n    <application#" "$MANIFEST" && rm -f "$MANIFEST.bak"
  fi
done
# The voice recorder needs Android 6+.
GRADLE=$(ls android/app/build.gradle* | head -1)
sed -i.bak 's/minSdk = flutter.minSdkVersion/minSdk = 23/; s/minSdkVersion flutter.minSdkVersion/minSdkVersion 23/' "$GRADLE" && rm -f "$GRADLE.bak"
# iOS asks the user before using the microphone.
PLIST=ios/Runner/Info.plist
if [ -x /usr/libexec/PlistBuddy ] && ! grep -q NSMicrophoneUsageDescription "$PLIST"; then
  /usr/libexec/PlistBuddy -c "Add :NSMicrophoneUsageDescription string 'Talk to Friday with voice messages.'" "$PLIST"
fi

# flutter create adds a counter-app widget test that does not apply to this app.
rm -f test/widget_test.dart
flutter pub get
cat <<'MSG'
Done.
Push notifications (optional, free on Android): see ../docs/push-notifications.md
  dart pub global activate flutterfire_cli && flutterfire configure --platforms=android
Then start the APIs and run: flutter run
MSG

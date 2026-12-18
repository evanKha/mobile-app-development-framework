#!/usr/bin/env bash
# PreToolUse guard: asks on high-risk actions, silent otherwise, never errors. Tested with and without jq.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
G="$ROOT/scripts/hooks/guard.sh"
t() { # expect json label
  local out; out="$(printf '%s' "$2" | "$G")"; local rc=$?
  [ $rc -eq 0 ] || { nok "$3: exit $rc"; return; }
  if [ "$1" = ask ]; then assert_contains "$out" '"permissionDecision":"ask"' "$3"
  else assert_eq "$out" "" "$3"; fi
}
bash_cmd() { printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "$1"; }
write_to() { printf '{"tool_name":"%s","tool_input":{"file_path":"%s","content":"x"}}' "$1" "$2"; }
for nojq in "" 1; do
  export MOBILE_FW_NO_JQ="$nojq"; s="${nojq:+ (no jq)}"
  t ask  "$(bash_cmd 'git push origin main')" "git push$s"
  t ask  "$(bash_cmd 'git reset --hard HEAD~1')" "git reset --hard$s"
  t ask  "$(bash_cmd 'rm -rf ios/build')" "rm -rf$s"
  t ask  "$(bash_cmd 'cd ios && fastlane pilot upload')" "fastlane pilot$s"
  t ask  "$(bash_cmd 'bundle exec fastlane supply --track production')" "fastlane supply$s"
  t ask  "$(bash_cmd 'xcrun altool --upload-app -f App.ipa')" "altool upload$s"
  t ask  "$(bash_cmd 'eas submit -p ios')" "eas submit$s"
  t ask  "$(bash_cmd 'eas update --channel production --message fix')" "eas update publish$s"
  t ask  "$(bash_cmd 'eas update:edit abc123 --rollout-percentage 50')" "eas update rollout edit$s"
  t ask  "$(bash_cmd 'eas update:rollback abc123')" "eas update rollback$s"
  t ask  "$(bash_cmd 'eas update:roll-back-to-embedded --channel production --runtime-version 1.0.0')" "eas update roll back to embedded$s"
  t ask  "$(bash_cmd 'keytool -genkeypair -keystore upload.jks')" "keytool$s"
  t ask  "$(bash_cmd 'npm install @capacitor/camera')" "dependency add$s"
  t ask  "$(bash_cmd 'npm audit fix --force')" "npm audit fix$s"
  t ask  "$(bash_cmd 'pod update')" "pod update$s"
  t ask  "$(bash_cmd 'flutter pub add http')" "flutter pub add$s"
  t ask  "$(bash_cmd './gradlew wrapper --gradle-version 9.6.0')" "gradle wrapper upgrade$s"
  t none "$(bash_cmd 'flutter pub get')" "flutter pub get$s"
  t ask  "$(bash_cmd 'npx expo prebuild --clean')" "expo prebuild --clean$s"
  t ask  "$(bash_cmd 'npx cap spm-migration-assistant')" "cap spm migration$s"
  t ask  "$(bash_cmd 'npx cap build android --keystorepass x')" "keystore password on CLI$s"
  t ask  "$(bash_cmd 'xcodebuild -exportArchive -archivePath a.xcarchive -exportOptionsPlist e.plist')" "export archive$s"
  t ask  "$(bash_cmd 'xcodebuild archive -scheme App -allowProvisioningUpdates')" "provisioning updates$s"
  t ask  "$(bash_cmd 'swift package update')" "swift package update$s"
  t none "$(bash_cmd 'swift test')" "swift test$s"
  t ask  "$(bash_cmd './gradlew publishReleaseBundle')" "play publisher upload$s"
  t ask  "$(bash_cmd 'eas build -p ios --auto-submit')" "eas auto-submit$s"
  t none "$(bash_cmd './gradlew bundleRelease')" "local AAB build$s"
  t none "$(bash_cmd 'npm install')" "plain npm install$s"
  t none "$(bash_cmd 'npm ci && npm test')" "npm ci/test$s"
  t none "$(bash_cmd 'npx cap sync ios')" "cap sync$s"
  t none "$(bash_cmd 'git status && git diff --stat')" "read-only git$s"
  t none "$(bash_cmd 'xcodebuild -scheme App -sdk iphonesimulator build')" "simulator build$s"
  t ask  "$(write_to Write /p/android/key.properties)" "write key.properties$s"
  t ask  "$(write_to Write /p/certs/dist.p12)" "write .p12$s"
  t ask  "$(write_to Edit /p/.env.production)" "edit .env.production$s"
  t ask  "$(write_to Write /p/ios/App/GoogleService-Info.plist)" "write Firebase plist$s"
  t none "$(write_to Write /p/.env.example)" "write .env.example$s"
  t none "$(write_to Edit /p/src/App.tsx)" "edit source$s"
  t none '{"tool_name":"Read","tool_input":{"file_path":"/p/upload.jks"}}' "read is never guarded$s"
  t none 'garbage' "invalid input tolerated$s"
  t none '' "empty input tolerated$s"
done
finish

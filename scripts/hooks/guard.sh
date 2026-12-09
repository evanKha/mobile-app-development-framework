#!/usr/bin/env bash
# PreToolUse guard (ADR-0004). Reads the hook JSON on stdin.
# For high-risk actions it prints a PreToolUse decision of "ask" so the user must confirm.
# It never allows or denies on its own, and any internal error falls through to the
# normal permission flow (exit 0, no output). It must stay fast and dependency-free.
#
# Self-test: echo '{"tool_name":"Bash","tool_input":{"command":"git push"}}' | guard.sh
set -u

input="$(cat 2>/dev/null || true)"
[ -n "$input" ] || exit 0

# Extract a top-level-ish string field. jq when available, sed fallback otherwise.
get() {
  if [ -z "${MOBILE_FW_NO_JQ:-}" ] && command -v jq >/dev/null 2>&1; then
    printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null
  else
    # Fallback: first occurrence of "key":"value" (handles escaped quotes poorly, by design: best effort).
    printf '%s' "$input" | sed -nE "s/.*\"$2\"[[:space:]]*:[[:space:]]*\"(([^\"\\\\]|\\\\.)*)\".*/\\1/p" | head -n 1 | sed 's/\\"/"/g'
  fi
}

tool="$(get '.tool_name' tool_name)"
reason=""

case "$tool" in
  Bash)
    cmd="$(get '.tool_input.command' command)"
    # Normalise whitespace for matching.
    c=" $(printf '%s' "$cmd" | tr '\n\t' '  ' | tr -s ' ') "
    case "$c" in
      *" git push"*) reason="pushes to a remote (safety rule 5)" ;;
      *" git reset --hard"*|*" git clean -"*f*|*" git checkout -- ."*|*" git restore ."*) reason="discards local changes (safety rule 4)" ;;
      *" git branch -D"*|*" git tag -d"*|*" git filter-branch"*|*" git rebase"*) reason="rewrites or deletes git history/refs (safety rule 4)" ;;
      *" rm -rf"*|*" rm -fr"*|*" rm -r "*|*" rm -R "*) reason="recursive delete (safety rule 4)" ;;
      *"altool"*|*"iTMSTransporter"*|*"xcrun notarytool submit"*) reason="uploads a build to Apple (gate G7)" ;;
      *"fastlane"*deliver*|*"fastlane"*pilot*|*"fastlane"*upload_to_app_store*|*"fastlane"*upload_to_testflight*|*"fastlane"*supply*|*"fastlane"*upload_to_play_store*) reason="fastlane store upload/release action (gates G7/G8)" ;;
      *"eas submit"*|*"eas update"*) reason="EAS store submission or OTA update to users (gates G7/G8)" ;;
      *"fastlane"*match*) reason="fastlane match manages signing certificates/profiles (safety rule 2)" ;;
      *" keytool "*) reason="keystore operation (safety rule 2)" ;;
      *" security delete-"*|*" security import "*|*" security add-"*) reason="modifies the macOS keychain / signing identities (safety rule 2)" ;;
      *" npm publish"*|*" yarn publish"*|*" pnpm publish"*|*" pod trunk push"*|*" flutter pub publish"*|*" dart pub publish"*) reason="publishes a package (safety rule 5)" ;;
      *" gh release create"*|*" gh repo create"*|*" gh pr merge"*) reason="creates a release/repository or merges on GitHub (safety rule 5)" ;;
      *"firebase deploy"*|*"firebase appdistribution:distribute"*) reason="deploys or distributes to users (gate G8)" ;;
      *" npm audit fix"*|*" npm update"*|*" npm install "[!-]*|*" npm i "[!-]*|*" yarn add "*|*" pnpm add "*|*" npx expo install "[!-]*|*" yarn upgrade"*|*" yarn up "*|*" pnpm update"*|*" pnpm up "*|*" pod update"*|*" pod repo update"*|*" flutter pub upgrade"*|*" flutter pub add "*|*" flutter pub remove "*|*" dart pub add "*|*" dart pub remove "*|*" dart pub upgrade"*|*"gradlew wrapper"*|*" npx expo install --fix"*|*" npx cap migrate"*|*" npx @capacitor/cli migrate"*) reason="adds or upgrades dependencies (safety rule 6)" ;;
      *"expo prebuild"*--clean*) reason="regenerates and deletes the native ios/ and android/ folders (safety rule 4)" ;;
      *"cap spm-migration-assistant"*) reason="restructures the iOS project from CocoaPods to SPM (approved migration step, gate GM)" ;;
      *"--keystorepass"*|*"--keystorealiaspass"*) reason="passes a signing password on the command line (safety rule 2)" ;;
      *"-allowProvisioningUpdates"*) reason="lets Xcode create or change signing certificates and profiles (safety rule 2)" ;;
      *"xcodebuild"*"-exportArchive"*) reason="exports an archive; ExportOptions destination=upload sends it to Apple (gate G7)" ;;
      *" swift package update"*) reason="updates Swift package dependencies (safety rule 6)" ;;
      *"gradlew"*publish*Bundle*|*"gradlew"*publishApps*|*"gradlew"*promoteArtifact*|*"gradlew"*publishListing*) reason="gradle-play-publisher uploads or promotes on Google Play (gates G7/G8)" ;;
      *"eas build"*--auto-submit*) reason="EAS build with automatic store submission (gate G7)" ;;
      *"drop database"*|*"DROP DATABASE"*|*"DROP TABLE"*|*"drop table"*) reason="destructive database operation (safety rule 4)" ;;
    esac
    ;;
  Write|Edit|MultiEdit|NotebookEdit)
    path="$(get '.tool_input.file_path // .tool_input.notebook_path' file_path)"
    base="$(basename "$path" 2>/dev/null || printf '%s' "$path")"
    case "$base" in
      *.jks|*.keystore|*.p12|*.p8|*.pem|*.key|*.cer|*.mobileprovision|*.provisionprofile) reason="writes signing material or a private key (safety rule 2)" ;;
      key.properties|keystore.properties|signing.properties) reason="writes Android signing configuration (safety rule 2)" ;;
      .env.example|.env.sample|.env.template) ;;
      .env|.env.*) reason="writes an environment file that may hold secrets (never commit secrets)" ;;
      google-services.json|GoogleService-Info.plist) reason="writes Firebase app configuration (keys and project identifiers)" ;;
      ExportOptions.plist|Matchfile|Appfile) reason="writes iOS export/signing or store account configuration (safety rule 2)" ;;
    esac
    ;;
esac

[ -n "$reason" ] || exit 0

msg="Mobile framework guard: this action $reason. Confirm only if the user explicitly approved this specific action."
esc="$(printf '%s' "$msg" | sed 's/\\/\\\\/g; s/"/\\"/g')"
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$esc"
exit 0

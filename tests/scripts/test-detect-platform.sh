#!/usr/bin/env bash
# detect-platform.sh against the six fixtures, with and without jq.
. "$(cd "$(dirname "$0")/.." && pwd)/lib.sh"
D="$ROOT/scripts/detect-platform.sh"

check() { # fixture expected_platforms expected_mode
  local out; out="$("$D" --target "$FIXTURES/$1")"
  assert_eq "$(printf '%s\n' "$out" | sed -n 's/^platforms: //p')" "$2" "$1 platforms (${MOBILE_FW_NO_JQ:+no-}jq)"
  assert_eq "$(printf '%s\n' "$out" | sed -n 's/^mode_suggestion: //p')" "$3" "$1 mode (${MOBILE_FW_NO_JQ:+no-}jq)"
}
for nojq in "" 1; do
  export MOBILE_FW_NO_JQ="$nojq"
  check empty-greenfield none greenfield
  check capacitor-app capacitor brownfield
  check react-native-app react-native brownfield
  check flutter-app flutter brownfield
  check ios-native-app ios-native brownfield
  check android-native-app android-native brownfield
done
unset MOBILE_FW_NO_JQ

out="$("$D" --target "$FIXTURES/capacitor-app")"
assert_contains "$out" "capacitor_core: ^9.1.1" "capacitor version extracted"
assert_contains "$out" "ios-host-project: ios/App/App.xcodeproj" "capacitor iOS host recognised, not reported as native"
out="$("$D" --target "$FIXTURES/react-native-app")"
assert_contains "$out" "react_native: 0.88.0" "RN version from single-line JSON"
out="$("$D" --target "$FIXTURES/react-native-app" --format json)"
assert_contains "$out" '"platforms":["react-native"]' "json output"
if command -v jq >/dev/null 2>&1; then
  printf '%s' "$out" | jq -e . >/dev/null 2>&1 && ok "json output parses with jq" || nok "json output parses with jq"
fi
"$D" --target "$FIXTURES/does-not-exist" >/dev/null 2>&1 && nok "missing target rejected" || ok "missing target rejected"
finish

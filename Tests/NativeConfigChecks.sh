#!/bin/bash
set -eu
generated=ios-spike/NativeConfig.generated.swift
for path in .local/NativeConfig.json "$generated"; do
  git check-ignore -q "$path" || { echo "NativeConfig input and output must be ignored and untracked" >&2; exit 1; }
done
test -s "$generated" || { echo "Run python3 Scripts/GenerateNativeConfig.py before XcodeGen" >&2; exit 1; }
# Check identifiers only. Never emit configuration lines or values.
if grep -Eq 'capiPrivateKey|acpSalt' ios-spike/NativeConfig.swift "$generated"; then
  echo "Unused key material reintroduced in NativeConfig" >&2
  exit 1
fi
for field in capiAppKey capiHmacKey capiAesKey authorSecret; do
  if grep -Fq "$field" ios-spike/NativeConfig.swift; then exit 1; fi
  grep -Fq "static let $field: String =" "$generated"
  grep -Fq "NativeConfig.$field" ios-spike/RisingKeyAPI.swift
done

# Exercise shared widget logic in the existing native pre-build check.
test -s Shared/KeyPresenceAttributes.swift
test -s Tests/PresenceDisplayChecks.swift
python3 Tests/WidgetStateChecks.py
if [[ $(uname -s) == Darwin ]]; then
  cat Shared/KeyPresenceAttributes.swift Tests/PresenceDisplayChecks.swift | xcrun --sdk macosx swift -
fi

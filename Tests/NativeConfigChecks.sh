#!/bin/bash
set -eu
# Check identifiers only. Never emit configuration lines or values.
if grep -Eq 'capiPrivateKey|acpSalt' ios-spike/NativeConfig.swift; then
  echo "Unused key material reintroduced in NativeConfig" >&2
  exit 1
fi
for field in capiAppKey capiHmacKey capiAesKey authorSecret; do
  grep -Eq "static let $field[[:space:]]*=" ios-spike/NativeConfig.swift
  grep -Fq "NativeConfig.$field" ios-spike/RisingKeyAPI.swift
done

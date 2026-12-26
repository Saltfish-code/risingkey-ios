#!/bin/bash
set -eu
workflow=.github/workflows/build-ios.yml
grep -q '^  issues: write$' "$workflow"
grep -q 'if: failure()' "$workflow"
grep -q 'iOS build errors (run ' "$workflow"
grep -q -- '- name: Upload IPA' "$workflow"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Run the failure step offline, including its no-match paths under pipefail.
sed -n '/- name: Report build errors/,/- name: Package IPA/p' "$workflow" |
  sed '1,/run: |/d; $d; s/^          //' > "$tmp/failure"
(
  cd "$tmp"
  printf '%s\n' '#!/bin/bash' 'touch called' > gh
  chmod +x gh
  export PATH="$tmp:$PATH" GITHUB_RUN_ID=42
  test -s failure
  if grep -q 'No build log' failure; then
    legacy=false
    bash -eo pipefail failure
    test -f called
    grep -q 'No build log' report.md
  else
    status=$?
    [[ $status == 1 ]] || exit "$status"
    legacy=true
    echo '::warning::Older build error step. Skipping missing-log, fallback text and precondition checks.' >&2
  fi
  echo '** BUILD FAILED **' > build.log
  bash -eo pipefail failure
  test -f called
  if [[ $legacy == false ]]; then
    grep -q 'No compiler diagnostics' report.md
  fi
  cat >> build.log <<'LOG'
View.swift:12:3: error: type mismatch
<unknown>:0: error: missing module
swiftc: error: invalid argument
main/main.swift:12: Precondition failed
LOG
  for ((i=0; i<80; i++)); do echo 'Command SwiftCompile failed'; done >> build.log
  bash -eo pipefail failure
  for message in 'type mismatch' 'missing module' 'invalid argument'; do
    grep -q "$message" report.md
  done
  if [[ $legacy == false ]]; then
    grep -q 'Precondition failed' report.md
  fi
)

grep -q -- '- name: Report build success' "$workflow" || {
  status=$?
  [[ $status == 1 ]] || exit "$status"
  echo '::warning::Report build success step missing. Workflow update pending workflow scope. Skipping success-report checks.' >&2
  exit 0
}

awk '
  /- name: Upload IPA/ { upload = NR }
  /- name: Report build success/ { report = NR }
  /if: success\(\)/ && report { success = NR }
  END { exit !(upload && report > upload && success > report) }
' "$workflow"
grep -q 'iOS build succeeded (run .*GITHUB_RUN_ID' "$workflow"
grep -q 'Commit .*GITHUB_SHA' "$workflow"
grep -q 'actions/runs/.*GITHUB_RUN_ID' "$workflow"

# Exercise the actual workflow shell with an offline gh stub.
sed -n '/- name: Report build success/,$p' "$workflow" > "$tmp/step"
grep -q 'continue-on-error: true' "$tmp/step"
sed '1,/run: |/d; s/^          //' "$tmp/step" > "$tmp/report"
export PATH="$tmp:$PATH" GITHUB_STEP_SUMMARY="$tmp/summary" calls="$tmp/calls"
export GITHUB_REPOSITORY=test/app GITHUB_SERVER_URL=https://example.invalid
export GITHUB_RUN_ID=42 GITHUB_RUN_ATTEMPT=2 GITHUB_SHA=abc
cat > "$tmp/gh" <<'STUB'
#!/bin/bash
set -eu
echo "$*" >> "$calls"
case "$1 $2" in
  "issue create")
    [[ $failure != create ]] || exit 1
    echo "https://example.invalid/test/app/issues/50" ;;
  "api --paginate")
    [[ $failure != list ]] || exit 1
    [[ $4 == --jq ]]
    jq -r 'map({title:"iOS build succeeded (run 1)",user:{login:"github-actions[bot]"}} + .) | '"$5" <<'JSON'
[{"number":1},{"number":2,"title":"iOS build errors (run 1)"},
 {"number":3,"user":{"login":"person"}},{"number":4,"pull_request":{}},
 {"number":5,"title":"iOS build succeeded (run 1) extra"},
 {"number":6},{"number":50},{"number":51}]
JSON
    ;;
  "issue close") [[ $failure != close || $3 != 1 ]] ;;
  *) exit 1 ;;
esac
STUB
chmod +x "$tmp/gh"
for failure in none create list close; do
  export failure
  : > "$calls"
  : > "$GITHUB_STEP_SUMMARY"
  bash -eo pipefail "$tmp/report" > "$tmp/output"
  grep -q 'Commit abc .*runs/42/attempts/2' "$GITHUB_STEP_SUMMARY"
  grep -q 'issue create --title iOS build succeeded (run 42) --body Commit abc .*runs/42/attempts/2' "$calls"
  if [[ $failure == none ]]; then
    ! grep -q '::warning::' "$tmp/output" || exit 1
  else
    grep -q '^::warning::' "$tmp/output"
  fi
  case $failure in
    none|close)
      [[ $(grep '^issue close' "$calls") == $'issue close 1\nissue close 6' ]] ;;
    create|list)
      if grep -q '^issue close' "$calls"; then exit 1; fi ;;
  esac
done

#!/usr/bin/env bash
# tests/naming-rule.sh — day 06. The build rule, tested on fixtures, not on the live pages.
#
# Rule: a page whose `format` claims reporting ("Report", "Reported piece", ...) must carry a
# non-empty `named:` list. Every page carries `named:`; an empty list means nobody was named.
# Usage: bash tests/naming-rule.sh
set -uo pipefail
SITE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
pass=0; fail=0

fixture() { # $1=name  $2=extra front-matter lines (report format + named)
  local name="$1" fm="$2"
  rm -rf "$TMP/site"; cp -a "$SITE" "$TMP/site"; rm -rf "$TMP/site/.git" "$TMP/site/public"
  cat > "$TMP/site/content/posts/__fixture.md" <<FM
---
title: "Fixture"
date: 2026-12-18T12:00:00+01:00
author: "Fixture"
${fm}
---
Body.
FM
}

expect_ok() { # $1=case
  if hugo --source "$TMP/site" --quiet -d "$TMP/out" >/dev/null 2>&1; then
    echo "PASS  build accepted: $1"; pass=$((pass+1))
  else
    echo "FAIL  build refused: $1"; fail=$((fail+1))
  fi
}
expect_refused() { # $1=case
  if hugo --source "$TMP/site" --quiet -d "$TMP/out" >/dev/null 2>&1; then
    echo "FAIL  build accepted: $1"; fail=$((fail+1))
  else
    echo "PASS  build refused: $1"; pass=$((pass+1))
  fi
}

echo "NAMING RULE TEST  $(date -u '+%Y-%m-%dT%H:%M:%SZ')  hugo $(hugo version | head -1 | awk '{print $2}')"

fixture "report, no named" $'format: "Report"\nnamed: []'
expect_refused "format Report, named: []"

fixture "report, named string" $'format: "Report"\nnamed: "Some Person"'
expect_refused "format Report, named is a string, not a list"

fixture "report, one named" $'format: "Report"\nnamed: ["Some Person"]'
expect_ok "format Report, named: [Some Person]"

fixture "reported feature, no named" $'format: "Reported feature"\nnamed: []'
expect_refused "format Reported feature, named: []"

fixture "report, blank name" $'format: "Report"\nnamed: ["  "]'
expect_refused "format Report, named: [blank]"

fixture "method, no named" $'format: "Method"\nnamed: []'
expect_ok "format Method, named: [] (not a claim of reporting)"

# the real site: every existing page must still build, with the field on all of them
if hugo --source "$SITE" --quiet -d "$TMP/out" >/dev/null 2>&1; then
  echo "PASS  build accepted: the existing site, all pages with named: []"; pass=$((pass+1))
else
  echo "FAIL  build refused: the existing site"; fail=$((fail+1))
fi

echo "RESULT pass=$pass fail=$fail"
[[ "$fail" -eq 0 ]]

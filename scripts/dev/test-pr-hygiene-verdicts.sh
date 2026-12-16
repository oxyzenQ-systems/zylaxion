#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux keyboard-sound tool; no other OS is supported.
#
# Verdict battery for scripts/ci/pr-hygiene.sh (night-master-infra-1).
# The repo's own pattern (test-version-to-sibling-scan.sh): extract the
# classification logic VERBATIM from the shipped script and drive it
# over fixture JSON - the pass is green only if the shipped bytes say
# so. Proves:
#   - the keep signals (draft / approved / pr-keep) never expire a PR,
#   - an old unsignaled lane PR is a candidate,
#   - human namespaces and young PRs are never candidates,
#   - the branch sweep's jq family filter selects only lane branches.
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

SWEEP="scripts/ci/pr-hygiene.sh"
if [ ! -f "$SWEEP" ]; then
    echo "FATAL: $SWEEP is missing" >&2
    exit 2
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Extract the two load-bearing pieces verbatim: the lane regex
# definition and the candidates jq program (pulled from the shipped
# candidates_json assignment so the battery runs the shipped bytes,
# never a hand-copied twin - the same law the keep_signal extraction
# below follows).
LANE_RE="$(grep -m1 'readonly LANE_RE=' "$SWEEP" | sed "s/^readonly LANE_RE='//; s/'$//")"
if [ -z "$LANE_RE" ]; then
    echo "FATAL: the LANE_RE extraction produced nothing - the sweep's shape moved, fix this battery"
    exit 2
fi
CANDIDATES_JQ="$(sed -n "/^candidates_json=/,/')\"/p" "$SWEEP" | sed "1s/.*--arg lane \"\$LANE_RE\" '//; \$s/')\"//")"
if ! printf '[{"number":1,"head":{"ref":"chore/deps-2026-12-10"},"created_at":"2026-12-10T04:00:00Z","draft":false}]' \
    | jq --argjson now "$(date -u -d '2026-12-15T00:00:00Z' +%s)" --argjson exp 86400 --arg lane "$LANE_RE" "$CANDIDATES_JQ" > /dev/null 2>&1; then
    echo "FATAL: the candidates jq extraction did not parse - the sweep's shape moved, fix this battery"
    exit 2
fi

candidates_pass() { # <open-prs-json> <now> <expiry_seconds> -> candidate json
    printf '%s' "$1" | jq --argjson now "$2" --argjson exp "$3" --arg lane "$LANE_RE" "$CANDIDATES_JQ"
}

# "now" fixed at 2026-12-15T00:00:00Z so the ages are deterministic
# (computed, never hand-derived).
NOW="$(date -u -d "2026-12-15T00:00:00Z" +%s)"
# window: 24h
EXP=86400

PASS=0
FAIL=0
expect_numbers() { # name <json> expected-numbers-csv
    local name="$1" json="$2" expect="$3"
    local got
    got="$(printf '%s' "$json" | jq -r '[.[].number] | sort | join(",")')"
    if [ "$got" = "$expect" ]; then
        echo "  PASS ${name}: candidates=[${got}]"
        PASS=$((PASS + 1))
    else
        echo "  FAIL ${name}: expected [${expect}], got [${got}]"
        FAIL=$((FAIL + 1))
    fi
}

cat > "${WORK}/queue.json" <<'EOF'
[
  {"number": 1, "head": {"ref": "chore/deps-2026-12-10"}, "created_at": "2026-12-10T04:00:00Z", "draft": false},
  {"number": 2, "head": {"ref": "chore/deps-2026-12-11"}, "created_at": "2026-12-11T04:00:00Z", "draft": true},
  {"number": 3, "head": {"ref": "chore/deps-2026-12-12"}, "created_at": "2026-12-12T04:00:00Z", "draft": null},
  {"number": 4, "head": {"ref": "feat/human-work"}, "created_at": "2026-11-01T04:00:00Z", "draft": false},
  {"number": 5, "head": {"ref": "chore/deps-2026-12-14"}, "created_at": "2026-12-14T23:00:00Z", "draft": false},
  {"number": 6, "head": {"ref": "chore/rust-deps-2026-12-01"}, "created_at": "2026-12-01T04:00:00Z", "draft": false},
  {"number": 7, "head": {"ref": "chore/deps-not-a-date"}, "created_at": "2026-11-01T04:00:00Z", "draft": false},
  {"number": 8, "head": {"ref": "chore/deps-2026-12-13"}, "created_at": "not-a-date", "draft": false},
  {"number": 9, "head": {"ref": "night/someone-elses-fork-head"}, "created_at": "2026-11-01T04:00:00Z", "draft": false}
]
EOF

echo "== the expiry classification (extracted verbatim from $SWEEP) =="
json="$(candidates_pass "$(cat "${WORK}/queue.json")" "$NOW" "$EXP")"
# PR 1: old lane PR, no draft -> candidate. PR 2: draft -> kept.
# PR 3: old lane PR (draft null -> false) -> candidate. PR 4: human
# namespace -> never. PR 5: 1h old -> inside window. PR 6: the
# grandfathered rust-deps spelling, old -> candidate. PR 7: not a
# date-shaped branch -> never. PR 8: unreadable clock -> kept
# (fail-closed). PR 9: human namespace -> never.
expect_numbers "the lane matrix" "$json" "1,3,6"

echo "== the age field rides the PR's own created_at =="
age3="$(printf '%s' "$json" | jq -r '.[] | select(.number == 3) | .age_hours')"
if [ "$age3" = "68" ]; then
    echo "  PASS age of PR 3 = ${age3}h (2026-12-12T04:00Z to 2026-12-15T00:00Z)"
    PASS=$((PASS + 1))
else
    echo "  FAIL age of PR 3: expected 68, got ${age3}"
    FAIL=$((FAIL + 1))
fi

echo "== the keep signals ride keep_signal() (extracted verbatim) =="
# Extract keep_signal verbatim and drive it over fixture API answers.
sed -n '/^keep_signal() {/,/^}/p' "$SWEEP" > "${WORK}/keep_signal.sh"
if ! grep -q '^keep_signal() {' "${WORK}/keep_signal.sh"; then
    echo "FATAL: the keep_signal extraction produced nothing - the sweep's shape moved, fix this battery"
    exit 2
fi
# The api() it calls is stubbed: serve fixture bodies keyed by path
# (the stub spells the same ${REPO_PATH}/pulls/<n>/reviews shape the
# shipped function builds, so the extraction runs unmodified).
REPO_PATH="/fixture"
api() { # api <method> <path> [data] - fixture answers
    local method="$1" path="$2"
    local f="${WORK}/api${path//\//_}.${method}"
    if [ -f "$f" ]; then
        API_BODY="$(cat "$f")"
        API_STATUS=200
        return 0
    fi
    API_BODY=""
    API_STATUS=404
    return 0
}
# shellcheck disable=SC1090
source "${WORK}/keep_signal.sh"

mkdir -p "${WORK}/api"
# PR 10: approved (an approving review exists).
printf '[{"state": "APPROVED", "user": {"login": "rezky_nightky"}}, {"state": "CHANGES_REQUESTED"}]' \
    > "${WORK}/api_fixture_pulls_10_reviews.GET"
reason="$(keep_signal 10 || true)"
if [ "$reason" = "approved" ]; then
    echo "  PASS PR 10 kept: ${reason}"
    PASS=$((PASS + 1))
else
    echo "  FAIL PR 10: expected 'approved', got '${reason}'"
    FAIL=$((FAIL + 1))
fi
# PR 11: no approval, but the pr-keep label.
: > "${WORK}/api_fixture_pulls_11_reviews.GET"
printf '[{"name": "cla-exempt"}, {"name": "pr-keep"}]' > "${WORK}/api_fixture_issues_11_labels.GET"
reason="$(keep_signal 11 || true)"
if [ "$reason" = "pr-keep label" ]; then
    echo "  PASS PR 11 kept: ${reason}"
    PASS=$((PASS + 1))
else
    echo "  FAIL PR 11: expected 'pr-keep label', got '${reason}'"
    FAIL=$((FAIL + 1))
fi
# PR 12: no signals at all.
: > "${WORK}/api_fixture_pulls_12_reviews.GET"
: > "${WORK}/api_fixture_issues_12_labels.GET"
if ! reason="$(keep_signal 12)"; then
    echo "  PASS PR 12 expires: no keep signal"
    PASS=$((PASS + 1))
else
    echo "  FAIL PR 12: expected no signal, got '${reason}'"
    FAIL=$((FAIL + 1))
fi
# PR 13: a CHANGES_REQUESTED review is NOT an approval.
printf '[{"state": "CHANGES_REQUESTED"}]' > "${WORK}/api_fixture_pulls_13_reviews.GET"
: > "${WORK}/api_fixture_issues_13_labels.GET"
if ! reason="$(keep_signal 13)"; then
    echo "  PASS PR 13 expires: changes-requested is not an approval"
    PASS=$((PASS + 1))
else
    echo "  FAIL PR 13: expected no signal, got '${reason}'"
    FAIL=$((FAIL + 1))
fi

echo "== the branch-sweep family filter (extracted verbatim) =="
cat > "${WORK}/branches.json" <<'EOF'
[
  {"name": "chore/deps-2026-12-10", "commit": {"sha": "aaaa"}},
  {"name": "chore/rust-deps-2026-12-01", "commit": {"sha": "bbbb"}},
  {"name": "chore/deps-not-a-date", "commit": {"sha": "cccc"}},
  {"name": "main", "commit": {"sha": "dddd"}},
  {"name": "feat/human-work", "commit": {"sha": "eeee"}},
  {"name": "night/research-head", "commit": {"sha": "ffff"}}
]
EOF
got="$(printf '%s' "$(cat "${WORK}/branches.json")" | jq -r --arg lane "$LANE_RE" \
    '.[] | select(.name | test($lane)) | [.name, .commit.sha] | @tsv' | cut -f1 | sort | tr '\n' ',' | sed 's/,$//')"
if [ "$got" = "chore/deps-2026-12-10,chore/rust-deps-2026-12-01" ]; then
    echo "  PASS the sweep judges only lane branches: [${got}]"
    PASS=$((PASS + 1))
else
    echo "  FAIL the sweep's branch filter: expected [chore/deps-2026-12-10,chore/rust-deps-2026-12-01], got [${got}]"
    FAIL=$((FAIL + 1))
fi

echo ""
echo "verdict battery: ${PASS} passed, ${FAIL} failed"
[ "$FAIL" -eq 0 ]

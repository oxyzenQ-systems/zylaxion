#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux sound keyboard; no other OS is supported.
# =============================================================================
# VERSION-TO-.SH CHANGELOG PRE-FLIGHT TEST BATTERY (night-cleaning-7)
# =============================================================================
# The changelog lane of scripts/dev/version-to.sh under test: the
# ledger pre-flight (night-cleaning-7, the zyntralium law) is
# extracted VERBATIM from the shipped script at runtime — the battery
# runs the functions a bump will actually run, never a copy that can
# drift. The law under proof, first word to last: a bump writes the
# bare ledger line and NOTHING ELSE — the night-ledger-1 carry is
# retired, and the running notes under "## [Unreleased]" survive
# every splice byte-for-byte. Twelve fixtures:
#   F1  the real ledger shape — the line splices in, the running
#       body survives byte-verbatim, no version section appears
#   F2  idempotence — a re-run at the recorded version writes nothing
#   F3  the semver law — a bump below the ledger's top refuses
#       before any file moves
#   F4  --force — the deliberate release-line reset records
#   F5  a fresh ledger — the section is created above [Unreleased],
#       the running body untouched
#   F6  no anchors at all — warn, write nothing
#   F7  an ambiguous ledger (two [Released]) — refuse
#   F8  a stray version line outside the ledger — heals in place
#   F9  foreign content inside the ledger block — refuse
#   F10 the missing spacer — refuse
#   F11 a Released block stranded below [Unreleased] — relocates,
#       the running body untouched
#   F12 the ver_lt semver comparator — the precedence oracle
# Usage: ./scripts/dev/test-version-to-changelog.sh   (exit 0 = all green)
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${SCRIPT_DIR}"

# The shell brand palette (night-cafe-1), the same lane version-to.sh
# renders through — the extracted functions see the exact tiers a live
# bump sees.
# shellcheck disable=SC1091 source=scripts/lib/ux_palette.sh
. "${SCRIPT_DIR}/scripts/lib/ux_palette.sh"

SCRIPT="${SCRIPT_DIR}/scripts/dev/version-to.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT

# Extract the pre-flight functions verbatim from the shipped script —
# the block reader and the row reader the pre-flight calls ride along,
# and so do the comparator, the relocate heal and the history lane.
sed -n '/^ledger_block() {/,/^}/p;/^ledger_versions() {/,/^}/p;/^ver_lt() {/,/^}/p;/^ledger_relocate_released_block() {/,/^}/p;/^git_release_history() {/,/^}/p;/^ledger_preflight() {/,/^}/p' \
    "${SCRIPT}" > "${WORK}/funcs.sh"
if ! grep -q '^ledger_preflight() {' "${WORK}/funcs.sh"; then
    echo "FATAL: the function extraction from ${SCRIPT} produced nothing" >&2
    exit 2
fi

PASS=0
FAIL=0
ok() { PASS=$((PASS+1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; printf '    expected: %s\n    actual:   %s\n' "$2" "$3"; if [ -s "${WORK}/err.log" ]; then sed 's/^/    err: /' "${WORK}/err.log" | head -6; fi; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "$2" "$3"; fi; }

RUN_RC=0
run_bump() { # run_bump <fixture-file> <version> [force]
    local f="$1" ver="$2" force="${3:-}"
    cp "$f" "${WORK}/CHANGELOG.md"
    cp "${WORK}/CHANGELOG.md" "${WORK}/before.md"
    # FORCE always rides the environment: the shipped script's arg
    # parse always defines it, and the battery's set -u must never
    # meet a reader's unbound variable.
    (cd "${WORK}" \
        && export FORCE="${force}" \
        && . ./funcs.sh \
        && ledger_preflight "${ver}") >"${WORK}/out.log" 2>"${WORK}/err.log"
    RUN_RC=$?
}

# zone probes through the extracted block reader — the assertions
# read the ledger exactly the way the code under test does (zero
# drift between the probe and the law).
zone_count() { # zone_count <exact-line>
    (cd "${WORK}" && . ./funcs.sh && ledger_block | grep -cxF "$1") 2>/dev/null
}
file_count() { # file_count <exact-line>
    grep -cxF "$1" "${WORK}/CHANGELOG.md" 2>/dev/null || true
}
body_of() { # body_of <file> — the running section's body, blank frame trimmed
    awk '/^## \[Unreleased\]$/{f=1;next} f&&/^## /{exit} f{print}' "$1" |
        awk 'NF && !s { s = NR } NF { e = NR } { l[NR] = $0 } END { for (i = s; i <= e; i++) print l[i] }'
}
unchanged() { cmp -s "${WORK}/before.md" "${WORK}/CHANGELOG.md"; }
released_above_unreleased() {
    awk '/^## \[Released\]$/{r=NR} /^## \[Unreleased\]$/{u=NR} END{print (r<u)?1:0}' "${WORK}/CHANGELOG.md"
}

# F1 rides the real ledger as it stands — the shape a bump actually
# meets. The running body rides the fixture verbatim: under the
# no-carry law the body is never drained, so the live section always
# carries the cycle's real notes for the byte-verbatim proof.
if ! grep -q '^## \[Released\]$' "${SCRIPT_DIR}/CHANGELOG.md" || ! grep -q '^## \[Unreleased\]$' "${SCRIPT_DIR}/CHANGELOG.md"; then
    echo "FATAL: the live CHANGELOG.md lacks its [Released]/[Unreleased] anchors — the F1 fixture cannot ride it" >&2
    exit 2
fi
cp "${SCRIPT_DIR}/CHANGELOG.md" "${WORK}/f1"
body_of "${WORK}/f1" > "${WORK}/f1.body.expected"
if [ ! -s "${WORK}/f1.body.expected" ]; then
    echo "FATAL: the live [Unreleased] body is empty — the anti-carry proof needs a real body to survive the splice" >&2
    exit 2
fi

echo "F1: real shape - the line splices in, the body survives, no section appears"
run_bump "${WORK}/f1" "99.0.0"
check "F1 pre-flight rc" "0" "${RUN_RC}"
check "F1 line in ledger once" "1" "$(zone_count "v99.0.0")"
check "F1 no version section written" "0" "$(grep -c '^## \[v99\.0\.0\]' "${WORK}/CHANGELOG.md" || true)"
body_of "${WORK}/CHANGELOG.md" > "${WORK}/f1.body.actual"
if cmp -s "${WORK}/f1.body.expected" "${WORK}/f1.body.actual"; then ok "F1 running body byte-verbatim"; else bad "F1 running body byte-verbatim" "byte-identical" "drifted"; fi
check "F1 Released above Unreleased" "1" "$(released_above_unreleased)"
cp "${WORK}/CHANGELOG.md" "${WORK}/f1.result"

echo "F2: idempotence - a re-run at the recorded version writes nothing"
run_bump "${WORK}/f1.result" "99.0.0"
check "F2 pre-flight rc" "0" "${RUN_RC}"
if unchanged; then ok "F2 no change"; else bad "F2 no change" "identical" "changed"; fi

echo "F3: the semver law - a bump below the ledger's top refuses before any file moves"
run_bump "${WORK}/f1.result" "88.0.0"
check "F3 refusal rc" "1" "${RUN_RC}"
if unchanged; then ok "F3 file untouched"; else bad "F3 file untouched" "identical" "changed"; fi

echo "F4: --force - the deliberate release-line reset records"
run_bump "${WORK}/f1.result" "88.0.0" "true"
check "F4 pre-flight rc" "0" "${RUN_RC}"
check "F4 reset line in ledger once" "1" "$(zone_count "v88.0.0")"
body_of "${WORK}/CHANGELOG.md" > "${WORK}/f4.body.actual"
if cmp -s "${WORK}/f1.body.expected" "${WORK}/f4.body.actual"; then ok "F4 running body byte-verbatim"; else bad "F4 running body byte-verbatim" "byte-identical" "drifted"; fi

echo "F5: fresh ledger - the section is created above [Unreleased], the body untouched"
printf '# Changelog\n\n## [Unreleased]\n\n### Added\n\n- fresh cycle note that must survive\n' > "${WORK}/f5"
run_bump "${WORK}/f5" "81.0.0"
check "F5 pre-flight rc" "0" "${RUN_RC}"
check "F5 line in ledger once" "1" "$(zone_count "v81.0.0")"
check "F5 Released above Unreleased" "1" "$(released_above_unreleased)"
check "F5 note preserved" "1" "$(grep -c 'fresh cycle note that must survive' "${WORK}/CHANGELOG.md" || true)"

echo "F6: no anchors at all - warn, write nothing"
printf '# Changelog\n\nJust prose.\n' > "${WORK}/f6"
run_bump "${WORK}/f6" "99.0.0"
check "F6 pre-flight rc" "0" "${RUN_RC}"
if unchanged; then ok "F6 untouched"; else bad "F6 untouched" "identical" "changed"; fi

echo "F7: ambiguous ledger (two [Released]) - refuse"
printf '# Changelog\n\n## [Released]\n\nv80.1.0\n\n## [Unreleased]\n\n- note\n\n## [Released]\n\nv80.0.1\n' > "${WORK}/f7"
run_bump "${WORK}/f7" "80.2.0"
check "F7 refusal rc" "1" "${RUN_RC}"
if unchanged; then ok "F7 untouched"; else bad "F7 untouched" "identical" "changed"; fi

echo "F8: a stray version line outside the ledger - heals in place"
printf '# Changelog\n\n## [Released]\n\nv80.8.0\n\n## [v80.0.2] — 2026-10-31\n\n### Fixed\n\nv97.0.0\n\n## [Unreleased]\n\n- running note\n' > "${WORK}/f8"
run_bump "${WORK}/f8" "97.0.0"
check "F8 pre-flight rc" "0" "${RUN_RC}"
check "F8 line in ledger once" "1" "$(zone_count "v97.0.0")"
check "F8 line nowhere else" "1" "$(file_count "v97.0.0")"
check "F8 host section intact" "1" "$(grep -c '^## \[v80.0.2\] — 2026-10-31$' "${WORK}/CHANGELOG.md" || true)"

echo "F9: foreign content inside the ledger block - refuse"
printf '# Changelog\n\n## [Released]\n\nv80.8.0\nthis line is junk\n\n## [Unreleased]\n\n- note\n' > "${WORK}/f9"
run_bump "${WORK}/f9" "80.9.0"
check "F9 refusal rc" "1" "${RUN_RC}"
if unchanged; then ok "F9 untouched"; else bad "F9 untouched" "identical" "changed"; fi

echo "F10: the missing spacer under [Released] - refuse"
printf '# Changelog\n\n## [Released]\nv80.8.0\n\n## [Unreleased]\n\n- note\n' > "${WORK}/f10"
run_bump "${WORK}/f10" "80.9.0"
check "F10 refusal rc" "1" "${RUN_RC}"
if unchanged; then ok "F10 untouched"; else bad "F10 untouched" "identical" "changed"; fi

echo "F11: a Released block stranded below [Unreleased] - relocates, the body untouched"
printf '# Changelog\n\n## [Unreleased]\n\n### Added\n\n- a running note that must survive the relocation\n\n## [Released]\n\nv80.8.0\n' > "${WORK}/f11"
run_bump "${WORK}/f11" "80.9.0"
check "F11 pre-flight rc" "0" "${RUN_RC}"
check "F11 line in ledger once" "1" "$(zone_count "v80.9.0")"
check "F11 Released above Unreleased" "1" "$(released_above_unreleased)"
check "F11 note preserved" "1" "$(grep -c 'a running note that must survive the relocation' "${WORK}/CHANGELOG.md" || true)"

echo "F12: the ver_lt semver comparator - the precedence oracle"
vlt() { (cd "${WORK}" && . ./funcs.sh && ver_lt "$1" "$2" && echo true || echo false); }
check "F12 promotion: 1.0.0-rc.3 < 1.0.0" "true" "$(vlt 1.0.0-rc.3 1.0.0)"
check "F12 prerelease order: 1.0.0-rc.2 < 1.0.0-rc.3" "true" "$(vlt 1.0.0-rc.2 1.0.0-rc.3)"
check "F12 prerelease order (reverse)" "false" "$(vlt 1.0.0-rc.3 1.0.0-rc.2)"
check "F12 equal is not less" "false" "$(vlt 1.0.0 1.0.0)"
check "F12 longer identifier list first: 1.0.0-alpha < 1.0.0-alpha.1" "true" "$(vlt 1.0.0-alpha 1.0.0-alpha.1)"
check "F12 numeric < alphanumeric: 1.0.0-2 < 1.0.0-rc" "true" "$(vlt 1.0.0-2 1.0.0-rc)"
check "F12 numeric core compare: 2.0.0 < 10.0.0" "true" "$(vlt 2.0.0 10.0.0)"

echo ""
echo "RESULT: ${PASS} passed, ${FAIL} failed"
[ "${FAIL}" -eq 0 ]

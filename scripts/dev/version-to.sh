#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux sound keyboard; no other OS is supported.
# =============================================================================
# ZYLAXION VERSION MANAGER
# =============================================================================
# Centralized version management — update ALL files from a single command.
#
# Usage:
#   ./scripts/dev/version-to.sh v11.0.1          # Update to v11.0.1
#   ./scripts/dev/version-to.sh v11.1.0 --commit # Update and auto-commit
#   ./scripts/dev/version-to.sh v11.0.1 --force  # Record a deliberate
#                                                # release-line reset
#   ./scripts/dev/version-to.sh                  # Show current version
#
# Single source of truth: the root Cargo.toml [package] version
# (night-improve-21: one package, the oQs-ZADC unification).
# Files updated:
#   Cargo.toml                     (the source of truth itself)
#   Cargo.lock                     (every workspace member entry, cargo-synced)
#   CHANGELOG.md                   (night-improve-9: the release ledger line)
#   any sibling Cargo.toml that carries its OWN version line
#                                  (night-improve-9: the zelynic ebpf lane,
#                                  generalized — sibling_scan() honors every
#                                  such manifest the find turns up; today
#                                  that is ebpf/, fuzz/, proofs/, and
#                                  scripts/audit/harness/, all carrying
#                                  their own version = line, all mirrored
#                                  on every bump. night-cafe-mclaren-1:
#                                  the find turns up LANE manifests only —
#                                  any /target/, /vendor/ or /.git/ path
#                                  segment is excluded wherever it sits,
#                                  so cargo-package extractions and
#                                  vendored upstream manifests are never
#                                  rewritten as if they were lanes)
# Files auto-derived: scripts/build.sh (reads from Cargo.toml), the binary
# (env!("CARGO_PKG_VERSION")). README.md is probed for a version surface and
# reported honestly either way (the zelynic NIGHT-hunt-32 rule: never claim a
# rewrite that did not happen — since night-dinner-7 the README carries the
# self-resolving download lanes and zero hardcoded versions, so the probe's
# honest no-surface verdict is the expected steady state here).
# The prebuilt lane rides the bump (night-dinner-8, the zelynic
# NIGHT-improve-70 shape): the ebpf crate's version is part of the tree
# ebpf-prebuilt/manifest.toml pins, so THIS script's own sibling rewrite
# stales the lane by construction — and when it does, the refresh runs in
# the same invocation: the validated root build (cargo
# pro-linux-amd64-gnu --locked, whose build.rs drives the prerequisite
# preflight, the nested nightly cross-compile and the structural ELF
# validation), then the one-writer regenerate, then the parity gate as the
# fail-closed verdict. One command leaves a committable tree; a refresh
# that cannot complete fails closed with the bootstrap recipe. A lane
# already stale BEFORE the bump keeps the honest manual verdict: this
# script auto-refreshes only the churn it created, never a WIP it found.
# The changelog ledger (night-improve-9, the zelynic NIGHT-improve-76
# shape, returned whole to the reference by night-cleaning-7): a bump is a
# release event — the ledger records it the same way the Cargo files do:
# the owner's shape, a "## [Released]" heading with the bare version line
# under it, newest first, pre-release and stable alike, above
# "## [Unreleased]". NOTHING ELSE MOVES: the running notes under
# "## [Unreleased]" stay exactly where they sit — the night-ledger-1
# carry that relocated them into a "## [vX.Y.Z] — date" section is
# retired (the owner's verdict on its v80.8.2 dry run: "wrong dumped
# garbage", 134 lines a one-line bump should never write; the zyntralium
# reference never carried). The ledger work runs as a PRE-FLIGHT before
# any file mutates, under the reference's four laws (NIGHT-bump-1):
#   1. Shape law: exactly one "## [Released]" and one "## [Unreleased]"
#      heading, Released FIRST, the owner's pure shape (blank spacers +
#      bare version lines) inside the ledger's own block. The block ends
#      at the next "## " heading — the zone adaptation this changelog
#      needs: it carries hand-authored version sections BELOW the ledger
#      (the night-cleaning-6 retrofit), and the pure-shape law scopes to
#      the block the bump writes, never to the history zones it must not
#      read as ledger. The two repairable shapes heal in place, loudly:
#      a Released block sitting below Unreleased relocates above it; a
#      version line stranded outside the ledger is deleted and
#      re-spliced. Foreign content inside the block refuses — a ledger
#      this script did not create is not one it rewrites.
#   2. Semver law: a bump that is NOT a step up from the ledger's top
#      refuses (the stale-tree downgrade) unless --force records the
#      deliberate release-line reset, named as such in the output.
#      "Step up" is SemVer 2.0.0 section 11 precedence, hand-rolled in
#      ver_lt (the zyntralium comparator, ported verbatim: a pre-release
#      PROMOTES to its own release while any lower core, lower patch, or
#      earlier pre-release identifier refuses — the GNU sort -V class
#      that orders a release before its own pre-release). The gate runs
#      BEFORE the already-recorded early exit: a version line that
#      already sits in the ledger refuses exactly like a fresh one when
#      it sorts below the top.
#   3. Verification law: after any splice the file is re-parsed and the
#      version line must sit inside the ledger block exactly once with
#      Released above Unreleased — any other outcome restores the backup
#      and fails the run. A write this script cannot verify is a write it
#      does not keep.
#   4. History law: after a verified write the release's git history
#      prints — the commits since the previous release commit — so the
#      ledger line's association with the work it releases is verifiable
#      in the same breath (this repo's release commits ride the
#      "release vX" house shape; the reference's "release: vX" spelling
#      rides the same probe).
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${SCRIPT_DIR}"

# Colors — the shell brand palette (night-cafe-1): the RED/GREEN/
# YELLOW/NC usage sites map onto the tiers inside the palette — the
# same bytes the CLI renders, plain text when piped. The palette is
# in-repo (scripts/lib/): SCRIPT_DIR is the repo ROOT here (../..),
# so the sibling `../lib` form — the zelynic dev-script shape, where
# SCRIPT_DIR is the scripts/ dir — resolves OUTSIDE this checkout and
# breaks any layout without a sibling lib/ (the freeze-lts lesson).
# shellcheck disable=SC1091 source=scripts/lib/ux_palette.sh
. "${SCRIPT_DIR}/scripts/lib/ux_palette.sh"

# Read current version from the root Cargo.toml (the package version).
current_version() {
    grep -m1 '^version = ' Cargo.toml | sed 's/.*"\(.*\)".*/\1/'
}

# Scan non-root manifests that carry their OWN version line. A
# workspace-inherit member (version.workspace = true) has none and is
# correctly absent here — its version moves with the root automatically.
# night-cafe-mclaren-1: discovery is the adaptive core of the bump —
# any manifest the repo authors, anywhere in the tree, rides every
# bump without this script ever naming it. But not every Cargo.toml a
# find turns up is a lane the repo authors. Two manifest classes are
# GENERATED or THIRD-PARTY, and rewriting them corrupts the tree:
#   - build artifacts: cargo package extracts target/package/<crate>/
#     with its own manifest (and a Cargo.toml.orig beside it), at any
#     depth — the root ./target/ exclusion never covered a nested
#     lane's target/, and a packaged lane planted a manifest the scan
#     would force-rewrite to the release version;
#   - vendored dependencies: vendor/<crate>/Cargo.toml pins the
#     upstream version behind .cargo-checksum.json — a rewrite ships
#     a checksum failure, not a lane.
# The exclusion is a path-SEGMENT law (any /target/, /vendor/ or
# /.git/ component, wherever it sits), not a root-prefix law: it
# holds for every lane the repo authors, so the scan stays adaptive
# and the generated trees stay invisible.
sibling_scan() {
    find . -name Cargo.toml -not -path '*/target/*' \
        -not -path '*/vendor/*' -not -path '*/.git/*' \
        -not -path './Cargo.toml' -print0 |
        while IFS= read -r -d '' f; do
            if grep -q '^version = ' "$f"; then
                local n v
                n="$(grep -m1 '^name = ' "$f" | sed 's/.*"\(.*\)".*/\1/')"
                v="$(grep -m1 '^version = ' "$f" | sed 's/.*"\(.*\)".*/\1/')"
                printf '%s\t%s\t%s\n' "$f" "$n" "$v"
            fi
        done
}

# Validate semver format (pre-release labels allowed: v11.1.0-rc.1 is
# the owner's shape; the old vMAJOR.MINOR.PATCH-only regex would have
# rejected the family's own beta/rc convention).
validate_version() {
    local ver="$1"
    if ! echo "${ver}" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.]+)?$'; then
        echo -e "${RED}Error: Invalid version '${ver}'. Expected format: X.Y.Z or X.Y.Z-label${NC}" >&2
        exit 1
    fi
}

# ── The changelog ledger lane (night-cleaning-7, the zyntralium law) ────────
# A bump writes the bare ledger line and NOTHING else; the pre-flight
# below runs before any file mutates. The block law: the ledger's own
# block runs from the "## [Released]" heading down to the next "## "
# heading (the zone adaptation for this changelog's hand-authored
# version sections below the ledger).

# The ledger's own block: heading excluded, everything down to the
# next "## " heading included (the spacer, the bare version lines, the
# trailing blank). Every inside/stray/purity verdict below reads this
# block, never the whole Released-to-Unreleased span — the sections
# between them are history zones the ledger laws must not read.
ledger_block() {
    awk '/^## \[Released\]$/{f=1;next} f&&/^## /{exit} f{print}' CHANGELOG.md
}

# The ledger block's bare version lines, in file order (NIGHT-bump-1:
# the ledger is parsed, never assumed).
ledger_versions() {
    ledger_block | awk '/^v[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.]+)?$/{print}'
}

# ver_lt A B — true when A < B in SemVer 2.0.0 precedence (A < B).
# The comparator is hand-rolled on purpose (the zyntralium law, ported
# verbatim): the old `sort -V` one-liner ordered a shorter string
# before its own extensions, so the FINAL release v80.5.0 sorted
# BEFORE its own pre-release v80.5.0-rc.3 and the legitimate
# promotion read as a stale-tree downgrade. SemVer section 11 is the
# law instead:
#   - major/minor/patch compare numerically (leading zeros tolerated
#     via the 10# base);
#   - at a tied core, a pre-release sorts BEFORE the release it
#     belongs to (1.0.0-rc.3 < 1.0.0) — the promotion case;
#   - pre-release identifiers compare numerically when numeric,
#     lexically when not, numeric < alphanumeric, and the longer
#     identifier list sorts first when every preceding pair ties
#     (1.0.0-alpha < 1.0.0-alpha.1).
# Both inputs are validate_version-shaped X.Y.Z[-label]; a leading v
# is tolerated defensively.
ver_lt() {
    local a="${1#v}" b="${2#v}"
    local acore bcore apre bpre
    acore="${a}"
    bcore="${b}"
    apre=""
    bpre=""
    [[ "${acore}" == *-* ]] && {
        apre="${acore#*-}"
        acore="${acore%%-*}"
    }
    [[ "${bcore}" == *-* ]] && {
        bpre="${bcore#*-}"
        bcore="${bcore%%-*}"
    }
    local -a A B
    IFS=. read -r -a A <<<"${acore}"
    IFS=. read -r -a B <<<"${bcore}"
    local i
    for i in 0 1 2; do
        if ((10#${A[i]:-0} < 10#${B[i]:-0})); then return 0; fi
        if ((10#${A[i]:-0} > 10#${B[i]:-0})); then return 1; fi
    done
    # Tied core: a pre-release sorts BEFORE the release it belongs to —
    # the exact case sort -V got backwards.
    if [ -z "${apre}" ] && [ -z "${bpre}" ]; then return 1; fi
    if [ -n "${apre}" ] && [ -z "${bpre}" ]; then return 0; fi
    if [ -z "${apre}" ] && [ -n "${bpre}" ]; then return 1; fi
    # Both pre-release: compare the dot-separated identifiers one past
    # the other; the loop always terminates — an exhausted side returns
    # inside the first three branches.
    local -a PA PB
    IFS=. read -r -a PA <<<"${apre}"
    IFS=. read -r -a PB <<<"${bpre}"
    local na nb
    local idx=0
    while :; do
        na="${PA[idx]:-}"
        nb="${PB[idx]:-}"
        if [ -z "${na}" ] && [ -z "${nb}" ]; then return 1; fi
        if [ -z "${na}" ]; then return 0; fi
        if [ -z "${nb}" ]; then return 1; fi
        if [[ "${na}" =~ ^[0-9]+$ && "${nb}" =~ ^[0-9]+$ ]]; then
            if ((10#${na} < 10#${nb})); then return 0; fi
            if ((10#${na} > 10#${nb})); then return 1; fi
        elif [[ "${na}" =~ ^[0-9]+$ ]]; then
            return 0
        elif [[ "${nb}" =~ ^[0-9]+$ ]]; then
            return 1
        else
            if [[ "${na}" < "${nb}" ]]; then return 0; fi
            if [[ "${na}" > "${nb}" ]]; then return 1; fi
        fi
        idx=$((idx + 1))
    done
}

# Relocate a ## [Released] block that sits BELOW ## [Unreleased]
# (NIGHT-bump-1 law 1, the shape the owner hit on the v80.0.x line):
# only the owner's pure shape relocates — heading, blank spacers,
# bare version lines, nothing else. The block moves above Unreleased
# and the result is re-verified; anything less honest refuses.
ledger_relocate_released_block() {
    local rline="$1" block bad tmp rest
    block="$(sed -n "${rline},\$p" CHANGELOG.md)"
    bad="$(printf '%s\n' "${block}" | grep -vE '^(## \[Released\]|v[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.]+)?)$' | head -3 || true)"
    if [ -n "${bad}" ]; then
        echo -e "${RED}FAIL:${NC} CHANGELOG.md      → ## [Released] sits below ## [Unreleased] AND carries foreign content:" >&2
        printf '%s\n' "${bad}" >&2
        echo -e "  a ledger this script did not create is not one it rewrites — repair the shape by hand, then re-run." >&2
        exit 1
    fi
    rest="$(sed -n "1,$((rline - 1))p" CHANGELOG.md)"
    tmp="$(mktemp)"
    awk -v blk="${block}" '
        /^## \[Unreleased\]$/ && !done {
            printf "%s\n\n", blk
            done = 1
        }
        { print }
    ' <<<"${rest}" >"${tmp}"
    mv "${tmp}" CHANGELOG.md
    local rnew uline
    rnew="$(grep -n '^## \[Released\]$' CHANGELOG.md | cut -d: -f1)"
    uline="$(grep -n '^## \[Unreleased\]$' CHANGELOG.md | cut -d: -f1)"
    if [ "${rnew}" -gt "${uline}" ]; then
        echo -e "${RED}FAIL:${NC} CHANGELOG.md      → the relocation did not verify (## [Released] still below ## [Unreleased]) — the file was left as found." >&2
        exit 1
    fi
    LEDGER_MUTATED=true
    echo -e "  ${GREEN}OK${NC} CHANGELOG.md        → ## [Released] relocated above ## [Unreleased] (the owner shape restored)"
}

# The release's git history (NIGHT-bump-1 law 4): the commits since
# the previous release commit, printed at bump time — the association
# between the ledger line and the work it releases is verifiable in
# the same breath, not by manual git archaeology afterwards. This
# repo's release commits ride the "release vX" house shape; the
# bracket also accepts the reference's "release: vX" spelling.
git_release_history() {
    local ver="$1" prev prev_esc rel_commit count
    prev="$(ledger_versions | sed -n '2p')"
    if [ -z "${prev}" ]; then
        echo -e "  ${YELLOW}!${NC} release history     → no previous release line under ## [Released] — nothing to diff against"
        return 0
    fi
    prev_esc="${prev//./\\.}"
    rel_commit="$(git log -E --grep "^release[ :]${prev_esc}( |$)" --format=%H -n 1 2>/dev/null || true)"
    if [ -z "${rel_commit}" ]; then
        echo -e "  ${YELLOW}!${NC} release history     → no 'release ${prev}' commit found in git history — showing the last 10 commits instead:"
        git log --oneline -10 2>/dev/null | sed 's/^/    /' || true
        return 0
    fi
    count="$(git log --oneline "${rel_commit}..HEAD" 2>/dev/null | wc -l)"
    echo -e "  ${GREEN}OK${NC} release history     → ${count} commit(s) since ${prev} (${rel_commit:0:8}):"
    git log --oneline "${rel_commit}..HEAD" 2>/dev/null | head -15 | sed 's/^/    /' || true
    if [ "${count}" -gt 15 ]; then
        echo -e "    ... and $((count - 15)) more"
    fi
    return 0
}

# The whole ledger work, run as a PRE-FLIGHT before any file is
# mutated (NIGHT-bump-1): shape checks, the two healable repairs, the
# semver gate, the verified splice, and the history summary. The
# already-recorded case returns early — idempotent re-runs heal the
# shape and exit before anything mutates. The running notes under
# "## [Unreleased]" are NEVER touched (night-cleaning-7: the carry is
# retired; the block laws read the ledger's own block only).
ledger_preflight() {
    local ver="v$1"
    if [ ! -f CHANGELOG.md ]; then
        echo -e "  ${YELLOW}!${NC} CHANGELOG.md        → file absent, nothing to write"
        return 0
    fi

    # Law 1a: exactly one of each heading. More than one is a shape this
    # script cannot parse and will not edit.
    local rcount ucount
    rcount="$(grep -c '^## \[Released\]$' CHANGELOG.md || true)"
    ucount="$(grep -c '^## \[Unreleased\]$' CHANGELOG.md || true)"
    if [ "${rcount}" -gt 1 ] || [ "${ucount}" -gt 1 ]; then
        echo -e "${RED}FAIL:${NC} CHANGELOG.md      → ${rcount} '## [Released]' heading(s) and ${ucount} '## [Unreleased]' heading(s); expected exactly one of each. Repair the headings by hand, then re-run." >&2
        exit 1
    fi

    # Law 1b: Released must PRECEDE Unreleased. The pure-block shape
    # below-Unreleased relocates; anything richer refuses.
    if [ "${rcount}" -eq 1 ] && [ "${ucount}" -eq 1 ]; then
        local rline uline
        rline="$(grep -n '^## \[Released\]$' CHANGELOG.md | cut -d: -f1)"
        uline="$(grep -n '^## \[Unreleased\]$' CHANGELOG.md | cut -d: -f1)"
        if [ "${rline}" -gt "${uline}" ]; then
            ledger_relocate_released_block "${rline}"
        fi
    fi

    # Law 1c: the owner's pure shape inside the ledger's own block —
    # blank spacers and bare version lines, nothing else. The block
    # ends at the next "## " heading (the zone adaptation: the
    # hand-authored version sections below the ledger are history,
    # never ledger content).
    if [ "${rcount}" -eq 1 ]; then
        local junk
        junk="$(ledger_block | awk '!/^v[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.]+)?$/ && !/^$/ { print; c++; if (c == 3) exit }')"
        if [ -n "${junk}" ]; then
            echo -e "${RED}FAIL:${NC} CHANGELOG.md      → foreign content inside the ## [Released] block (the owner's shape is blank spacers + bare version lines):" >&2
            printf '%s\n' "${junk}" >&2
            echo -e "  a ledger this script did not create is not one it rewrites — repair the shape by hand, then re-run." >&2
            exit 1
        fi
        # The spacer law: one blank line under the heading, the shape
        # this script's own splice relies on. Its absence is hand-edit
        # drift — refused, never guessed around.
        if [ -n "$(sed -n '/^## \[Released\]$/{n;p;}' CHANGELOG.md)" ]; then
            echo -e "${RED}FAIL:${NC} CHANGELOG.md      → the blank spacer under ## [Released] is gone (the owner shape is heading, blank line, version lines). Restore the blank line, then re-run." >&2
            exit 1
        fi
    fi

    # Law 2: the semver gate — a bump below the ledger's top is the
    # stale-tree downgrade; --force records a deliberate line reset.
    # The gate runs ALWAYS: an already-recorded version used to skip
    # it entirely through the early-exit path below, and the probe
    # proved the hole live — "v80.5.0-rc.2" against a v80.5.0 tree
    # said "already recorded" and then DOWNGRADED every manifest. A
    # true re-run at the ledger's top still passes (equal is not a
    # step down); only a line below the top refuses — recorded or not.
    local top
    top="$(ledger_versions | head -1)"
    if [ -n "${top}" ] && ver_lt "${ver}" "${top}" && [ "${FORCE}" != true ]; then
        echo -e "${RED}FAIL:${NC} ${ver} is not a step up from the ledger's top (${top}) — a stale-tree downgrade, refused. A deliberate release-line reset is recorded with: ./scripts/dev/version-to.sh ${ver#v} --force" >&2
        exit 1
    fi
    if [ -n "${top}" ] && ver_lt "${ver}" "${top}" && [ "${FORCE}" = true ]; then
        echo -e "  ${YELLOW}!${NC} CHANGELOG.md        → release-line reset recorded (--force): ${ver} takes the ledger's top position while sorting below ${top}"
    fi

    # The version line never repeats — and a line stranded OUTSIDE the
    # ledger block (the owner's broken state) heals in place: delete
    # the strays now, the splice below writes the line where it
    # belongs.
    local total inside
    total="$(grep -cxF "${ver}" CHANGELOG.md || true)"
    inside="$(ledger_block | grep -cxF "${ver}" || true)"
    if [ "${total}" -gt 0 ] && [ "${inside}" -eq "${total}" ]; then
        echo -e "  ${GREEN}OK${NC} CHANGELOG.md        → ${ver} already recorded in ## [Released]"
        return 0
    fi
    if [ "${total}" -gt 0 ]; then
        local tmp
        tmp="$(mktemp)"
        grep -vxF "${ver}" CHANGELOG.md >"${tmp}"
        mv "${tmp}" CHANGELOG.md
        LEDGER_MUTATED=true
        echo -e "  ${YELLOW}!${NC} CHANGELOG.md        → ${ver} recorded OUTSIDE ## [Released] (${total} line(s), ${inside} inside) — deleted; the verified splice below records it properly"
    fi

    # Law 3 (the splice): write, then VERIFY — the version line must
    # sit inside the ledger block exactly once with Released above
    # Unreleased; any other outcome restores the backup and fails the
    # run. A write this script cannot verify is a write it does not
    # keep.
    local tmp backup
    tmp="$(mktemp)"
    backup="$(mktemp)"
    cp CHANGELOG.md "${backup}"
    if [ "${rcount}" -eq 1 ]; then
        # The section exists with its verified spacer — splice the new
        # version in under it, above the current top line.
        awk -v ver="${ver}" '
            /^## \[Released\]$/ && !done {
                print
                getline spacer
                print spacer
                print ver
                done = 1
                next
            }
            { print }
        ' CHANGELOG.md >"${tmp}"
        mv "${tmp}" CHANGELOG.md
    elif [ "${ucount}" -eq 1 ]; then
        # No section yet — create it above "## [Unreleased]" (the
        # unreleased work keeps its own section below the ledger).
        awk -v ver="${ver}" '
            /^## \[Unreleased\]$/ && !done {
                print "## [Released]"
                print ""
                print ver
                print ""
                done = 1
            }
            { print }
        ' CHANGELOG.md >"${tmp}"
        mv "${tmp}" CHANGELOG.md
    else
        rm -f "${tmp}" "${backup}"
        echo -e "  ${YELLOW}!${NC} CHANGELOG.md        → no ## [Unreleased] anchor found — nothing to write"
        return 0
    fi
    LEDGER_MUTATED=true
    total="$(grep -cxF "${ver}" CHANGELOG.md || true)"
    inside="$(ledger_block | grep -cxF "${ver}" || true)"
    local order_ok=true
    if [ "$(grep -c '^## \[Released\]$' CHANGELOG.md || true)" -eq 1 ] && [ "$(grep -c '^## \[Unreleased\]$' CHANGELOG.md || true)" -eq 1 ]; then
        local rnow unow
        rnow="$(grep -n '^## \[Released\]$' CHANGELOG.md | cut -d: -f1)"
        unow="$(grep -n '^## \[Unreleased\]$' CHANGELOG.md | cut -d: -f1)"
        [ "${rnow}" -lt "${unow}" ] || order_ok=false
    else
        order_ok=false
    fi
    if [ "${total}" -ne 1 ] || [ "${inside}" -ne 1 ] || [ "${order_ok}" != true ]; then
        mv "${backup}" CHANGELOG.md
        echo -e "${RED}FAIL:${NC} CHANGELOG.md      → the ledger write did not verify (the version line must sit inside ## [Released] exactly once, with Released above Unreleased) — the file was restored, nothing kept." >&2
        exit 1
    fi
    rm -f "${tmp}" "${backup}"
    if [ "${rcount}" -eq 1 ]; then
        echo -e "  ${GREEN}OK${NC} CHANGELOG.md        → ${ver} (## [Released], verified in place)"
    else
        echo -e "  ${GREEN}OK${NC} CHANGELOG.md        → ${ver} (section created above ## [Unreleased], verified in place)"
    fi

    # Law 4: the release's git history, printed while it is being made.
    git_release_history "${ver}"
    return 0
}

# The name<TAB>version rows a Cargo.lock carries for an ERE of
# package names (the lock's own top-level version line sits outside
# any [[package]] block and is never touched). The reconcile gate
# reads it; the lock lanes write through cargo (the authority on its
# own format).
lock_entry_versions() {
    awk -v re="^(${1})$" '
        /^\[\[package\]\]/ { inb=1; hit=0; next }
        inb && /^name = "[^"]*"/ {
            sub(/^name = "/, ""); sub(/".*$/, "")
            name=$0
            hit=(name ~ re) ? 1 : 0
            next
        }
        inb && hit && /^version = "[^"]*"/ {
            sub(/^version = "/, ""); sub(/".*$/, "")
            print name "\t" $0
        }
    ' "$2"
}

# Sync Cargo.lock to the bumped package (night-improve-9: the old
# six-member workspace materialized EVERY member's version into the
# lock — the root-only sed left stale entries for the next build to
# rewrite, dirtying the tree; night-improve-21 collapsed the members
# into one package, and the contract is the same for the root entry).
# cargo is the authority on its own lock format: `cargo update
# --workspace` moves the package version and stays frozen on
# third-party deps. Verified per entry name afterwards; a verification
# miss fails the bump at the honest wall (the caller owns the FAIL
# line) instead of letting a stale lock ambush the --locked builds
# downstream.
#
# night-release-2: the resync runs at two speeds. The weekly dep
# update rides CI — its Cargo.lock-only commit carries versions the
# pulling machine's registry index has never fetched, so the offline
# resync dies on resolution ("location searched: crates.io index";
# the v80.5.6 bump hit exactly that behind crc32fast 1.5.5 → 1.5.6)
# and the stale lock then ambushed both the lane refresh and
# install-on-my-machine with "cannot update the lock file ...
# because --locked was passed". The heal: offline first (the
# reproducibility door), then one named online pass — the registry
# is the source of truth for a version the lock already pins. Both
# speeds failing returns non-zero; the callers stop the bump with
# the tree's recovery named, before any --locked build can die.
cargo_resync_heal() {
    local where="${1:-root}"
    if cargo update --workspace --offline > /dev/null 2>&1; then
        return 0
    fi
    echo -e "  ${YELLOW}..${NC} Cargo.lock (${where})  → offline resync blocked (a cold index entry behind a lock-only dep bump) — one online pass warms the registry cache"
    if cargo update --workspace > /dev/null 2>&1; then
        return 0
    fi
    return 1
}

lock_sync_and_verify() {
    local target="$1"
    if ! command -v cargo > /dev/null 2>&1; then
        echo -e "  ${YELLOW}!${NC} Cargo.lock          → cargo not on PATH — run 'cargo update --workspace' manually"
        return 0
    fi
    cargo_resync_heal "root" || return 1
    local member entry_ver all_ok=1
    while IFS= read -r member; do
        entry_ver="$(grep -A1 "^name = \"${member}\"$" Cargo.lock | grep '^version = "' | head -1 | sed 's/^version = "\(.*\)"/\1/')"
        if [ "${entry_ver}" = "${target}" ]; then
            echo -e "  ${GREEN}OK${NC} Cargo.lock          ${member} → ${target}"
        else
            echo -e "  ${YELLOW}!${NC} Cargo.lock          ${member}: expected ${target}, got ${entry_ver:-absent}"
            all_ok=0
        fi
    done < <(if [ -d crates ]; then
        find crates -maxdepth 2 -name Cargo.toml -print0 |
            xargs -0 -I{} sh -c 'grep -m1 "^name = " "{}" | sed "s/.*\"\(.*\)\".*/\1/"'
    else
        # night-improve-21: no member manifests — verify the root
        # entry through the same manifest-path pipeline.
        printf './Cargo.toml\0'
    fi |
        xargs -0 -r grep -h -m1 '^name = ' |
        sed 's/name = "\(.*\)"/\1/')
    [ "${all_ok}" = "1" ]
}

# --- Sync each sibling's OWN Cargo.lock (night-improve-27) ---
# A sibling that carries its own version line can also carry its own
# DETACHED workspace lock (the ebpf lane does). A stale sibling lock
# fails every --locked build of that lane — the nested eBPF build
# refuses to rewrite the lock, which is exactly how the v80.0.0-alpha.1
# rehearsal died ("cannot update the lock file ... because --locked
# was passed"). cargo stays the authority on its own lock format, per lane;
# the rust-toolchain.toml beside the lock resolves the toolchain.
# night-release-2: the resync rides the same two-speed heal as the
# root lock, and a sibling that cannot resync at either speed stops
# the bump at the honest wall — a stale lane lock ships a CI failure,
# never a release. night-cleaning-7: the sync runs for EVERY sibling
# with a lock, not only the touched ones — a drifted lock on an
# already-at-target manifest is the half-bumped tree the reconcile
# gate reopened the run for, and its heal must not hide behind the
# manifest lane's quiet no-op.
sibling_lock_sync() {
    local manifest="$1"
    local dir name entry_ver
    dir="$(dirname "${manifest}")"
    [ -f "${dir}/Cargo.lock" ] || { echo -e "  ${YELLOW}!${NC} ${dir}/Cargo.lock  → absent, nothing to sync"; return 0; }
    if ! command -v cargo > /dev/null 2>&1; then
        echo -e "  ${YELLOW}!${NC} ${dir}/Cargo.lock  → cargo not on PATH — run 'cargo update --workspace' in ${dir} manually"
        return 0
    fi
    name="$(grep -m1 '^name = ' "${manifest}" | sed 's/.*\"\(.*\)\".*/\1/')"
    if (cd "${dir}" && cargo_resync_heal "${dir}"); then
        entry_ver="$(grep -A1 "^name = \"${name}\"$" "${dir}/Cargo.lock" | grep '^version = "' | head -1 | sed 's/^version = "\(.*\)"/\1/')"
        if [ "${entry_ver}" = "${NEW_VERSION}" ]; then
            echo -e "  ${GREEN}OK${NC} ${dir}/Cargo.lock  ${name} → ${NEW_VERSION}"
        else
            echo -e "  ${YELLOW}!${NC} ${dir}/Cargo.lock  ${name}: expected ${NEW_VERSION}, got ${entry_ver:-absent}"
        fi
    else
        echo -e "  ${RED}FAIL${NC} ${dir}/Cargo.lock  → resync impossible in ${dir}/ offline and online — the bump stops here ('git checkout -- .' discards the half-bump)"
        exit 1
    fi
}

# Show current version and exit
if [ $# -eq 0 ]; then
    echo -e "Current version: ${GREEN}v$(current_version)${NC}"
    echo ""
    echo "Usage: ./scripts/dev/version-to.sh v<VERSION> [--commit] [--force] [--tagline \"...\"]"
    echo ""
    echo "Detected version surfaces (the scan, not a literal list):"
    echo "  Cargo.toml  $(grep -m1 '^name = ' Cargo.toml | sed 's/.*\"\(.*\)\".*/\1/')  v$(current_version)"
    while IFS=$'\t' read -r f n v; do
        [ -z "${f}" ] && continue
        echo "  ${f}  ${n}  v${v}"
    done <<< "$(sibling_scan)"
    exit 0
fi

NEW_VERSION="${1#v}"
shift

COMMIT=false
FORCE=false
TAGLINE=""
while [ $# -gt 0 ]; do
    case "${1}" in
    --commit | -c) COMMIT=true ;;
    --force | -f) FORCE=true ;;
    --tagline)
        if [ $# -lt 2 ]; then
            echo -e "${RED}Error: --tagline needs a value (the words the release commit carries)${NC}" >&2
            exit 1
        fi
        TAGLINE="${2}"
        shift
        ;;
    *)
        echo -e "${RED}Unknown option: ${1}${NC}" >&2
        exit 1
        ;;
    esac
    shift
done

validate_version "${NEW_VERSION}"
CURRENT=$(current_version)
ROOT_NAME="$(grep -m1 '^name = ' Cargo.toml | sed 's/.*\"\(.*\)\".*/\1/')"

# Sibling manifests with their own versions (the zelynic ebpf lane,
# generalized). Empty today — the report line proves the scan ran.
SIBLINGS="$(sibling_scan)"
SURFACE_COUNT=1
NAMES_REGEX="${ROOT_NAME}"
while IFS=$'\t' read -r f n v; do
    [ -z "$f" ] && continue
    SURFACE_COUNT=$((SURFACE_COUNT + 1))
    NAMES_REGEX="${NAMES_REGEX}|${n}"
done <<< "${SIBLINGS}"

# NIGHT-bump-1: the ledger pre-flight runs BEFORE the early exit and
# BEFORE any file is mutated — a re-run at an already-bumped version
# still repairs a broken ledger, and a downgrade refusal fires before
# Cargo.toml moves.
LEDGER_MUTATED=false
ledger_preflight "${NEW_VERSION}"

# The reconcile gate (NIGHT-bump-2, the zyntralium law): the early
# exit fires only when EVERY detected surface — manifest AND lock
# entry — already carries the target; a partial match proceeds and
# the lanes below heal the drifted surfaces. A re-run at an
# already-bumped root still reaches the siblings and locks the old
# flow never healed (the night-release-2 recovery door, now
# structural: there is no separate healing branch to forget).
ALL_AT_TARGET=true
[ "${CURRENT}" = "${NEW_VERSION}" ] || ALL_AT_TARGET=false
while IFS=$'\t' read -r f n v; do
    [ -z "$f" ] && continue
    if [ "${v}" != "${NEW_VERSION}" ]; then
        ALL_AT_TARGET=false
        break
    fi
done <<< "${SIBLINGS}"
if [ "${ALL_AT_TARGET}" = true ]; then
    # The lock entries ride the same gate: a lock whose [[package]]
    # entry drifted below the target reopens the run even when every
    # manifest already carries the version (read-only — the lanes
    # below own every write, through cargo).
    while IFS=$'\t' read -r f n v; do
        [ -z "$f" ] && continue
        dir="$(dirname "$f")"
        [ -f "${dir}/Cargo.lock" ] || continue
        if [ -n "$(lock_entry_versions "${NAMES_REGEX}" "${dir}/Cargo.lock" | awk -F'\t' -v want="${NEW_VERSION}" '$2 != want')" ]; then
            ALL_AT_TARGET=false
            break
        fi
    done <<< "${SIBLINGS}"
    if [ -f Cargo.lock ]; then
        if [ -n "$(lock_entry_versions "${NAMES_REGEX}" Cargo.lock | awk -F'\t' -v want="${NEW_VERSION}" '$2 != want')" ]; then
            ALL_AT_TARGET=false
        fi
    fi
fi
if [ "${ALL_AT_TARGET}" = true ]; then
    if [ "${LEDGER_MUTATED}" = true ]; then
        echo -e "${YELLOW}Already at v${NEW_VERSION} across ${SURFACE_COUNT} detected surface(s); the ledger was repaired — commit it:${NC}"
        echo "next: git add CHANGELOG.md && git commit"
    else
        echo -e "${YELLOW}Already at v${NEW_VERSION} across ${SURFACE_COUNT} detected surface(s) — nothing to change.${NC}"
    fi
    exit 0
fi

# The surfaces this run actually moves (the zyntralium render): every
# detected surface not yet at the target, with its old → new.
echo -e "Version surfaces riding → ${GREEN}v${NEW_VERSION}${NC}"
if [ "${CURRENT}" != "${NEW_VERSION}" ]; then
    echo -e "  Cargo.toml (${ROOT_NAME}): ${YELLOW}v${CURRENT}${NC} → ${GREEN}v${NEW_VERSION}${NC}"
fi
while IFS=$'\t' read -r f n v; do
    [ -z "$f" ] && continue
    if [ "${v}" != "${NEW_VERSION}" ]; then
        echo -e "  ${f} (${n}): ${YELLOW}v${v}${NC} → ${GREEN}v${NEW_VERSION}${NC}"
    fi
done <<< "${SIBLINGS}"
echo ""

# --- Update root Cargo.toml (source of truth) ---
# Only the first version = line (the [package] block's own, the shape
# every gate pins), never dependency versions.
STAGE_FILES=()
if [ "${CURRENT}" = "${NEW_VERSION}" ]; then
    echo -e "  ${YELLOW}!${NC} Cargo.toml          ${ROOT_NAME} already at v${NEW_VERSION} (a sibling lane alone drifted)"
else
    sed -i "0,/^version = \".*\"/s//version = \"${NEW_VERSION}\"/" Cargo.toml
    echo -e "  ${GREEN}OK${NC} Cargo.toml          ${ROOT_NAME} ${CURRENT} → ${NEW_VERSION}"
    STAGE_FILES+=(Cargo.toml)
fi

# --- Sibling manifests that carry their own version (night-improve-9) ---
# The zelynic script bumps ebpf/Cargo.toml alongside the root; the
# zylaxion generalization honors any manifest with its own version
# line, wherever a future lane appears. Members inheriting
# version.workspace = true need (and get) nothing here.
SIBLING_TOUCHED=()
if [ -z "${SIBLINGS}" ]; then
    echo -e "  ${GREEN}OK${NC} sibling manifests   → none carry own versions (members inherit workspace.package)"
else
    while IFS=$'\t' read -r f n v; do
        [ -z "$f" ] && continue
        if [ "${v}" != "${NEW_VERSION}" ]; then
            sed -i "0,/^version = \".*\"/s//version = \"${NEW_VERSION}\"/" "$f"
            printf -v lane_line '%-21s' "${f}"
            echo -e "  ${GREEN}OK${NC} ${lane_line} ${n} ${v} → ${NEW_VERSION}"
            SIBLING_TOUCHED+=("${f}")
        else
            printf -v lane_line '%-21s' "${f}"
            echo -e "  ${YELLOW}!${NC} ${lane_line} ${n} already at v${NEW_VERSION}"
        fi
    done <<< "${SIBLINGS}"
fi

# --- Sync + verify Cargo.lock (every workspace member entry) ---
# night-release-2: a failed sync is a stop, not a warning — the stale
# lock's real death came later (the --locked lane refresh and
# install-on-my-machine), which is the ambush the bump now refuses to
# arrange.
if [ -f Cargo.lock ]; then
    lock_sync_and_verify "${NEW_VERSION}" || {
        echo -e "  ${RED}FAIL${NC} Cargo.lock          → could not be synced to v${NEW_VERSION} offline and online — the bump stops here ('git checkout -- .' discards the half-bump, fix the registry cause, re-run)"
        exit 1
    }
    STAGE_FILES+=(Cargo.lock)
fi

# --- Sync every sibling's OWN Cargo.lock (night-improve-27; every ---
# --- sibling, night-cleaning-7 — the reconcile heal's lock leg)    ---
SIBLING_LOCKS=()
while IFS=$'\t' read -r f n v; do
    [ -z "$f" ] && continue
    sibling_lock_sync "$f"
    dir="$(dirname "$f")"
    if [ -f "${dir}/Cargo.lock" ]; then
        SIBLING_LOCKS+=("${dir}/Cargo.lock")
    fi
done <<< "${SIBLINGS}"

# --- Update README.md (probed first — the zelynic NIGHT-hunt-32 rule) ---
README_HITS="$(grep -cE 'releases/download/v[0-9]|zylaxion-v[0-9]+\.[0-9]+|^Version: v[0-9]' README.md 2>/dev/null || true)"
if [ "${README_HITS:-0}" -gt 0 ]; then
    # The literal-version law (night-dragon-maintenance-3): swap the
    # exact OLD version string for the NEW one — no regex guesses at
    # suffix shapes. The retired pattern carried a hardcoded
    # (alpha|beta|rc) channel list, and its night-dinner-7 ancestor
    # (-(alpha|beta|rc).N)? existed because the former
    # (-[A-Za-z0-9.]+)? ate the first -token- after the semver — the
    # -linux- platform segment vanished from the rc.1 README URLs.
    # A literal swap handles ANY suffix — beta.1, rc.9, example.1 —
    # because the version is KNOWN at bump time, not patterned, and
    # URLs pinned to OLDER releases keep their own history.
    sed -i "s|releases/download/v${CURRENT}|releases/download/v${NEW_VERSION}|g" README.md
    sed -i "s|zylaxion-v${CURRENT}-|zylaxion-v${NEW_VERSION}-|g" README.md
    sed -i "s|Version: v.*|Version: v${NEW_VERSION}|" README.md
    echo -e "  ${GREEN}OK${NC} README.md           → v${NEW_VERSION} (release URLs + versioned examples)"
    STAGE_FILES+=(README.md)
else
    echo -e "  ${YELLOW}!${NC} README.md           → no version surface found (no release URL / versioned example / Version line) — nothing to rewrite"
fi

# --- CHANGELOG.md ledger (NIGHT-bump-1, night-cleaning-7) ---
# The ledger work ran as the pre-flight above: the shape was checked,
# the repairable shapes healed, the semver gate fired before any file
# moved, the splice was verified in place, and the release's git
# history printed. Nothing re-runs here — a bump whose ledger write
# could not be verified never reached this line.
echo -e "  ${GREEN}OK${NC} CHANGELOG.md        → verified pre-flight (see the ledger lines above)"
[ "${LEDGER_MUTATED}" = true ] && STAGE_FILES+=(CHANGELOG.md)

# --- scripts/build.sh reads dynamically from Cargo.toml, no update needed ---
echo -e "  ${GREEN}OK${NC} scripts/build.sh    → auto (reads from Cargo.toml)"

# --- Binary reads from Cargo.toml via env!("CARGO_PKG_VERSION"), no update needed ---
echo -e "  ${GREEN}OK${NC} Binary (zylaxion)   → auto (reads from Cargo.toml)"

# --- Prebuilt-lane refresh + parity verdict (night-dinner-8, the zelynic ---
# --- NIGHT-improve-70 shape) ---
# The gate is the one implementation of the verdict; this script only
# READS it (the anti-drift discipline the gate's header documents).
# When THIS script's own rewrite touched ./ebpf/Cargo.toml, the refresh
# runs in the same invocation so one command leaves a committable tree —
# the manual two-step (bump, failed commit, refresh, re-commit) was the
# exact friction the owner refused to keep typing. A lane stale for
# reasons this run did not create keeps the honest manual verdict.
EBPF_CHANGED=false
for f in "${SIBLING_TOUCHED[@]:-}"; do
    [ "$f" = "./ebpf/Cargo.toml" ] && EBPF_CHANGED=true
done
if [ "${EBPF_CHANGED}" = "true" ] && ! bash scripts/gates/check-prebuilt-parity.sh >/dev/null 2>&1; then
    echo -e "  ${YELLOW}..${NC} ebpf-prebuilt/     → the version rewrite staled the lane's tree pin — auto-refreshing through the validated build pipeline"
    if cargo pro-linux-amd64-gnu --locked \
        && bash scripts/dev/regenerate-ebpf-prebuilt.sh > /dev/null \
        && bash scripts/gates/check-prebuilt-parity.sh; then
        echo -e "  ${GREEN}OK${NC} ebpf-prebuilt/     → lane regenerated in parity (commit ./ebpf/ + ./ebpf-prebuilt/ together)"
    else
        echo -e "${RED}FAIL:${NC} the prebuilt refresh did not complete — the tree is NOT committable in this state."
        echo -e "  the refresh drives the eBPF build; its once-per-machine prerequisites:"
        echo -e "    ./scripts/dev/bootstrap-ebpf.sh"
        echo -e "  then finish the bump manually and commit the lane with its sources:"
        echo -e "    cargo pro-linux-amd64-gnu --locked && ./scripts/dev/regenerate-ebpf-prebuilt.sh"
        echo -e "    git add ./ebpf/Cargo.toml ./ebpf/Cargo.lock ./ebpf-prebuilt/ && git commit"
        exit 1
    fi
elif bash scripts/gates/check-prebuilt-parity.sh >/dev/null 2>&1; then
    echo -e "  ${GREEN}OK${NC} ebpf-prebuilt/     → parity green (the lane pins the live ebpf/ tree)"
else
    echo -e "  ${YELLOW}!${NC} ebpf-prebuilt/     → STALE: ebpf/ changed after the lane was generated (not by this run)"
    echo -e "     run 'cargo pro-linux-amd64-gnu --locked && ./scripts/dev/regenerate-ebpf-prebuilt.sh' and commit ./ebpf/ + ./ebpf-prebuilt/ together (the parity gate fails the commit until the refresh lands)"
fi

echo ""
echo -e "${GREEN}Version updated to v${NEW_VERSION}${NC}"
# The staging hint names the files the run actually touched (the
# night-improve-27 rule: a version bump that touches a detached
# sibling's manifest AND lock must never hint a partial `git add`;
# the locks ride whenever their lane ran — cargo owns their bytes
# and a no-op sync stages nothing).
for f in "${SIBLING_TOUCHED[@]:-}"; do
    [ -n "$f" ] && STAGE_FILES+=("$f")
done
for f in "${SIBLING_LOCKS[@]:-}"; do
    [ -n "$f" ] && STAGE_FILES+=("$f")
done
# The lane rides the bump it staled (night-dinner-8): whenever this run
# touched the ebpf sibling, the refreshed lane is part of the commit set.
[ "${EBPF_CHANGED}" = "true" ] && STAGE_FILES+=("./ebpf-prebuilt/")
if [ "${#STAGE_FILES[@]}" -gt 0 ]; then
    echo "next: git add ${STAGE_FILES[*]} && git commit"
else
    echo -e "${YELLOW}Nothing changed — every detected surface already carries v${NEW_VERSION}.${NC}"
fi

if [ "${COMMIT}" = "true" ]; then
    # Fail closed (night-dinner-8): a commit that stages the ebpf version
    # bump WITHOUT the refreshed lane would ride a stale tree pin straight
    # into CI's parity gate — refuse and name the refresh. With the
    # auto-refresh above, this refusal is reachable only when the lane was
    # stale for reasons this run did not create (that shape already failed
    # closed in the refresh block for its own verdict).
    if ! bash scripts/gates/check-prebuilt-parity.sh >/dev/null 2>&1; then
        echo -e "${RED}FAIL:${NC} refusing to commit — the prebuilt lane is stale (ebpf/ changed, ebpf-prebuilt/ has not)."
        echo -e "  1. cargo pro-linux-amd64-gnu --locked && ./scripts/dev/regenerate-ebpf-prebuilt.sh"
        echo -e "  2. git add ${STAGE_FILES[*]} ./ebpf/Cargo.toml ./ebpf/Cargo.lock ./ebpf-prebuilt/"
        echo -e "  3. git commit -m \"release v${NEW_VERSION}\""
        exit 1
    fi
    if [ "${#STAGE_FILES[@]}" -eq 0 ]; then
        echo -e "${YELLOW}Nothing to commit — every detected surface already carries v${NEW_VERSION}.${NC}"
        exit 0
    fi
    for f in "${STAGE_FILES[@]}"; do
        # -e, not -f: the stage set can carry ./ebpf-prebuilt/, a directory.
        [ -e "$f" ] && git add "$f"
    done
    # The tagline rides the commit subject (the owner's release shape:
    # "release v80.2.1 growth naturally"), so the amend-after-bump the
    # tagline used to need is gone.
    if [ -n "${TAGLINE}" ]; then
        git commit -m "release v${NEW_VERSION} ${TAGLINE}"
        echo -e "${GREEN}OK Committed: release v${NEW_VERSION} ${TAGLINE}${NC}"
    else
        git commit -m "release v${NEW_VERSION}"
        echo -e "${GREEN}OK Committed: release v${NEW_VERSION}${NC}"
    fi
fi

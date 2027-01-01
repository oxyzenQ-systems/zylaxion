#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux keyboard-sound tool; no other OS is supported.
#
# ZYLAXION GATE-KEEPERS — the pre-commit / pre-push gate orchestrator
# (night-improve-12, the zelynic gate-keepers lineage).
#
# Every section is a hard gate: a non-zero exit anywhere fails the run.
# All warnings are failures; none are ignored. Run it before every
# commit; CI (oQs Guard - CI) enforces its own lanes on every push:
# fmt, clippy, tests, actionlint/yamllint/codespell, the supply-chain
# scan, and the supermassive build matrix.
#
# Sections:
#   1.  File permissions (scripts/gates/check-permissions.sh — the
#       exact 644/755 contract, shebang parity included; --fix-all
#       repairs in place)
#   2.  SPDX headers (scripts/gates/check-headers.sh — the
#       masterclass SPDX form (night-ux-orion-2: the
#       SPDX-FileCopyrightText year range + holder, and the
#       AGPL-3.0-only OR Commercial identifier) on every
#       code/config/doc file, the
#       OS line on every .sh)
#   3.  Rust LOC cap (scripts/gates/check-loc.sh — 600 lines, every
#       tracked .rs anywhere in the tree; night-improve-18's no-mercy
#       era honors no marker — over the cap means SPLIT — plus the
#       src-root single-file policy and the Pattern C test tree)
#   4.  Scripts LOC cap (scripts/gates/check-scripts-loc.sh — 1000
#       lines for every .sh/.py under scripts/; # LOC_EXEMPT: marker)
#   5.  Language discipline (scripts/gates/check-language.sh —
#       English-only tree, non-Latin sweep with the
#       NON_LATIN_FIXTURE marker, Indonesian vocabulary blocklist)
#   6.  Emoji sweep (inline — the codepoint classes that matter:
#       astral emoji, dingbats, misc symbols/arrows, variation
#       selectors, the zero-width joiner. Frozen historical records —
#       CHANGELOG.md and the v6.0.0-era audit docs — are excluded as
#       the never-rewritten class, the same policy as every other
#       gate)
#   7.  Actions pins health (scripts/gates/check-actions-pins.sh —
#       the self-healing SHA-pin estate; honest-skips offline, warn
#       mode by default, never blocks a push on upstream flakiness)
#   8.  Release parity (night-improve-12c —
#       scripts/gates/check-release-parity.sh: the live platforms'
#       -C codegen tokens in .cargo/config.toml's pro-linux-amd64-*
#       aliases must equal the release workflow matrix's rustflags, so
#       a local alias build reproduces the release optimization tier
#       the README documents bit-for-bit; a one-file edit can no
#       longer silently break that contract)
#   9.  Name-case rule (night-improve-20 —
#       scripts/gates/check-name-case.py: the project name is lowercase
#       zylaxion in every context; the gate scans EVERY tracked file
#       and every tracked path (git ls-files — the .cargo/ and
#       .github/ hidden trees included, nothing excluded) and fails on
#       any casing outside the two legal families: lowercase, and the
#       identifier family (ZYLAXION_* env vars, the scripts/ banner
#       titles). A wrong-case name anywhere fails the push)
#   0.  Pre-commit hook self-install (night-improve-31 — the zelynic
#       NIGHT-dinner-1 shape: the first wholesale run on a clone
#       points core.hooksPath at .githooks, repo-local, never
#       --global, so every future commit on that clone executes the
#       commit-time prebuilt gate (scripts/gates/check-commit-gate.sh:
#       parity + the ebpf/ <-> ebpf-prebuilt/ pairing rule) even when
#       this wholesale script is forgotten. The commit-msg shim beside
#       it runs the trailer gate (section 19) the same way. The hooks
#       enforce the same lane contracts at commit time that sections
#       above enforce at push time. Wiring, not a gate: it runs
#       before section 1 and
#       carries no run_section number)
#   10. Documentation disclaimer (night-dragon-maintenance-3 —
#       scripts/gates/inject-disclaimer.sh --check: every living .md
#       carries the stale-data disclaimer as its final block;
#       PLACEMENT is the verdict, never marker presence, so a block
#       pasted mid-file or beside a header fails here. The check
#       verdict IS the gate; the writing mode (a bare
#       inject-disclaimer.sh run) is the explicit repair command the
#       FAIL banner names, never part of the default run — a run that
#       rewrote first would let CI normalize the violation on the
#       disposable checkout and go green, the defect shipping while
#       the fix evaporates (night-zen-lts-2). CHANGELOG.md and
#       docs/archive/ stay excluded: the frozen records are never
#       rewritten)
#   11. Version parity (night-cafe-mclaren-1 —
#       scripts/gates/check-version-parity.sh: the root version vs
#       every own-version sibling manifest and lock, discovered the
#       way the bump discovers them)
#   12. Version-to changelog battery (night-cleaning-7 —
#       scripts/dev/test-version-to-changelog.sh: the ledger
#       pre-flight lane of scripts/dev/version-to.sh under test)
#   13. Version-to sibling-scan battery (night-cafe-mclaren-1 —
#       scripts/dev/test-version-to-sibling-scan.sh: the adaptive
#       discovery lane's own battery)
#   14. Package size cap (night-cafe-mclaren-5 —
#       scripts/gates/check-package-size.sh: the publish tarball must
#       measure under the crates.io 10485760-byte upload cap, the
#       detector the 413 incident lacked; the crates-io publish
#       workflow's pre-upload step runs the same gate)
#   15. Evidence hashes (night-art-master-1 —
#       scripts/gates/check-evidence-hashes.sh: the asset-governance
#       standard's enforcement seat - the IP-EVIDENCE provenance
#       record verifies under its three hash lanes (BLAKE3, SHA-512,
#       SHAKE256 at a 64-byte output) and the frozen master stays
#       byte-identical to the active asset; honest-skips without
#       b3sum locally, the CI seat installs the pinned tool)
#   16. Prebuilt eBPF parity (night-zen-lts-Z-3 —
#       scripts/gates/check-prebuilt-parity.sh: the freshness
#       contract's push-time arm, the one its own header claimed but
#       no lane owned — the tree-hash pin, the staged-object bytes,
#       the toolchain pin, the version mirror, the phantom-pin sweep,
#       and the CO-RE posture row, fail-closed; honest-skips without
#       b3sum locally, the CI seat installs the pinned tool)
#   17. Dependency bans (night-independent-5 —
#       scripts/gates/check-dep-bans.sh: the serde family law across
#       every tracked Cargo.lock - banned everywhere except the three
#       reachability-guarded upstream carve-outs (ndk for the root
#       and harness Android audio chains, aya-build for the ebpf
#       build probe, proptest for the detached proofs instrument);
#       deny.toml's name bans carry the root resolve, this seat
#       carries the detached workspaces cargo-deny never sees)
#   18. README price echo (night-master-hardening-1 —
#       scripts/gates/check-readme-prices.sh: the tier matrix in
#       COMMERCIAL_LICENSE.md is the one home for every price
#       figure; a zylaxion tier figure re-echoed into README.md
#       reds the push - current and retired figures alike, the
#       zelynic F4 shape ported)
#   19. Commit trailer gate (night-cybermaster-1 —
#       scripts/gates/check-commit-trailers.sh: a tool vendor's
#       attribution line never rides a commit. git's own trailer
#       parser and a scan of every attribution-shaped line feed an
#       anchored vendor denylist; the owner's oQs- agent family and
#       human co-authors pass. The seat runs the gate's fixture
#       matrix first, so a gate broken into pass-everything is
#       itself a finding, then scans commits - HEAD by default, or
#       every commit of the push when the CI lane hands over
#       TRAILER_GATE_RANGE - the wholesale arm behind the
#       .githooks/commit-msg shim, the one that still sees a commit
#       made with --no-verify or on an unwired clone)
#   20. Tracked names (night-cybermaster-1 —
#       scripts/gates/check-tracked-names.sh: the second wall behind
#       .gitignore. No git-TRACKED path may carry a secret name (.env,
#       .secret, *.pem, *.key, id_rsa*, id_ed25519*) or a junk name
#       (__pycache__, *.pyc, target/, *.o outside ebpf-prebuilt/,
#       editor and OS residue); a `git add -f` around the ignore
#       fails the push by name)
#   21. Markdown lint (night-cybermaster-1, the zyntralium gate
#       parity — markdownlint-cli2 over every .md with the repo's
#       .markdownlint.json; CHANGELOG.md, docs/archive/ and the dated
#       audit records are frozen history and excluded; skips, with a
#       line, when the tool is not on PATH — the zyntralium shape)
#   22. Python lint + format (night-cybermaster-1, the zyntralium gate
#       parity — ruff check under the repo's .ruff.toml (explicit rule
#       set E4/E7/E9/F/I, never ruff's drifting defaults) over every
#       scripts/**/*.py, then ruff format --check; skips, with a line,
#       when ruff is not on PATH)
#   23. Rust version sync (night-oQs-1 —
#       scripts/gates/check-rust-version-sync.sh: the stable toolchain's
#       hand-edited pins held equal - rust-toolchain.toml's channel (a
#       concrete X.Y.Z, never an alias), Cargo.toml's rust-version, and
#       every workflow install pin under either spelling; a bump that
#       leaves one behind fails here instead of on a CI lane)
#   24. Legacy names (night-cybermaster-1 —
#       scripts/gates/check-legacy-names.sh: the retired-name wall.
#       The engine's pre-rename name (every case variant), the
#       pre-oQs-BW1 bot names and the pre-oQs Guard names are
#       refused in the content AND the path of every living tracked
#       file (night-oQs-1 added the path seat, then the fold seat:
#       a two-word name hard-wrapped across a line break, which a
#       line-by-line grep cannot see); the frozen records
#       (CHANGELOG.md, docs/audits, docs/archive) keep their era)
#
# Usage:
#   bash scripts/gate-keepers.sh             # full gate run
#   bash scripts/gate-keepers.sh --fix-all   # permission fixes in
#                                            # place, then full run
#
# Platform: UNIX-only (bash, git, python3). Not for Windows cmd.exe.

set -uo pipefail

# The root-owned __pycache__ wall, shell layer (night-cafe-1): any
# interpreter this script spawns inherits dont-write-bytecode, so no
# repo-local bytecode lands beside the scripts at any privilege level
# (the sudo lane's per-file guards carry the same law — sudo's
# env_reset strips environment guards before the interpreter starts).
export PYTHONDONTWRITEBYTECODE=1

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# night-total-lts-4: a failed cd must never leave the wholesale gates
# policing the wrong tree — fail fast instead.
cd "$REPO_ROOT" || exit 1

FIX_ALL=false
if [[ "${1:-}" == "--fix-all" ]]; then
        FIX_ALL=true
elif [[ $# -gt 0 ]]; then
        echo "ERROR: unknown argument: $1 (expected --fix-all or none)"
        exit 1
fi

FAILED_SECTIONS=()

run_section() {
        local num="$1"
        local name="$2"
        shift 2
        echo ""
        echo "── [$num] $name ──────────────────────────────────────────"
        if "$@"; then
                return 0
        else
                FAILED_SECTIONS+=("$num. $name")
                return 0 # keep running the remaining sections; verdict at the end
        fi
}

echo "zylaxion gate-keepers — the full gate run"
echo "repository: $REPO_ROOT"

# ── 0. pre-commit hook self-install (night-improve-31) ────────────────────
# The wiring, not a check: point core.hooksPath at .githooks so every
# commit on this clone runs the commit gate. Repo-local config, never
# --global; harmless in CI where the checkout is disposable.
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        hook_path="$(git config --local core.hooksPath || true)"
        if [ "${hook_path}" != ".githooks" ]; then
                git config --local core.hooksPath .githooks
                echo ""
                echo "── [0] pre-commit hook (self-install) ──────────────────"
                echo "core.hooksPath=.githooks — every commit now runs the prebuilt and trailer commit gates"
        else
                echo "core.hooksPath already .githooks — the commit gates are active"
        fi
else
        echo "not inside a git work tree — hook self-install skipped"
fi

if $FIX_ALL; then
        run_section 1 "File permissions (--fix-all)" \
                bash scripts/gates/check-permissions.sh --fix
else
        run_section 1 "File permissions" \
                bash scripts/gates/check-permissions.sh
fi

run_section 2 "SPDX headers" \
        bash scripts/gates/check-headers.sh

run_section 3 "Rust LOC cap (600)" \
        bash scripts/gates/check-loc.sh

run_section 4 "Scripts LOC cap (1000)" \
        bash scripts/gates/check-scripts-loc.sh

run_section 5 "Language discipline" \
        bash scripts/gates/check-language.sh

# ── 6. Emoji sweep (inline) ────────────────────────────────────────────────
run_section 6 "Emoji sweep" python3 - <<'PYEOF'
import os
import sys

# Emoji-class codepoint ranges (enough coverage for the sweep; the
# goal is to block emoji, not to enumerate every Unicode symbol).
RANGES = (
    (0x1F000, 0x1FFFF),  # astral emoji (incl. regional indicator flags)
    (0x2600, 0x27BF),   # Miscellaneous Symbols .. Dingbats
    (0x2300, 0x23FF),   # Misc Technical (clocks, media controls, key caps)
    (0x2B00, 0x2BFF),   # Misc Symbols and Arrows (stars, thick arrows)
    (0xFE0F, 0xFE0F),   # Variation Selector-16 (emoji presentation)
    (0xFE0E, 0xFE0E),   # Variation Selector-15 (text presentation)
    (0x200D, 0x200D),   # Zero-Width Joiner (emoji composition)
)

# Allowed non-ASCII (typographic house style, never flagged): prose
# arrows U+2190..21FF, box drawing + geometric U+2500..25FF, em/en dash,
# ellipsis, bullet, math operators. None of those ranges intersect the
# fail blocks, so the allowlist needs no carve-outs.

SKIP_DIRS = {".git", "target", "assets", "dist", "node_modules", "__pycache__"}
# Frozen historical records — never rewritten, the same exclusion
# policy as every other gate.
SKIP_FILES = {
    "CHANGELOG.md",
    "CHANGELOG-v6.0.0.md",  # the frozen v6.0.0 era record (archive home)
    "audit-v6.0.0.md",
    "audit-v6.0.0-evidence.md",
    "release-readiness-v6.0.0.md",
}
SKIP_SUFFIXES = (".png", ".lock")
SKIP_PREFIXES = ("audit-night-",)


def is_emoji(cp):
    return any(lo <= cp <= hi for lo, hi in RANGES)


findings = []
for root, dirnames, filenames in os.walk("."):
    dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
    for name in sorted(filenames):
        if (name in SKIP_FILES or name.endswith(SKIP_SUFFIXES)
                or name.startswith(SKIP_PREFIXES)):
            continue
        path = os.path.join(root, name)
        try:
            with open(path, encoding="utf-8") as fh:
                text = fh.read()
        except (UnicodeDecodeError, OSError):
            continue  # binary — not text content
        for lineno, line in enumerate(text.splitlines(), 1):
            if any(is_emoji(ord(ch)) for ch in line):
                findings.append(
                    "  %s:%d: %s" % (path, lineno, line.strip()[:80])
                )

if findings:
    print("EMOJI SWEEP FAIL (%d finding(s)):" % len(findings))
    for f in findings[:20]:
        print(f)
    if len(findings) > 20:
        print("  ... and %d more" % (len(findings) - 20))
    print("The tree carries no emoji. Remove the characters; word")
    print("verdicts and ASCII art carry the meaning instead.")
    sys.exit(1)

print("OK: emoji sweep clean (word verdicts only, no garbage glyphs)")
PYEOF

# ── 7. Actions pins health (honest skips offline; warn by default) ─────────
run_section 7 "Actions pins health" \
        bash scripts/gates/check-actions-pins.sh

# ── 8. Release parity (the alias/matrix optimization-tier contract) ────────
run_section 8 "Release parity" \
        bash scripts/gates/check-release-parity.sh

# ── 9. Name-case rule (the lowercase law, nothing excluded) ─────────────────
run_section 9 "Name-case rule" \
        python3 scripts/gates/check-name-case.py

# ── 10. Documentation disclaimer (bottom-of-file placement) ─────────────────
# The --check verdict IS the gate: every living .md carries the
# stale-data disclaimer as its last content block — placement is the
# verdict, never marker presence (night-dragon-maintenance-3, the
# zejtron section-19 shape). The writing mode (normalize) is the
# explicit repair command the FAIL banner names, never part of the
# default run: a run that rewrites first would let CI fix the
# violation on the disposable checkout and go green — the defect
# would ship while the fix evaporates (night-zen-lts-2).
run_section 10 "Documentation disclaimer" \
        bash scripts/gates/inject-disclaimer.sh --check

# ── 11. Version parity (night-cafe-mclaren-1: root vs every own-version ────
#        sibling manifest and lock, discovered like the bump discovers them)
run_section 11 "Version parity" \
        bash scripts/gates/check-version-parity.sh

# ── 12. Version-to changelog battery (night-cleaning-7: the ledger ─────────
#        pre-flight lane — the line only, the running body untouched)
run_section 12 "Version-to changelog battery" \
        bash scripts/dev/test-version-to-changelog.sh

# ── 13. Version-to sibling-scan battery (night-cafe-mclaren-1: the ─────────
#        adaptive discovery lane — every lane the repo authors rides the
#        bump, generated trees stay invisible)
run_section 13 "Version-to sibling-scan battery" \
        bash scripts/dev/test-version-to-sibling-scan.sh

# ── 14. Package size cap (night-cafe-mclaren-5: the crates.io 413 law ──────
#        the publish tarball measures under the server's upload cap,
#        on the real cargo package output, before any lane uploads it)
run_section 14 "Package size cap" \
        bash scripts/gates/check-package-size.sh

# ── 15. Evidence hashes (night-art-master-1: the governance freeze, ────────
#        enforced - three independent hash lanes over the IP-EVIDENCE
#        provenance record plus the master's byte identity with its
#        active copy; one recipe writes the manifests, so a hand-edited
#        manifest or an edited master byte fails here before it can
#        reach main. The skip contract matches the wholesale rule:
#        b3sum or python3 absent locally warns and skips, the CI seat
#        installs the pinned tool so the lane never sleeps on a push)
if command -v b3sum >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
        run_section 15 "Evidence hashes (IP-EVIDENCE)" \
                bash scripts/gates/check-evidence-hashes.sh
else
        echo ""
        echo "── [15] Evidence hashes (IP-EVIDENCE) ──────────────────"
        echo "SKIP: b3sum or python3 not installed - the CI seat installs"
        echo "the pinned tool so this lane never sleeps on a push."
fi

# ── 16. Prebuilt eBPF parity (night-zen-lts-Z-3: the push-time arm ─────────
#        the freshness contract claimed but never owned). The contract's
#        own header names three arms - commit time (the pre-commit hook),
#        push time (this wholesale gate), ship time (build/prebuilt.rs's
#        in-process verifier) - but no lane ever ran the parity check at
#        push time, and build/ebpf.rs auto-heals a stale lane on CI's
#        disposable checkout, so a hook-bypassing commit shipped a stale
#        lane green. This section is the missing arm: same skip contract
#        as section 15 (b3sum absent locally warns and skips, the CI seat
#        installs the pinned 1.8.7 tool), fail-closed when the tool is
#        present - a stale verdict here is exactly the ship-time panic
#        caught one stage earlier.
if command -v b3sum >/dev/null 2>&1; then
        run_section 16 "Prebuilt eBPF parity" \
                bash scripts/gates/check-prebuilt-parity.sh
else
        echo ""
        echo "── [16] Prebuilt eBPF parity ───────────────────────────"
        echo "SKIP: b3sum not installed - the CI seat installs the pinned"
        echo "tool so this lane never sleeps on a push (or run:"
        echo "./scripts/dev/bootstrap-ebpf.sh)."
fi

# ── 17. Dependency bans (night-independent-5: the serde family law) ──────
#        The first-party ban held since night-improve-23 becomes a
#        gate: the serde family may not appear in any tracked
#        Cargo.lock outside its three upstream chains, and inside
#        those locks only as a passenger REACHABLE from the named
#        root cause (a direct dependency anywhere, a second smuggled
#        version beside a legit passenger, or any arrival in a lock
#        without a carve-out - including the root, where serde and
#        serde_json are banned outright by deny.toml too - is a
#        finding, fail-closed on ambiguous lock edges).
run_section 17 "Dependency bans" \
        bash scripts/gates/check-dep-bans.sh

# ── 18. README price echo (night-master-hardening-1: the one-home law) ──
#        The tier figures live in COMMERCIAL_LICENSE.md and nowhere
#        else; a figure re-echoed into the README is drift the next
#        price move would leave stale, so this seat reds it on the
#        spot (the zelynic F4 shape ported).
run_section 18 "README price echo" \
        bash scripts/gates/check-readme-prices.sh

# ── 19. Commit trailer gate (night-cybermaster-1) ─────────────────────────
#        The fixture matrix first: a trailer gate that had broken into
#        pass-everything would otherwise be invisible from its own OK.
#        Then the commits: HEAD, or every commit of the push when the
#        CI lane exports TRAILER_GATE_RANGE (the push range) - the
#        wholesale arm behind the commit-msg shim.
run_section 19 "Commit trailer gate" \
        bash -c 'bash scripts/gates/check-commit-trailers.sh --self-test && bash scripts/gates/check-commit-trailers.sh --check "${TRAILER_GATE_RANGE:-HEAD}"'

# ── 20. Tracked names (night-cybermaster-1) ────────────────────────────────
#        The second wall behind .gitignore: a secret or junk name that
#        is already tracked fails here, whatever put it there.
run_section 20 "Tracked names" \
        bash scripts/gates/check-tracked-names.sh

# ── 21. Markdown lint (night-cybermaster-1) ────────────────────────────────
#        Skip-with-a-line when markdownlint-cli2 is not installed (the
#        reference gate's shape); the frozen records are excluded.
run_section 21 "Markdown lint" \
        bash -c 'if command -v markdownlint-cli2 >/dev/null 2>&1; then
                markdownlint-cli2 "**/*.md" "!CHANGELOG.md" "!docs/archive/**" "!docs/audits/**" "!**/target/**"
        else
                echo "skip: markdownlint-cli2 not installed"
        fi'

# ── 22. Python lint + format (night-cybermaster-1) ─────────────────────────
#        Skip-with-a-line when ruff is not installed; the rule set is
#        the repo's .ruff.toml, an explicit select.
run_section 22 "Python lint + format" \
        bash -c 'if command -v ruff >/dev/null 2>&1; then
                py_files=$(find scripts -name "*.py" -not -path "*/target/*")
                ruff check ${py_files} && ruff format --check ${py_files}
        else
                echo "skip: ruff not installed"
        fi'

# ── 23. Rust version sync (night-oQs-1) ────────────────────────────────────
run_section 23 "Rust version sync" \
        bash scripts/gates/check-rust-version-sync.sh

# ── 24. Legacy names (night-cybermaster-1) ─────────────────────────────────
#        The retired-name wall: a name the project renamed must never
#        ride a living tracked file again — the engine's pre-rename
#        name (every case variant), the pre-oQs-BW1 bot names, the
#        pre-oQs Guard names — in every file's content, line by line
#        and with line breaks folded, and in every file's path. The
#        frozen records (CHANGELOG.md, docs/audits, docs/archive)
#        keep their era by law; the gate's own dictionary is the one
#        self-exclusion.
run_section 24 "Legacy names" \
        bash scripts/gates/check-legacy-names.sh

# ── Verdict ─────────────────────────────────────────────────────────────
echo ""
if [ "${#FAILED_SECTIONS[@]}" -gt 0 ]; then
        echo "GATE-KEEPERS FAIL (${#FAILED_SECTIONS[@]} section(s)):"
        for s in "${FAILED_SECTIONS[@]}"; do
                echo "  - $s"
        done
        exit 1
fi

echo "GATE-KEEPERS OK: all sections green."
exit 0

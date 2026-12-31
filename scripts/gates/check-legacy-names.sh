#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux keyboard-sound tool; no other OS is supported.
#
# ZYLAXION LEGACY-NAMES GATE (night-cybermaster-1)
#
# The retired-name wall: a name the project has renamed must never
# ride a LIVING tracked file again. Refused on three seats:
#   - the engine/architecture's pre-rename name, every case variant
#     (the total rename made it oQs-ZADC — night-cybermaster-1);
#   - the pre-oQs-BW1 bot names (AXP1, ZnQ, gitbot);
#   - the pre-oQs Guard guard names (Dragon Guard, X Guard).
# Each name is refused in the CONTENT of every living tracked file,
# in the FOLDED content of every living text file, and in the PATH of
# every living tracked file. The path seat exists because the rename
# itself moved nineteen files by name: a file NAMED after the old
# engine with clean content rides the tree exactly like a content
# hit, and a wall that only reads content lets it in (night-oQs-1
# closed that gap: a planted path with clean content now fails the
# wall, verified by hand against this gate). The fold seat exists
# because git grep reads a file line by line: a two-word name
# hard-wrapped across a line break ("the Dragon" / "Guard - ...") rode
# past the content seat twice, in two living docs (night-oQs-1 closed
# that gap the same way: a planted fold now fails the wall). Only the
# two-word names can split, so only they are read folded.
#
# The frozen records keep their era by law — dated history is never
# rewritten — so the scan excludes exactly the frozen sets:
#   CHANGELOG.md       the dated history (every entry keeps the names
#                      its era used; the one living-contract entry the
#                      freeze test pins was renamed with the tree)
#   docs/audits/**     the dated audit records
#   docs/archive/**    the archived era docs
# plus this gate's own file — the patterns below spell the retired
# names, and a gate cannot ban its own dictionary.
#
# The patterns are hex-safe: none of the case-insensitive tokens can
# appear inside a hex digest (z, x, p, n, q are not hex characters),
# so no committed hash can trip the wall by accident. The one
# case-sensitive pattern is "X Guard": the capital X names the retired
# CI guard, while a lowercase neighbor ("max guard") is prose, not a
# name. The path patterns are the same tokens with an optional
# separator class for the two-word names, so dragon-guard.yml,
# X_Guard.sh and "dragon guard" all read as the name.
#
# Usage: bash scripts/gates/check-legacy-names.sh

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

EXCLUDES=(
        ':!CHANGELOG.md'
        ':!docs/audits'
        ':!docs/archive'
        ':!scripts/gates/check-legacy-names.sh'
)

hits="$(git grep -n -I -i -E 'zactrix|axp1|znq|gitbot|dragon guard' -- "${EXCLUDES[@]}" || true)"
guard_hits="$(git grep -n -I -F 'X Guard' -- "${EXCLUDES[@]}" || true)"

# The path seat. Only the two frozen directories are excluded: a
# retired token cannot name CHANGELOG.md or this gate, and this gate's
# own path must stay visible to the wall like every other living path.
PATH_EXCLUDES=(
        ':!docs/audits'
        ':!docs/archive'
)
path_hits="$(git ls-files -- "${PATH_EXCLUDES[@]}" \
        | grep -i -E 'zactrix|axp1|znq|gitbot|dragon[-_. ]?guard' || true)"
path_guard_hits="$(git ls-files -- "${PATH_EXCLUDES[@]}" \
        | grep -E 'X[-_. ]?Guard' || true)"

# The fold seat. Every living text file the line seats did not already
# flag is read once more with its newlines folded to spaces, and the
# two two-word names are matched with a whitespace class between their
# words — the shape a hard-wrapped line gives them. "Dragon Guard"
# stays case-insensitive and "X Guard" case-sensitive, exactly as the
# content seat reads them. Text files only, by git grep -I's own rule
# (a NUL byte in the leading block marks a binary), and nothing here is
# anchored to a line number: the report names the file and the fold,
# since a folded name has no single line to point at. A file the line
# seats named is skipped, so one name is reported once, by the seat
# that can point at its line.
fold_hits="$(
        git grep -I -l -e '' -- "${EXCLUDES[@]}" \
        | while IFS= read -r file; do
                if printf '%s\n%s\n' "$hits" "$guard_hits" | grep -q -F "${file}:"; then
                        continue
                fi
                folded="$(tr '\n' ' ' < "$file")"
                if printf '%s' "$folded" | grep -q -i -E 'dragon[[:space:]]+guard'; then
                        printf '%s: (folded across a line break) Dragon Guard\n' "$file"
                elif printf '%s' "$folded" | grep -q -E 'X[[:space:]]+Guard'; then
                        printf '%s: (folded across a line break) X Guard\n' "$file"
                fi
        done
)"

if [ -n "$hits" ] || [ -n "$guard_hits" ] || [ -n "$path_hits" ] || [ -n "$path_guard_hits" ] || [ -n "$fold_hits" ]; then
        echo "LEGACY-NAMES FAIL:"
        if [ -n "$hits" ]; then
                printf '%s\n' "$hits"
        fi
        if [ -n "$guard_hits" ]; then
                printf '%s\n' "$guard_hits"
        fi
        if [ -n "$fold_hits" ]; then
                printf '%s\n' "$fold_hits"
        fi
        if [ -n "$path_hits" ] || [ -n "$path_guard_hits" ]; then
                echo "  (in a tracked path)"
                printf '%s\n' "${path_hits}" "${path_guard_hits}" | sed '/^$/d'
        fi
        echo ""
        echo "  a retired name rides a living file — the rename is law:"
        echo "    the engine is oQs-ZADC, the bot is oQs-BW1, the guards are oQs Guard"
        exit 1
fi

echo "OK: no retired name rides a living file's content (read line by line and folded) or path (the frozen records keep their era)"

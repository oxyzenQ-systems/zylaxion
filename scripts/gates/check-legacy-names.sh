#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux keyboard-sound tool; no other OS is supported.
#
# ZYLAXION LEGACY-NAMES GATE (night-cybermaster-1)
#
# The retired-name wall: a name the project has renamed must never
# ride a LIVING tracked file again. Refused on content, everywhere:
#   - the engine/architecture's pre-rename name, every case variant
#     (the total rename made it oQs-ZADC — night-cybermaster-1);
#   - the pre-oQs-BW1 bot names (AXP1, ZnQ, gitbot);
#   - the pre-oQs Guard guard names (Dragon Guard, X Guard).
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
# name.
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

if [ -n "$hits" ] || [ -n "$guard_hits" ]; then
        echo "LEGACY-NAMES FAIL:"
        if [ -n "$hits" ]; then
                printf '%s\n' "$hits"
        fi
        if [ -n "$guard_hits" ]; then
                printf '%s\n' "$guard_hits"
        fi
        echo ""
        echo "  a retired name rides a living file — the rename is law:"
        echo "    the engine is oQs-ZADC, the bot is oQs-BW1, the guards are oQs Guard"
        exit 1
fi

echo "OK: no retired name rides a living file (the frozen records keep their era)"

#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux keyboard-sound tool; no other OS is supported.
#
# ZYLAXION PR-HYGIENE SWEEP (night-independent-8; keep-signals and the
# branch sweep added in night-master-infra-1, the zejtron lane-janitor
# and zelynic pr-expiry shapes)
#
# The un-blessed weekly PR expiry law, the queue the owner asked
# for: a bot-authored weekly dependency pull request that has sat
# un-merged past its expiry window is noise, and a queue of them is
# spam (the exact multi-month pile the owner refuses to curate by
# hand). This sweep walks the open pull-request queue once, finds
# the lane's own namespace (chore/deps-YYYY-MM-DD - the weekly
# bot ship), and closes every expired one with a dated comment
# that states the law, then deletes its branch. The next Sunday
# lane re-opens a fresh pull request with fresh drift, so expiry
# costs nothing but the stale entry - the queue stays the live
# review queue.
#
# The keep signals (night-master-infra-1, the zelynic pr-expiry
# law): the 24h window is about the OWNER's inaction, never about
# the owner's intent to keep. A pull request the owner signaled
# is never expired, whatever its age:
#   - APPROVED  - an approving review; the owner wants it (the
#                 merge is then the platform's business, not this
#                 lane's)
#   - draft     - the parking brake; reported, never closed
#   - pr-keep   - the explicit label, for the rare want-it-live
#                 without approval
# A pull request carrying none of the three and older than the
# window is expired debris - the exact "auto self-delete when not
# approved within 24h" law.
#
# The branch sweep (night-master-infra-1, the zejtron lane-janitor
# law): a lane branch no open pull request claims is debris. The
# ship deletes its branch on both endings it witnesses (merged,
# red-closed), but a ship whose pull-request step died mid-flight
# pushed a branch no witness ever owns - and a same-day supersede
# only ever deletes the SAME day's branch, so a dead day's branch
# lingered forever. One rule covers the linger shapes - merged
# (the auto-delete gap on bot merges), closed (a refused delete),
# orphaned (a push whose pull request never opened). Two guards
# keep the rule from ever biting a live ship:
#   - the open-pull guard: a branch an OPEN pull request claims is
#     never touched, whatever its prefix;
#   - the tip-age guard: a lane branch whose tip commit is younger
#     than PR_HYGIENE_MIN_TIP_AGE_SEC (default 5400, 90 minutes -
#     the zejtron number) is skipped: a sweep that pushed its
#     branch seconds ago and has not opened its pull request yet
#     must never lose the branch to this sweep.
#
# Zero-secret by construction: REST + curl + jq only, no gh, no
# standing PAT - the caller's GITHUB_TOKEN (CI) or any token with
# pull-requests:write (the owner's seat) is the only credential in
# play, and the API version header rides every read and write.
#
# Honesty rules (the zelynic lineage, same law the actions-pin
# engine carries): a verdict that cannot be reached - offline,
# rate-limited, unparsable - is an honest SKIP and a hard stop:
# a hygiene lane that cannot see the queue must never guess at
# it, one that cannot prove a close must report and continue
# (the next sweep retries), and one that cannot prove a branch
# old never deletes it (fail-closed hygiene - never destroy what
# cannot be proven old). Expiry is computed from the PR's own
# created_at (a UTC API fact, never the runner clock).
#
# The dry lane (default) reads and reports; --apply performs the
# closes and the branch deletions; PR_HYGIENE_EXPIRY_HOURS tunes
# the window (default 24).
#
# Usage:
#   bash scripts/ci/pr-hygiene.sh                # read the verdict
#   bash scripts/ci/pr-hygiene.sh --apply        # close + sweep
#   PR_HYGIENE_EXPIRY_HOURS=0 bash scripts/ci/pr-hygiene.sh --apply
# Tunables (env, optional):
#   PR_HYGIENE_EXPIRY_HOURS     default 24
#   PR_HYGIENE_MIN_TIP_AGE_SEC  default 5400 (the branch-sweep guard)
#   GITHUB_TOKEN                REST credential (required)

set -euo pipefail

# The root-owned __pycache__ wall, shell layer: no repo-local
# bytecode at any privilege level.
export PYTHONDONTWRITEBYTECODE=1

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

API_ROOT="https://api.github.com"
REPO_PATH="/repos/${GITHUB_REPOSITORY:-oxyzenQ-systems/zylaxion}"
DEFAULT_EXPIRY_HOURS=24
DEFAULT_MIN_TIP_AGE_SEC=5400

MODE="read"
for arg in "$@"; do
    case "${arg}" in
    --apply) MODE="apply" ;;
    -h | --help)
        sed -n '2,56p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
        exit 0
        ;;
    *)
        echo "pr-hygiene: unknown argument '${arg}' (--apply is the one seat)" >&2
        exit 2
        ;;
    esac
done

if [ -z "${GITHUB_TOKEN:-}" ]; then
    echo "pr-hygiene: GITHUB_TOKEN is empty - the sweep refuses to read anonymously" >&2
    exit 2
fi
AUTH=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
COMMON=(-H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28")

# The color tiers land inline (the same bytes the actions-pin
# engine renders): red close, yellow skip, green keep.
readonly C_RED=$'\033[0;31m'
readonly C_GREEN=$'\033[0;32m'
readonly C_YELLOW=$'\033[0;33m'
readonly C_NC=$'\033[0m'

api() {
    # api <method> <path> [data] -> sets API_STATUS / API_BODY.
    local method="$1" path="$2" data="${3:-}"
    local args=("${AUTH[@]}" "${COMMON[@]}" -sS --max-time 15 \
        -X "$method" -w $'\n%{http_code}' "${API_ROOT}${path}")
    [ -n "$data" ] && args+=(-H "Content-Type: application/json" -d "$data")
    local out
    out="$(curl "${args[@]}" 2> /dev/null)" || { API_STATUS=000; API_BODY=""; return 1; }
    API_STATUS="${out##*$'\n'}"
    API_BODY="${out%$'\n'*}"
    return 0
}

# The lane namespace, one spelling everywhere (the expiry filter,
# the branch sweep, the ship's own branch name): chore/deps-<date>,
# with the historical rust-deps- spelling grandfathered.
readonly LANE_RE='^chore/(rust-)?deps-[0-9]{4}-[0-9]{2}-[0-9]{2}$'

# ── pass 1: read the queue (the one list call) ───────────────────────────
if ! api GET "${REPO_PATH}/pulls?state=open&per_page=100"; then
    echo -e "pr-hygiene: the queue is unreachable - honest skip, nothing touched" >&2
    exit 0
fi
if [ "$API_STATUS" != "200" ]; then
    echo -e "pr-hygiene: the queue answered HTTP ${API_STATUS} - honest skip, nothing touched" >&2
    exit 0
fi
if ! printf '%s' "$API_BODY" | jq -e 'type == "array"' > /dev/null 2>&1; then
    echo -e "pr-hygiene: the queue's answer did not parse - honest skip, nothing touched" >&2
    exit 0
fi

total_open="$(printf '%s' "$API_BODY" | jq 'length')"
echo "pr-hygiene (mode: ${MODE}, expiry: ${PR_HYGIENE_EXPIRY_HOURS:-$DEFAULT_EXPIRY_HOURS}h): ${total_open} open pull request(s)"

# ── pass 1: classify - the lane namespace, the age, the keep signals ────
# The filter is one jq pass over the queue: a PR is a CANDIDATE when
# its head ref name is the dated weekly namespace, it is not a draft
# (the parking brake), and its age exceeds the window. created_at is
# the PR's own UTC fact; "now" comes from date -u at classification
# time (same sweep, one clock read). An unparseable created_at can
# never prove a PR old, so the fromdate rides jq's try (a PR whose
# age cannot be read is kept - never expire what cannot be proven
# old, the zejtron fail-closed hygiene law).
NOW="$(date -u +%s)"
EXPIRY_SECONDS=$(( ${PR_HYGIENE_EXPIRY_HOURS:-$DEFAULT_EXPIRY_HOURS} * 3600 ))

candidates_json="$(printf '%s' "$API_BODY" | jq --argjson now "$NOW" --argjson exp "$EXPIRY_SECONDS" --arg lane "$LANE_RE" '
    [.[] | select(
        (.head.ref | test($lane))
        and ((.draft // false) | not)
        and ((.created_at | sub("\\.[0-9]+Z$"; "Z") | fromdate?) as $t
             | ($t != null) and (($now - $t) > $exp))
    ) | {number, head_ref: .head.ref, created_at, age_hours: (($now - (.created_at | sub("\\.[0-9]+Z$"; "Z") | fromdate? // 0)) / 3600 | floor)}]')"

count="$(printf '%s' "$candidates_json" | jq 'length')"

kept_lanes=0
if [ "$total_open" != "0" ] && [ "$count" = "0" ]; then
    # Narrate the keeps: every open lane PR this pass is NOT expiring,
    # with its reason - the sweep's verdicts are always spoken.
    kept_lanes="$(printf '%s' "$API_BODY" | jq --argjson now "$NOW" --argjson exp "$EXPIRY_SECONDS" --arg lane "$LANE_RE" '
        [.[] | select(.head.ref | test($lane)) | select(
            ((.draft // false))
            or (((.created_at | sub("\\.[0-9]+Z$"; "Z") | fromdate? // 0) as $t
                 | ($now - $t) <= $exp))) ] | length')"
    echo -e "  ${C_GREEN}no expired weekly PRs - ${total_open} open, ${kept_lanes} lane PR(s) kept (inside the window, a draft, or signaled)${C_NC}"
fi

printf '%s' "$candidates_json" | jq -r '.[] | "  \(.number)\t\(.head_ref)\tage \(.age_hours)h"'

# ── pass 1: the apply seat ───────────────────────────────────────────────
if [ "$MODE" = "read" ] && [ "$count" != "0" ]; then
    echo -e "  ${C_YELLOW}${count} expired weekly PR(s) - close with: bash scripts/ci/pr-hygiene.sh --apply${C_NC}"
fi

keep_signal() {
    # keep_signal <number> -> echoes the keep reason, or nothing.
    # The owner's signals: an approving review, the pr-keep label.
    # (The draft signal already rode the classification pass.)
    local number="$1" reviews labels
    if api GET "${REPO_PATH}/pulls/${number}/reviews"; then
        if [ "$API_STATUS" = "200" ] \
            && printf '%s' "$API_BODY" | jq -e '[.[] | select(.state == "APPROVED")] | length > 0' >/dev/null 2>&1; then
            echo "approved"
            return 0
        fi
    fi
    if api GET "${REPO_PATH}/issues/${number}/labels"; then
        if [ "$API_STATUS" = "200" ] \
            && printf '%s' "$API_BODY" | jq -e 'map(.name) | index("pr-keep") != null' >/dev/null 2>&1; then
            echo "pr-keep label"
            return 0
        fi
    fi
    return 1
}

closed=0
failed=0
while IFS=$'\t' read -r number head_ref age_hours; do
    [ -n "$number" ] || continue
    # The keep signals, checked before any write: a pull request the
    # owner signaled is never expired, whatever its age.
    if reason="$(keep_signal "$number")"; then
        echo -e "  ${C_GREEN}keep #${number}${C_NC} (${head_ref}) - ${reason}, the owner's signal"
        continue
    fi
    if [ "$MODE" = "read" ]; then
        echo -e "  ${C_YELLOW}would expire #${number}${C_NC} (${head_ref}, age ${age_hours}h, no keep signal)"
        continue
    fi
    comment="The weekly PR expiry law (night-independent-8): this pull request sat un-merged for ${age_hours}h past its opening (the window is ${PR_HYGIENE_EXPIRY_HOURS:-$DEFAULT_EXPIRY_HOURS}h) with no approving review, no draft, and no pr-keep label, so the hygiene sweep closes it and deletes its branch. Nothing is lost: the next Sunday lane re-opens a fresh pull request carrying the week's fresh drift - the open queue stays the live review queue. To keep a weekly pull request alive: approve it, convert it to a draft, or label it pr-keep. The law is the method, never the actor."
    body="$(printf '%s' "{\"body\": $(printf '%s' "$comment" | jq -Rs .)}")"
    if ! api POST "${REPO_PATH}/issues/${number}/comments" "$body" \
        || [ "$API_STATUS" != "201" ]; then
        echo -e "  ${C_YELLOW}skip #${number}${C_NC} - the comment answered HTTP ${API_STATUS}, nothing written"
        failed=$((failed + 1))
        continue
    fi
    # The close itself is PATCH state=closed (the REST shape the
    # first live proof corrected: DELETE /pulls/:number answers
    # 404 - there is no delete-a-pull-request endpoint, closing is
    # a state transition).
    if ! api PATCH "${REPO_PATH}/pulls/${number}" '{"state":"closed"}' \
        || [ "$API_STATUS" != "200" ]; then
        # The close failed: the comment already landed, the PR stays
        # open for the next sweep (or the owner's own merge).
        echo -e "  ${C_YELLOW}skip #${number}${C_NC} - the close answered HTTP ${API_STATUS} (comment landed, PR stays for the next sweep)"
        failed=$((failed + 1))
        continue
    fi
    # The branch delete rides its own endpoint, the ref spelled
    # URL-encoded (the slash in the branch name must survive the
    # path). A missing branch (already deleted by hand) is a win,
    # not a failure - the queue entry is gone either way.
    ref_path="${REPO_PATH}/git/refs/heads/$(printf '%s' "$head_ref" | sed 's[/[%2F[g')"
    if api DELETE "$ref_path" && { [ "$API_STATUS" = "204" ] || [ "$API_STATUS" = "200" ]; }; then
        echo -e "  ${C_RED}closed #${number}${C_NC} (${head_ref}, age ${age_hours}h) - branch deleted"
    else
        echo -e "  ${C_RED}closed #${number}${C_NC} (${head_ref}, age ${age_hours}h) - branch delete answered HTTP ${API_STATUS} (already gone or protected; the queue entry is closed)"
    fi
    closed=$((closed + 1))
done < <(printf '%s' "$candidates_json" | jq -r '.[] | [.number, .head_ref, .age_hours] | @tsv')

echo "pr-hygiene pass 1 (expiry): ${closed} closed, ${failed} skipped, ${kept_lanes} kept (window ${PR_HYGIENE_EXPIRY_HOURS:-$DEFAULT_EXPIRY_HOURS}h, mode ${MODE})"
# A sweep that closed NOTHING while candidates existed and the mode
# was apply leaves the queue in the exact spam state this lane
# exists to prevent, so that shape fails the lane and names itself
# (every close refused = the API seat is broken - CALL OWNER).
if [ "$MODE" = "apply" ] && [ "$count" != "0" ] && [ "$closed" = "0" ]; then
    exit 1
fi

# ── pass 2: the branch sweep (a lane branch no open pull request ─────────
#    claims is debris - night-master-infra-1, the zejtron lane-janitor)
# The open-pull guard: heads a live pull request claims, re-read
# after the expiry pass so a pull request closed above frees its
# branch for this pass in the same run.
if ! api GET "${REPO_PATH}/pulls?state=open&per_page=100"; then
    echo -e "pr-hygiene: the queue is unreachable for the branch sweep - honest skip" >&2
    exit 0
fi
if [ "$API_STATUS" != "200" ]; then
    echo -e "pr-hygiene: the queue answered HTTP ${API_STATUS} for the branch sweep - honest skip" >&2
    exit 0
fi
open_heads="$(printf '%s' "$API_BODY" | jq -r '.[].head.ref' | sort -u)"

# The lane branches, from the branch list.
if ! api GET "${REPO_PATH}/branches?per_page=100"; then
    echo -e "pr-hygiene: the branch list is unreachable - honest skip, nothing deleted" >&2
    exit 0
fi
if [ "$API_STATUS" != "200" ]; then
    echo -e "pr-hygiene: the branch list answered HTTP ${API_STATUS} - honest skip, nothing deleted" >&2
    exit 0
fi
lane_branches="$(printf '%s' "$API_BODY" | jq -r --arg lane "$LANE_RE" \
    '.[] | select(.name | test($lane)) | [.name, .commit.sha] | @tsv')"

swept=0
swept_failed=0
while IFS=$'\t' read -r branch tip; do
    [ -n "$branch" ] || continue
    if printf '%s\n' "$open_heads" | grep -qxF "$branch"; then
        continue
    fi
    # The tip-age guard reads the commit the branch points at; a
    # commit that cannot be aged is never deleted (fail-closed
    # hygiene: never destroy what cannot be proven old).
    if ! api GET "${REPO_PATH}/commits/${tip}"; then
        echo -e "  ${C_YELLOW}keep ${branch}${C_NC} - the tip commit could not be read (never delete what cannot be proven old)"
        continue
    fi
    tip_age="$(printf '%s' "$API_BODY" | jq -r \
        '.commit.committer.date // empty' 2>/dev/null \
        | { read -r d; [ -n "${d:-}" ] && date -u -d "$d" +%s 2>/dev/null || echo ""; })"
    if [ -z "${tip_age:-}" ]; then
        echo -e "  ${C_YELLOW}keep ${branch}${C_NC} - the tip commit could not be aged (never delete what cannot be proven old)"
        continue
    fi
    if (( NOW - tip_age < ${PR_HYGIENE_MIN_TIP_AGE_SEC:-$DEFAULT_MIN_TIP_AGE_SEC} )); then
        echo -e "  ${C_GREEN}keep ${branch}${C_NC} (tip age $(( NOW - tip_age ))s - a ship may still be mid-flight)"
        continue
    fi
    if [ "$MODE" = "read" ]; then
        echo -e "  ${C_YELLOW}would sweep ${branch}${C_NC} ($(( NOW - tip_age ))s old, no open pull request claims it)"
        swept=$((swept + 1))
        continue
    fi
    ref_path="${REPO_PATH}/git/refs/heads/$(printf '%s' "$branch" | sed 's[/[%2F[g')"
    if api DELETE "$ref_path" && { [ "$API_STATUS" = "204" ] || [ "$API_STATUS" = "200" ]; }; then
        echo -e "  ${C_RED}swept ${branch}${C_NC} ($(( NOW - tip_age ))s old, no open pull request claims it)"
        swept=$((swept + 1))
    else
        echo -e "  ${C_YELLOW}refused ${branch}${C_NC} - the delete answered HTTP ${API_STATUS} (stays for the next sweep)"
        swept_failed=$((swept_failed + 1))
    fi
done <<< "$lane_branches"

echo "pr-hygiene pass 2 (branch sweep): ${swept} swept, ${swept_failed} refused (tip-age guard ${PR_HYGIENE_MIN_TIP_AGE_SEC:-$DEFAULT_MIN_TIP_AGE_SEC}s, mode ${MODE})"
exit 0

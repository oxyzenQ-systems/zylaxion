#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux eBPF tool; no other OS is supported.
#
# ZYLAXION COMMIT TRAILER GATE (night-cybermaster-1)
#
# The commit-msg arm of the attribution contract: a tool vendor's
# attribution line never rides a commit. Every trailer git parses out
# of a commit message (git interpret-trailers --parse — git's own
# parser, so prose mentions never count and key case never matters)
# is tested against an anchored vendor denylist. The owner's own
# agent identity (the oQs- family) and human co-authors pass.
#
# The owner's rule: an AI the owner built may co-author; a
# third-party vendor's AI may not. A trailer that names a vendor —
# by its domain inside <...>, or by its agent name at the head of the
# value — fails the commit.
#
# Anchoring, on purpose:
#   - domains match ONLY inside <...> angle brackets, so a URL
#     trailer (See-Also: https://z.ai/...) is never an identity;
#   - names match ONLY at the start of the value and end on a word
#     boundary, so look-alikes (Z CLIne, Claudette) pass;
#   - the owner allowlist is tested first and always wins.
#
# Seats (one implementation, every place a commit could slip through):
#   - commit time: .githooks/commit-msg (core.hooksPath=.githooks,
#     self-installed by gate-keepers.sh) exec's this gate on the
#     message file git hands it;
#   - wholesale time: gate-keepers.sh runs --check on HEAD, and the
#     CI gate-keepers lane runs that same wholesale pass;
#   - --no-verify is git's own contract, not a hole here: the
#     wholesale run still sees the commit before a push.
#
# Usage:
#   bash scripts/gates/check-commit-trailers.sh <message-file>   # hook mode
#   bash scripts/gates/check-commit-trailers.sh --check         # scan HEAD
#   bash scripts/gates/check-commit-trailers.sh --self-test     # fixture matrix
set -euo pipefail

# ── the denylist ───────────────────────────────────────────────────────────
# Vendor identity domains. Each entry is a regex fragment matched
# ONLY when it is the tail of an address inside <...> angle brackets
# ("<x@z.ai>", "<x@mail.z.ai>"), so a hostname in a URL never
# matches and a look-alike domain ("notz.ai", "z.ai.evil.example")
# cannot either: the fragment must be preceded by "@" or "." and
# followed by ">".
VENDOR_DOMAINS=(
        'z\.ai'
        'anthropic\.com'
        'openai\.com'
        'x\.ai'
        'mistral\.ai'
        'cohere\.com'
        'deepmind\.com'
        'perplexity\.ai'
        'cursor\.com'
        'codeium\.com'
        'cline\.bot'
)

# Vendor agent names that ride a SHARED domain (a github.com noreply
# address, a google.com address), where a domain rule would be too
# broad. Matched at the start of the trailer value, ending on a word
# boundary. Vendors with a dedicated domain are caught by the list
# above and deliberately absent here, so a human co-author who
# happens to share a vendor's first name is never a false positive.
VENDOR_NAMES=(
        'Z CLI'
        'Z\.ai CLI'
        'Copilot'
        'GitHub Copilot'
        'Gemini'
        'Gemini CLI'
        'ChatGPT'
        'Cursor'
        'Windsurf'
        'Cline'
        'Roo Code'
        'Amazon Q'
)

# The owner's identities: any trailer carrying one of these passes
# before the denylist is consulted. The oQs- prefix is the owner's
# own agent family (oQs-BW1, oQs-7.1-cosmic, ...), by design.
OWNER_ALLOW=(
        'oxyzenQ'
        'oQs-'
        'rezky_nightky'
        'oxyzenQ-systems\.private'
)

# ── the test ───────────────────────────────────────────────────────────────
# Prints every offending trailer (one per line, with the rule it hit)
# and returns the number of findings as the exit status.
scan_message() {
        local message_file="$1"
        local findings=0
        local trailer key value rule fragment

        while IFS= read -r trailer; do
                [ -n "$trailer" ] || continue
                key="${trailer%%:*}"
                value="${trailer#*:}"
                value="${value# }"

                for fragment in "${OWNER_ALLOW[@]}"; do
                        if printf '%s' "$value" | grep -qiE "$fragment"; then
                                continue 2
                        fi
                done

                rule=""
                for fragment in "${VENDOR_DOMAINS[@]}"; do
                        if printf '%s' "$value" | grep -qiE "<[^>]*[.@]${fragment}>"; then
                                rule="vendor domain (${fragment//\\/})"
                                break
                        fi
                done
                if [ -z "$rule" ]; then
                        for fragment in "${VENDOR_NAMES[@]}"; do
                                if printf '%s' "$value" | grep -qiE "^${fragment}([^A-Za-z0-9]|$)"; then
                                        rule="vendor agent name (${fragment//\\/})"
                                        break
                                fi
                        done
                fi

                if [ -n "$rule" ]; then
                        findings=$((findings + 1))
                        printf '    %s: %s  <- %s\n' "$key" "$value" "$rule"
                fi
        done < <(git interpret-trailers --parse < "$message_file")

        return "$findings"
}

report() {
        local scope="$1"
        local message_file="$2"
        local findings=0

        scan_message "$message_file" || findings=$?

        if [ "$findings" -gt 0 ]; then
                echo "FAIL: commit trailer gate — ${findings} vendor attribution trailer(s) on ${scope}"
                echo "      a tool vendor's attribution line never rides a commit; strip the"
                echo "      trailer(s) above (the owner's own oQs- agent and human co-authors pass)"
                return 1
        fi
        echo "OK: commit trailer gate — no vendor attribution trailer on ${scope}"
}

# ── self-test (the fixture matrix) ─────────────────────────────────────────
# Every fixture is a full commit message; expected is 0 (pass) or
# non-zero (reject). The matrix covers the owner shape, every rule,
# every anchoring claim, and the look-alikes.
self_test() {
        local tmp
        tmp="$(mktemp -d)"
        trap 'rm -rf "$tmp"' RETURN

        local owner_sob='Signed-off-by: rezky_nightky (oxyzenQ) <130107241+oxyzenQ@users.noreply.github.com>'
        local owner_agent='Co-Authored-By: oQs-7.1-cosmic (796T-p custom neuralzen) <noreply@oxyzenQ-systems.private>'

        local -a names expect bodies
        local n=0

        add() {
                names+=("$1")
                expect+=("$2")
                bodies+=("$3")
                n=$((n + 1))
        }

        add "owner shape (sign-off + own agent)" 0 \
"Internal research: night-x. do the thing

${owner_sob}
${owner_agent}"

        add "owner shape (sign-off only)" 0 \
"Internal research: night-x. do the thing

${owner_sob}"

        add "planted vendor trailer (Z CLI)" 1 \
"Internal research: night-x. do the thing

${owner_sob}
Co-Authored-By: Z CLI <noreply@z.ai>"

        add "vendor address under a human-looking name" 1 \
"Internal research: night-x. do the thing

Co-Authored-By: Alice <noreply@anthropic.com>"

        add "vendor subdomain" 1 \
"Internal research: night-x. do the thing

Co-Authored-By: Bob <bob@mail.z.ai>"

        add "vendor named in prose only" 0 \
"Internal research: night-x. do the thing

The first draft came out of Z CLI and was reworked by hand;
no vendor identity rides the trailer block.

${owner_sob}"

        add "human co-author" 0 \
"Internal research: night-x. do the thing

${owner_sob}
Co-Authored-By: Jane Doe <jane@example.com>"

        add "look-alike names and domains" 0 \
"Internal research: night-x. do the thing

${owner_sob}
Co-Authored-By: Z CLIne <zcline@example.com>
Co-Authored-By: Claudette <claudette@example.com>
Co-Authored-By: Copilotte <c@example.com>
Co-Authored-By: Mallory <x@notz.ai>
Co-Authored-By: Mallory <x@z.ai.evil.example>"

        add "lowercase key, vendor domain (Codex)" 1 \
"Internal research: night-x. do the thing

Co-authored-by: OpenAI Codex <codex@openai.com>
${owner_sob}"

        add "vendor riding the sign-off slot" 1 \
"Internal research: night-x. do the thing

Signed-off-by: Z CLI <noreply@z.ai>
${owner_agent}"

        add "URL trailer on a vendor host (not an identity)" 0 \
"Internal research: night-x. do the thing

See-Also: https://z.ai/some/doc
${owner_sob}"

        add "agent name on a shared domain (Copilot)" 1 \
"Internal research: night-x. do the thing

${owner_sob}
Co-authored-by: GitHub Copilot <198982749+Copilot@users.noreply.github.com>"

        local passed=0 failed=0 i file got
        for i in "${!names[@]}"; do
                file="${tmp}/msg-${i}.txt"
                printf '%s\n' "${bodies[$i]}" > "$file"
                got=0
                scan_message "$file" >/dev/null || got=$?
                if { [ "${expect[$i]}" -eq 0 ] && [ "$got" -eq 0 ]; } || \
                   { [ "${expect[$i]}" -ne 0 ] && [ "$got" -ne 0 ]; }; then
                        passed=$((passed + 1))
                        echo "  PASS  ${names[$i]}"
                else
                        failed=$((failed + 1))
                        echo "  FAIL  ${names[$i]} (expected $( [ "${expect[$i]}" -eq 0 ] && echo pass || echo reject ), got $( [ "$got" -eq 0 ] && echo pass || echo reject ))"
                fi
        done

        echo "commit trailer gate fixture matrix: ${passed} passed, ${failed} failed"
        [ "$failed" -eq 0 ]
}

# ── entry ──────────────────────────────────────────────────────────────────
case "${1:-}" in
        --self-test)
                self_test
                ;;
        --check)
                if ! git rev-parse --verify HEAD >/dev/null 2>&1; then
                        echo "OK: commit trailer gate — no HEAD on this branch yet"
                        exit 0
                fi
                tmp="$(mktemp)"
                trap 'rm -f "$tmp"' EXIT
                git log -1 --format='%B' HEAD > "$tmp"
                report "HEAD" "$tmp"
                ;;
        --help|-h)
                sed -n '/^# Usage:/,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'
                ;;
        -*|"")
                echo "ERROR: expected a commit-message file, --check, or --self-test (got: '${1:-}')" >&2
                exit 2
                ;;
        *)
                if [ ! -r "$1" ]; then
                        echo "ERROR: cannot read message file: $1" >&2
                        exit 2
                fi
                report "the message" "$1"
                ;;
esac

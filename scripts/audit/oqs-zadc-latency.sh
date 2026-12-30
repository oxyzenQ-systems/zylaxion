#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux keyboard-sound tool; no other OS is supported.
#
# oqs-zadc-latency.sh — night-frontier-Z8, PROOF 10: the keystroke-to-
# audible latency ledger. The HOST-side wrapper.
#
# The lane's engine lives in the audit harness (the --latency-userland
# and --latency-ledger modes): both legs ride the CLOCK_MONOTONIC
# domain the tap itself stamps (bpf_ktime_get_ns / 1000) — never a
# host wall-clock anchor:
#
#   --userland  the production loop's accept hop: synthetic KeyEvents
#               through the same crossbeam channel the player's kernel
#               bridge feeds, into the REAL parked-wait render loop.
#               No root, no audio device required (the stub tier is
#               labeled on its rows). The CI-runnable half.
#
#   --kernel    the kernel-stamp -> first-consumer-visible hop: the
#               production tap body through the PROOF 7 lane's own
#               parser and raw bpf() syscalls, one BPF_PROG_TEST_RUN
#               per synthetic press, the record read through the
#               persistent mmap consumer, both stamps in one clock
#               domain, the anti-gimmick gates on every row. Root +
#               a kernel whose test run answers (the 5.15 floor
#               measures; refusals are classified as recorded skips).
#
# The e2e micro-VM guest runs both legs directly
# (scripts/ci/supermassive-init.sh, beside PROOF 7 and PROOF 9) —
# this wrapper is the host convenience with the same preconditions.
#
# Usage:
#   scripts/audit/oqs-zadc-latency.sh            # both legs (the kernel leg skips honestly without root)
#   scripts/audit/oqs-zadc-latency.sh --userland # the userland leg only
#   scripts/audit/oqs-zadc-latency.sh --kernel   # the kernel leg only
#
# Environment:
#   TAP_OBJECT      the production tap object
#                   (default: ebpf-prebuilt/zylaxion-tap.o)
#
# Exit code: 0 when every requested leg passes (or skips honestly),
# 1 when a requested leg fails its gates.

set -uo pipefail
cd "$(dirname "$0")/../.."

TAP_OBJECT="${TAP_OBJECT:-ebpf-prebuilt/zylaxion-tap.o}"
LEG="${1:---both}"

run_userland() {
        cargo run --release -q --manifest-path scripts/audit/harness/Cargo.toml -- \
                --latency-userland
}

run_kernel() {
        # The mode prints its own honest skip row without root; the
        # wrapper only adds the object-presence precondition.
        if [ ! -r "$TAP_OBJECT" ]; then
                echo "Z8 KERNEL: SKIP — the production tap object is missing at $TAP_OBJECT"
                return 0
        fi
        cargo run --release -q --manifest-path scripts/audit/harness/Cargo.toml -- \
                --latency-ledger "$TAP_OBJECT"
}

rc=0
case "$LEG" in
--userland)
        run_userland || rc=1
        ;;
--kernel)
        run_kernel || rc=1
        ;;
--both)
        run_userland || rc=1
        run_kernel || rc=1
        ;;
*)
        echo "usage: $0 [--userland|--kernel|--both]" >&2
        exit 2
        ;;
esac
exit "$rc"

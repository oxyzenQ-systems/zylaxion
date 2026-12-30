#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux keyboard-sound tool; no other OS is supported.
#
# oqs-zadc-energy.sh — night-frontier-Z9, PROOF 11: the energy
# ledger. The HOST-side wrapper.
#
# The ENERGY axis entry 50 left implicit: the C-state witness proved
# the cores rest through silence; this ledger prices the same
# regimes in JOULES — idle watts (tap attached vs detached), storm
# watts, and the marginal microjoules per keystroke, decomposed into
# the render-path share (the userland legs) and the tap's own share
# (the kernel leg). The instrument is the package energy counter the
# kernel exposes through /sys/class/powercap (RAPL, x86-64); the
# tier label rides every row:
#
#   --userland  the production loop's parked and storm windows —
#               idle watts, storm watts, marginal uJ/press (the
#               render path's share), the parked-frames-zero
#               witness, and the everywhere-real CPU-time rows.
#               No root, no audio device required (the null sink
#               tier is labeled on the rows). The axis label rides
#               --energy-label; run it once with the production tap
#               attached and once detached to price the axis.
#
#   --kernel    the tap's own share: the production tap body
#               through the PROOF 7 lane, a TEST_RUN storm with the
#               events ring drained (the production posture), the
#               marginal uJ per execution, the STATS_TOTAL witness.
#               Root; an unprivileged host reads the honest SKIP.
#
#   --fingerprint   PROOF 12's row: the verifier's own statistics
#               on this kernel (insns processed, passes, log
#               bytes, load duration, the raw summary tail) — the
#               LTS drift tripwire, recorded, never gated. Root.
#
# The e2e micro-VM guest runs the same modes directly
# (scripts/ci/supermassive-init.sh, beside PROOF 7 and PROOF 10) —
# this wrapper is the host convenience with the same preconditions.
#
# Usage:
#   scripts/audit/oqs-zadc-energy.sh                    # both energy legs
#   scripts/audit/oqs-zadc-energy.sh --userland          # the userland legs only
#   scripts/audit/oqs-zadc-energy.sh --fingerprint       # the verifier row
#
# Environment:
#   TAP_OBJECT              the production tap object
#                           (default: ebpf-prebuilt/zylaxion-tap.o)
#   ZYLAXION_POWERCAP_SYSFS the sysfs-tree override — the
#                           synthetic-counter tier's door; the tier
#                           label rides every row, so a fixture tree
#                           can never masquerade as physics.
#
# Exit code: 0 when every requested leg passes (or skips honestly),
# 1 when a requested leg fails its gates.

set -uo pipefail
cd "$(dirname "$0")/../.."

TAP_OBJECT="${TAP_OBJECT:-ebpf-prebuilt/zylaxion-tap.o}"
LEG="${1:---both}"

run_userland() {
	cargo run --release -q --manifest-path scripts/audit/harness/Cargo.toml -- \
		--energy-ledger
}

run_kernel() {
	# The mode prints its own honest skip row without root; the
	# wrapper only adds the object-presence precondition.
	if [ ! -r "$TAP_OBJECT" ]; then
		echo "Z9 ENERGY KERNEL: SKIP — the production tap object is missing at $TAP_OBJECT"
		return 0
	fi
	cargo run --release -q --manifest-path scripts/audit/harness/Cargo.toml -- \
		--energy-kernel "$TAP_OBJECT"
}

run_fingerprint() {
	if [ ! -r "$TAP_OBJECT" ]; then
		echo "Z9 VERIFIER-FP: SKIP — the production tap object is missing at $TAP_OBJECT"
		return 0
	fi
	cargo run --release -q --manifest-path scripts/audit/harness/Cargo.toml -- \
		--verifier-fingerprint "$TAP_OBJECT"
}

rc=0
case "$LEG" in
--userland)
	run_userland || rc=1
	;;
--kernel)
	run_kernel || rc=1
	;;
--fingerprint)
	run_fingerprint || rc=1
	;;
--both)
	run_userland || rc=1
	run_kernel || rc=1
	;;
*)
	echo "usage: $0 [--userland|--kernel|--fingerprint|--both]" >&2
	exit 2
	;;
esac
exit "$rc"

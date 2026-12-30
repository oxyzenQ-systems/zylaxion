#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
# SPDX-License-Identifier: AGPL-3.0-only OR Commercial
# OS: Linux only — zylaxion is a Linux eBPF tool; no other OS is supported.
#
# ZYLAXION RUST VERSION SYNC CHECK (night-oQs-1, the zyntralium gate
# check-rust-version-sync.sh, stable family)
#
# The stable toolchain is pinned by hand in four places, and a bump
# that touches three of them is a silent drift: CI installs one
# toolchain while the manifest declares another, and the mismatch
# surfaces only on a lane that happens to compile against the
# wrong one. This gate holds the pins equal:
#
#   1. rust-toolchain.toml   channel = "X.Y.Z"   — the authoritative pin
#   2. Cargo.toml            rust-version        — must equal the channel
#                                               (the owner pins the floor
#                                               and the default to the
#                                               same full version)
#   3. .github/workflows/*.yml  RUST_VERSION: "X.Y.Z"   — a CI install pin
#   4. .github/workflows/*.yml  toolchain: X.Y.Z       — a dtolnay install
#
# The channel must be a concrete X.Y.Z (the dormant-mode policy: an
# alias - stable, beta, nightly - floats under a future release). The
# dated eBPF nightly is a separate family with its own seat: the
# prebuilt parity gate owns it (regenerate-ebpf-prebuilt.sh --check
# compares ebpf/rust-toolchain.toml against the manifest's pin).
#
# Usage: bash scripts/gates/check-rust-version-sync.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

FAILED=0

CHANNEL="$(sed -n 's/^channel = "\(.*\)"$/\1/p' rust-toolchain.toml)"
if [ -z "$CHANNEL" ]; then
        echo "FAIL: could not parse channel from rust-toolchain.toml"
        exit 1
fi
if ! printf '%s' "$CHANNEL" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
        echo "FAIL: rust-toolchain.toml channel = \"$CHANNEL\" is not a concrete X.Y.Z pin"
        echo "      (dormant-mode policy: an alias floats under a future release)"
        exit 1
fi
echo "authoritative pin: rust-toolchain.toml channel = \"$CHANNEL\""

MSRV="$(sed -n 's/^rust-version = "\(.*\)"$/\1/p' Cargo.toml)"
if [ "$MSRV" != "$CHANNEL" ]; then
        echo "FAIL: Cargo.toml rust-version = \"$MSRV\" — expected \"$CHANNEL\" (the channel)"
        FAILED=$((FAILED + 1))
else
        echo "OK: Cargo.toml rust-version = \"$MSRV\""
fi

# Every CI install pin, both spellings, in every workflow.
while IFS=: read -r file line value; do
        if [ "$value" != "$CHANNEL" ]; then
                echo "FAIL: $file:$line pins \"$value\" — expected \"$CHANNEL\" (the channel)"
                FAILED=$((FAILED + 1))
        else
                echo "OK: $file:$line pins \"$value\""
        fi
done < <(grep -nE '^\s*(RUST_VERSION: *"|toolchain: *)[0-9]+\.[0-9]+\.[0-9]+' \
        .github/workflows/*.yml \
        | sed -E 's/^([^:]+):([0-9]+):.*([0-9]+\.[0-9]+\.[0-9]+).*$/\1:\2:\3/')

if [ "$FAILED" -ne 0 ]; then
        echo "FAIL: rust version sync — $FAILED pin(s) disagree with rust-toolchain.toml"
        echo "      bump every pin in the same change: rust-toolchain.toml, Cargo.toml"
        echo "      rust-version, and every workflow install pin named above"
        exit 1
fi
echo "OK: rust version sync — the channel, the floor and every CI install pin agree"

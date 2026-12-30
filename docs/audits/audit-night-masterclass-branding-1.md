<!--
  SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# The night-masterclass-branding-1 audit (2026-12-17)

Two halves, one session. First: verify the estate's nanosecond
claims honestly — complete works, not a gimmick, proven real where
the proof can reach and named where it cannot. Second: land the
brand origin record (the zyntralium estate's mature pattern) so the
provenance chain gains its zylaxion anchor. Head commit at audit
time: `061f49f` (release v80.7.1 long-horizon stars).

## The claim inventory — where nanoseconds are claimed, and where they are not

The tree makes exactly one full-nanosecond claim, and it says so
precisely:

1. **The control-notice wake latency — the ns lane.** The kernel
   relay stamps `bpf_ktime_get_ns()` and publishes the u64 verbatim
   (`ebpf/src/main.rs`, the `notice_relay` body: `ns:
   bpf_ktime_get_ns()`); the record doc pins the domain
   (`src/ebpf/notice.rs`: "`bpf_ktime_get_ns` — CLOCK_MONOTONIC
   nanoseconds, the same epoch every process on the host reads");
   the watcher reads the same epoch through `now_ns()`
   (`src/commands/control_watch.rs`, `clock_gettime(CLOCK_MONOTONIC)`
   as `tv_sec * 1e9 + tv_nsec`, integer-only) and computes the wake
   latency as `now_ns().saturating_sub(raw.ns)` at the drain site,
   logged in raw ns.
2. **The keystroke events lane — honestly µs, not ns.**
   `KeyRingEvent.ts_us` is `bpf_ktime_get_ns() / 1000`, documented
   as "CLOCK_MONOTONIC microseconds ... the same clock and unit the
   old libinput path stamped" (`ebpf/src/main.rs`), the KeyEvent ABI
   carries µs, and the README's Z8 row says "bpf_ktime_get_ns /
   1000" in plain text. The latency ledger (INNOVATIONS entry 58)
   rides that µs domain and says so.
3. **PROOF 7 — the tap's cost priced in NANOSECONDS**
   (INNOVATIONS entry 59) is a cost measurement, not a timestamp
   claim, and it runs on the e2e guest.

The honesty structure itself is part of the verdict: no doc in the
inventory overclaims nanoseconds — the µs lanes say µs, the one ns
lane says ns. That is the opposite of a gimmick's shape, and the
sections below prove the ns lane is real.

## The static chain — the ns domain is exact end to end

- **Kernel stamp**: `bpf_ktime_get_ns()` — CLOCK_MONOTONIC
  nanoseconds since boot, the kernel's `ktime_get_ns()` timekeeper
  (rate-slewed by NTP, never stepped) — the same clock userland
  `clock_gettime(CLOCK_MONOTONIC)` reads. No unit conversion happens
  on this lane anywhere.
- **The wire**: the 16-byte `repr(C)` record — `ns: u64` at offset
  0, `kind: u32` at 8, `value: u32` at 12 — single-sourced by
  `#[path]` on both sides of the kernel boundary (the userspace
  crate owns `src/ebpf/notice.rs`; the eBPF crate compiles the very
  same bytes). `test/ebpf/notice_tests.rs` pins the size, the field
  offsets, and the zero-leakage field-set law.
- **The userland read**: integer arithmetic only — no float
  anywhere on the lane (a float64 seconds value at current epoch
  magnitudes could not even represent a microsecond faithfully; the
  lane never tries).
- **The latency math**: `now_ns().saturating_sub(raw.ns)` — exact
  same-domain integer subtraction; the saturating shape degrades
  the impossible future-stamp case to zero instead of wrapping.

## The empirical evidence — the new pins and the witness row

The session adds `test/commands/control_watch_tests.rs` (wired via
the house `#[path]` tree), holding the userland half of the ns
contract to its claim:

1. `now_ns_never_regresses_within_a_thread` — 100_000 consecutive
   reads are non-decreasing (CLOCK_MONOTONIC's within-thread law).
2. `now_ns_resolves_genuine_sub_microsecond_deltas` — the
   anti-gimmick pin: the minimum positive delta over 100_000
   consecutive reads must sit under 1_000 ns. A clock that cannot
   move less than a microsecond is a microsecond clock wearing
   nanosecond units; a failure names a host whose clock path cannot
   back the claim, which is exactly what an honest gate should
   surface.
3. `wake_latency_arithmetic_degrades_a_future_stamp_to_zero` — the
   drain site's two honest cases: exact difference for a past
   stamp, zero (never a wrapped near-u64::MAX row) for a future
   one.
4. `ns_resolution_distribution_evidence` — the on-demand evidence
   lane (`cargo test --release ns_resolution_distribution_evidence
   -- --ignored --nocapture`), harvesting the distribution this
   audit cites below.

The witness row, harvested on this session's host (release build,
2026-12-17):

    CLOCK WITNESS now_ns: reads=200000 positive=200000 min=22
    p50=24 p90=25 p99=25 max=49178 sub_us_share=199625
    not_multiple_of_1000ns=200000

Read against the claim: consecutive reads resolve 22-25 ns apart at
the median — roughly forty times finer than a microsecond — and
every single one of the 200_000 positive deltas is a non-multiple
of 1_000 ns (a microsecond-quantized clock could not produce one).
The ns field carries real clock movement; the max=49178 row is a
scheduler hiccup reported, not smoothed away. The pins are green in
both debug and release; the evidence lane asserts the same two laws
so the row and the pins cannot drift apart.

## The honest tier boundary — what this session could NOT run

The session's sandbox has no kernel-BPF lane: no capabilities
(`CapEff: 0000000000000000`), `/sys/fs/bpf` not mounted, and raw
`bpf()` refusals that are the environment's own: `BPF_MAP_CREATE`
with a valid attr answers `EINVAL` (20-, 40- and 120-byte attr
shapes), `BPF_PROG_LOAD` with valid pointers answers `EFAULT`
(three attr sizes) — synthetic denials a real kernel would not
produce for those inputs, while the sysctl reads
`kernel.unprivileged_bpf_disabled=0`. Per the estate's own law, a
host without the attach reads the recorded skip, never a faked row:
the kernel half (the relay's `bpf_ktime_get_ns` stamp through the
pinned ring to the watcher's `now_ns()`) is exercised where it
always runs — the e2e KVM micro-VM legs (`supermassive-e2e`: the
notice-drive lane, the latency kernel leg, PROOF 7), on every push.
The committed userland evidence
(`scripts/audit/latency-ledger-userland.txt`, accept p50 57 µs) and
this session's A/B rows below carry the userland half.

## The A/B benchmark — product source untouched

The repo's own lane (`scripts/audit/zactrix-latency.sh --userland`,
the Z8 ledger, stub tier labeled on both rows):

    A (head 061f49f, before the session): n=30 min=31 p50=54
      p90=72 p99=151 max=151 (us) — PASS
    B (this commit, after):             n=30 min=28 p50=49
      p90=61 p99=88 max=88 (us) — PASS

The session changes no product source (one `cfg(test)` wiring, one
test file, docs only), so the rows are expected to ride machine
noise alone — and they do, both PASS, same shape, B within noise of
A.

## The branding half — the origin record

- `BRAND_ORIGIN.md` — the signed-name origin record, following the
  zyntralium estate's mature pattern: brand, creator
  (rezky_nightky / oxyzenQ), first documented adoption 2026-06-16
  (the repository's first commit `20a9663` carries `trademark.md`
  opening "Project: zylaxion — Author: rezky_nightky (oxyzenQ)"),
  the origin statement, and the evidence map (the first commit's
  own record, the trademark policy lineage, the IP-EVIDENCE vault,
  the maintainer-key chain, the OTS receipt, the sha256sum).
- `BRAND_ORIGIN.md.ots` — the OpenTimestamps existence receipt
  (submitted to four calendars; the Bitcoin anchor confirms in the
  hours after stamping, then `ots upgrade` / `ots verify` answer).
  The receipt proves existence, not authorship; the GPG-signed tag
  over the declaration remains an owner action by design.
- The wiring: TRADEMARK.md gains the origin-record pointer
  (policy note 1.1 — a pointer addition, no permission rule
  changed) and docs/README.md maps the record beside the asset
  governance shelf.

## Verdict

**Real, not a gimmick — with the scope stated precisely.** The
control-notice lane's nanosecond domain is exact in representation
(u64 ns, single-source schema, layout-pinned, integer-only), paired
across the kernel boundary on one clock (CLOCK_MONOTONIC —
`bpf_ktime_get_ns` and the userland read name the same epoch), and
empirically ~22-25 ns-resolved on the userland side (200_000 of
200_000 positive deltas sub-multiples of nothing — no
microsecond quantization anywhere in the distribution). The
keystroke events lane honestly claims and carries µs, and no
documentation overclaims ns anywhere. What this sandbox could not
reach — the live kernel stamp — runs where the estate always runs
it, on the e2e guest lanes that fire on every push, and this
session's push of this commit is the run that carries them.

<!-- ZYLAXION-DISCLAIMER -->
<!--
  Documentation Disclaimer — read before relying on any data point.

  This document may contain stale data, hardcoded counts, or outdated
  file paths and symbol names. Maintainers update source code but may
  forget to sync every doc — perfect sync across every .md file is a
  known maintenance burden with diminishing returns.

  Source code (`src/**/*.rs`) is the single source of
  truth. Always cross-check against the actual source files before
  relying on any specific number (preset count, rate bound, LOC),
  file path, function name, or config key.

  If you find a discrepancy, please open a PR — the doc is wrong, not
  the source.
-->

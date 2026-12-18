<!--
  SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# The night-masterclass-elegance-1 audit (2026-12-18)

An independent re-verification of the estate's one full-nanosecond
claim at the new head. This session did not inherit the
night-masterclass-branding-1 verdict: it re-read the claim
inventory from the tree, re-walked the static chain line by line,
pulled the kernel-side facts from the upstream kernel source
itself, and re-ran the pins on fresh instruments (including one the
repository does not own — a C-language witness, so the Rust claim
is not verified by the Rust code under test). Head commit at audit
time: `5920a8e` (release v80.7.2 long-horizon stars).

## The claim inventory — re-read at v80.7.2, unchanged

The tree still makes exactly one full-nanosecond claim, and the
boundary discipline survived the release in between:

1. **The control-notice wake latency — the ns lane.** The relay
   stamps the u64 verbatim (`ebpf/src/main.rs`, the
   `notice_relay` body: `ns: bpf_ktime_get_ns()`); the schema pins
   the domain (`src/ebpf/notice.rs`: "`bpf_ktime_get_ns` —
   CLOCK_MONOTONIC nanoseconds, the same epoch every process on the
   host reads"); the watcher reads the same epoch through
   `now_ns()` (`src/commands/control_watch.rs`:
   `clock_gettime(CLOCK_MONOTONIC)` folded as
   `tv_sec * 1_000_000_000 + tv_nsec`, integer-only) and computes
   `now_ns().saturating_sub(raw.ns)` at the drain site, logged in
   raw ns.
2. **The keystroke events lane — still honestly µs.**
   `ts_us: bpf_ktime_get_ns() / 1000` (`ebpf/src/main.rs`), the
   README's Z8 row still says `bpf_ktime_get_ns / 1000` in plain
   text, and the latency ledger (INNOVATIONS entry 58) rides the µs
   domain and says so.
3. **PROOF 7 (INNOVATIONS entries 53-59) — a cost measurement in
   ns units, not a timestamp claim**, and it runs on the e2e guest.

No document overclaims nanoseconds: the µs lanes say µs, the one ns
lane says ns. The night-masterclass-branding-1 session's honesty
pins (`test/commands/control_watch_tests.rs`, wired via the house
`#[path]` tree) are now part of the shipped tree — this session
verified them live rather than trusting their text.

## The static chain — re-walked line by line at 5920a8e

- **Kernel stamp**: `bpf_ktime_get_ns()` — see the upstream facts
  below; the u64 lands in the record with no conversion.
- **The wire**: the 16-byte `repr(C)` record — `ns: u64` at offset
  0, `kind: u32` at 8, `value: u32` at 12 — still single-sourced by
  `#[path]` on both sides of the kernel boundary
  (`ebpf/src/main.rs` includes `../../src/ebpf/notice.rs`; the
  userspace crate owns the file). `test/ebpf/notice_tests.rs` pins
  the size, the offsets, and the zero-leakage field-set law.
- **The userland read**: integer arithmetic only. A fresh sweep of
  the whole lane (the schema file, the watcher, the relay) found
  zero float conversions and zero `as f64`/`as f32` casts.
- **The latency math**: `now_ns().saturating_sub(raw.ns)` at
  `src/commands/control_watch.rs` — same-domain integer
  subtraction; a future stamp degrades to zero instead of wrapping.
- **The value's consumers**: the wake latency flows ONLY into the
  log line ("wake {} ns") — it is never stored into a map, scaled,
  averaged, or truncated downstream. There is no second site where
  a unit could silently change.

## The upstream kernel facts — new citations this session

The one link this sandbox cannot execute (the live kernel stamp)
was verified against the upstream kernel source directly instead:

- `kernel/bpf/helpers.c` (v6.12, lines 175-179): the helper's body
  is `return ktime_get_mono_fast_ns();` — "NMI safe access to clock
  monotonic".
- `kernel/time/timekeeping.c` (v6.12, lines 569-573):
  `ktime_get_mono_fast_ns()` returns
  `__ktime_get_fast_ns(&tk_fast_mono)` — the fast accessor over the
  CLOCK_MONOTONIC timekeeper base. The epoch is the one userland
  `clock_gettime(CLOCK_MONOTONIC)` reads; the unit is nanoseconds.
- The same kernel source documents the fast path's one honest
  caveat: inside an update window, a fast-ns timestamp "might be
  ahead of the following timestamps; callers need to be aware of
  that and deal with it". The estate's drain site deals with it by
  construction — `saturating_sub` renders the theoretical
  ahead-read as zero, and the pin
  `wake_latency_arithmetic_degrades_a_future_stamp_to_zero` holds
  that law in the battery. The defensive shape matches the kernel's
  own documented failure mode.
- Representation headroom: a u64 nanosecond count spans 584.5 years
  of monotonic time — no truncation risk on any supported host.

## The empirical evidence — five fresh instruments, one host

All rows below were harvested 2026-12-18 on the audit session's
host (kernel 5.10.134 x86-64, TSC vDSO, release build), by two
independent implementations of the same 200,000-read protocol:

**The C-language witness** (a gcc-compiled instrument outside the
repository, written for this audit so the Rust-side claim is
cross-checked by code that does not share a line with the code
under test), three consecutive runs:

    C WITNESS CLOCK_MONOTONIC: reads=200000 positive=200000 min=21
    p50=24 p90=24 p99=25 max=39363 sub_us_share=199834
    not_multiple_of_1000ns=200000

    C WITNESS CLOCK_MONOTONIC: reads=200000 positive=200000 min=21
    p50=24 p90=24 p99=25 max=17207 sub_us_share=199912
    not_multiple_of_1000ns=199998

    C WITNESS CLOCK_MONOTONIC: reads=200000 positive=200000 min=21
    p50=24 p90=24 p99=25 max=13297 sub_us_share=199898
    not_multiple_of_1000ns=199999

**The repository's own pins and evidence lane** (release and debug
builds; the pins run through the registry-prebuilt staging lane on
this sandbox, with the manifest-verified tap object — the pins
under test are userland-only and touch no BPF code path):

    RELEASE pins: 3 passed; 0 failed; 1 ignored (the evidence lane)
    DEBUG pins:   3 passed; 0 failed; 1 ignored (the evidence lane)

    CLOCK WITNESS now_ns: reads=200000 positive=200000 min=21
    p50=24 p90=25 p99=30 max=64136 sub_us_share=199611
    not_multiple_of_1000ns=199999

Read against the claim: every instrument agrees — consecutive reads
resolve 21-25 ns apart at the median, roughly forty times finer
than a microsecond; 99.8-100.0 percent of positive deltas are
sub-microsecond; and all but a noise-level handful are
non-multiples of 1,000 ns (a microsecond-quantized clock could not
produce one). The shape is stable across instruments and across
hosts — the night-masterclass-branding-1 witness row (min=22,
p50=24, harvested 2026-12-17 on a different host) sits on the same
distribution. The max rows (13-64 µs) are scheduler hiccups
reported, not smoothed away.

## The honest tier boundary — what this session could NOT run

Freshly re-verified, not copied from the previous audit: the
sandbox carries `CapEff: 0000000000000000` and no bpffs attach
point, so the kernel half (the relay's live `bpf_ktime_get_ns`
stamp through the pinned ring to a real watcher wake) cannot
execute here. Per the estate's own law, that half rides the e2e
KVM micro-VM legs on every push — and at this exact head the run
has already landed: the Supermassive E2E workflow for `5920a8e`
completed success (the notice-drive lane, the latency kernel leg,
PROOF 7). The kernel half of the ns domain is CI-proven at the
audited commit; this session's push carries the same legs again.

The full local `build.sh check-all` is not intrinsically blocked on
this sandbox class: the dated nightly pin installs through rustup
without sudo, bpf-linker ships a prebuilt static musl binary that
needs no system LLVM, and the alsa-sys headers build from source
into a user-owned prefix. A same-day session carried the full
source-built eBPF lane on an identical sandbox and re-ran the pins
on it — 3 passed, 0 failed, 1 ignored (the evidence lane green
through the source-built binary's own `now_ns`: min=22 p50=24
p90=25 over 200,000 reads, the same distribution as the C witness
above); `check-all` finished green inside a two-minute cap on the
warm tree, with cargo-audit and cargo-deny skipped locally
(uninstalled) and covered by CI's green Security Audit lane. CI
runs the identical lanes green on every push.

## Verdict

**Real, not a gimmick — re-proven at v80.7.2 by this session's own
evidence.** The nanosecond claim survives a full independent
re-verification: the domain is exact in representation (u64 ns,
single-sourced schema, layout-pinned, integer-only, no downstream
truncation), the epoch pairing is confirmed against the upstream
kernel source on both ends of the boundary, the host clock
genuinely resolves ~21-25 ns deltas across five fresh instrument
runs and two independent implementations, the defensive arithmetic
answers the kernel's own documented fast-ns caveat, the µs lanes
still refuse to overclaim, and the kernel half is proven by the
e2e guest lanes green at this head. No product source was touched
by this session (docs only); nothing needed fixing.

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

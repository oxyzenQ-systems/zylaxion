// SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

// control_watch_tests.rs — the notice-clock lane's precision pins
// (night-masterclass-branding-1, the ns-domain honesty audit). The
// control-notice wake latency is `now_ns() - record.ns`: both sides
// CLOCK_MONOTONIC nanoseconds — the kernel relay stamps
// `bpf_ktime_get_ns()` and publishes the u64 verbatim through the
// 16-byte notice record, and the watcher reads
// `clock_gettime(CLOCK_MONOTONIC)` through now_ns() in the same
// epoch, so the delta needs no clock sync between processes.
//
// These pins hold the USERLAND half of that domain to its published
// contract: the read never regresses within a thread, the clock
// genuinely resolves sub-microsecond deltas (a nanosecond-domain
// lane whose clock cannot move less than a microsecond between
// consecutive reads would be a microsecond clock wearing nanosecond
// units — a gimmick), and the drain site's saturating subtraction
// degrades a future stamp to zero instead of wrapping to an
// astronomically wrong row.
//
// Miri posture: now_ns() goes through the real clock_gettime ABI,
// which Miri does not interpret (the same posture as the rlimit
// pins in player_tests.rs) — the pins are #[cfg_attr(miri, ignore)]
// -gated and stay fully live in the normal battery.
//
// The KERNEL half (the bpf_ktime_get_ns stamp through the notice
// relay, the ring transport, the same-epoch pairing against a real
// attach) rides the e2e guest's notice-drive lane; a host without
// the attach reads the recorded skip, never a faked row.

use super::now_ns;

/// The resolution witness's read count: enough consecutive reads
/// that even a slow vDSO path observes a sub-microsecond pair, while
/// staying quick enough for the battery (a few milliseconds).
const RESOLUTION_WITNESS_READS: u32 = 100_000;

/// The monotonicity witness's read count.
const MONOTONIC_WITNESS_READS: u32 = 100_000;

#[test]
#[cfg_attr(miri, ignore)]
fn now_ns_never_regresses_within_a_thread() {
    // CLOCK_MONOTONIC's within-thread law: consecutive reads are
    // non-decreasing (equal readings are legal on a coarse path;
    // backwards is a broken clock, not a coarse one). 100_000
    // consecutive reads over a few milliseconds of wall time.
    let mut prev = now_ns();
    for _ in 0..MONOTONIC_WITNESS_READS {
        let cur = now_ns();
        assert!(
            cur >= prev,
            "CLOCK_MONOTONIC regressed: {prev} ns then {cur} ns"
        );
        prev = cur;
    }
}

#[test]
#[cfg_attr(miri, ignore)]
fn now_ns_resolves_genuine_sub_microsecond_deltas() {
    // The anti-gimmick pin: over enough consecutive reads, the
    // smallest observed positive delta must sit under 1_000 ns. The
    // measured floor on TSC/vDSO hosts is tens of ns, so the gate
    // carries a 20x-plus margin — a failure names a host whose clock
    // path cannot back the ns-domain claim, which is exactly what an
    // honest gate should surface (the claim would be false there).
    let mut prev = now_ns();
    let mut min_delta = u64::MAX;
    for _ in 0..RESOLUTION_WITNESS_READS {
        let cur = now_ns();
        if cur > prev {
            min_delta = min_delta.min(cur - prev);
        }
        prev = cur;
    }
    assert!(
        min_delta < 1_000,
        "no sub-microsecond delta in {RESOLUTION_WITNESS_READS} consecutive \
         reads (min observed {min_delta} ns) — the host clock cannot back \
         the nanosecond-domain wake-latency claim"
    );
}

#[test]
#[cfg_attr(miri, ignore)]
fn wake_latency_arithmetic_degrades_a_future_stamp_to_zero() {
    // The drain site computes now_ns().saturating_sub(raw.ns). The two
    // honest cases: a stamp from the past renders the exact
    // same-domain difference; a stamp from the future (impossible on
    // a same-host single clock, but the defensive law) renders zero
    // — never a wrapped near-u64::MAX row that would poison every
    // percentile it touches.
    let now = now_ns();
    assert_eq!(now.saturating_sub(now - 1_000), 1_000);
    assert_eq!(now.saturating_sub(now + 1_000), 0);
}

#[test]
#[ignore = "evidence lane: cargo test --release --ignored --nocapture ns_resolution_distribution_evidence"]
fn ns_resolution_distribution_evidence() {
    // The audit evidence lane for docs/audits/audit-night-masterclass-branding-1.md
    // (night-masterclass-branding-1): the distribution of consecutive
    // now_ns() deltas, harvested on demand. The rows: min / p50 / p90 /
    // p99 of the positive deltas, the sub-microsecond share, and the
    // microsecond-quantization witness (a clock secretly quantized to
    // whole microseconds could never produce a positive delta that is
    // not a multiple of 1_000 ns).
    let mut prev = now_ns();
    let mut deltas: Vec<u64> = Vec::new();
    for _ in 0..200_000u32 {
        let cur = now_ns();
        if cur > prev {
            deltas.push(cur - prev);
        }
        prev = cur;
    }
    deltas.sort_unstable();
    assert!(!deltas.is_empty(), "no positive deltas observed");
    let pick = |q: f64| deltas[(q * deltas.len() as f64) as usize].to_string();
    let sub_us = deltas.iter().filter(|d| **d < 1_000).count();
    let not_multiple_of_us = deltas.iter().filter(|d| **d % 1_000 != 0).count();
    println!(
        "CLOCK WITNESS now_ns: reads=200000 positive={} min={} p50={} p90={} \
         p99={} max={} sub_us_share={} not_multiple_of_1000ns={}",
        deltas.len(),
        deltas[0],
        pick(0.50),
        pick(0.90),
        pick(0.99),
        deltas[deltas.len() - 1],
        sub_us,
        not_multiple_of_us,
    );
    // The same two laws the always-on pins hold, restated on the
    // harvested distribution so the evidence row and the pins can
    // never drift apart.
    assert!(
        deltas[0] < 1_000,
        "min delta {} ns is not sub-microsecond",
        deltas[0]
    );
    assert!(
        not_multiple_of_us > 0,
        "every positive delta is a multiple of 1_000 ns — the clock is \
         microsecond-quantized despite its nanosecond unit"
    );
}

// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! night-frontier-Z8, PROOF 10: the keystroke-to-audible latency
//! ledger — the shared law the two legs ride.
//!
//! The chain the ledger certifies, hop by hop, with the honest tier
//! boundary spelled out:
//!
//! ```text
//!   kernel stamp (bpf_ktime_get_ns, INSIDE the tap, per record)
//!        |  the kernel leg: kernel-stamp -> first consumer-visible
//!        |  observation (TEST_RUN lane, the record read from the
//!        |  events ring through the persistent mmap consumer)
//!        v
//!   KeyEvent (scancode, pressed, timestamp = ts_us)
//!        |  the userland leg: channel send -> Orchestrator wake ->
//!        |  pool trigger -> render -> Mouth push accepted
//!        v
//!   frames accepted into the audio ring (the ledger's endpoint)
//!        |  BEYOND the certified endpoint, bounded by construction,
//!        |  reported as rows, never certified as deltas:
//!        |  the Mouth's backlog (the frames queued ahead of the onset)
//!        v
//!   the audio server and the DAC (environment: PipeWire/Pulse/ALSA)
//! ```
//!
//! The timebase law (the anti-gimmick gate the whole mode rests on):
//! every certified delta is a difference of two `CLOCK_MONOTONIC`
//! microseconds stamps — the tap's kernel stamp (bpf_ktime_get_ns is
//! the ktime MONOTONIC clock; the userspace face of the same clock is
//! clock_gettime(CLOCK_MONOTONIC)) and this crate's own
//! [`monotonic_us`]. A host wall-clock read (SystemTime, a Python
//! `time.monotonic()` caller's process-start offset) NEVER anchors a
//! certified row: the two stamps must share one clock domain or the
//! row is not a latency, it is a wish.
//!
//! The privacy law rides unchanged: both legs drive SYNTHETIC events
//! only (the TEST_RUN's synthetic pt_regs on the kernel leg, a
//! harness-injected `KeyEvent` on the userland leg). No human
//! keystroke is read, no scancode sequence is stored — every stored
//! datum is a clock delta and a count.
//!
//! This file is crate-path-free and std-only ON PURPOSE: the proofs
//! package (`proofs/src/lib.rs`) includes it by `#[path]` — the same
//! include law the gain and clock cores ride — so the unit tests
//! below run on the proofs lane (`cargo test --manifest-path
//! proofs/Cargo.toml`, the same command the proofs CI lane drives).
//! A law the proofs verify is a law the datapath runs.

/// The ring record's `ts_us` field: the kernel's own stamp, bytes
/// 0..8 of the 24-byte `KeyRingEvent` shape (u64 LE — the layout the
/// tap-golden corpus pins and the userspace mirror declares).
pub(crate) fn decode_record_ts_us(bytes: &[u8]) -> u64 {
    u64::from_le_bytes(bytes[0..8].try_into().expect("record is 24 bytes"))
}

/// The ring record's (keycode, value, slot) tuple — the fields the
/// tap-golden corpus pins, decoded the same way so a shape drift
/// fails BOTH lanes with the same named mismatch.
pub(crate) fn decode_record_tuple(bytes: &[u8]) -> (u32, u32, u32) {
    let keycode = u32::from_le_bytes(bytes[8..12].try_into().expect("record is 24 bytes"));
    let value = u32::from_le_bytes(bytes[12..16].try_into().expect("record is 24 bytes"));
    let slot = u32::from_le_bytes(bytes[16..20].try_into().expect("record is 24 bytes"));
    (keycode, value, slot)
}

/// One measured hop's distribution. The percentiles are nearest-rank
/// over the sorted samples (ceil(p * n), 1-indexed) — a definition a
/// reader can re-derive from the committed evidence file without
/// trusting a library's interpolation policy.
#[derive(Debug)]
pub(crate) struct HopStats {
    samples: Vec<u64>,
}

impl HopStats {
    pub(crate) fn new() -> Self {
        Self {
            samples: Vec::new(),
        }
    }

    pub(crate) fn push(&mut self, v: u64) {
        self.samples.push(v);
    }

    pub(crate) fn len(&self) -> usize {
        self.samples.len()
    }

    /// Sort once and expose the nearest-rank percentiles the grammar
    /// prints. Invalid samples (a negative or runaway delta) never
    /// enter the vector — the caller counts them beside the row.
    pub(crate) fn report(&self) -> HopReport {
        let mut sorted = self.samples.clone();
        sorted.sort_unstable();
        let n = sorted.len();
        HopReport {
            n,
            min: sorted.first().copied().unwrap_or(0),
            p50: percentile(&sorted, 0.50),
            p90: percentile(&sorted, 0.90),
            p99: percentile(&sorted, 0.99),
            p99_9: percentile(&sorted, 0.999),
            max: sorted.last().copied().unwrap_or(0),
        }
    }
}

/// The percentile row the grammar prints (all values in the hop's
/// unit — microseconds everywhere this crate measures).
#[derive(Debug, Clone, Copy)]
pub(crate) struct HopReport {
    pub(crate) n: usize,
    pub(crate) min: u64,
    pub(crate) p50: u64,
    pub(crate) p90: u64,
    pub(crate) p99: u64,
    pub(crate) p99_9: u64,
    pub(crate) max: u64,
}

/// Nearest-rank percentile: the ceil(p * n)-th sample of the sorted
/// vector, 1-indexed, clamped into range. Empty input reports 0 — the
/// caller's n=0 row names the absence instead of a fabricated value.
pub(crate) fn percentile(sorted: &[u64], p: f64) -> u64 {
    if sorted.is_empty() {
        return 0;
    }
    let n = sorted.len();
    // The 1-indexed rank, rounded up; p=0.0 degenerates to rank 1.
    let rank = ((p * n as f64).ceil() as usize).clamp(1, n);
    sorted[rank - 1]
}

/// One stable grammar row: the hop name, the sample count, the six
/// distribution figures. The format is grep-contract: the supermassive
/// probe and the evidence file both ride these exact tokens.
pub(crate) fn hop_row(lane: &str, hop: &str, unit: &str, r: &HopReport) -> String {
    format!(
        "Z8 {lane} HOP {hop}: n={} min={} p50={} p90={} p99={} p99.9={} max={} ({unit})",
        r.n, r.min, r.p50, r.p90, r.p99, r.p99_9, r.max
    )
}

/// The verdict row: PASS with no rider, or FAIL with every reason
/// named — the house refusal shape, never a bare exit code.
pub(crate) fn verdict_row(lane: &str, ok: bool, reasons: &[String]) -> String {
    if ok {
        format!("Z8 {lane} VERDICT: PASS")
    } else {
        let mut row = format!("Z8 {lane} VERDICT: FAIL");
        for why in reasons {
            row.push_str(&format!(" | {why}"));
        }
        row
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The record decode law: the 24-byte KeyRingEvent shape decoded
    /// exactly as the tap-golden corpus pins it — ts first, then the
    /// (keycode, value, slot) tuple at 8/12/16.
    #[test]
    fn record_decode_matches_the_pinned_shape() {
        let mut rec = [0u8; 24];
        rec[0..8].copy_from_slice(&0x00_11_22_33_44_55_66_77u64.to_le_bytes());
        rec[8..12].copy_from_slice(&30u32.to_le_bytes());
        rec[12..16].copy_from_slice(&1u32.to_le_bytes());
        rec[16..20].copy_from_slice(&0u32.to_le_bytes());
        assert_eq!(decode_record_ts_us(&rec), 0x00_11_22_33_44_55_66_77);
        assert_eq!(decode_record_tuple(&rec), (30, 1, 0));
    }

    /// The nearest-rank law on a known vector: ceil(p*n), 1-indexed.
    /// n=10: p50 -> rank 5 (the 5th smallest), p99 -> rank 10, p90 ->
    /// rank 9. The clamp keeps p=1.0 inside the range.
    #[test]
    fn percentile_is_nearest_rank() {
        let v: Vec<u64> = (1..=10).collect();
        assert_eq!(percentile(&v, 0.50), 5);
        assert_eq!(percentile(&v, 0.90), 9);
        assert_eq!(percentile(&v, 0.99), 10);
        assert_eq!(percentile(&v, 0.999), 10);
        assert_eq!(percentile(&v, 0.0), 1);
        assert_eq!(percentile(&[], 0.50), 0);
    }

    /// The distribution law: min/p50/max ride the sorted order the
    /// caller pushed, whatever the push order was.
    #[test]
    fn hop_stats_reports_sorted_ranks() {
        let mut stats = HopStats::new();
        for v in [900u64, 100, 500, 700, 300, 800, 200, 600, 400, 1000] {
            stats.push(v);
        }
        let r = stats.report();
        assert_eq!(r.n, 10);
        assert_eq!(r.min, 100);
        assert_eq!(r.p50, 500);
        assert_eq!(r.p90, 900);
        assert_eq!(r.max, 1000);
    }

    /// The grammar contract: the exact tokens the supermassive probe
    /// greps, byte for byte.
    #[test]
    fn grammar_rows_are_grep_stable() {
        let mut stats = HopStats::new();
        stats.push(42);
        let r = stats.report();
        let row = hop_row("KERNEL", "deliver", "us", &r);
        assert_eq!(
            row,
            "Z8 KERNEL HOP deliver: n=1 min=42 p50=42 p90=42 p99=42 p99.9=42 max=42 (us)"
        );
        assert_eq!(verdict_row("KERNEL", true, &[]), "Z8 KERNEL VERDICT: PASS");
        assert_eq!(
            verdict_row("KERNEL", false, &["one bad row".to_string()]),
            "Z8 KERNEL VERDICT: FAIL | one bad row"
        );
    }

    /// The timebase sanity: two consecutive CLOCK_MONOTONIC reads are
    /// non-decreasing (the same-domain law the certified deltas rest
    /// on; a backwards read would poison every delta this crate
    /// prints). The live enforcement rides the kernel leg's gates
    /// (a negative delta is invalid there by construction).
    #[test]
    fn monotonic_clock_never_runs_backwards() {
        use std::time::Instant;
        let a = Instant::now();
        let b = Instant::now();
        assert!(b >= a, "the monotonic clock ran backwards");
    }
}

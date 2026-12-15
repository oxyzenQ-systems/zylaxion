// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! night-frontier-Z8, PROOF 10 (the userland leg): the keystroke-to-
//! Mouth latency ledger, measured on the REAL production loop.
//!
//! This leg runs the orchestrator the player runs — the same parked/
//! pacing wait law (night-frontier-Z4), the same `VoicePool` trigger,
//! the same `MAX_RENDER_CHUNK` batched render, the same Mouth push —
//! against SYNTHETIC `KeyEvent`s the harness injects into the same
//! crossbeam channel the player's kernel bridge feeds. No product
//! source changes to measure it: the sink is a thin wrapper around
//! the REAL `CpalSink` (or, when no audio device opens, a stamp-only
//! stub, labeled as such) implementing [`AudioSink`]. The wrapper
//! stamps each accepted render chunk with the monotonic clock BEFORE
//! the frames land in the ring — exactly the moment the production
//! loop hands audio to the Mouth.
//!
//! The certified measurand: `accept` — from the inject stamp (this
//! crate's `CLOCK_MONOTONIC` microseconds stamp, taken immediately
//! before the channel send) to the first accepted chunk that carries
//! the fresh onset. Every delta is same-domain: the injected
//! `KeyEvent.timestamp` rides the same clock the tap stamps
//! (`bpf_ktime_get_ns / 1000`), so this leg's pairing is a dress
//! rehearsal of the kernel leg's stamp arithmetic, and the two legs'
//! rows are directly comparable.
//!
//! The honest tier boundary: this leg's certified chain ENDS at the
//! Mouth push. The frames queued ahead of the onset (the Mouth's
//! backlog — the prefill plus the callback cadence) are REPORTED as
//! rows, never certified as deltas: they are bounded by construction
//! (the ring constants) and drained by the audio server, whose own
//! latency is the environment's, not zylaxion's.
//!
//! The privacy law: synthetic events only — the channel never carries
//! a human keystroke here, and nothing but clock deltas and counts
//! leaves the process.

use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use arc_swap::ArcSwap;

use crate::audio::{AudioSink, RING_BUFFER_FRAMES};
use crate::core::{ControlStop, KeyEvent, Orchestrator};
use crate::latency::{HopStats, hop_row, verdict_row};
use crate::profiles::{MechanicalClick, Preset, registry_all};
use crate::ringdrain::monotonic_us;

/// Events the leg drives (the sample size the percentiles stand on).
const EVENT_COUNT: usize = 30;
/// The spacing between synthetic presses, ms: every preset's tail must
/// die to silence inside this window so each onset pairs against a
/// quiet ring — the deterministic, certified case. The audit's own
/// render window is 500 ms per keystroke; 1500 ms of spacing buries
/// every tail the registry ships, and a tail that outlives it fails
/// the lane with the miss named (never a contaminated pair).
const SPACING_MS: u64 = 1500;
/// The quiet-guard, microseconds: an onset chunk only pairs when the
/// previous loud chunk ended at least this far earlier. A loud chunk
/// arriving sooner rides a still-sounding tail — the pairing refuses
/// it and records the miss instead of certifying a contaminated row.
const QUIET_GUARD_US: u64 = 700_000;
/// The loudness floor for "this chunk carries sound": an attack the
/// registry ships crosses it by orders of magnitude; a fully decayed
/// tail does not.
const LOUD_EPS: f32 = 1.0e-3;
/// The sanity ceiling for one accept hop, microseconds: the userland
/// chain is a channel wake, a trigger, and one 64-frame render — a
/// row above one second is a stalled runner or a broken loop, and the
/// lane refuses to certify it either way.
const ACCEPT_CEILING_US: u64 = 1_000_000;

/// One stamped render chunk: the clock stamp, the loud-frame count,
/// and the Mouth occupancy BEFORE this chunk's push — the frames the
/// audio callback must play before this chunk's first frame reaches
/// the device (the backlog the onset sits behind).
#[derive(Clone)]
struct ChunkStamp {
    t_us: u64,
    loud: usize,
    occupancy: usize,
}

/// The stamping wrapper: delegates every byte to the inner sink
/// unchanged (the production path's own behavior) and only OBSERVES —
/// the wrapper is measurement, never policy.
struct LedgerSink<S: AudioSink> {
    inner: S,
    /// The Mouth's frame capacity (the real ring's size; the stub's
    /// capacity is unbounded by design and its backlog is not
    /// applicable — the occupancy rows stay stub-tier-honest).
    capacity: usize,
    stamps: Arc<Mutex<Vec<ChunkStamp>>>,
}

impl<S: AudioSink> AudioSink for LedgerSink<S> {
    fn write_sample(&mut self, sample: [f32; 2]) {
        // The prefill silence rides this door; it carries no onset and
        // needs no stamp — the wrapper stays a pure delegate here.
        self.inner.write_sample(sample);
    }

    fn write_batch(&mut self, samples: &[[f32; 2]]) {
        // The occupancy BEFORE the push: the frames already queued in
        // the Mouth that play ahead of this chunk. The stamp lands
        // before the push for the same reason the kernel leg's stamp
        // lands before the position advance — the certified delta must
        // never include the observer's own bookkeeping.
        let occupancy = if self.capacity == usize::MAX {
            usize::MAX
        } else {
            self.capacity.saturating_sub(self.inner.producer_vacancy())
        };
        let stamp = ChunkStamp {
            t_us: monotonic_us(),
            loud: samples
                .iter()
                .filter(|f| f[0].abs() > LOUD_EPS || f[1].abs() > LOUD_EPS)
                .count(),
            occupancy,
        };
        self.stamps
            .lock()
            .expect("the stamp vector's mutex never poisons on this path")
            .push(stamp);
        self.inner.write_batch(samples);
    }

    fn producer_vacancy(&self) -> usize {
        self.inner.producer_vacancy()
    }

    fn sample_rate(&self) -> u32 {
        self.inner.sample_rate()
    }
}

/// The no-device tier: accepts everything, renders nothing — the
/// stamp-only sink the lane falls back to when the host opens no
/// audio device. Its rows are labeled `stub` and carry no backlog.
struct NullSink;

impl AudioSink for NullSink {
    fn write_sample(&mut self, _sample: [f32; 2]) {}
    fn producer_vacancy(&self) -> usize {
        usize::MAX
    }
    fn sample_rate(&self) -> u32 {
        48_000
    }
}

/// The pairing law, on the ordered chunk stamps: for each inject
/// stamp, the FIRST loud chunk at or after it pairs, PROVIDED the
/// previous loud chunk ended before the quiet guard (a window that
/// never went quiet is a decaying tail, not a clean onset — the pair
/// is refused and the miss is recorded). Returns the per-event pairs
/// and the misses with their named reasons; a fabricated pair is
/// structurally impossible — every hop is a difference of two stamps
/// from one clock, taken from chunks the loop actually accepted.
fn pair_onsets(t0s: &[u64], stamps: &[ChunkStamp]) -> (Vec<Option<(u64, usize)>>, Vec<String>) {
    let mut paired: Vec<Option<(u64, usize)>> = Vec::with_capacity(t0s.len());
    let mut misses: Vec<String> = Vec::new();
    let mut scan = 0usize;
    let mut last_loud_t: Option<u64> = None;
    for (k, t0) in t0s.iter().enumerate() {
        // Walk the chunks that landed before this inject, tracking the
        // most recent loud one (the tail's own end).
        while scan < stamps.len() && stamps[scan].t_us < *t0 {
            if stamps[scan].loud > 0 {
                last_loud_t = Some(stamps[scan].t_us);
            }
            scan += 1;
        }
        // The first loud chunk at or after the inject is the onset
        // candidate: the parked loop wakes on the send, triggers, and
        // the very next accepted chunk carries the fresh attack.
        let mut idx = scan;
        let mut outcome: Option<(u64, usize)> = None;
        while idx < stamps.len() {
            let s = &stamps[idx];
            if s.loud == 0 {
                idx += 1;
                continue;
            }
            if last_loud_t.is_some_and(|prev| prev + QUIET_GUARD_US > s.t_us) {
                // The window never went quiet: the tail outlived
                // the spacing. Refuse the pair, record the miss,
                // absorb the chunk as the tail it is.
                misses.push(format!(
                    "inject {}: the sound window never went quiet — a tail outlived the \
                     {SPACING_MS} ms spacing, so the onset pair is refused, never a \
                     contaminated row",
                    k + 1
                ));
                last_loud_t = Some(s.t_us);
                idx += 1;
                scan = idx;
                break;
            }
            outcome = Some((s.t_us.saturating_sub(*t0), s.occupancy));
            last_loud_t = Some(s.t_us);
            idx += 1;
            scan = idx;
            break;
        }
        // The walk ended without a pair: either the tail-overlap miss
        // above (already named) or the onset never landed — name the
        // latter without double-naming the former.
        if outcome.is_none()
            && !misses
                .last()
                .is_some_and(|m| m.starts_with(&format!("inject {}: ", k + 1)))
        {
            misses.push(format!(
                "inject {}: no onset chunk arrived within the run window",
                k + 1
            ));
        }
        paired.push(outcome);
    }
    (paired, misses)
}

/// The mode body: build the production loop for one sink tier, drive
/// it, measure, print, exit with the verdict.
pub(super) fn run_userland_ledger() {
    let presets = registry_all();
    let preset: &'static Preset = &presets[0];
    let stamps = Arc::new(Mutex::new(Vec::new()));
    match crate::audio::CpalSink::new() {
        Ok(sink) => {
            let rate = sink.sample_rate();
            let label = format!("cpal (rate {rate} — the real Mouth ring)");
            run_tier(
                LedgerSink {
                    inner: sink,
                    capacity: RING_BUFFER_FRAMES,
                    stamps: Arc::clone(&stamps),
                },
                &stamps,
                preset,
                rate,
                &label,
                false,
            );
        }
        Err(e) => {
            println!(
                "Z8 USERLAND SINK: the audio device refused ({e}) — the stamp-only stub tier \
                 carries this run (accept rows certified, backlog rows not applicable)"
            );
            run_tier(
                LedgerSink {
                    inner: NullSink,
                    capacity: usize::MAX,
                    stamps: Arc::clone(&stamps),
                },
                &stamps,
                preset,
                NullSink.sample_rate(),
                "stub (no audio device — accept rows only)",
                true,
            );
        }
    }
}

/// One tier's full run: the generic sink rides the production loop on
/// the child thread; the injects ride this thread; the pairing and
/// the grammar close the lane.
fn run_tier<S: AudioSink + Send + 'static>(
    sink: LedgerSink<S>,
    stamps: &Arc<Mutex<Vec<ChunkStamp>>>,
    preset: &'static Preset,
    rate: u32,
    label: &str,
    stub: bool,
) {
    println!(
        "Z8 USERLAND: preset={} events={EVENT_COUNT} spacing_ms={SPACING_MS} sink={label}",
        preset.name
    );
    let model = Arc::new(ArcSwap::new(Arc::new(MechanicalClick::with_profile(
        preset.profile,
        rate,
    ))));
    let (tx, rx) = crossbeam_channel::unbounded::<KeyEvent>();
    let (stop_tx, stop_rx) = crossbeam_channel::unbounded::<ControlStop>();

    let model_for_loop = Arc::clone(&model);
    let loop_thread = std::thread::spawn(move || {
        let mut orch = Orchestrator::new_with(sink);
        orch.run(&model_for_loop, &rx, &stop_rx);
    });

    // Settle: the loop's prefill (2048 silent write_samples) and its
    // park happen inside this window; the injects start from the
    // parked state the player actually idles in.
    std::thread::sleep(Duration::from_millis(200));

    let mut t0s: Vec<u64> = Vec::with_capacity(EVENT_COUNT);
    for _ in 0..EVENT_COUNT {
        let t0 = monotonic_us();
        let sent = tx.send(KeyEvent {
            scancode: 30,
            pressed: true,
            timestamp: t0,
        });
        if sent.is_err() {
            println!("Z8 USERLAND: FAIL — the render loop died before all injects landed");
            println!("MASS-RESULT: PROOF 10 userland latency ledger — FAIL");
            std::process::exit(1);
        }
        t0s.push(t0);
        std::thread::sleep(Duration::from_millis(SPACING_MS));
    }

    // The last onset's chunk may still be in flight; wait (bounded)
    // for its stamp before closing the lane.
    let last_t0 = *t0s.last().expect("EVENT_COUNT >= 1");
    let deadline = Instant::now() + Duration::from_secs(5);
    loop {
        let landed = stamps
            .lock()
            .expect("the stamp vector's mutex never poisons on this path")
            .iter()
            .any(|s| s.t_us >= last_t0 && s.loud > 0);
        if landed || Instant::now() >= deadline {
            break;
        }
        std::thread::sleep(Duration::from_millis(5));
    }

    // Stop the loop (the Z4 stop lane's message IS the wake) and wait
    // for the clean exit the player itself performs.
    let _ = stop_tx.send(ControlStop);
    let _ = loop_thread.join();

    let all = stamps
        .lock()
        .expect("the stamp vector's mutex never poisons on this path")
        .clone();
    let (paired, misses) = pair_onsets(&t0s, &all);

    let mut accept = HopStats::new();
    let mut backlog = HopStats::new();
    let mut runaways: usize = 0;
    for &(hop, occupancy) in paired.iter().flatten() {
        if hop > ACCEPT_CEILING_US {
            runaways += 1;
        }
        accept.push(hop);
        if !stub && occupancy != usize::MAX {
            backlog.push(occupancy as u64);
        }
    }
    let report = accept.report();
    println!("{}", hop_row("USERLAND", "accept", "us", &report));
    if !stub {
        let bl = backlog.report();
        println!(
            "Z8 USERLAND BACKLOG: n={} min={} p50={} max={} frames (p50 is ~{} ms at {rate} Hz — \
             the frames the Mouth already holds when the onset lands, drained by the audio \
             server, bounded by construction, not a certified delta)",
            bl.n,
            bl.min,
            bl.p50,
            bl.max,
            bl.p50 as f64 / rate as f64 * 1000.0
        );
    }

    let mut reasons: Vec<String> = misses;
    if runaways > 0 {
        reasons.push(format!(
            "{runaways} accept rows measured above the {ACCEPT_CEILING_US} us sanity ceiling — \
             a stalled runner or a broken loop, never certified"
        ));
    }
    let ok = reasons.is_empty();
    println!("{}", verdict_row("USERLAND", ok, &reasons));
    println!(
        "MASS-RESULT: PROOF 10 userland latency ledger — {}",
        if ok { "PASS" } else { "FAIL" }
    );
    std::process::exit(if ok { 0 } else { 1 });
}

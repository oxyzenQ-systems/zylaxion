// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! night-frontier-Z9, PROOF 11 (the userland legs): the energy
//! ledger's parked and storm windows, driven through the REAL
//! production loop.
//!
//! The regime pair entry 50 proved in residency — the silent parked
//! session and the anti-parked storm — priced here in JOULES where
//! the host exposes the package counter, and in CPU-time everywhere:
//!
//! - the PARKED window: the loop parks (the Z4 law — no timer, no
//!   wake), the harness polls the energy counter at the cadence the
//!   wrap law prices, and the window ends with the frames-accepted
//!   witness the gate pins: a parked loop accepts ZERO frames. The
//!   idle watts row is the session's ambient, and the axis label
//!   (`tap-attached` / `tap-detached`) is the CALLER's statement —
//!   the e2e lane attaches the production tap around one run and
//!   detaches around the other, so the attached-vs-detached idle
//!   delta is a deployment fact, never a harness guess.
//! - the STORM window: synthetic presses ride the same crossbeam
//!   channel the kernel bridge feeds, dense enough (one press every
//!   4 ms) that the render path's marginal power stands clear of the
//!   counter's noise floor. The MARGINAL row prices the storm's
//!   energy minus the ambient priced over the same duration, per
//!   press — the render path's share of the per-keystroke energy.
//!
//! The honest tier boundary: the synthetic userland storm does NOT
//! ride the kernel input path — an attached tap fires ZERO times
//! during it, so the attached axis on the storm row measures the
//! ambient the attach adds to the storm (nothing), never the tap's
//! per-event cost. That share belongs to the kernel leg
//! (`--energy-kernel`, the TEST_RUN storm), which prices the tap
//! body's own marginal microjoules per execution.
//!
//! The privacy law: synthetic events only — the channel never carries
//! a human keystroke here, and nothing but energies, times, and
//! counts leaves the process.

use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::{Duration, Instant};

use arc_swap::ArcSwap;

use crate::audio::AudioSink;
use crate::core::{ControlStop, KeyEvent, Orchestrator};
use crate::energy::{
    DEFAULT_POWERCAP, DOMAIN_ABSENT, DomainReader, ENV_POWERCAP, POLL_CADENCE_MS, axis_label,
    cpu_row, discover_domains, marginal_row, marginal_uj_per_press, tier_for, verdict_row,
    watts_mw, window_row,
};
use crate::profiles::{MechanicalClick, Preset, registry_all};
use crate::ringdrain::monotonic_us;

/// The parked window, ms — long enough that the energy delta stands
/// far above the counter's LSB (a 2 s window at any real package draw
/// prices thousands of counter ticks), short enough for the e2e
/// lane's budget.
const PARKED_MS: u64 = 2000;
/// The storm window, ms.
const STORM_MS: u64 = 4000;
/// The storm's press spacing, ms — 250 presses/s, dense enough that
/// the render path's marginal power clears the counter's noise
/// floor (the latency lane's 1500 ms spacing would bury it).
const STORM_SPACING_MS: u64 = 4;
/// The settle window, ms: the loop's prefill and its park land here
/// so both measurement windows start from the parked state.
const SETTLE_MS: u64 = 200;
/// The clock ticks per second the CPU-time rows convert with — the
/// refusal fallback only; the real rate is asked from the system at
/// every run (a misread rate would misprice the CPU rows).
const FALLBACK_CLK_TCK: u64 = 100;

/// The frame-counting sink: delegates every byte to the inner sink
/// unchanged (the production path's own behavior) and only OBSERVES
/// the accepted-frame count — the parked window's zero witness and
/// the storm window's render witness both read this counter.
struct CountingSink<S: AudioSink> {
    inner: S,
    frames: Arc<AtomicU64>,
}

impl<S: AudioSink> AudioSink for CountingSink<S> {
    fn write_sample(&mut self, sample: [f32; 2]) {
        self.frames.fetch_add(1, Ordering::Relaxed);
        self.inner.write_sample(sample);
    }

    fn write_batch(&mut self, samples: &[[f32; 2]]) {
        self.frames
            .fetch_add(samples.len() as u64, Ordering::Relaxed);
        self.inner.write_batch(samples);
    }

    fn producer_vacancy(&self) -> usize {
        self.inner.producer_vacancy()
    }

    fn sample_rate(&self) -> u32 {
        self.inner.sample_rate()
    }
}

/// The tier-choice wrapper: the real Mouth ring when the device
/// answered, the null tier otherwise — one type so the loop
/// thread owns exactly one sink, honestly labeled on the rows.
enum LocalSink {
    Cpal(crate::audio::CpalSink),
    Null(NullSink),
}

impl AudioSink for LocalSink {
    fn write_sample(&mut self, sample: [f32; 2]) {
        match self {
            LocalSink::Cpal(inner) => inner.write_sample(sample),
            LocalSink::Null(inner) => inner.write_sample(sample),
        }
    }

    fn write_batch(&mut self, samples: &[[f32; 2]]) {
        match self {
            LocalSink::Cpal(inner) => inner.write_batch(samples),
            LocalSink::Null(inner) => inner.write_batch(samples),
        }
    }

    fn producer_vacancy(&self) -> usize {
        match self {
            LocalSink::Cpal(inner) => inner.producer_vacancy(),
            LocalSink::Null(inner) => inner.producer_vacancy(),
        }
    }

    fn sample_rate(&self) -> u32 {
        match self {
            LocalSink::Cpal(inner) => inner.sample_rate(),
            LocalSink::Null(inner) => inner.sample_rate(),
        }
    }
}

/// The no-device tier: accepts everything, renders nothing — the
/// same stamp-only law the Z8 latency lane's stub rides. The energy
/// rows it carries are labeled with the sink tier so a storm's
/// marginal can never claim a DAC it never reached.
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

/// The process's own CPU time, microseconds (utime + stime from
/// /proc/self/stat, both threads included — the row's wording says
/// so). Unreadable answers None and the row is refused, never
/// fabricated.
fn process_cpu_us() -> Option<u64> {
    let stat = std::fs::read_to_string("/proc/self/stat").ok()?;
    let after_comm = stat.rsplit(')').next()?;
    let fields: Vec<&str> = after_comm.split_whitespace().collect();
    // utime is the 12th field after the comm, stime the 13th
    // (proc's field order; 0-indexed 11 and 12 on this tail).
    let utime: u64 = fields.get(11)?.parse().ok()?;
    let stime: u64 = fields.get(12)?.parse().ok()?;
    Some((utime + stime) * 1_000_000 / clock_ticks())
}

/// The system's clock-tick rate (sysconf(_SC_CLK_TCK)).
fn clock_ticks() -> u64 {
    // SAFETY: sysconf is a plain libc query with no side effects and
    // no pointer arguments; a -1 answer falls back to the constant.
    let tck = unsafe { libc::sysconf(libc::_SC_CLK_TCK) };
    if tck <= 0 {
        FALLBACK_CLK_TCK
    } else {
        tck as u64
    }
}

/// One measurement window's outcome: the accumulated package energy,
/// the wall time, the process CPU-time delta, and the frames the
/// sink accepted during the window.
struct WindowOutcome {
    energy_uj: u128,
    wall_ms: u64,
    cpu_us: u64,
    frames: u64,
}

/// Run one window: the beat closure drives the window's OWN pacing
/// (the parked beat sleeps the poll cadence; the storm beat sends a
/// press per spacing and sleeps the spacing), the domain readers
/// price one poll per beat, and the window ends when `duration_ms`
/// of wall time has passed. The beat-owns-pacing law keeps the
/// storm's press cadence exact instead of stacking the cadence
/// sleep on top of the beat's own.
fn run_window<F: FnMut()>(
    readers: &mut [DomainReader],
    duration_ms: u64,
    mut beat: F,
    frames: &Arc<AtomicU64>,
) -> WindowOutcome {
    let cpu_before = process_cpu_us();
    let frames_before = frames.load(Ordering::Relaxed);
    // The window prices its OWN slice: the accumulator is shared
    // across windows (one reader per domain, constructed once), so
    // the window's energy is the DELTA of the running total, never
    // the whole run's accumulation restated.
    let energy_before: Vec<u128> = readers.iter().map(DomainReader::total_uj).collect();
    let started = Instant::now();
    while started.elapsed() < Duration::from_millis(duration_ms) {
        beat();
        for reader in readers.iter_mut() {
            reader.poll();
        }
    }
    let energy_uj = readers
        .first()
        .zip(energy_before.first())
        .map(|(r, before)| r.total_uj().saturating_sub(*before))
        .unwrap_or(0);
    WindowOutcome {
        energy_uj,
        wall_ms: started.elapsed().as_millis() as u64,
        cpu_us: process_cpu_us()
            .unwrap_or(0)
            .saturating_sub(cpu_before.unwrap_or(0)),
        frames: frames.load(Ordering::Relaxed).saturating_sub(frames_before),
    }
}

/// The mode body: build the production loop for one sink tier, run
/// the parked window, run the storm, print the ledger rows, exit
/// with the verdict.
pub(super) fn run_userland_energy(label: &str) {
    let axis = axis_label(label);
    let presets = registry_all();
    let preset: &'static Preset = &presets[0];
    let frames = Arc::new(AtomicU64::new(0));

    // The tier discovery: the override tree first (the synthetic
    // fixture door), else the kernel's own powercap tree.
    let sys_root = std::env::var(ENV_POWERCAP).unwrap_or_else(|_| DEFAULT_POWERCAP.to_string());
    let tier = tier_for(&sys_root);
    let domains = discover_domains(&sys_root);
    let domain_name = domains
        .first()
        .map(|d| d.name.clone())
        .unwrap_or_else(|| DOMAIN_ABSENT.to_string());
    let mut readers: Vec<DomainReader> = domains.iter().filter_map(DomainReader::new).collect();
    println!(
        "Z9 ENERGY TIER: {} ({} domain(s) under {} — the tier rides every row below)",
        tier.label(),
        readers.len(),
        sys_root
    );

    // ONE sink open attempt: the real Mouth ring when the device
    // answers, the null tier otherwise — the row carries which.
    let (mut sink_opt, rate) = match crate::audio::CpalSink::new() {
        Ok(sink) => {
            let rate = sink.sample_rate();
            println!("Z9 ENERGY SINK: cpal (rate {rate} — the real Mouth ring)");
            (Some(sink), rate)
        }
        Err(e) => {
            println!(
                "Z9 ENERGY SINK: the audio device refused ({e}) — the null sink carries this run \
                 (storm frames still ride the real render path, no DAC)"
            );
            (None, 48_000)
        }
    };

    println!(
        "Z9 ENERGY: preset={} axis={} parked={}ms storm={}ms spacing={}ms",
        preset.name, axis, PARKED_MS, STORM_MS, STORM_SPACING_MS
    );

    let model = Arc::new(ArcSwap::new(Arc::new(MechanicalClick::with_profile(
        preset.profile,
        rate,
    ))));
    let (tx, rx) = crossbeam_channel::unbounded::<KeyEvent>();
    let (stop_tx, stop_rx) = crossbeam_channel::unbounded::<ControlStop>();

    // The loop thread: the real Orchestrator run loop over the
    // counting sink — cpal when it opened, the null tier otherwise.
    let model_for_loop = Arc::clone(&model);
    let frames_for_loop = Arc::clone(&frames);
    let loop_thread = std::thread::spawn(move || {
        let sink = CountingSink {
            inner: match sink_opt.take() {
                Some(cpal) => LocalSink::Cpal(cpal),
                None => LocalSink::Null(NullSink),
            },
            frames: frames_for_loop,
        };
        let mut orch = Orchestrator::new_with(sink);
        orch.run(&model_for_loop, &rx, &stop_rx);
    });

    // Settle: the prefill and the park land inside this window.
    std::thread::sleep(Duration::from_millis(SETTLE_MS));

    // The parked window: the beat paces the poll cadence and drives
    // nothing — the loop must rest (the frames witness gates it).
    let parked = run_window(
        &mut readers,
        PARKED_MS,
        || std::thread::sleep(Duration::from_millis(POLL_CADENCE_MS)),
        &frames,
    );

    // The storm window: one synthetic press per beat, the beat
    // pacing its own spacing; the presses count on their own atom.
    let presses = Arc::new(AtomicU64::new(0));
    let presses_for_storm = Arc::clone(&presses);
    let tx_for_storm = tx.clone();
    let storm = run_window(
        &mut readers,
        STORM_MS,
        move || {
            let t0 = monotonic_us();
            let _ = tx_for_storm.try_send(KeyEvent {
                scancode: 30,
                pressed: true,
                timestamp: t0,
            });
            presses_for_storm.fetch_add(1, Ordering::Relaxed);
            std::thread::sleep(Duration::from_millis(STORM_SPACING_MS));
        },
        &frames,
    );
    let press_count = presses.load(Ordering::Relaxed);

    let _ = stop_tx.send(ControlStop);
    let _ = loop_thread.join();

    // The rows — the first domain (the package root, by the
    // discovery law's sort) carries the headline numbers.
    let parked_mw = watts_mw(parked.energy_uj, parked.wall_ms.saturating_mul(1000));
    let storm_mw = watts_mw(storm.energy_uj, storm.wall_ms.saturating_mul(1000));
    println!(
        "{}",
        window_row(
            tier,
            "PARKED",
            &axis,
            &domain_name,
            parked.energy_uj,
            parked.wall_ms,
            parked_mw
        )
    );
    println!(
        "{}",
        window_row(
            tier,
            "STORM",
            &axis,
            &domain_name,
            storm.energy_uj,
            storm.wall_ms,
            storm_mw
        )
    );
    let marginal = marginal_uj_per_press(
        storm.energy_uj,
        storm.wall_ms.saturating_mul(1000),
        parked_mw as u128,
        press_count,
    );
    println!("{}", marginal_row(tier, &axis, marginal, press_count));
    println!("{}", cpu_row("PARKED", parked.cpu_us, parked.wall_ms));
    println!("{}", cpu_row("STORM", storm.cpu_us, storm.wall_ms));
    // The CPU marginal: the storm's CPU minus the parked ambient
    // scaled to the storm's duration, per press — the honest share,
    // both threads included.
    let ambient_scaled = parked
        .cpu_us
        .saturating_mul(storm.wall_ms)
        .checked_div(parked.wall_ms)
        .unwrap_or(0);
    if press_count > 0 {
        let per_press = storm
            .cpu_us
            .saturating_sub(ambient_scaled)
            .checked_div(press_count)
            .unwrap_or(0);
        println!(
            "Z9 ENERGY CPU MARGINAL: {} us/press over {} presses (the render path's CPU share, \
             both threads — the everywhere-real instrument)",
            per_press, press_count
        );
    }

    // The mechanical gates: the parked loop rested (entry 50's law,
    // restated as a frames witness), the storm rendered, the presses
    // landed. Provenance is never a failure — the row named it.
    let mut reasons: Vec<String> = Vec::new();
    if parked.frames > 0 {
        reasons.push(format!(
            "the parked window accepted {} frames — the loop did not rest (the Z4 park law)",
            parked.frames
        ));
    }
    if press_count == 0 {
        reasons.push("the storm injected zero presses".to_string());
    }
    if storm.frames == 0 {
        reasons.push(format!(
            "the storm window accepted {} frames — the render path never woke",
            storm.frames
        ));
    }
    let ok = reasons.is_empty();
    println!("{}", verdict_row("ENERGY", ok, &reasons));
    println!(
        "MASS-RESULT: PROOF 11 energy ledger (userland legs, tier {}) — {}",
        tier.label(),
        if ok { "PASS" } else { "FAIL" }
    );
    std::process::exit(if ok { 0 } else { 1 });
}

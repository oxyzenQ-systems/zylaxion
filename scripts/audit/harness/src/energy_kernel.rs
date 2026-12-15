// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! night-frontier-Z9, PROOF 11 (the kernel leg): the tap's own
//! marginal energy per execution, measured by the kernel's own
//! test-run lane.
//!
//! The userland legs price the RENDER path's share of a keystroke;
//! this leg prices the TAP's share: the production tap body (the
//! same bytes the loader ships, loaded unattached as
//! `BPF_PROG_TYPE_SYSCALL` — the PROOF 7 law) driven by a
//! `BPF_PROG_TEST_RUN` storm, the events ring DRAINED between the
//! timed windows (the production posture — the player consumes the
//! ring, so every measured execution rides the committed-record
//! path, never the saturated drop path), and the package energy
//! counter sampled around the storm window at the wrap-law cadence.
//!
//! The honest scope, spelled out on every row:
//! - the test-run round trip prices the tap body PLUS the bpf()
//!   syscall entry the storm pays per execution — the row says so,
//!   because the syscall is the storm driver's cost, not the tap's;
//!   the ns/execution row rides beside the energy row so the two
//!   can be told apart.
//! - the idle window (nothing driven, the program loaded) prices
//!   the ambient with the program resident — the marginal row
//!   subtracts it, so the printed uJ/execution is what the storm
//!   ADDS, never the ambient restated.
//! - the STATS_TOTAL witness (PROOF 7's own) closes the gimmick
//!   door: the tap's in-kernel press counter must move by exactly
//!   the storm's execution count — the measured path is the real
//!   render path, and the gate refuses anything else.
//! - every map, program fd, and the whole working state is
//!   process-owned: the mode exits, the kernel reaps everything —
//!   no pins, no residue, the attach chain's state untouched.
//!
//! The privacy law: the synthetic pt_regs press is manufactured by
//! this process — no human keystroke is read, and nothing but
//! energies, times, and counts leaves the process.

use std::time::{Duration, Instant};

use crate::energy::{
    DEFAULT_POWERCAP, DOMAIN_ABSENT, DomainReader, ENV_POWERCAP, discover_domains, marginal_row,
    marginal_uj_per_press, tier_for, verdict_row, watts_mw, window_row,
};
use crate::progrun::{
    PreparedTap, map_update, prepare_tap, prog_load, prog_test_run, pt_regs, stats_total,
};
use crate::ringdrain::drain_ring_dry;

/// The idle window, ms — the program resident, nothing driven.
const IDLE_MS: u64 = 2000;
/// The storm window, ms.
const STORM_MS: u64 = 4000;
/// The drain cadence, executions: the events ring is drained every
/// 4096 executions (the production posture — the player consumes
/// the ring, so the measured path stays the committed-record path).
const DRAIN_EVERY: u64 = 4096;
/// The poll cadence inside both windows, ms (the wrap law's beat).
const POLL_MS: u64 = 100;

/// One window's outcome: the accumulated package energy, the wall
/// time, and the executions the storm drove inside the window.
struct KernelWindow {
    energy_uj: u128,
    wall_ms: u64,
    executions: u64,
}

/// The mode body: prepare the production tap, load it unattached,
/// price the idle window, drive the storm, print the rows, exit
/// with the verdict. Needs root (the PROOF 7 law); an unprivileged
/// host reads the honest SKIP, exit 0.
pub(super) fn run_kernel_energy(object_path: &str) {
    // SAFETY: geteuid is a plain libc query with no side effects and
    // no pointer arguments.
    if unsafe { libc::geteuid() } != 0 {
        println!(
            "Z9 ENERGY KERNEL: SKIP — the lane needs root (CAP_BPF/CAP_PERFMON for the load); \
             it runs inside the e2e micro-VM guest"
        );
        println!("MASS-RESULT: PROOF 11 energy ledger (kernel leg) — SKIP (no root on this host)");
        std::process::exit(0);
    }

    let sys_root = std::env::var(ENV_POWERCAP).unwrap_or_else(|_| DEFAULT_POWERCAP.to_string());
    let tier = tier_for(&sys_root);
    let domains = discover_domains(&sys_root);
    let domain_name = domains
        .first()
        .map(|d| d.name.clone())
        .unwrap_or_else(|| DOMAIN_ABSENT.to_string());
    let mut readers: Vec<DomainReader> = domains.iter().filter_map(DomainReader::new).collect();
    println!(
        "Z9 ENERGY KERNEL TIER: {} ({} domain(s) under {})",
        tier.label(),
        readers.len(),
        sys_root
    );

    let PreparedTap {
        insns,
        license,
        fds,
    } = prepare_tap(object_path, "PROOF 11");

    // Control plane: the gate ON, the keymap seeded — the full press
    // path is the lane's measured class (PROOF 7's own posture).
    let control_fd = fds["control"];
    map_update(control_fd, &0u32.to_ne_bytes(), &1u32.to_ne_bytes())
        .unwrap_or_else(|e| fail(&format!("the gate write refused: {e}")));
    let keymap_fd = fds["keymap"];
    map_update(keymap_fd, &30u32.to_ne_bytes(), &0u32.to_ne_bytes())
        .unwrap_or_else(|e| fail(&format!("the keymap seed refused: {e}")));
    let stats_fd = fds["stats"];
    let events_fd = fds["events"];

    let mut attr_dump = [0u8; 44];
    let prog_fd = match prog_load(
        crate::progrun::BPF_PROG_TYPE_SYSCALL,
        &insns,
        &license,
        &mut attr_dump,
    ) {
        Ok(fd) => fd,
        Err((why, log)) => {
            println!("Z9 ENERGY KERNEL: FAIL — {why}");
            if let Some(log) = log {
                let bytes = log.as_bytes();
                let end = bytes.iter().position(|b| *b == 0).unwrap_or(bytes.len());
                let text = String::from_utf8_lossy(&bytes[..end]);
                println!("Z9 ENERGY KERNEL verifier log (the failing tail):");
                for line in text.lines().rev().take(10) {
                    println!("  {line}");
                }
            }
            println!("MASS-RESULT: PROOF 11 energy ledger (kernel leg) — FAIL");
            std::process::exit(1);
        }
    };
    println!(
        "Z9 ENERGY KERNEL: the production tap body is loaded unattached ({} instructions, \
         the test-run storm prices the body plus the bpf() round trip — the row says both)",
        insns.len()
    );

    // The probe: one un-timed execution detects the kernel's refusal
    // before any window runs (the ENOTSUPP-shaped honest skip).
    let ctx = pt_regs(1, 30, 1);
    if let Err(why) = prog_test_run(prog_fd, &ctx) {
        if why.contains("524") || why.contains("95") {
            println!(
                "Z9 ENERGY KERNEL: SKIP — the kernel refused the test run outright \
                 (ENOTSUPP-shaped: {why}); recorded, never faked"
            );
            println!(
                "MASS-RESULT: PROOF 11 energy ledger (kernel leg) — SKIP \
                 (the kernel cannot drive the test run)"
            );
            std::process::exit(0);
        }
        fail(&format!("the probe test run refused: {why}"));
    }
    // The witness baseline: the probe's own execution sits behind
    // this read so the storm's delta is exact, never polluted.
    let witness_baseline = stats_total(stats_fd).unwrap_or(0);

    // The idle window: the program resident, nothing driven.
    let idle = run_kernel_window(&mut readers, IDLE_MS, None, prog_fd, events_fd);

    // The storm window: TEST_RUN executions back to back, the ring
    // drained every DRAIN_EVERY executions, the counters polled at
    // the cadence.
    let storm = run_kernel_window(
        &mut readers,
        STORM_MS,
        Some(DRAIN_EVERY),
        prog_fd,
        events_fd,
    );

    let idle_mw = watts_mw(idle.energy_uj, idle.wall_ms.saturating_mul(1000));
    let storm_mw = watts_mw(storm.energy_uj, storm.wall_ms.saturating_mul(1000));
    println!(
        "{}",
        window_row(
            tier,
            "KERNEL-IDLE",
            "unattached",
            &domain_name,
            idle.energy_uj,
            idle.wall_ms,
            idle_mw
        )
    );
    println!(
        "{}",
        window_row(
            tier,
            "KERNEL-STORM",
            "unattached",
            &domain_name,
            storm.energy_uj,
            storm.wall_ms,
            storm_mw
        )
    );
    let marginal = marginal_uj_per_press(
        storm.energy_uj,
        storm.wall_ms.saturating_mul(1000),
        idle_mw as u128,
        storm.executions,
    );
    println!(
        "{}",
        marginal_row(tier, "tap-executions", marginal, storm.executions)
    );
    println!(
        "Z9 ENERGY KERNEL RATE: {:.1} ns/execution over {} executions ({} s window — the \
         bpf() round trip rides this row; the body's own in-kernel cost is PROOF 7's measurand)",
        storm.wall_ms as f64 * 1_000_000.0 / storm.executions.max(1) as f64,
        storm.executions,
        storm.wall_ms as f64 / 1000.0
    );

    // The witness: the tap's own press counter must have moved by
    // exactly the storm's executions (the PROOF 7 law — the
    // measured path is the real render path); the baseline read
    // after the probe keeps the arithmetic exact.
    let total = stats_total(stats_fd).unwrap_or(0);
    let moved = total.saturating_sub(witness_baseline);
    let mut reasons: Vec<String> = Vec::new();
    if storm.executions == 0 {
        reasons.push("the storm window drove zero executions".to_string());
    }
    if moved != storm.executions + idle.executions {
        reasons.push(format!(
            "the STATS_TOTAL witness moved {moved} over {} storm + {} idle executions — \
             the measured path is not the real render path",
            storm.executions, idle.executions
        ));
    }
    let ok = reasons.is_empty();
    if ok {
        println!(
            "Z9 ENERGY KERNEL WITNESS: the tap's press counter moved by exactly the storm's \
             {} executions — the measured path is the real render path",
            storm.executions
        );
    }
    println!("{}", verdict_row("ENERGY KERNEL", ok, &reasons));
    println!(
        "MASS-RESULT: PROOF 11 energy ledger (kernel leg, tier {}) — {}",
        tier.label(),
        if ok { "PASS" } else { "FAIL" }
    );
    std::process::exit(if ok { 0 } else { 1 });
}

/// One kernel-leg window: `duration_ms` of wall time; the storm
/// variant drives TEST_RUN executions back to back (the ring drained
/// every `drain_every`), the idle variant drives NOTHING — the
/// program sits resident and the window prices only the ambient.
/// Every execution's failure refuses the window.
fn run_kernel_window(
    readers: &mut [DomainReader],
    duration_ms: u64,
    drain_every: Option<u64>,
    prog_fd: i32,
    events_fd: i32,
) -> KernelWindow {
    let started = Instant::now();
    let mut executions = 0u64;
    let target = Duration::from_millis(duration_ms);
    let mut last_poll = Instant::now();
    // The window prices its OWN slice: the accumulator is shared
    // across the idle and storm windows, so the window's energy is
    // the DELTA of the running total.
    let energy_before = readers.first().map(DomainReader::total_uj).unwrap_or(0);
    while started.elapsed() < target {
        if let Some(every) = drain_every {
            if executions.is_multiple_of(every) {
                drain_ring_dry(events_fd)
                    .unwrap_or_else(|e| fail(&format!("the events ring drain refused: {e}")));
            }
            if let Err(why) = prog_test_run(prog_fd, &pt_regs(1, 30, 1)) {
                fail(&format!("the storm test run refused: {why}"));
            }
            executions += 1;
        } else {
            // The idle window rests at the poll cadence — no
            // execution, no hot spin.
            std::thread::sleep(Duration::from_millis(POLL_MS));
        }
        if last_poll.elapsed() >= Duration::from_millis(POLL_MS) {
            for reader in readers.iter_mut() {
                reader.poll();
            }
            last_poll = Instant::now();
        }
    }
    for reader in readers.iter_mut() {
        reader.poll();
    }
    KernelWindow {
        energy_uj: readers
            .first()
            .map(|r| r.total_uj().saturating_sub(energy_before))
            .unwrap_or(0),
        wall_ms: started.elapsed().as_millis() as u64,
        executions,
    }
}

/// The house refusal shape: the named failure, exit 1.
fn fail(why: &str) -> ! {
    println!("Z9 ENERGY KERNEL: FAIL — {why}");
    println!("MASS-RESULT: PROOF 11 energy ledger (kernel leg) — FAIL");
    std::process::exit(1);
}

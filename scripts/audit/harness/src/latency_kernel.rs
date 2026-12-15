// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! night-frontier-Z8, PROOF 10 (the kernel leg): the kernel-stamp →
//! first-consumer-visible latency ledger, measured by the kernel's own
//! test-run lane.
//!
//! The chain this leg certifies, stated exactly: the production tap
//! body (the same bytes the loader ships, blake3-pinned, loaded
//! unattached as `BPF_PROG_TYPE_SYSCALL` — the one program type whose
//! `BPF_PROG_TEST_RUN` every at-floor kernel answers, the PROOF 7
//! law) executes on a synthetic press; INSIDE that execution the tap
//! stamps `ts_us` from `bpf_ktime_get_ns` (the kernel's MONOTONIC
//! clock) and publishes the 24-byte record into the events ring; the
//! persistent mmap consumer ([`RingWaiter`]) busy-polls the ring and
//! stamps the SAME clock (`CLOCK_MONOTONIC`, the userspace face of
//! ktime) the moment the record's header reads committed. The delta
//! of the two stamps — same clock, same unit, one domain — is the
//! certified row: **kernel-stamp → first consumer-visible
//! observation**. Nothing between the two stamps is a guess: both are
//! reads of one monotonic clock, and the second read happens before
//! any consumer bookkeeping.
//!
//! The anti-gimmick gates, every one mechanical (the lane passes or
//! fails on numbers, never on prose):
//! - every run's record lands within the delivery ceiling (10 ms — a
//!   same-domain delta above it is a broken clock domain or a stalled
//!   runner, never certified);
//! - zero negative deltas (a negative delta would prove the two
//!   stamps do NOT share a domain — the one thing this lane exists to
//!   refute);
//! - the record stamps are monotonic non-decreasing across the run
//!   (the kernel clock's own law);
//! - every record carries the exact press tuple (30, 1, 0) — the
//!   synthetic press walked the real render path, not an early exit;
//! - the tap's own STATS_TOTAL counter moves by exactly the run count
//!   (the PROOF 7 witness, restated: counters count the measured
//!   presses).
//!
//! The privacy law: the synthetic `pt_regs` press is manufactured by
//! this process — no human keystroke is read, and the ledger's only
//! outputs are clock deltas and counts.

use crate::latency::{HopStats, decode_record_ts_us, decode_record_tuple, hop_row, verdict_row};
use crate::progrun::{
    BPF_PROG_TYPE_SYSCALL, PreparedTap, map_update, prepare_tap, prog_load, prog_test_run, pt_regs,
    stats_total,
};
use crate::ringdrain::{RingWaiter, drain_ring_dry};

/// The measured key: the same mapped scancode the PROOF 7 and the
/// tap-golden lanes drive (slot 0 — every shipped preset sounds one
/// class).
const KEY: u32 = 30;
/// EV_KEY from linux/input-event-codes.h; value 1 is the press.
const EV_KEY: u32 = 0x01;
const VALUE_PRESS: u32 = 1;
/// The expected record tuple: the press walked the real render path.
const EXPECTED_TUPLE: (u32, u32, u32) = (KEY, VALUE_PRESS, 0);
/// The ring record's byte shape (the tap-golden corpus's 24-byte
/// `KeyRingEvent` law: u64 ts_us + 3x u32, repr(C) padded).
const RECORD_SIZE: usize = 24;
/// Runs per ledger (the sample size the percentiles stand on; each
/// run is one test-run syscall plus one ring wait — the whole lane
/// stays well inside the guest's budget).
const RUNS: usize = 4000;
/// The delivery ceiling, microseconds: a same-domain delta above this
/// is a broken clock domain or a preempted runner, never certified.
const DELIVERY_CEILING_US: u64 = 10_000;
/// One run's wait timeout, microseconds: the record must appear (the
/// tap publishes synchronously inside the test run); a timeout is a
/// named failure row, never a skipped sample.
const WAIT_TIMEOUT_US: u64 = 50_000;

/// The kernel leg: parse, create, relocate, load, measure, verdict.
pub(super) fn run_kernel_ledger(object_path: &str) {
    // SAFETY: geteuid is a plain libc query with no side effects and
    // no pointer arguments.
    if unsafe { libc::geteuid() } != 0 {
        println!(
            "Z8 KERNEL: SKIP — the lane needs root (CAP_BPF/CAP_PERFMON for the load); \
             it runs inside the e2e micro-VM guest beside PROOF 7 and PROOF 9"
        );
        println!("MASS-RESULT: PROOF 10 kernel latency ledger — SKIP (recorded, not faked)");
        std::process::exit(0);
    }

    let PreparedTap {
        insns,
        license,
        fds,
    } = prepare_tap(object_path, "Z8 LEDGER");
    let control = *fds.get("control").expect("the tap carries the control map");
    let keymap = *fds.get("keymap").expect("the tap carries the keymap");
    let stats_fd = *fds.get("stats").expect("the tap carries the stats map");
    let events = *fds.get("events").expect("the tap carries the events ring");

    map_update(keymap, &KEY.to_ne_bytes(), &0u32.to_ne_bytes())
        .unwrap_or_else(|e| fail(format!("the keymap seed refused: {e}")));

    // The syscall-type load — the same bytes, the one type whose test
    // run every at-floor kernel answers (the PROOF 7 law).
    let attr_dump = &mut [0u8; 44];
    let prog_fd = match prog_load(BPF_PROG_TYPE_SYSCALL, &insns, &license, attr_dump) {
        Ok(fd) => fd,
        Err((why, log)) => fail(format!(
            "the tap body refused the load: {why}{}",
            log.unwrap_or_default()
        )),
    };

    map_update(control, &0u32.to_ne_bytes(), &1u32.to_ne_bytes())
        .unwrap_or_else(|e| fail(format!("the gate write refused: {e}")));

    // The persistent consumer: mapped once, stamped per record — the
    // mapping cost must never ride a measured delta.
    let mut waiter = RingWaiter::new(events)
        .unwrap_or_else(|e| fail(format!("the events ring consumer refused to map: {e}")));
    // The pre-run drain: the ledger measures fresh records only (the
    // production posture — the player consumes the ring).
    drain_ring_dry(events).unwrap_or_else(|e| fail(format!("the pre-run ring drain refused: {e}")));

    let stats_before =
        stats_total(stats_fd).unwrap_or_else(|| fail("the stats pre-read refused".to_string()));
    let press_ctx = pt_regs(EV_KEY, KEY, VALUE_PRESS);

    let mut hops = HopStats::new();
    let mut invalid: usize = 0;
    let mut timeouts: usize = 0;
    let mut monotonic_violations: usize = 0;
    let mut tuple_mismatches: usize = 0;
    let mut prev_ts: u64 = 0;
    // The fail-fast guard: a ring that never delivers is a broken
    // mechanism, not a sampling opportunity — after this many
    // consecutive timeouts the lane names the failure and stops (the
    // guest's lane budget is for measurements, not for waiting out a
    // dead ring 4000 times).
    const CONSECUTIVE_TIMEOUT_BAIL: usize = 10;
    let mut consecutive_timeouts: usize = 0;
    for run in 0..RUNS {
        if let Err(why) = prog_test_run(prog_fd, &press_ctx) {
            fail(format!("test run {run} refused: {why}"));
        }
        match waiter.wait_record(RECORD_SIZE, WAIT_TIMEOUT_US) {
            Ok(Some((bytes, delivered))) => {
                consecutive_timeouts = 0;
                if bytes.len() < RECORD_SIZE {
                    fail(format!(
                        "test run {run} produced a {len}-byte record — the 24-byte law broke",
                        len = bytes.len()
                    ));
                }
                if decode_record_tuple(&bytes) != EXPECTED_TUPLE {
                    tuple_mismatches += 1;
                    continue;
                }
                let ts = decode_record_ts_us(&bytes);
                if ts < prev_ts {
                    monotonic_violations += 1;
                }
                prev_ts = ts;
                // The certified delta — and the one hard domain check:
                // a negative difference would mean the two stamps do
                // not share a clock domain, the exact gimmick this
                // lane refuses to certify.
                let delta = delivered.checked_sub(ts);
                match delta {
                    Some(d) if d <= DELIVERY_CEILING_US => hops.push(d),
                    _ => invalid += 1,
                }
            }
            Ok(None) => {
                timeouts += 1;
                consecutive_timeouts += 1;
                if consecutive_timeouts >= CONSECUTIVE_TIMEOUT_BAIL {
                    fail(format!(
                        "{CONSECUTIVE_TIMEOUT_BAIL} consecutive test runs produced no visible \
                         record — the events ring is not delivering; the ledger refuses to \
                         measure a broken mechanism"
                    ));
                }
                // Discard whatever the stalled runs left in the ring so
                // the next wait pairs with ITS OWN run's record — the
                // 1:1 run-to-record law the accounting rides.
                drain_ring_dry(events)
                    .unwrap_or_else(|e| fail(format!("the timeout drain refused: {e}")));
            }
            Err(e) => fail(format!("the ring wait refused on run {run}: {e}")),
        }
    }

    let stats_after =
        stats_total(stats_fd).unwrap_or_else(|| fail("the stats post-read refused".to_string()));
    let stats_delta = stats_after.saturating_sub(stats_before);

    println!(
        "Z8 KERNEL: object={object_path} insns={} runs={RUNS} ceiling_us={DELIVERY_CEILING_US} \
         anchor=CLOCK_MONOTONIC-us (the tap's own stamp domain)",
        insns.len()
    );
    println!(
        "Z8 KERNEL RECORD: tuples={} mismatches={tuple_mismatches} timeouts={timeouts} \
         invalid={invalid} monotonic_violations={monotonic_violations} stats_delta={stats_delta} \
         (the witness: every measured press counted)",
        hops.len()
    );
    let report = hops.report();
    println!("{}", hop_row("KERNEL", "deliver", "us", &report));

    let mut reasons: Vec<String> = Vec::new();
    if timeouts > 0 {
        reasons.push(format!(
            "{timeouts} records never became visible within {WAIT_TIMEOUT_US} us"
        ));
    }
    if invalid > 0 {
        reasons.push(format!(
            "{invalid} deltas fell outside [0, {DELIVERY_CEILING_US}] us — a clock-domain or \
             stall artifact the lane refuses to certify"
        ));
    }
    if monotonic_violations > 0 {
        reasons.push(format!(
            "{monotonic_violations} record stamps ran backwards — the kernel clock's own law broke"
        ));
    }
    if tuple_mismatches > 0 {
        reasons.push(format!(
            "{tuple_mismatches} records carried a foreign tuple — the synthetic press did not \
             walk the real render path"
        ));
    }
    if stats_delta != RUNS as u64 {
        reasons.push(format!(
            "STATS_TOTAL moved by {stats_delta}, the run count is {RUNS} — the measured path \
             and the counters disagree"
        ));
    }
    let ok = reasons.is_empty();
    println!("{}", verdict_row("KERNEL", ok, &reasons));
    println!(
        "MASS-RESULT: PROOF 10 kernel latency ledger — {}",
        if ok { "PASS" } else { "FAIL" }
    );
    std::process::exit(if ok { 0 } else { 1 });
}

/// The house failure shape: one named row, the MASS-RESULT verdict,
/// exit 1 — a lane that cannot complete never fakes a verdict.
fn fail(why: String) -> ! {
    println!("Z8 KERNEL: FAIL — {why}");
    println!("MASS-RESULT: PROOF 10 kernel latency ledger — FAIL");
    std::process::exit(1);
}

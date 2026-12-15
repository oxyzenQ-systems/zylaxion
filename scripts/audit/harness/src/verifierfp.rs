// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! night-frontier-Z9, PROOF 12: the verifier fingerprint — the
//! per-kernel statistics of the tap's own verification, committed
//! as data (the LTS drift tripwire).
//!
//! The kernel matrix (entry 39) proves the tap's CONTRACT resolves
//! on the pinned LTS BTF snapshots; PROOF 7 proves the body loads
//! and measures its cost. Neither commits WHAT THE VERIFIER DID on
//! each kernel: the instruction count it processed, the pass count
//! its state walk priced, and the log size its words filled. This
//! lane does exactly that, on every kernel the e2e guests boot that
//! reaches this lane (at floor and above — the below-floor leg exits
//! at its refusal walk first): the production tap object through
//! the loader's own parser and relocation order, loaded with
//! `log_level=1` so the kernel's verifier publishes its own summary,
//! the summary parsed by the law file (`vfp_law.rs`, the same bytes
//! the proofs package includes) and the raw tail printed verbatim
//! beside the row.
//!
//! The tripwire law: the row is RECORDED, never gated against a
//! golden value — a kernel 6.x+ that changes the accounting changes
//! the NEXT row, and the committed table shows the delta the day it
//! happens. The lane fails only when a kernel that should load the
//! tap refuses it (the verifier said NO — the LTS contract moved);
//! every other outcome is a row: the at-floor classification names
//! kernels below 5.15 (no `BPF_PROG_TYPE_SYSCALL`), and an
//! unprivileged host reads the honest SKIP.

use std::ffi::CString;
use std::time::Instant;

use crate::progrun::{Attr, BPF_F_SLEEPABLE, BPF_PROG_LOAD, BPF_PROG_TYPE_SYSCALL, prepare_tap};
use crate::vfp_law::{is_at_or_above_floor, log_filled_bytes, parse_passes, parse_processed};

/// The log buffer, bytes: the verifier's own words for a tap this
/// size need kilobytes; a MiB leaves headroom the day the summary
/// grows, and an overflow refuses the load (ENOSPC) instead of
/// truncating the truth.
const LOG_BYTES: usize = 1 << 20;

/// The mode body: prepare, load with the log on, parse, print the
/// fingerprint row, exit with the recorded verdict.
pub(super) fn run_verifier_fingerprint(object_path: &str) {
    // SAFETY: geteuid is a plain libc query with no side effects and
    // no pointer arguments.
    if unsafe { libc::geteuid() } != 0 {
        println!(
            "Z9 VERIFIER-FP: SKIP — the lane needs root (CAP_BPF/CAP_PERFMON for the load); \
             it runs inside the e2e micro-VM guest on every booted kernel"
        );
        println!("MASS-RESULT: PROOF 12 verifier fingerprint — SKIP (no root on this host)");
        std::process::exit(0);
    }

    let kernel = kernel_release();
    let floor = is_at_or_above_floor(&kernel);

    let prepared = prepare_tap(object_path, "PROOF 12");
    let crate::progrun::PreparedTap { insns, license, .. } = prepared;

    let object_bytes_len = std::fs::metadata(object_path).map(|m| m.len()).unwrap_or(0);

    // The load WITH the verifier's own words: log_level=1, the
    // buffer sized above, the duration stamped around the bpf()
    // call — the load duration is itself a fingerprint datum.
    let started = Instant::now();
    let loaded = prog_load_with_log(&insns, &license);
    let load_us = started.elapsed().as_micros() as u64;

    let log = match loaded {
        Ok(log) => log,
        Err(reason) => {
            // The load refused. Below the 5.15 floor (the type does
            // not exist there) and privilege-shaped refusals are
            // classified rows, never reds; an at-floor kernel's
            // refusal is the tripwire firing — the tap no longer
            // verifies there.
            let verdict = if !floor || reason == libc::EPERM || reason == libc::EACCES {
                "SKIP"
            } else {
                "FAIL"
            };
            let shape = if !floor {
                " — below the 5.15 floor (no BPF_PROG_TYPE_SYSCALL), recorded, never faked"
            } else {
                " — an at-floor refusal is the tripwire: the tap no longer verifies on this kernel"
            };
            println!(
                "Z9 VERIFIER-FP [kernel={kernel}] object={} insns_object={} object_bytes={object_bytes_len} \
                 verified=absent passes=absent log_bytes=0 load_us={load_us} verdict={verdict} \
                 (the load refused, errno {reason}){shape}",
                file_name(object_path),
                insns.len(),
            );
            println!(
                "MASS-RESULT: PROOF 12 verifier fingerprint — {verdict} (kernel {kernel} refused \
                 the load, errno {reason})"
            );
            std::process::exit(if verdict == "FAIL" { 1 } else { 0 });
        }
    };

    // The filled log and its lines.
    let filled = log_filled_bytes(&log);
    let text = String::from_utf8_lossy(&log[..filled]);
    let lines: Vec<&str> = text.lines().collect();

    // The parse: the LAST line carrying the processed-insns summary
    // (a multi-attempt log can print more than one summary; the
    // closing one is the tail's own).
    let summary = lines
        .iter()
        .rev()
        .find(|l| l.contains("processed") && l.contains(" insns"))
        .copied();
    let (verified, passes) = match summary {
        Some(line) => (parse_processed(line), parse_passes(line)),
        None => (None, crate::vfp_law::Passes::Absent),
    };

    println!(
        "Z9 VERIFIER-FP [kernel={kernel}] object={} insns_object={} object_bytes={object_bytes_len} \
         verified={} passes={} log_bytes={filled} load_us={load_us}",
        file_name(object_path),
        insns.len(),
        verified.unwrap_or(0),
        passes.label(),
    );
    // The raw tail, verbatim: the kernel's own words beside the
    // parsed row, so a format drift is self-evidencing in the
    // committed table.
    for line in lines.iter().rev().take(3).rev() {
        println!("Z9 VERIFIER-FP TAIL: {line}");
    }
    println!(
        "Z9 VERIFIER-FP VERDICT: PASS — the row is the deliverable (recorded, never gated; the \
         tripwire fires on the NEXT kernel that changes these numbers)"
    );
    println!("MASS-RESULT: PROOF 12 verifier fingerprint — PASS");
    std::process::exit(0);
}

/// The load WITH logging: `log_level=1` and a caller-owned buffer,
/// the same `BPF_PROG_TYPE_SYSCALL` + `BPF_F_SLEEPABLE` contract
/// `prog_load` rides (the PROOF 7 law) with the log fields packed —
/// success answers the log buffer, refusal answers the errno.
fn prog_load_with_log(
    insns: &[aya_obj::generated::bpf_insn],
    license: &CString,
) -> Result<Vec<u8>, i32> {
    // SAFETY: from_raw_parts builds a byte view over the instruction
    // buffer the caller owns; the pointer is valid for the load
    // call's lifetime and the kernel only reads it.
    let insns_bytes: &[u8] =
        unsafe { std::slice::from_raw_parts(insns.as_ptr().cast(), std::mem::size_of_val(insns)) };
    let mut log_buf = vec![0u8; LOG_BYTES];
    let mut attr = Attr::new();
    attr.put32(0, BPF_PROG_TYPE_SYSCALL);
    attr.put32(4, insns.len() as u32);
    attr.put64(8, insns_bytes.as_ptr() as u64);
    attr.put64(16, license.as_ptr() as u64);
    attr.put32(24, 1); // log_level
    attr.put32(28, LOG_BYTES as u32); // log_size
    // SAFETY: the kernel writes its verifier words through this
    // caller-owned buffer pointer; the buffer outlives the syscall
    // and nothing else touches it meanwhile, so the mutable borrow
    // the pointer models is exactly the write the lane wants.
    attr.put64(32, log_buf.as_mut_ptr() as u64); // log_buf
    attr.put32(44, BPF_F_SLEEPABLE);
    match crate::progrun::bpf(BPF_PROG_LOAD, &attr) {
        Ok(fd) => {
            // The loaded program is process-owned; closing the fd
            // ends its life (no pins, no residue — the lane leaves
            // exactly the row behind).
            // SAFETY: close is a plain libc call on a process-owned
            // fd this lane created and will not use again.
            unsafe {
                libc::close(fd);
            }
            Ok(log_buf)
        }
        Err(e) => Err(e),
    }
}

/// The kernel's own release string (uname -r).
fn kernel_release() -> String {
    // SAFETY: uname writes into a caller-owned fixed-size struct
    // with no pointers; the zeroed utsname is valid input state.
    let mut uts: libc::utsname = unsafe { std::mem::zeroed() };
    // SAFETY: the utsname above is the caller-owned buffer this
    // call writes into and nothing else touches it meanwhile.
    let rc = unsafe { libc::uname(&mut uts) };
    if rc != 0 {
        return "unknown".to_string();
    }
    let release = uts
        .release
        .iter()
        .take_while(|b| **b != 0)
        .map(|b| *b as u8)
        .collect::<Vec<u8>>();
    String::from_utf8_lossy(&release).into_owned()
}

/// The object's file name as the rows print it.
fn file_name(path: &str) -> String {
    path.rsplit('/').next().unwrap_or(path).to_string()
}

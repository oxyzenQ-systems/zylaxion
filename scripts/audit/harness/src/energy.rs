// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! night-frontier-Z9, PROOF 11: the energy ledger — the shared law
//! the legs ride. The ENERGY axis entry 50 left implicit: the
//! C-state witness proved the cores REST through a silent session
//! (residency rows), and this ledger prices the same regimes in
//! JOULES — idle watts with the tap attached vs detached, the storm
//! watts, and the marginal microjoules per keystroke, decomposed
//! into the render-path share (the userland leg) and the tap's own
//! share (the kernel leg).
//!
//! The instrument law: the package energy counter the kernel exposes
//! through `/sys/class/powercap` (RAPL on x86-64 — the domain dirs
//! carry `energy_uj` and the wrap ceiling `max_energy_range_uj`).
//! The counter is monotonic and WRAPS at the ceiling; the
//! accumulator law below prices one wrap per poll interval honestly
//! (at the cadence the legs poll, a 2^32 uJ ceiling and any real
//! package draw take tens of seconds to wrap once — a second wrap
//! inside one interval is physically impossible and the law refuses
//! to invent it). The honest scope rides every row: arm64 and any
//! host without the sysfs tree reads the PROVENANCE tier — the
//! windows still run, the CPU-time rows are still real, and the
//! watt rows name the absence instead of fabricating a number.
//!
//! The tier law (the anti-gimmick gate): every row names its tier —
//! `rapl` (the physical counter the kernel exposes), `synthetic`
//! (a fixture tree riding the same plumbing through the
//! `ZYLAXION_POWERCAP_SYSFS` override — proves the instrument
//! end-to-end, never claims physics), `provenance` (no counter on
//! this host — the row is the note). A watt row without a tier is a
//! wish, and this crate cannot print one.
//!
//! This file is crate-path-free and std-only ON PURPOSE: the proofs
//! package (`proofs/src/lib.rs`) includes it by `#[path]` — the
//! same include law the gain, clock, and latency cores ride — so the
//! unit tests below run on the standing proofs lane. The monotonic
//! clock itself lives in the harness's ringdrain lane (it rides
//! libc), which keeps this file's include law intact.

use std::fs;
use std::path::{Path, PathBuf};

/// Where the kernel exposes the package energy counters on x86-64
/// (the RAPL domains: `intel-rapl:N` is the package, `intel-rapl:N:M`
/// its cores/dram children — the ledger rides the package root).
pub(crate) const DEFAULT_POWERCAP: &str = "/sys/class/powercap";

/// The domain token the rows print when no counter exists on the
/// host (the provenance tier's honest name for the absence).
pub(crate) const DOMAIN_ABSENT: &str = "absent";

/// The sysfs-tree override: when set, the ledger reads its domains
/// from this tree instead — the synthetic-counter tier's door. The
/// tier label rides every row, so a fixture tree can never
/// masquerade as physics.
pub(crate) const ENV_POWERCAP: &str = "ZYLAXION_POWERCAP_SYSFS";

/// The poll cadence the legs ride, milliseconds — the wrap law's
/// precondition (one wrap per interval is priced; two would need the
/// ceiling consumed twice inside this window, which no real package
/// draw reaches).
pub(crate) const POLL_CADENCE_MS: u64 = 100;

/// One RAPL domain: the sysfs directory carrying `energy_uj` (the
/// counter, microjoules since boot) and `max_energy_range_uj` (the
/// wrap ceiling). Directories missing either file are not domains.
#[derive(Debug, Clone)]
pub(crate) struct PowercapDomain {
    pub(crate) name: String,
    pub(crate) energy: PathBuf,
    pub(crate) max_range: PathBuf,
}

/// The discovery law: every directory under the sysfs root that
/// exposes a readable `energy_uj` AND a readable
/// `max_energy_range_uj` is a domain; the package roots (names
/// without a second `:` — `intel-rapl:0`, not `intel-rapl:0:0`)
/// sort FIRST so the ledger's first domain is the package.
pub(crate) fn discover_domains(sys_root: &str) -> Vec<PowercapDomain> {
    let mut domains: Vec<PowercapDomain> = Vec::new();
    let Ok(entries) = fs::read_dir(sys_root) else {
        return domains;
    };
    for entry in entries.flatten() {
        let name = entry.file_name().to_string_lossy().into_owned();
        let dir = entry.path();
        let energy = dir.join("energy_uj");
        let max_range = dir.join("max_energy_range_uj");
        if read_u64(&energy).is_some() && read_u64(&max_range).is_some() {
            domains.push(PowercapDomain {
                name,
                energy,
                max_range,
            });
        }
    }
    // The package roots first, then lexicographic inside each class —
    // a deterministic order the evidence rows can be diffed against.
    domains.sort_by(|a, b| {
        let roots = (a.name.contains(':'), b.name.contains(':'));
        match roots {
            (false, true) => std::cmp::Ordering::Less,
            (true, false) => std::cmp::Ordering::Greater,
            _ => a.name.cmp(&b.name),
        }
    });
    domains
}

/// One u64 file read; unreadable or malformed content answers None
/// (the discovery law treats that as "not a domain", never an error
/// row).
fn read_u64(path: &Path) -> Option<u64> {
    fs::read_to_string(path).ok()?.trim().parse().ok()
}

/// The wrap law: the counter's forward distance from `prev` to
/// `next` across at most ONE wrap at `wrap`. A `next` at or above
/// `prev` is the plain difference; below, the counter wrapped and
/// the distance prices the tail of the old epoch plus the new one.
/// A zero ceiling means the tree never declared a wrap point — the
/// law then refuses the wrap arithmetic and returns the saturating
/// difference (a synthetic fixture that lies about its ceiling
/// cannot make the ledger invent energy).
pub(crate) fn wrap_delta(prev: u64, next: u64, wrap: u64) -> u64 {
    if next >= prev {
        next - prev
    } else if wrap == 0 {
        0
    } else {
        (wrap - prev).saturating_add(next)
    }
}

/// The tier a run's rows ride — the label every energy row carries.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum EnergyTier {
    /// The physical RAPL counter the kernel exposes.
    Rapl,
    /// A fixture tree through the sysfs override — plumbing proof,
    /// never physics.
    Synthetic,
    /// No counter on this host — the windows ran, the row names the
    /// absence.
    Provenance,
}

impl EnergyTier {
    /// The exact token the grammar rows print (grep-stable).
    pub(crate) fn label(self) -> &'static str {
        match self {
            EnergyTier::Rapl => "rapl",
            EnergyTier::Synthetic => "synthetic",
            EnergyTier::Provenance => "provenance",
        }
    }
}

/// The tier a sysfs root prices: a readable package domain under the
/// override is `synthetic` (the override is the fixture door); under
/// the default tree it is `rapl`; no domain at all is `provenance`.
pub(crate) fn tier_for(sys_root: &str) -> EnergyTier {
    if sys_root == DEFAULT_POWERCAP {
        if discover_domains(sys_root).is_empty() {
            EnergyTier::Provenance
        } else {
            EnergyTier::Rapl
        }
    } else if discover_domains(sys_root).is_empty() {
        EnergyTier::Provenance
    } else {
        EnergyTier::Synthetic
    }
}

/// One domain's wrap-aware accumulator: polls the counter, prices
/// every poll's forward delta (one wrap per interval at most), and
/// keeps the running total in microjoules.
pub(crate) struct DomainReader {
    energy_path: PathBuf,
    last_raw: u64,
    wrap: u64,
    total_uj: u128,
    polls: u64,
}

impl DomainReader {
    /// Build on a discovered domain, reading the first raw counter
    /// value and the wrap ceiling (both re-read here so a fixture
    /// cannot move between discovery and accumulation).
    pub(crate) fn new(domain: &PowercapDomain) -> Option<Self> {
        let first = read_u64(&domain.energy)?;
        let wrap = read_u64(&domain.max_range)?;
        Some(Self {
            energy_path: domain.energy.clone(),
            last_raw: first,
            wrap,
            total_uj: 0,
            polls: 0,
        })
    }

    /// Poll once: price the forward delta since the last poll and
    /// return it. An unreadable poll answers 0 and skips the raw
    /// update (a sysfs blip must never fabricate a rewind).
    pub(crate) fn poll(&mut self) -> u64 {
        let Some(raw) = read_u64(&self.energy_path) else {
            return 0;
        };
        let delta = wrap_delta(self.last_raw, raw, self.wrap);
        self.last_raw = raw;
        self.total_uj += delta as u128;
        self.polls += 1;
        delta
    }

    /// The accumulated forward energy since construction, uJ.
    pub(crate) fn total_uj(&self) -> u128 {
        self.total_uj
    }

    /// The polls the accumulator priced (the wrap law's cadence
    /// witness — an evidence row can re-derive the window length).
    pub(crate) fn polls(&self) -> u64 {
        self.polls
    }
}

/// The power law: microjoules over monotonic microseconds is watts
/// (uJ/us == W), returned in milliwatts so the rows keep integer
/// precision at the idle draws this ledger prices.
pub(crate) fn watts_mw(delta_uj: u128, elapsed_us: u64) -> u64 {
    if elapsed_us == 0 {
        return 0;
    }
    // mW = uJ / us * 1000, computed in the wide domain first so a
    // storm window cannot overflow the intermediate.
    ((delta_uj * 1000) / elapsed_us as u128).min(u64::MAX as u128) as u64
}

/// The marginal law: the storm window's energy minus the idle window
/// priced over the same duration, per press. The idle share is
/// `idle_mw * storm_us / 1000` (the ambient that would have been
/// drawn anyway); the marginal energy per press is what the storm
/// ADDS. A marginal at or below zero is not a negative row — it is
/// the counter's noise floor eating the signal, and the law says so
/// instead of inventing a joule.
pub(crate) fn marginal_uj_per_press(
    storm_uj: u128,
    storm_us: u64,
    idle_mw: u128,
    presses: u64,
) -> Option<u128> {
    if presses == 0 || storm_us == 0 {
        return None;
    }
    let idle_share_uj = (idle_mw * storm_us as u128) / 1000;
    let marginal = storm_uj.saturating_sub(idle_share_uj);
    if marginal == 0 {
        None
    } else {
        Some(marginal / presses as u128)
    }
}

/// The idle label the caller tags the window with — the attached vs
/// detached axis the e2e lane drives by attaching the production tap
/// around the run (`tap-attached` / `tap-detached`); any caller text
/// rides the rows verbatim so no row can pretend an axis it did not
/// measure.
pub(crate) fn axis_label(label: &str) -> String {
    if label.trim().is_empty() {
        "unlabeled".to_string()
    } else {
        label.trim().to_string()
    }
}

/// One stable parked/storm row: the tier, the axis, the energy, the
/// window, the power. The format is grep-contract — the supermassive
/// probe and the evidence file ride these exact tokens.
pub(crate) fn window_row(
    tier: EnergyTier,
    window: &str,
    axis: &str,
    domain: &str,
    energy_uj: u128,
    elapsed_ms: u64,
    mw: u64,
) -> String {
    format!(
        "Z9 ENERGY [tier={}] {}: domain={} e={}uJ over={}ms p={}mW axis={}",
        tier.label(),
        window,
        domain,
        energy_uj,
        elapsed_ms,
        mw,
        axis
    )
}

/// The marginal row: per-press microjoules, or the named absence.
pub(crate) fn marginal_row(
    tier: EnergyTier,
    axis: &str,
    per_press: Option<u128>,
    presses: u64,
) -> String {
    match per_press {
        Some(uj) => format!(
            "Z9 ENERGY [tier={}] MARGINAL: {}uJ/press over {} presses axis={}",
            tier.label(),
            uj,
            presses,
            axis
        ),
        None => format!(
            "Z9 ENERGY [tier={}] MARGINAL: below the counter's noise floor over {} presses axis={} \
             (the storm added no measurable energy — named, never invented)",
            tier.label(),
            presses,
            axis
        ),
    }
}

/// The CPU row: the process's own CPU-time over a window — the
/// everywhere-real instrument (this row is a measurement on every
/// host, whatever the energy tier says).
pub(crate) fn cpu_row(window: &str, cpu_us: u64, wall_ms: u64) -> String {
    format!(
        "Z9 ENERGY CPU {}: {} us over {} ms of wall ({:.1}% of one core)",
        window,
        cpu_us,
        wall_ms,
        cpu_us as f64 / (wall_ms as f64 * 10.0)
    )
}

/// The verdict row: PASS with no rider, or FAIL with every reason
/// named — the house refusal shape, never a bare exit code.
pub(crate) fn verdict_row(lane: &str, ok: bool, reasons: &[String]) -> String {
    if ok {
        format!("Z9 {lane} VERDICT: PASS")
    } else {
        let mut row = format!("Z9 {lane} VERDICT: FAIL");
        for why in reasons {
            row.push_str(&format!(" | {why}"));
        }
        row
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::env;

    /// The wrap law: the plain difference, the one-wrap price, the
    /// zero ceiling refusal, and the boundary (the last old epoch
    /// value into the first new one).
    #[test]
    fn wrap_delta_prices_one_wrap_exactly() {
        assert_eq!(wrap_delta(100, 250, 1000), 150);
        assert_eq!(wrap_delta(250, 100, 1000), 850);
        assert_eq!(wrap_delta(999, 0, 1000), 1);
        assert_eq!(wrap_delta(100, 100, 1000), 0);
        // A tree that declares no wrap ceiling cannot make the law
        // invent energy on a rewind.
        assert_eq!(wrap_delta(100, 50, 0), 0);
    }

    /// The power law: a microjoule per microsecond is a watt, and
    // the idle draw this ledger prices keeps its precision.
    #[test]
    fn watts_law_converts_uJ_per_us() {
        assert_eq!(watts_mw(1_000_000, 1_000_000), 1000);
        assert_eq!(watts_mw(0, 1_000_000), 0);
        // 2.5 W over one second: 2_500_000 uJ / 1_000_000 us.
        assert_eq!(watts_mw(2_500_000, 1_000_000), 2500);
        // A zero-length window is a refusal, never a division.
        assert_eq!(watts_mw(500, 0), 0);
    }

    /// The marginal law: 3 J of storm over 2 s against a 1 W idle
    /// baseline and 100 presses prices (3_000_000 - 2_000_000)/100
    /// = 10_000 uJ per press; the noise floor is named, never
    /// crossed.
    #[test]
    fn marginal_law_subtracts_the_ambient() {
        // idle_mw=1000 over storm_us=2_000_000 -> idle share 2_000_000 uJ.
        assert_eq!(
            marginal_uj_per_press(3_000_000, 2_000_000, 1000, 100),
            Some(10_000)
        );
        // The storm drew nothing above the ambient: the floor.
        assert_eq!(marginal_uj_per_press(2_000_000, 2_000_000, 1000, 100), None);
        // No presses or no window: no row can be priced.
        assert_eq!(marginal_uj_per_press(1000, 1000, 0, 0), None);
    }

    /// The discovery law: a fixture tree carries exactly its
    /// readable domains, package roots first; a directory missing a
    /// file is not a domain.
    #[test]
    fn discovery_reads_only_real_domains() {
        let root = env::temp_dir().join("z9-energy-law-fixture");
        let _ = fs::remove_dir_all(&root);
        let pkg = root.join("intel-rapl:0");
        let core = root.join("intel-rapl:0:0");
        let broken = root.join("intel-rapl:9");
        for d in [&pkg, &core, &broken] {
            fs::create_dir_all(d).expect("fixture dir");
        }
        fs::write(pkg.join("energy_uj"), "1000\n").expect("fixture");
        fs::write(pkg.join("max_energy_range_uj"), "100000\n").expect("fixture");
        fs::write(core.join("energy_uj"), "500\n").expect("fixture");
        fs::write(core.join("max_energy_range_uj"), "50000\n").expect("fixture");
        fs::write(broken.join("energy_uj"), "7\n").expect("fixture");

        let domains = discover_domains(root.to_str().expect("utf8 temp path"));
        assert_eq!(domains.len(), 2, "the broken dir is not a domain");
        assert_eq!(
            domains[0].name, "intel-rapl:0",
            "the package root sorts first"
        );
        assert_eq!(domains[1].name, "intel-rapl:0:0");

        // The accumulator over the fixture: the first poll brackets
        // the start (delta 0); 1000 -> 1500 prices 500; 1500 -> 300
        // across the 100000 ceiling prices the wrap law's exact
        // shape — (100000 - 1500) + 300 = 98800.
        let mut reader = DomainReader::new(&domains[0]).expect("fixture domain");
        assert_eq!(reader.poll(), 0, "the first poll brackets the start");
        fs::write(pkg.join("energy_uj"), "1500\n").expect("fixture");
        assert_eq!(reader.poll(), 500);
        fs::write(pkg.join("energy_uj"), "300\n").expect("fixture");
        assert_eq!(reader.poll(), 98_800);
        assert_eq!(reader.total_uj(), 99_300);
        assert_eq!(reader.polls(), 3);
        let _ = fs::remove_dir_all(&root);
    }

    /// The tier law: the default tree with no domains is
    /// provenance; an override tree is synthetic even with domains;
    /// the default tree with domains is rapl.
    #[test]
    fn tier_law_labels_every_row() {
        let root = env::temp_dir().join("z9-energy-tier-fixture");
        let _ = fs::remove_dir_all(&root);
        fs::create_dir_all(root.join("intel-rapl:0")).expect("fixture dir");
        fs::write(root.join("intel-rapl:0/energy_uj"), "1\n").expect("fixture");
        fs::write(root.join("intel-rapl:0/max_energy_range_uj"), "100\n").expect("fixture");
        let path = root.to_str().expect("utf8 temp path").to_string();
        assert_eq!(tier_for(&path), EnergyTier::Synthetic);
        // An override without domains is still honest: provenance.
        let empty = root.join("empty");
        fs::create_dir_all(&empty).expect("fixture dir");
        assert_eq!(
            tier_for(empty.to_str().expect("utf8 temp path")),
            EnergyTier::Provenance
        );
        // The tier tokens are the grammar's grep anchors.
        assert_eq!(EnergyTier::Rapl.label(), "rapl");
        assert_eq!(EnergyTier::Synthetic.label(), "synthetic");
        assert_eq!(EnergyTier::Provenance.label(), "provenance");
        let _ = fs::remove_dir_all(&root);
    }

    /// The grammar contract: the exact tokens the supermassive probe
    /// greps, byte for byte.
    #[test]
    fn grammar_rows_are_grep_stable() {
        let row = window_row(
            EnergyTier::Rapl,
            "PARKED",
            "tap-attached",
            "intel-rapl:0",
            1234,
            2000,
            617,
        );
        assert_eq!(
            row,
            "Z9 ENERGY [tier=rapl] PARKED: domain=intel-rapl:0 e=1234uJ over=2000ms p=617mW \
             axis=tap-attached"
        );
        let marg = marginal_row(EnergyTier::Rapl, "tap-attached", Some(42), 1000);
        assert_eq!(
            marg,
            "Z9 ENERGY [tier=rapl] MARGINAL: 42uJ/press over 1000 presses axis=tap-attached"
        );
        let floor = marginal_row(EnergyTier::Provenance, "x", None, 10);
        assert!(floor.contains("below the counter's noise floor"));
        // 100 ms of CPU over 1000 ms of wall is 10% of one core.
        let cpu = cpu_row("STORM", 100_000, 1000);
        assert_eq!(
            cpu,
            "Z9 ENERGY CPU STORM: 100000 us over 1000 ms of wall (10.0% of one core)"
        );
        assert_eq!(verdict_row("ENERGY", true, &[]), "Z9 ENERGY VERDICT: PASS");
        assert_eq!(
            verdict_row("ENERGY", false, &["why".to_string()]),
            "Z9 ENERGY VERDICT: FAIL | why"
        );
        // The axis law: an empty label never masquerades as a named
        // axis.
        assert_eq!(axis_label("  "), "unlabeled");
        assert_eq!(axis_label(" tap-detached "), "tap-detached");
    }
}

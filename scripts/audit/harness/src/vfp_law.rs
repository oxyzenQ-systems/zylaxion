// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! night-frontier-Z9, PROOF 12: the verifier fingerprint's law file
//! — the pure std-only parse and classification laws the
//! fingerprint lane rides, split out so the proofs package includes
//! the same bytes the harness ships (the include law the gain,
//! clock, latency, and energy cores ride).
//!
//! The laws, stated exactly:
//! - the summary parse: the verifier's closing line is located by
//!   its own tokens (`processed` + ` insns`) and its numbers read
//!   from BOTH published shapes — the `from A to B` passes line the
//!   5.15-era kernels print, and the `max_states_per_bb` line the
//!   newer summary carries — with a named absence when a kernel
//!   publishes a shape this file has never seen (the drift the
//!   tripwire exists to catch, printed, never hidden behind a parse
//!   failure);
//! - the floor classification: a kernel release at or above 5.15
//!   knows `BPF_PROG_TYPE_SYSCALL`; below it the type does not
//!   exist, so a load refusal there is the at-floor classification,
//!   never a red — while an at-floor refusal IS the tripwire firing.

/// The pass count off the verifier's summary line: `from A to B`
/// (the passes line the 5.15-era kernels print), the newer
/// `max_states_per_bb` shape, or the named absence when the summary
/// moved again.
#[derive(Debug, PartialEq)]
pub(crate) enum Passes {
    FromTo(u64, u64),
    MaxStatesPerBb,
    Absent,
}

impl Passes {
    /// The row's token (grep-stable).
    pub(crate) fn label(&self) -> String {
        match self {
            Passes::FromTo(a, b) => format!("{a}-{b}"),
            Passes::MaxStatesPerBb => "max-states-format".to_string(),
            Passes::Absent => "absent".to_string(),
        }
    }
}

/// The "processed N insns" number off the summary line, when the
/// line carries one.
pub(crate) fn parse_processed(line: &str) -> Option<u64> {
    let after = line.split("processed ").nth(1)?;
    let token = after.split_whitespace().next()?;
    token.parse().ok()
}

/// The pass shape off the summary line — both published shapes
/// parse, and a never-seen shape names its absence.
pub(crate) fn parse_passes(line: &str) -> Passes {
    if let Some(rest) = line.split("from ").nth(1) {
        let mut numbers = rest
            .split_whitespace()
            .filter_map(|t| t.parse::<u64>().ok());
        if let (Some(a), Some(b)) = (numbers.next(), numbers.next()) {
            return Passes::FromTo(a, b);
        }
    }
    if line.contains("max_states_per_bb") {
        return Passes::MaxStatesPerBb;
    }
    Passes::Absent
}

/// The floor classification: a kernel at or above 5.15 knows
/// `BPF_PROG_TYPE_SYSCALL`; below it the type does not exist and a
/// refusal there is the at-floor classification, never a red. A
/// release that yields no version numbers is never classified below
/// — the lane refuses to guess a floor it cannot read.
pub(crate) fn is_at_or_above_floor(release: &str) -> bool {
    let mut numbers = release
        .split(|c: char| !c.is_ascii_digit())
        .filter(|t| !t.is_empty())
        .filter_map(|t| t.parse::<u64>().ok());
    let Some(major) = numbers.next() else {
        return true;
    };
    let minor = numbers.next().unwrap_or(0);
    (major, minor) >= (5, 15)
}

/// The filled-length law: the verifier writes its words up to the
/// first NUL the kernel lands in the log buffer; the fingerprint's
/// log_bytes is that prefix's length (never the buffer's).
pub(crate) fn log_filled_bytes(log: &[u8]) -> usize {
    log.iter().position(|b| *b == 0).unwrap_or(log.len())
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The parse laws on real-shaped summaries: the 5.15-era
    /// passes line and the newer max-states shape both
    /// fingerprint; a never-seen shape names its absence.
    #[test]
    fn parse_laws_read_both_formats() {
        let old = "processed 138 insns (limit 1000000) from 12 to 12 passes";
        assert_eq!(parse_processed(old), Some(138));
        assert_eq!(parse_passes(old), Passes::FromTo(12, 12));

        let new = "processed 138 insns (limit 1000000) max_states_per_bb 64";
        assert_eq!(parse_processed(new), Some(138));
        assert_eq!(parse_passes(new), Passes::MaxStatesPerBb);

        let alien = "the verifier's words moved again, 42 insns walked";
        assert_eq!(parse_processed(alien), None);
        assert_eq!(parse_passes(alien), Passes::Absent);
        assert_eq!(Passes::FromTo(3, 9).label(), "3-9");
        assert_eq!(Passes::MaxStatesPerBb.label(), "max-states-format");
        assert_eq!(Passes::Absent.label(), "absent");
    }

    /// The floor law: 5.14 refuses, 5.15 loads, 6.8 and any
    /// distro-tagged release parse clean — and an unreadable
    /// release never lands below the floor by a guess.
    #[test]
    fn floor_law_classifies_the_release() {
        assert!(!is_at_or_above_floor("5.10.134-013.15.kangaroo.al8.x86_64"));
        assert!(!is_at_or_above_floor("5.4.0-1000-generic"));
        assert!(is_at_or_above_floor("5.15.0-97-generic"));
        assert!(is_at_or_above_floor("6.1.0-50-amd64"));
        assert!(is_at_or_above_floor("6.8.0-63-generic"));
        assert!(is_at_or_above_floor("totally-alien"));
        assert!(!is_at_or_above_floor("5.14.2-arm64"));
    }

    /// The filled-length law: the words end at the kernel's own
    /// NUL; an unwritten buffer prices zero bytes.
    #[test]
    fn filled_length_law_ends_at_the_nul() {
        let written = b"processed 1 insns\0\0\0\0";
        assert_eq!(log_filled_bytes(written), 17);
        assert_eq!(log_filled_bytes(b"\0\0"), 0);
        let full = b"no nul anywhere in this buffer";
        assert_eq!(log_filled_bytes(full), full.len());
    }
}

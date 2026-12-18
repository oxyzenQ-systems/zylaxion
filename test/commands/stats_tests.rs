// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

// stats_tests.rs — the commands/stats.rs render pins
// (night-masterclass-elegance-1, the zelynic Pattern C test tree:
// every *.rs test file lives under the crate's test/ directory,
// wired via #[path]). The module position is unchanged, so super::*
// still resolves — the private render cores stay reachable.

use super::*;

use std::path::Path;

/// The window line against `date -u`-verified constants: the analyze
/// example itself — attached 2026-12-18 21:40Z, read 46 minutes later
/// (21:40 + 46m = 22:26 = epoch 1_797_630_000 + 2_760).
#[test]
fn window_line_matches_the_analyze_example() {
    let since = 1_797_630_000i64; // 2026-12-18T21:40Z, date -u verified
    let now = since + 46 * 60; // 2026-12-18T22:26Z, date -u verified
    assert_eq!(
        window_line(since, now),
        "  telemetry window: since 2026-12-18T21:40Z (46m ago)"
    );
}

/// The saturating posture: a future-stamped anchor (a clock step
/// back) degrades the elapsed to zero instead of going negative —
/// the same law the wake-latency lane holds at its drain site.
#[test]
fn window_line_degrades_a_future_stamp_to_zero_elapsed() {
    let now = 1_797_630_000i64;
    assert_eq!(
        window_line(now + 100, now),
        "  telemetry window: since 2026-12-18T21:41Z (0s ago)"
    );
}

/// The grain table: seconds under a minute, minutes under an hour,
/// hours-and-minutes under a day, days-and-hours above. Every
/// boundary checked, not a sample of it.
#[test]
fn elapsed_human_grain_table() {
    assert_eq!(elapsed_human(0), "0s");
    assert_eq!(elapsed_human(59), "59s");
    assert_eq!(elapsed_human(60), "1m");
    assert_eq!(elapsed_human(3_599), "59m");
    assert_eq!(elapsed_human(3_600), "1h 0m");
    assert_eq!(elapsed_human(3_661), "1h 1m");
    assert_eq!(elapsed_human(86_399), "23h 59m");
    assert_eq!(elapsed_human(86_400), "1d 0h");
    assert_eq!(elapsed_human(90_000), "1d 1h");
}

/// The attach anchor reads the live pin metadata lane without
/// assuming a tap is planted: on this test tree there is no
/// /sys/fs/bpf/zylaxion, so the honest answer is None (the line
/// omits itself) — never a fake stamp. The miri-isolated lanes skip
/// filesystem probes the same way the live-clock probe does.
#[test]
#[cfg_attr(miri, ignore)]
fn attach_anchor_absent_without_pins() {
    if Path::new(pin::PIN_DIR).exists() {
        return; // a real attached host: the Some lane, not this pin
    }
    assert!(attach_unix_secs().is_none());
}

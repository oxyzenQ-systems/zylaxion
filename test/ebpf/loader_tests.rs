// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

// loader_tests.rs — the pure layout contracts of the loader
// (night-improve-23). attach/detach are root-run integration surfaces
// and are exercised by the integration lane; here the lockstep
// contracts that would silently corrupt the kernel/userspace protocol
// get pinned: the control slot table, the ring record layout, and the
// mirror rules.

use super::*;

#[test]
fn control_slot_table_matches_the_bpf_side() {
    // The ebpf/src/main.rs control_slots module is the kernel half of
    // this contract. The values ARE the wire format — a drift here
    // would make the CLI write the enabled flag into the volume slot.
    assert_eq!(control::ENABLED, 0);
    assert_eq!(control::PRESET_ID, 1);
    assert_eq!(control::VOLUME_PCT, 2);
    assert_eq!(control::PLAYER_PID, 3);
    assert_eq!(control::STATE, 4);
    // night-improve-25: the chain-step slot — the wire format every
    // surface (attach summary, status tap line, doctor) reads back.
    assert_eq!(control::TAP_KIND, 5);
}

#[test]
fn tap_kind_is_the_chain_vocabulary_and_the_slot_round_trips() {
    // The three chain steps, their labels (the strings the attach
    // summary MUST print), and the control-slot wire format — pinned
    // so a renumbered slot or a relabeled lane fails here before it
    // can confuse a status report.
    let steps = [
        (TapKind::Fentry, "fentry:input_event", 0u32),
        (TapKind::Kprobe, "kprobe:input_event", 1),
        (TapKind::KprobeAlt, "kprobe:input_handle_event", 2),
    ];
    for (kind, label, slot) in steps {
        assert_eq!(kind.label(), label);
        assert_eq!(kind.slot(), slot);
        assert_eq!(TapKind::from_slot(slot), Some(kind));
    }
    // Anything else is not a chain step — never guess, never wrap.
    assert_eq!(TapKind::from_slot(3), None);
    assert_eq!(TapKind::from_slot(u32::MAX), None);
}

#[test]
fn ring_record_layout_is_padding_free_at_the_front() {
    // repr(C): ts_us rides first, the three u32s follow at 8/12/16,
    // four trailing pad bytes complete the 24-byte record. The offsets
    // are the contract the BPF side writes and the player reads — the
    // byte-level assertions below pin each field offset exactly.
    assert_eq!(size_of::<KeyRingEvent>(), 24);
    assert_eq!(align_of::<KeyRingEvent>(), 8);
    let sample = KeyRingEvent {
        ts_us: 0x0102_0304_0506_0708,
        keycode: 30,
        value: 1,
        slot: 0,
    };
    let bytes: &[u8] =
        // SAFETY: from_raw_parts builds a read-only byte view over the
        // local `sample` (a repr(C) record of exactly 24 bytes) — the
        // view never outlives the local and nothing writes it.
        unsafe { std::slice::from_raw_parts(std::ptr::addr_of!(sample) as *const u8, 24) };
    assert_eq!(
        &bytes[0..8],
        &[0x08, 0x07, 0x06, 0x05, 0x04, 0x03, 0x02, 0x01]
    );
    assert_eq!(&bytes[8..12], &30u32.to_le_bytes());
    assert_eq!(&bytes[12..16], &1u32.to_le_bytes());
    assert_eq!(&bytes[16..20], &0u32.to_le_bytes());
}

#[test]
fn keymap_domain_is_the_keyboard_range() {
    // The attach loop populates the keymap from KEYMAP_KEYCODE_DOMAIN
    // (night-hunter-3: the former shape of this test built its own
    // local 1..=255 and asserted its own construction — a tautology
    // that proved nothing about the code). The pin now shoots the
    // ACTUAL constant the attach loop iterates: the keyboard key
    // domain, bounded away from the BTN_* button block.
    let domain = KEYMAP_KEYCODE_DOMAIN;
    assert_eq!(*domain.start(), 1, "keycode 0 is not a key");
    assert_eq!(
        *domain.end(),
        255,
        "the keyboard domain ends at 255 (BTN_MISC = 0x100 stays out)"
    );
    let count = domain.clone().count();
    assert_eq!(count, 255, "255 keyboard keycodes, got {count}");
    // The first button keycode (BTN_MISC = 0x100 = 256) sits outside —
    // mouse buttons never sound.
    assert!(*domain.end() < 256, "the button block starts at 0x100");
}

/// night-netrunner-Z1, the anchor gate's wiring pin: a pristine build
/// PASSES the gate — the real build-time stamp against the real
/// embedded TAP_ELF bytes, exactly the two inputs the load path reads
/// (the refusal arms are pinned in test/ebpf/attest_tests.rs over the
/// pure core with flipped bytes; this pin proves the WIRING, that the
/// gate the attach path calls feeds it the true constants and not a
/// stub).
#[test]
fn a_pristine_build_passes_the_anchor_gate() {
    // The name must be spelled correctly — the test tree's own law.
    assert!(super::orchestrate::anchor_gate().is_ok());
}

/// night-demo-refresh-2, the review checkpoint on the front-door relax:
/// the undo the relax log line promises (`sudo chmod o-x`) is now real
/// math in the tree — [`chain::restore_bpffs_traversal_at`] — and this
/// pin exercises the pair as an EXACT inverse over a throwaway
/// directory, not the live mount: relax adds exactly the one o+x bit
/// (everything else preserved), restore puts back exactly the `old`
/// the relax returned. A relax that could not be undone, or an undo
/// that drifted one bit off, fails here before it can linger on a
/// real machine.
#[test]
fn relax_and_restore_are_an_exact_inverse_pair() {
    let dir = test_dir("zx-relax-restore-pair");
    let path = dir.join("bpffs");
    std::fs::create_dir(&path).expect("test bpffs dir");
    set_mode(&path, 0o700);

    let old = super::chain::relax_bpffs_traversal_at(path.to_str().unwrap())
        .expect("relax the throwaway door");
    assert_eq!(old, 0o700, "the relax reports the pre-relax bits");
    assert_eq!(mode_of(&path), 0o701, "exactly the o+x bit was added");

    super::chain::restore_bpffs_traversal_at(path.to_str().unwrap(), old)
        .expect("restore the throwaway door");
    assert_eq!(mode_of(&path), 0o700, "restore put back exactly `old`");

    std::fs::remove_dir_all(&dir).expect("cleanup");
}

/// The safe no-op shapes: a door that was ALREADY traversable must not
/// be touched by the relax (the product only owns an o+x bit when the
/// original mode lacked it — an operator's intentional o+x survives),
/// and a restore onto the already-restored bits is idempotent.
#[test]
fn relax_on_an_already_traversable_door_is_a_noop() {
    let dir = test_dir("zx-relax-noop");
    let path = dir.join("bpffs");
    std::fs::create_dir(&path).expect("test bpffs dir");
    set_mode(&path, 0o755);

    let old = super::chain::relax_bpffs_traversal_at(path.to_str().unwrap())
        .expect("relax the already-open door");
    assert_eq!(old, 0o755, "the pre-relax bits carry the o+x bit");
    assert_eq!(mode_of(&path), 0o755, "the door is untouched");

    super::chain::restore_bpffs_traversal_at(path.to_str().unwrap(), old)
        .expect("restore onto the same bits");
    assert_eq!(mode_of(&path), 0o755, "restore is idempotent here");

    std::fs::remove_dir_all(&dir).expect("cleanup");
}

fn test_dir(tag: &str) -> std::path::PathBuf {
    let dir = std::env::temp_dir().join(format!(
        "{tag}-{}-{}",
        std::process::id(),
        std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .expect("clock before epoch")
            .as_nanos()
    ));
    std::fs::create_dir_all(&dir).expect("test parent dir");
    dir
}

fn set_mode(path: &std::path::Path, mode: u32) {
    use std::os::unix::fs::PermissionsExt;
    std::fs::set_permissions(path, std::fs::Permissions::from_mode(mode)).expect("set test mode");
}

fn mode_of(path: &std::path::Path) -> u32 {
    use std::os::unix::fs::PermissionsExt;
    std::fs::metadata(path)
        .expect("test metadata")
        .permissions()
        .mode()
        & 0o7777
}

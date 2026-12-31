// SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

// help_topic_tests.rs — the `help [topic]` verb's pins (night-cybermaster-1,
// the zyntralium reference shape): the topic resolver's contract and the
// nearest-verb tip the unknown-topic block speaks.

use super::*;

/// Every visible verb resolves by its canonical name — `help <verb>`
/// is the same door `<verb> --help` is, for each of them.
#[test]
fn every_visible_verb_resolves_by_name() {
    for verb in [
        "on",
        "off",
        "preset",
        "volume",
        "status",
        "doctor",
        "sig",
        "attach",
        "detach",
        "list-presets",
        "list-backends",
        "help",
    ] {
        let sub = resolve_topic(verb).unwrap_or_else(|| panic!("'{verb}' must resolve"));
        assert_eq!(sub.get_name(), verb, "the canonical name rides the door");
    }
}

/// What the help hides, help cannot name: the hidden player verb and
/// junk resolve to nothing, and a flag-shaped topic is not a verb.
#[test]
fn hidden_vocabulary_and_junk_resolve_to_nothing() {
    assert!(
        resolve_topic("_play").is_none(),
        "the hidden player verb must not resolve"
    );
    assert!(
        resolve_topic("play").is_none(),
        "the derived spelling is junk"
    );
    assert!(resolve_topic("zzzzzz").is_none(), "junk is junk");
    assert!(resolve_topic("--help").is_none(), "a flag is not a topic");
}

/// The parsed verb: bare carries no topic (the whole reference), with
/// a word it carries that word verbatim.
#[test]
fn the_help_verb_parses_bare_and_with_a_topic() {
    use clap::Parser as _;

    let bare = crate::cli::Cli::try_parse_from(["zylaxion", "help"]).expect("bare help parses");
    assert!(
        matches!(
            bare.command,
            Some(crate::cli::Commands::Help { topic: None })
        ),
        "bare help carries no topic"
    );

    let with = crate::cli::Cli::try_parse_from(["zylaxion", "help", "on"])
        .expect("help with a topic parses");
    assert!(
        matches!(
            with.command,
            Some(crate::cli::Commands::Help { topic: Some(ref t) }) if t == "on"
        ),
        "the topic rides verbatim"
    );
}

/// The nearest-verb tip rides clap's own subcommand engine: a mistyped
/// verb is tipped with its neighbor, a flag-shaped topic and a word
/// with no near match answer nothing — the door never fabricates advice.
#[test]
fn nearest_verb_is_clap_own_suggestion_or_nothing() {
    assert_eq!(
        nearest_subcommand("dotor").as_deref(),
        Some("doctor"),
        "a mistyped verb is tipped with its neighbor"
    );
    assert_eq!(
        nearest_subcommand("-x"),
        None,
        "a flag-shaped topic is not a verb"
    );
    assert_eq!(
        nearest_subcommand("zzzzzz"),
        None,
        "a word with no near match gets no fabricated tip"
    );
}

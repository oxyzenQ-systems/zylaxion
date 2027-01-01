// SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
// SPDX-License-Identifier: AGPL-3.0-only OR Commercial

//! The help verb's topic door (night-cybermaster-1, the zyntralium
//! reference shape).
//!
//! `zylaxion help` is the muscle memory every clap tool trains, and
//! for a long time it was a dead end here: the root's single-tier
//! surface disabled clap's auto help subcommand, and the word landed
//! on an unrecognized-subcommand error with a redirect tip. The verb
//! now rides the house's own surfaces: bare, the exact bytes `--help`
//! prints; with a topic, the exact bytes that verb's `--help` prints
//! (the same local-help render the error bridge's `-h` door runs,
//! brand styles included); an unknown topic is a usage-class exit-2
//! block naming the vocabulary. Hidden vocabulary does not resolve —
//! what the help hides, help cannot name.

/// The pure topic resolver: the visible subcommand the topic names,
/// by its canonical name. Hidden verbs resolve to `None` — what the
/// help hides, help cannot name (the same filter the hidden player
/// verb's parse pin keeps).
#[must_use]
pub(crate) fn resolve_topic(topic: &str) -> Option<clap::builder::Command> {
    use clap::CommandFactory;
    crate::cli::Cli::command()
        .find_subcommand(topic)
        .filter(|sub| !sub.is_hide_set())
        .cloned()
}

/// Handle `zylaxion help [TOPIC]` — the reference bare, one verb's
/// help door with a topic, the usage-class block for an unknown one.
pub(crate) fn handle_topic(topic: Option<&str>) {
    use clap::CommandFactory;

    let Some(topic) = topic else {
        // Bare: the whole reference — the surface `--help` prints.
        crate::commands::help::print_reference();
        return;
    };
    match resolve_topic(topic) {
        Some(sub) => {
            // The exact bytes `<verb> --help` prints: the verb's own
            // clap door with the brand styles, on stdout, exit 0. The
            // door canonicalizes the typed name ("Usage: zylaxion on").
            let name = sub.get_name().to_string();
            let mut sub = sub
                .bin_name(format!("zylaxion {name}"))
                .styles(crate::cli::styles::styles());
            let help = sub.render_long_help();
            let text = if crate::output::stdout_color_enabled() {
                help.ansi().to_string()
            } else {
                help.to_string()
            };
            crate::output::print_stdout_raw(&text);
        }
        None => {
            // Unknown topic: a usage-class error, exit 2 — the verb
            // list named, the nearest verb tipped when clap's own
            // subcommand engine has one, the canonical footer once.
            let verbs = crate::cli::Cli::command()
                .get_subcommands()
                .filter(|sub| !sub.is_hide_set() && sub.get_name() != "help")
                .map(clap::Command::get_name)
                .collect::<Vec<_>>()
                .join(", ");
            let nearest = nearest_subcommand(topic);
            let mut block = format!("unknown help topic '{topic}'\n");
            if let Some(nearest) = nearest {
                block.push_str(&format!(
                    "  tip: a similar verb exists: 'zylaxion {nearest}'\n"
                ));
            }
            block.push_str(&format!(
                "  tip: the verbs: {verbs}\n  \
                 tip: the whole reference: zylaxion help (or 'zylaxion --help')"
            ));
            crate::output::error(block);
            crate::output::emit(&format!("\n{}", crate::cli::ux::help_footer()));
            std::process::exit(2);
        }
    }
}

/// The nearest visible verb to an unknown topic, by clap's own
/// subcommand engine — the same candidates a mistyped verb is tipped
/// with. Flag-shaped topics and shapes clap does not read as an
/// unrecognized subcommand answer nothing; the door never fabricates
/// advice. Hidden verbs drop out (what the help hides, help cannot
/// name).
fn nearest_subcommand(topic: &str) -> Option<String> {
    use clap::CommandFactory;
    use clap::error::{ContextKind, ContextValue, ErrorKind};

    if topic.starts_with('-') {
        return None;
    }
    let err = crate::cli::Cli::command()
        .try_get_matches_from_mut(["zylaxion", topic])
        .err()?;
    if err.kind() != ErrorKind::InvalidSubcommand {
        return None;
    }
    let candidates: Vec<String> = match err.get(ContextKind::SuggestedSubcommand) {
        Some(ContextValue::String(s)) => vec![s.clone()],
        Some(ContextValue::Strings(list)) => list.clone(),
        _ => return None,
    };
    let visible: Vec<&String> = candidates
        .iter()
        .filter(|name| {
            crate::cli::Cli::command()
                .find_subcommand(name.as_str())
                .is_none_or(|sub| !sub.is_hide_set())
        })
        .collect();
    match visible.as_slice() {
        [one] => Some(one.to_string()),
        _ => None,
    }
}

#[cfg(test)]
#[path = "../../test/cli/help_topic_tests.rs"]
mod tests;

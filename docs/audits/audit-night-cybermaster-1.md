<!--
  SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# The night-cybermaster-1 / night-oQs-1 record (2026-12-31, third pass)

The owner dispatched both task names in one prompt. Five things were
asked of the pass: prove the commit-trailer disable is real and not a
gimmick; verify, item by item, the owner's list (Rust 1.101.0, a CI
lane on kernel 7.4, the release page, the `.gitignore` wall, the
renames, the UX surfaces against the zyntralium reference); keep
hunting in the five lanes with the rule "skip what is at peak"; sync
every doc a change touches; and watch CI to green. The pass opened on
`38ad2ad`; its last code change is `5db75e3`, and this record follows
it.

## The owner's list, item by item (verified, not assumed)

| Item | State on `38ad2ad` | The witness |
| --- | --- | --- |
| Rust 1.101.0, minimum and default | at peak | `rust-toolchain.toml` channel `1.101.0`; `Cargo.toml` `rust-version = "1.101.0"`; the rust-version sync gate (gate-keepers 23) reads every CI install pin in agreement |
| a CI lane on kernel 7.4 | at peak | `supermassive-e2e.yml` matrix seat `mainline-7.4`: the Ubuntu mainline frozen debs, sha256-pinned; both pins fetched and re-hashed live (image `a1a2830f…`, modules `1812f0cf…`, each equal to the upstream `CHECKSUMS` file); the leg concluded `success` in run #503 on `38ad2ad` |
| the release page is GitHub's default | at peak | `release.yml` sets `generate_release_notes: true` and no body; the 783-line generator is retired in the workflow's own words |
| no cache or junk enters the repo | at peak | `.gitignore` carries `__pycache__/`, `*.pyc`, `*.pyo`, `.cache/`, `node_modules/`, `.env*`, `.secret`, `*.key`, `id_rsa*`, `id_ed25519*`, `core.[0-9]*`, editor and coverage patterns; `git ls-files` matches none of them; gate-keepers 20 ("Tracked names") green |
| bot names to oQs-BW1, engine and architecture to oQs-ZADC, CI to oQs Guard | three residues found and closed (below) | the eighteen workflow names read `oQs Guard - …`; `AXP1`, `ZnQ`, `gitbot` ride only the frozen CHANGELOG and the wall's own dictionary |
| "Natural growth, No marketing, No hype" in the Philosophy section | at peak | `README.md` line 561, directly under `## Philosophy`, before `### What zylaxion IS` |
| `ebpf-prebuilt/` present, in the reference shape | at peak | `manifest.toml` schema 2 with the reference's exact key set (`schema`, `generated`, `toolchain`, `bpf_linker`, `ebpf_tree_blake3`, `built_by`, `[[object]] name/blake3/size`) plus a `[contract]` table the reference does not carry |
| every Rust build in CI fails on a warning | one hole closed (below) | the shipping roots carried `#![deny(warnings)]`; the `proofs` package did not |
| `-h`, `-V`, `--check-update`, `doctor`, `help` identical in shape to the reference | three gaps closed (below) | `-V` already matched the nine-line template; `help`, the per-verb doors and the doctor's remedy block did not |

## The commits (each one task, each one verified)

| Commit | What it holds | The witness |
| --- | --- | --- |
| `1d08e2f` | the `help [TOPIC]` verb and every verb's own `-h`/`--help` door, the reference's two-tier help shape; the reference row and the global-option order; the about lines without task tags; the `sig` doc said exit 2 where the verb exits 1 | six new pins; live, `help` and `-h` are identical bytes and `help attach` and `attach --help` are identical bytes |
| `e279f25` | `docs/MAINTENANCE.md` and `docs/RULES.md` name the lane janitor and the CLA/DCO gate as the workflows name themselves | a fold-aware scan over every living file finds no other folded two-word retired name outside the frozen records |
| `bfe69f7` | the retired-name wall reads a two-word name folded across a line break | eight cases by hand against the gate, staged files; the fold expression run over the `origin/main` blobs names both docs that had slipped |
| `65f553f` | the architecture is oQs-ZADC in every living seat: the crate root doc, the `Cargo.toml` header, `CONTRIBUTING.md`, `docs/INNOVATIONS.md`, two script comments | a scan for engine-named dragon phrasing finds nothing outside the two records left alone on purpose |
| `f75a521` | `#![deny(warnings)]` on the six roots the tree compiles without it: the `proofs` package, the four examples, `tests/build_modules.rs` | a planted unused variable in `proofs` turns the build red (`implied by #[deny(warnings)]`, exit 101) and green again once removed |
| `e778f72` | the two module docs that still stated the retired single-tier help law | a scan for single-tier and dead-end help statements finds only the help verb's own history, which is correct as written |
| `5db75e3` | the doctor prints every remedy once, in its `Warnings` block, as `problem — remedy` | live on this host: three facts rows without remedies, one block of three bang bullets, exit 0 |

## The instruments, run live (the evidence)

**The trailer gate is real, not a gimmick.** Four tests on a fresh
clone with `core.hooksPath=.githooks`. (1) A genuine `git commit` with
only the owner's trailers stores a message byte-identical to the one
passed: the sandbox's git pipeline injects nothing — a vendor line can
only arrive if the model types it. (2) The same commit with
`Co-Authored-By: Z CLI <noreply@z.ai>` is refused at commit time, HEAD
unchanged. (3) The vendor line forced through with `--no-verify` lands
locally, as git allows, and the wholesale scan names it: "1 of 946
commit(s) in HEAD carry a vendor attribution trailer" — the one being
the planted commit, the other 945 the real history, all clean. (4) The
fixture matrix: 25 passed, 0 failed. The probe commits were discarded;
`main` never moved.

**The fold seat.** `scripts/gates/check-legacy-names.sh` reads content
with `git grep`, one line at a time, so "the Dragon" at the end of a
line and "Guard - Lane Janitor" at the start of the next was invisible
to it — twice. The seat reads every living text file once more with its
newlines folded to spaces and matches the two two-word names with a
whitespace class between their words. Staged probes: a folded
`Dragon / Guard` fails with the file and the fold named; a folded
`X / Guard` fails; a lowercase neighbor (`max / guard`) passes as
prose; a single-line hit is reported once, by the line seat with its
line number; a retired path with clean content still fails the path
seat; a fold inside a frozen record passes.

**The zero-warning hole.** The `proofs` package is built by the proofs
lane with a bare `cargo test --locked`, so a warning there passed CI.
With the attribute at its root, a planted `let unused_probe = 1;`
fails the build with `error: unused variable …`, the note reading
`#[deny(unused_variables)] implied by #[deny(warnings)]`; the package's
26 tests pass again once the line is removed.

**The help doors, live.** `zylaxion status -h` prints the verb's about
line, `Usage: zylaxion status [OPTIONS]`, and an `Options:` block whose
last row is clap's own `-h, --help  Print help` — the reference's
`status -h` template. `help dotor` exits 2: `unknown help topic
'dotor'`, a tip naming `zylaxion doctor` from clap's own subcommand
engine, the visible verb list, the canonical footer once. `help _play`
exits 2 with no nearest-verb tip: what the help hides, help cannot
name. `on -- -h` and `preset --HELP` stay errors. The door reads the
UNBUILT command tree, because `build()` is what propagates the root's
global disable-help setting into every verb and the rendered clone must
keep clap's help row.

**The doc tree.** Every repo path quoted in a living `.md` file was
resolved against the tree: one hit, and it is a line that says the old
path does not exist. Zero real stale paths.

**The local gates.** `build.sh check-all -q` green after every code
commit (fmt, clippy `-D warnings`, 362 + 21 tests). `gate-keepers.sh`
wholesale green once with the first three commits in the tree (six
minutes; the trailer seat scanned all 944 commits of `HEAD`), and the
touched sections re-run by hand after each later commit: markdown lint,
the disclaimer gate, the retired-name wall, shellcheck on each script,
the LOC gate.

## At peak — skipped, and why

- **The `zelynic` citations (333 hits in living files).** `zelynic` is
  the former name of the zyntralium reference itself (`BRAND_ORIGIN.md`
  in that repo); the reference cites it 1,293 times. The hits are
  provenance — "the zelynic doctrine", "the zelynic lineage" — the
  house style for naming where a pattern was learned, not a stale
  bot or engine name.
- **The task identifiers that carry the word dragon**
  (`night-dragon-lts`, `night-dragon-maintenance-N`, the `dragonzen`
  audit labels). They are provenance of when a change landed. Renaming
  them would rewrite the cross-references the CHANGELOG and the audit
  records keep.
- **The signature module's "Cosmic Dragon" note.** It records the byte
  length and digest of a sibling artifact's manifest; moving the words
  would make a true statement about another project false.
- **The DSP hot path, the ring bounds, the two spawn `expect`s.**
  Read and left alone by the first two passes with their reasons
  recorded; nothing in this pass contradicts them.

## Reported for the owner (true today, left unchanged)

- **The `--color-mode` ladder is still absent.** The reference carries
  `--color-mode M` (mono, 16, 256, truecolor, forced by hand when an
  inherited `COLORTERM` lies). It is a feature, not a style, and it
  was outside this pass's scope; the first pass listed it among the
  open UX parity items and it stays there.
- **`--check-update` in a sandbox** answers `error: GitHub API request
  was rate-limited or forbidden`. That is the unauthenticated API
  refusing a shared egress address, the honest verdict; a desktop
  network was not available to show the success shape.
- **The full-history trailer scan is slow by hand.** `--check HEAD`
  with no range walks every commit (about ten minutes on two vCPUs
  here). CI passes the push range, and the bare `--check` reads the tip
  only, so no lane pays for it; it is a note for whoever runs the
  range form locally.
- **Still open from the first two passes:** the multi-user pin policy
  on the boot path; the ring backlog, which needs one run on a real
  audio device; the glibc lane beside the musl ones; the markdownlint
  0.20.0 bump (four legacy tables, MD060).

## The verdict

The owner's list was, item by item, mostly already at peak: the Rust
pin, the kernel 7.4 lane, the release page, the ignore wall, the
Philosophy line, the prebuilt manifest, the bulk of the renames. What
this pass added is the residue the previous passes could not see — a
retired name folded across a line break, an architecture name in
lowercase prose, a proofs package that built with warnings, a help
surface two shapes short of the reference — and a trailer gate proven
end to end rather than described. None of the seven commits changes
what the engine renders; the bytes the product ships are the bytes the
golden corpus pins.

<!-- ZYLAXION-DISCLAIMER -->
<!--
  Documentation Disclaimer — read before relying on any data point.

  This document may contain stale data, hardcoded counts, or outdated
  file paths and symbol names. Maintainers update source code but may
  forget to sync every doc — perfect sync across every .md file is a
  known maintenance burden with diminishing returns.

  Source code (`src/**/*.rs`) is the single source of
  truth. Always cross-check against the actual source files before
  relying on any specific number (preset count, rate bound, LOC),
  file path, function name, or config key.

  If you find a discrepancy, please open a PR — the doc is wrong, not
  the source.
-->

<!--
  SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# The night-oQs-1 audit (2026-12-31)

Depth audit of all the infrastructure and of the sharpest skill, for
LTS use: stability and crash surface, code hygiene, optimization,
security hardening, and the long-run failure modes. The rule was the
owner's: prove everything real, skip what is already at peak, and
note why. Nothing in this report is trusted from prose — every fix
carries the instrument that verified it, and every "at peak" verdict
names the check that closed it. The audit opened on `8a0ff9b`.

## The commits (each one task, each one verified)

| Commit | What it holds | The witness |
| --- | --- | --- |
| `50bf940` | `[profile.release] overflow-checks = true` — the shipped binary now panics on an integer overflow the way every test build always did, instead of wrapping silently | the release test suite (355 + 21) and the golden corpus (144 of 144 rows unchanged) pass with the checks on; the latency A/B below prices them |
| `f920119` | gate-keepers section 23, `check-rust-version-sync.sh` — the toolchain channel, the `rust-version` floor and every workflow install pin must agree | the gate passes on the tree and exits 1 on a workflow pin left behind, a drifting floor, and an alias channel |
| `15300aa` | `wake_player` sends SIGUSR1 only to a pid whose `/proc/<pid>/cmdline` is the player's own executable | the gate reuses `pid_is_our_player`, whose match and refusal arms are pinned by the orphan tests |
| `81b6f5d` | a device that reports zero channels is refused as `AudioError::ZeroChannels` | the guard sits on the same `channels` binding both cpal callbacks split by |
| `84cd07f` | both ring consumers read records with `ptr::read_unaligned` instead of dereferencing a cast pointer | clippy `-D warnings` and the full suite green; the length bound before each read is unchanged |
| `49275fd` | the attestation log creates its directory as 0755 and a fresh file as 0644, whatever the umask | a new test pins the modes; with the fix reverted it fails under `umask 077` (directory 0700) and passes with it under `umask 077` and `000` |
| `1740828` | ten stale statements in nine files now say what the code does (the list is in the commit body) | markdownlint-cli2 0.18.1 (the CI pin) reports 0 errors; no behavior change |
| `ddc820d` | the audit harness's release profile carries `overflow-checks = true` — the ledgers measure the shipped arithmetic | the latency A/B below, run in both arms |

## The instruments, run live (the evidence)

1. **The commit-trailer gate: real, not a gimmick.** A message
   carrying `Co-Authored-By: Z CLI <noreply@z.ai>` is refused by
   `.githooks/commit-msg` in every shape tried for this audit — the
   plain vendor line, the line shielded by other trailers, the line
   placed outside the trailer block, and the angle-bracket prose
   form. The owner's trailer
   (`Co-Authored-By: oQs-7.1-cosmic …`) is accepted. The hook is
   wired through `core.hooksPath=.githooks`; every commit in the
   table above passed it.
2. **Determinism, at the byte level.** `scripts/audit/zactrix-golden.sh`
   re-rendered the whole corpus on this host under the release
   profile with the overflow checks on: baseline 144, live 144,
   unchanged 144, changed 0, missing 0, added 0. The checks do not
   move one rendered byte.
3. **What the overflow checks cost.** The userland latency ledger
   (`--latency-userland`, stub tier — this host has no audio device —
   30 events per run, two runs per arm):

   | arm | p50 (us) | p90 (us) | p99 (us) | verdict |
   | --- | --- | --- | --- | --- |
   | checks off, run 1 | 53 | 81 | 1056 | PASS |
   | checks off, run 2 | 53 | 63 | 86 | PASS |
   | checks on, run 1 | 55 | 81 | 958 | PASS |
   | checks on, run 2 | 57 | 70 | 82 | PASS |

   The median moves about 3 us per accept hop in both pairs; the hop
   is wake-dominated, the tails overlap between arms (the run-1
   outliers near 1 ms appear in both arms and are consistent with
   this sandbox's scheduling), and the ledger's accept ceiling is
   1 s. The price is real and negligible.
4. **The instruments were measuring the wrong binary shape.** The
   audit harness is a standalone crate with its own
   `[profile.release]`, which said only `opt-level = 3` — so every
   ledger row committed before `ddc820d` was measured with the
   checks off, a shape the player has not run since `50bf940`. The
   harness now builds with them on. The committed ledger file
   (`scripts/audit/latency-ledger-userland.txt`, p50 57 us) was
   recorded with the checks off; its number sits inside the
   measured spread of both arms and is left as the record of its
   own run.
5. **The local gates.** `cargo fmt --check`, `cargo clippy --locked
   --all-targets -- -D warnings`, `cargo test --locked` (356 + 21),
   `scripts/build.sh check-all -q` (10 s warm), the header, language,
   LOC and Rust-pin gates, and markdownlint-cli2 0.18.1 over the
   gate's exact glob: all green on the final tree.

## At peak — skipped, and why

- **The DSP hot path (optimization).** Read line by line: the
  render path allocates nothing per sample or per frame, indexes no
  unchecked buffer, calls no libm transcendental, and seeds every
  voice deterministically from per-instance state. The golden corpus
  is the byte-level witness. There is no profile-informed gain left
  to take without changing the bytes, and the bytes are the product.
- **The two thread-spawn `expect`s** (`player.rs`, `control_watch.rs`).
  A refused spawn panics the player during startup, and the `on`
  verb's settle loop polls `child.try_wait()` before anything else,
  so the user reads "the player exited during startup" with exit 1
  either way. Converting the panics to a classified error would
  change only the foreground wording.
- **The bpffs relax restore** (`restore_bpffs_traversal_at`) is
  unwired on purpose: its own doc comment records that the relax
  must outlive the attach process and that an automatic restore
  would need a cross-process state lane. It is a tested seam, not
  zombie code.
- **The doctor's lockdown row.** An unreadable or absent
  `/sys/kernel/security/lockdown` yields no row, never a false
  "off"; the attach path is the authoritative verdict.
- **`status` after a killed player.** The gate flag stays on and the
  screen shows `sound: on` beside `player: stale pid N in the map
  (next on takes over)`. Both rows are true and the second names
  the remedy; a SIGKILLed player is the only way to reach it.
- **The exit-time slot writes** (`control.set(… 0)` on player exit)
  drop their errors without a log. The detached player has no
  stderr by contract, and the stale-pid row above already reports
  the state a failed write would leave.

## Reported for the owner (true today, left unchanged)

- **The boot-lane recipient on a multi-seat host.** When the systemd
  oneshot attaches before any login, the pins go to the lowest
  `/run/user` uid at or above 1000. That user can steer the sound
  and the others cannot — on a single-seat desktop that is the right
  user, on a shared host it is a policy choice, not a bug. The
  `$SUDO_USER` lane has no uid floor: root named the recipient.
- **`scripts/package/uninstall.sh` runs `sudo zylaxion detach`** by
  bare name. With sudo's `secure_path` (the default on the mainstream
  distributions) this resolves to the system binary; a sudoers
  without it resolves through the caller's PATH.
- **Ring residency is bounded, not measured.** `RING_BUFFER_FRAMES`
  is 8192, so an onset can wait behind at most 171 ms of queued audio
  at 48 kHz (186 ms at 44.1 kHz). Typical fill is far lower and the
  ledger reports it per row — but the committed ledger is the stub
  tier (no audio device), so it carries no backlog rows. One run on
  a real device closes this.
- **A volume retune is a hard gain step**, not a ramp; a large step
  during loud playback can click.
- **The next markdownlint bump will flag four existing tables.**
  markdownlint-cli2 0.20.0 reports MD060 (table column style) on
  `README.md` lines 594, 632 and 678 and `SECURITY.md` line 18; the
  pinned 0.18.1 does not know the rule. Reformat those tables when
  the pin moves.
- **The actions-pin sweep runs in warn mode** and reports
  `actions/cache` v6 pinned at a release commit it considers stale.
- **Direct `cargo test` on the harness manifest is not a working
  lane** (its `#[path]` includes resolve from the root crate); CI
  never runs it, and the harness laws are tested through the root
  suite's 21 tests. This predates the audit.
- Still open from night-cybermaster-1 for a decision: the
  Zactrix → oQs-ZADC rename (the engine is `Zactrix` in 381 places),
  a glibc lane beside the musl ones, and the remaining UX parity
  items (the color ladder, `help <topic>`, subcommand `-h`, the
  update cooldown).

## The verdict

The infrastructure is real: the trailer gate refuses the vendor
line in every shape, the determinism gate holds at the byte level
with the overflow checks on, and the Rust pins cannot drift again
without a red gate. This audit landed eight fixes — release builds
that wrapped on integer overflow, Rust pins nothing compared, a
confused-deputy signal, an abort inside the audio callback, two
undefined-behavior ring reads, a umask-dependent evidence file, and
an instrument measuring a binary shape the player does not ship —
and made ten more statements true. The one law it could not price
before now has a number: about 3 us per accept hop. The residuals
above are recorded with their lanes; none is a crash, a leak, or a
privilege escalation on a default installation.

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

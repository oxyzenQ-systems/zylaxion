<!--
  SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# The night-oQs-1 follow-up (2026-12-31)

The second pass of the night-oQs-1 audit, opened after the sandbox
had recycled twice and the work had to be rebuilt from the last pushed
commit. Three things were asked of it: prove that the total rename to
oQs-ZADC is complete and not a gimmick, prove that a tool vendor's
attribution line can never ride a commit, and keep hunting in the
five lanes of the first pass (stability, hygiene, optimization,
security, LTS) with the same rule: skip what is at peak, name the
instrument that closed every claim. The pass opened on `deb9bc8`; its
last code change is `bb525ab`, and this record follows it.

## The commits (each one task, each one verified)

| Commit | What it holds | The witness |
| --- | --- | --- |
| `84eeea0` | `.github/workflows/release.yml` pins `softprops/action-gh-release` at `4b16ca36ffa0` (v3.1.1, published 2026-12-25). The pin had gone stale after the weekly dependency sweep, and the commit gate's section 3 refused every commit from a fresh clone until it moved | the sweep reports 112 kept, 0 healed; the target commit was resolved again by hand through the GitHub API (the v3.1.1 annotated tag dereferences to the same object the checker named) before the heal was kept |
| `0575651` | gate-keepers section 24 refuses a retired name in the PATH of a living tracked file as well as in its content | eight cases run by hand against the gate (below); the previous shape passed a planted `docs/zactrix-notes.md` with empty content |
| `2de1ad9` | `scripts/package/uninstall.sh` hands sudo an absolute, canonical path and runs a binary as root only when every component up to `/` is root-owned and not writable by group or other | a sixteen-check harness over seven cases, run with no real root (below); twelve of the same checks fail on the previous script |
| `bb525ab` | `scripts/audit/cli-e2e.sh` resolves the binary under test to an absolute path when it is on `PATH`, before batch 6 reaches it through sudo; an explicit `ZY=` still overrides | the resolution expression checked in isolation in its three cases (on `PATH`, off `PATH`, overridden); the battery itself needs a real desktop and was not run |

## The instruments, run live (the evidence)

1. **The rename is complete in the living tree, and the wall is
   real.** The rename itself landed on `4b9e930` before this pass
   (361 occurrences across 83 files, 19 of them moved by name) and is
   not re-done here; it was re-verified. `git ls-files` names no path
   carrying a retired token. Every tracked binary — the prebuilt eBPF
   object, the logo images, the OpenTimestamps proof, the fuzz seeds —
   was swept with `grep -a`, because the gate's `git grep -I` skips
   binaries by design: no retired name in any of them. The gate's own
   content scan is clean. Fourteen files still spell the engine's
   pre-rename name, all of them the never-rewritten class the gate
   excludes by law: the dated `CHANGELOG.md` history, the audit
   records under `docs/audits`, the archive, and the gate's own
   pattern file.
2. **The wall had one blind spot, now closed.** A planted path with
   clean content passed the gate: it read content only, although the
   rename had moved nineteen files by name. After `0575651` the same
   gate was run against eight cases: the clean tree passes; a living
   content hit fails with file and line; a frozen-record content hit
   passes; a living path with empty content fails; a path inside
   `docs/audits` passes; `docs/dragon-guard.yml` and
   `scripts/X_Guard.sh` fail with both paths named; the lowercase
   `scripts/max-guard.sh` passes as prose; an upper-case content
   variant fails.
3. **The commit-trailer gate refuses the vendor line, end to end.**
   The sandbox carries no hook of its own: no global `hooksPath`, no
   template hook, no environment override. In a scratch clone with
   the repo's wiring active, a message carrying
   `Co-Authored-By: Z CLI <noreply@z.ai>` was refused by
   `.githooks/commit-msg`, the report named the rule
   (`vendor domain (z.ai)`), and no commit object was created. The
   same message committed with `--no-verify` landed locally and was
   then refused by the wholesale scan of the push range, which named
   the commit by hash. A clean owner message was accepted; its raw
   object carries exactly the two owner trailers and nothing else.
   The gate's own fixture matrix reports 25 passed, 0 failed, and the
   wholesale run found no vendor trailer on any of the 42 commits it
   scanned.
4. **The uninstall sweep never runs a user-writable file as root.**
   The harness uses a fake `sudo` that records its argv, a fake
   `stat` that reports owner and mode only for the paths a case marks
   as root-owned (every other path goes to the real `stat`), and a
   fake binary that records any run without sudo. A root-safe chain
   reaches sudo as `<absolute path> detach`. A user-owned binary, a
   group-writable binary, a root-owned binary under a group-writable
   directory, a same-named binary planted earlier in `PATH`, and a
   symlink to a user-owned target are all refused with no sudo call,
   and the refusal prints the exact command for the user to run. With
   no binary on `PATH` the script exits 0. Run against the previous
   script, twelve of the sixteen checks fail: sudo received the bare
   name in every case and nothing was refused.
5. **The local gates, on the pushed tree.** `gate-keepers.sh` ran all
   24 sections green, section 24 included with its new path seat.
   `build.sh check-all -q` finished in 53 seconds: clippy with zero
   warnings, 356 tests passed and 1 ignored, then 21 of 21 in the
   second suite — the same counts the rename commit recorded.
   `cargo fmt --all --check` is clean. `cargo-audit` and `cargo-deny`
   are not installed in the sandbox and were skipped with a warning;
   the Security Audit lane runs both in CI.

## CI, read from the runs rather than from prose

The rename commit `4b9e930` was pushed with a red matrix: Supermassive
failed at "The claims battery (rootless self-test lane)", and Kani and
Supermassive E2E were cancelled behind the next push. The following
commit `e06682e` turned every one of those lanes green; its own CI
lane was cancelled only because `deb9bc8` was pushed five minutes
later, and that tip's CI lane is green. The matrix for `0575651` was
watched in the session to completion; the verdict for the last push of
this record is in the session report, not here, because this file is
part of that push.

## At peak, or left to the owner (not changed)

- **The frozen records keep their era.** The fourteen files above are
  excluded from the wall by the repo's own law that dated history is
  never rewritten. Rewriting them is a one-command follow-up if the
  owner ever wants it; it was not done unilaterally.
- **The release-lane pin comment stays `# v3`.** The checker's contract
  is that a pin's identity is the SHA and the comment token moves only
  when the major version does.
- **shfmt is not a gate here.** Neither the workflows nor
  `gate-keepers.sh` run shfmt or shellcheck; the shell changes of this
  pass were checked with shellcheck 0.11.0 anyway. The upstream shfmt
  repository was not reachable from the sandbox at the time.
- **Still open from the first pass, unchanged:** the multi-user pin
  policy on the boot path; the ring backlog, which needs one run on the
  real device; the glibc lane and the remaining UX parity; the
  markdownlint 0.20.0 bump (four legacy tables, MD060).

## Environment notes for the next recycle

The sandbox loses the toolchain on every recycle. The shortest path
back, measured this session: install rustup (the repo's bootstrap
drives it but does not install it), then
`./scripts/dev/bootstrap-ebpf.sh`, which needs a zstd extractor —
`pip install zstandard` is enough on a host without sudo — and
installs the nightly pin, the checksum-pinned bpf-linker and b3sum in
32 seconds. The sandbox has no `libasound2-dev`; a local `alsa.pc`
that points at the system's real `libasound.so.2` lets `alsa-sys`
link against the real library. The sandbox umask is 0002, so a fresh
clone checks out as 664/775 and gate-keepers section 1 fails until
`bash scripts/gates/check-permissions.sh --fix` runs; the committed
modes are correct and no commit results from the fix.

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

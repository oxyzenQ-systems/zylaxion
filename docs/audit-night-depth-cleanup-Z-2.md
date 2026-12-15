<!--
  SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# The night-depth-cleanup-Z-2 audit (2026-12-15)

The master depth cleaning pass over the living set, run after
night-frontier-Z9 landed: archive excluded, source code = truth,
every candidate verified against the machine before it was believed,
and the skip law held where the tree was already at peak. Head
commit at audit time: `4400f6d` (v80.6.4 line, all forty-three
Dragon Guard lanes green). The method followed Z-1's: read-only
sweeps first (countable claims, marker sweep, path-existence sweep,
and a consistency probe over every file the Z8/Z9 sessions touched),
then verification, then the smallest honest fix per verified drift.

## What was verified clean (recorded so the next pass skips it)

- The countable shelf: 345 `#[test]` functions across the test tree
  (verified by count), 41 test files carrying them (42 `.rs` files
  live in `test/`; `test/engine/detmath_vectors.rs` is the
  certificate-vectors file and carries zero tests by design, so the
  "41 test files carrying 345 test functions" claim is exact), 17
  workflow files matching the GLOSSARY family list, the preset
  registry's `[Preset; 24]`, the INNOVATIONS entry numbering
  contiguous 1-60 with no gaps, and the proofs lane green at 25
  (8 property + 3 included clock-core + 5 latency laws + 6 energy
  laws + 3 verifier-fingerprint laws — the law families Z8/Z9 rode
  in, each named in its own entry).
- The marker sweep: zero TODO/FIXME/XXX/HACK/dbg!/todo! markers in
  the living set (the only hits were `mktemp`'s `XXXXXX` templates
  and the docs that TALK ABOUT the marker law).
- The Z9 instrument docs that were already exact: the energy law
  file's tier/wrap/include laws, the kernel-leg and userland-leg
  module docs, the wrapper's mode descriptions, the CHANGELOG's
  PROOF 11 section (its "KVM never surfaces one" line is the truth
  the CI rows print), and README's Z9 row.
- The README's 345-count claim, the committed evidence files' rows
  (both re-derivable by hand), and the below-floor leg's own
  refusal-walk sentences at supermassive-init.sh lines 145/193/661.

## The drift fixed (each verified against the machine first)

The one false story, told in five places, the one tier promise in
one more, and the two shelf/count gaps:

1. **The below-floor leg was promised fingerprint rows it never
   commits.** The 5.4 refusal witness installs the payload, walks
   the refusal direction (doctor, attach, on — each naming the 5.15
   floor), and exits BEFORE the PROOF 11/12 blocks are reached
   (verified against the leg's flow in `supermassive-init.sh` and
   the CI job's own log, which carries no PROOF 12 line at all).
   The promise sat in: the committed table's header
   (`scripts/audit/verifier-fingerprint.txt`), the lane's module
   doc (`verifierfp.rs`'s "every live kernel the e2e guests boot"),
   the guest wiring's comment ("the below-floor legs read the
   at-floor classification row"), the CHANGELOG's PROOF 12 section
   ("every kernel it boots" — landed with Z9's own doc sync), and
   INNOVATIONS entry 60's "on every kernel it boots" prefix. All
   re-cut to the machine's shape: rows land from every guest that
   REACHES the lane (at floor and above); the below-floor leg exits
   at its refusal walk first; the classification row is what the
   lane prints WHEN it runs on a below-floor kernel, and a root
   host can record one through `--fingerprint`.
2. **The energy evidence header promised RAPL-tier rows from the
   guest lane.** Every KVM guest prints tier=provenance — the
   counter never surfaces there (the CI rows say so on every
   boot). The header now says the guest lane runs every leg on the
   provenance tier and the RAPL-tier rows land wherever a real
   counter exists (a root host exposing `/sys/class/powercap`).
3. **The LTS shelf list stopped at PROOF 7/9.** "One command
   reproduces each proof" carried nine lines while PROOF 8 (the
   evented control plane's walk inside the e2e battery), PROOF 10
   (`zactrix-latency.sh`), PROOF 11 (`zactrix-energy.sh`) and PROOF
   12 (`--fingerprint`) existed and were reproducible. The list now
   names all four (PROOF 8's line rides the battery itself; PROOF
   12's host door is named on PROOF 11's line).
4. **Entry 56's "11 tests pass in 0.02 s"** was written when the
   suite carried only the included cores. The suite now also runs
   the Z8/Z9 law families on the same lane (25 at this cut), so
   the sentence was re-cut to the stable scoped truth — the eleven
   included-core tests — with the riders named and the suite total
   left unpinned (a pinned total recreates the drift the next law
   family lands).

## The sweep findings REFUSED after verification (recorded honestly)

1. **"42 test files" vs the docs' 41** — refused: the 42nd file is
   `test/engine/detmath_vectors.rs`, the certificate-vectors file
   with zero `#[test]` by design; the doc's "41 test files carrying
   345 test functions" is exact as written.
2. **The `docs/trademark.md` and `docs/PURE_RUST_EVALUATION.md`
   path misses** — refused, per Z-1's own re-verification: the
   first is RULES.md's own correction note naming a path the row
   USED to name; the second is a valid cross-repo reference the
   zelynic tree carries.
3. **The remaining path-existence misses** (CHANGELOG's historical
   module paths, the audit-night dated records, the IP-EVIDENCE
   dated asset references, `proofs/proptest-regressions/` and
   `scripts/audit/out/`) — classified, not fixed: the first are
   dated records telling where things WERE (the CHANGELOG's
   disclaimer covers them), the audit docs are their own dated
   verdicts, and the last two are runtime-created paths proptest
   and the wrappers materialize on first run — described
   mechanisms, not claims that the directory is committed.
4. **ZACTRIX_AUDIT.md's harness surface** — refused: the doc names
   `--denormal-delta` in prose and never claims a complete mode
   list; the binary's own help enumerates the surface, so there is
   no drift to fix.
5. **The "six proofs" phrasing** (README, FAQ, COMMERCIAL_LICENSE)
   — refused again, per Z-1's accepted reading: the six are the
   freeze certification; the shelf list now carries every
   instrument regardless, so the claim and the list no longer
   collide.

## The residuals (named, not smuggled)

- The `supermassive-init.sh` edit is comment-only but changes the
  rootfs cache key (the workflow hashes the file), so the next e2e
  run pays one image rebuild before the cache re-arms. Accepted:
  it is the same mechanism any init change rides.
- The evidence files' committed rows remain the four guests' CI
  rows; a host with RAPL appends more rows by the named door, and
  the tier label keeps them honest the day it happens.

## The verdict

The living set tells one story the machine backs: every Z8/Z9
instrument now findable from the LTS shelf, the below-floor leg's
truth told once and told right, the stale suite count re-scoped to
what cannot drift, and every refusal recorded with its reason. The
gates and the unit tree own the green (verified locally before
push: harness release build clean, proofs lane 25/25, bash syntax
clean).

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

<!--
  SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# The night-depth-cleanup-Z-2 re-verification (2026-12-16)

The depth-cleaning pass over the living set at the new HEAD, run
after night-master-hardening-1 and night-master-infra-1 landed
(commits `2642981` and `d6f2d89` on the v80.7.0 line). The prior
Z-2 audit (2026-12-15, at `4400f6d`) was re-verified against the
current tree rather than trusted, and the two new commits' doc
surfaces were swept with the same laws: archive excluded, source
code = truth, every candidate verified against the machine before
it was believed, and the skip law held where the tree was already
at peak.

## What was re-verified clean (the Z-2 shelf at the new HEAD)

- The countable shelf held through the v80.7.0 release and both
  new commits: 345 `#[test]` functions (verified by count), 41
  test files carrying them, the preset registry's `[Preset; 24]`,
  and the INNOVATIONS ledger's 60 entries contiguous 1-60 with no
  gaps (verified by extraction, not by memory). The workflow file
  count moved 17 -> 18 with cla-dco.yml, and the GLOSSARY family
  list was synced in the same commit (the count drift law held).
- The marker sweep: still zero TODO/FIXME/XXX/HACK/dbg!/todo!
  markers in the living set.
- The path-existence sweep over every living doc, script, and
  workflow: zero dead relative links. The ten backtick-path hits
  the deep sweep surfaced were each classified against the
  records and all are documented residuals, not drift:
  RULES.md's `docs/trademark.md` mention is its own correction
  note (the live pointer is the root TRADEMARK.md, recorded in
  Z-1), the audit docs' `docs/trademark.md` and
  `docs/PURE_RUST_EVALUATION.md` mentions are the dated records
  Z-1/Z-2 wrote about those very paths, and the harness package
  path, the retired polinrider scan, the retired release-notes
  generator, and the retired owner-forensic-audit script all live
  inside dated audit records describing past states.
- The docs map law held: docs/README.md is a reading path, not an
  exhaustive index (the frozen-record paragraph covers the
  `audit-*.md` and `archive/` families by pattern); the newer
  audit rounds carry rows, the older ones ride the frozen family
  declaration. No gate enforces an exhaustive index on this tree
  (a deliberate deviation from the zelynic check-audits-index
  shape) - so the un-rowed older audits are compliant, not stale.

## What the pass fixed

- The README's gate-suite row still enumerated the wholesale
  gates without the new README price-echo seat: synced (the row
  now names permissions, headers, LOC caps, language, release
  parity, and the price echo).
- The section-count inventory claims were swept to one home: the
  "all nineteen sections" claim lives only in gate-keepers.yml's
  wholesale step comment, and no other file carries a section
  count (the previous counts - sixteen, seventeen - were updated
  in their commits, verified zero stragglers).
- The two new lanes' doc coverage was completed: this session
  verified cla-dco.yml carries a GLOSSARY row, a RULES.md law
  row, a CLA.md enforcement paragraph, and a CONTRIBUTING.md
  naming; pr-hygiene's keep signals and branch sweep carry the
  workflow header, the RULES.md hygiene row, and the
  MAINTENANCE.md/CREDIBILITY.md sha records marked superseded
  (the rewrite's sha256 recorded beside the old one).

## What was refused (recorded honestly)

- The proofs lane's "25 laws" count is a CI-run-level claim (the
  law families the proofs workflow reports); this pass did not
  re-derive it from the runner output and does not claim it did.
  The source-level count (8 property tests in
  proofs/src/property_tests.rs) matches the Z-2 shelf's "8
  property" family; the lane-level total stays CI's verdict.
- No edit to the CHANGELOG (frozen record - the release notes
  own the v80.7.0 entries, and the two new commits carry their
  own evidence in their messages).

Head commit at audit time: `d6f2d89` (v80.7.0 line, plus the two
Internal research commits of this session). Local gates green:
headers (338 files), permissions (407), name-case, language,
scripts-LOC, disclaimer placement, yamllint, the CLA/DCO
self-test (11/11), the README price gate (green + seeded-red
proof), and the PR-hygiene verdict battery (7/7). The
cargo-needing seats (package size, the build stack) run in CI -
this sandbox carries no Rust toolchain, and the commit messages
record that honestly rather than claiming local proof.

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

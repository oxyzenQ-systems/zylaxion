<!--
  SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->

# The master identity timeline

Every row carries its commit pin, so each fact is checkable against
the repository history instead of this page. Byte counts are the
exact blob sizes at the pinned commits.

| Date | Commit | Event |
|---|---|---|
| 2026-06-17 | `22a731e` | The raw artwork pick (`assets/zylaxion-logo-master.png`, 1,638,174 bytes, 1254x1254) enters the repository history; the pick is the identity's origin state and is archived verbatim under `00-original-master/`. |
| 2026-10-26 | `0db8070` | The identity moves onto the active master name: `assets/zylaxion-original-logo-2026.png` (1,383,958 bytes) enters the tree and the retired pick leaves it; the superseded state archives under `01-design-iterations/` as iteration 1. |
| 2026-10-29 | `2543e0e` | First recorded upgrade pass over the master (1,542,813 bytes); the superseded state archives under `01-design-iterations/` as iteration 2. |
| 2026-11-02 | `ba32e02` | The final upgrade pass produces the approved master (1,347,996 bytes) - the bytes active from that commit until the 2027 plate. |
| 2026-11-28 | `15e86a0` | Release v80.5.9 carries the approved master unchanged; the branding page pins this release as the master's landing point. |
| 2026-11-29 | `61a3a86` | The asset evidence standard goes three-lane: the signature sidecars (BLAKE3, SHA-512, SHAKE256 at a 64-byte output) pin every active asset, the master included. |
| this commit | this commit | The asset-governance standard is adopted for this project (`docs/MASTER-ASSET-GOVERNANCE.md`): the master is frozen for the project's lifetime, the provenance record is built from git-pinned bytes (this directory), and the triple-hash manifests go under gate enforcement (`scripts/gates/check-evidence-hashes.sh`, gate-keepers section 15). |

| 2027-01-01 | this commit | The owner's 2027 master pick replaces the active plate in place (night-art-master-2): new artwork on the same 1254x1254 canvas and 68px corner law, the house alpha reused verbatim; the superseded state archives as iteration 3 and the raw pick joins `00-original-master/` as `zylaxion-logo-master-2027.png`; the plate lands in place under the 2026 spelling and the logo's detached `.asc` is withdrawn for the owner's local re-sign. |
| 2027-01-01 | this commit | The owner calls the 2026 spelling stale and renames the active master to `assets/zylaxion-original-logo-2027.png` (night-art-master-3): a pure rename, the blob unchanged, the 2026 spelling staying on the archived states and the dated records. |

From this commit forward, the master identity is immutable by rule
and by gate: any edit to the selected master, its active copy, or any
evidence byte turns the gate red before it can reach `main` — the
governance standard's own healing recipe names the one sanctioned
event, the documented owner-approved identity change this row
records.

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

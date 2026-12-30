<!--
  SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# zylaxion Brand Origin Record

This document is the signed-name origin record for the **zylaxion**
brand: who created it, when it was first adopted, and where the
provenance evidence lives. It was written as part of the
night-masterclass-branding-1 session (2026-12-17), the session whose
other half is the nanosecond-domain honesty audit
([docs/audits/audit-night-masterclass-branding-1.md](docs/audits/audit-night-masterclass-branding-1.md)).

## The record

- **Brand:** zylaxion (lowercase in every context, the
  [docs/BRANDING.md](docs/BRANDING.md) name law, machine-enforced
  by `scripts/gates/check-name-case.py`)
- **Repository:** [oxyzenQ-systems/zylaxion](https://github.com/oxyzenQ-systems/zylaxion)
- **Creator and maintainer:** rezky_nightky (oxyzenQ)
  <130107241+oxyzenQ@users.noreply.github.com>
- **First documented adoption:** 2026-06-16 — the repository's first
  commit (`20a9663`, "feat: implement Phase 1-4 + low-latency
  tuning") carries `trademark.md` at the root, which opens with
  "Project: zylaxion — Author: rezky_nightky (oxyzenQ)" under that
  era's GPL-3.0-or-later license. That is the earliest tree state
  under this control where the name zylaxion identifies the
  project; the GitHub repository itself was created 2026-06-15.

## Origin statement

I declare that I created, selected, and adopted the name zylaxion
as the identity of my software ecosystem. This document records
authorship provenance and the first documented adoption under my
control. It is a declaration of origin and use — it is not a
trademark registration, and it does not assert any registration
that has not been filed.

## Where the evidence lives

- The **first commit's own record**: the 2026-06-16 root commit's
  `trademark.md` names the project and the author in one block; the
  repository's git history is the continuous revision record since.
- The **trademark policy**: [TRADEMARK.md](TRADEMARK.md) governs the
  Marks; its version-note lineage and the git history behind it
  carry every revision since the unversioned original that the
  first commit shipped.
- The **logo and visual identity** provenance (the committed
  artwork states, the selection decisions, the human contributions,
  and the dated timeline) is preserved in the
  [IP-EVIDENCE](IP-EVIDENCE/README.md) vault, whose three-lane
  digests (BLAKE3, SHA-512, SHAKE256) pin every historical state;
  the current assets carry their own evidence set in
  [assets/signature-assets.md](assets/signature-assets.md).
- The **maintainer identity chain**: the repository's copyright
  headers, the README's copyright block, and the build's VCS
  signature lane bind releases to the pinned maintainer key
  (`assets/gpg/maintainer-9877FF11433117A3.asc`, primary fingerprint
  `42A3798A67CAA831A6B3A9269877FF11433117A3`).
- The **existence timestamp**: `BRAND_ORIGIN.md.ots` (OpenTimestamps)
  anchors this file's hash to the Bitcoin blockchain — proof the
  declaration existed no later than the recorded blockchain time.
  The timestamp proves existence, not authorship; the GPG-signed
  tag over the declaration and the receipt's `ots upgrade` /
  `ots verify` (once the Bitcoin anchor confirms) remain owner
  actions by design: this record is committed by the working
  session, and the owner's signature is the act that binds it to
  the maintainer key.
- `BRAND_ORIGIN.md.sha256sum` pins the exact bytes this record
  covers.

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

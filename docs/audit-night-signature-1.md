<!--
  SPDX-FileCopyrightText: 2025-2026 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# The night-signature-1 audit (2026-12-15)

Verify the signature mechanism end to end — complete works, not a
gimmick, proven 100% real — and let the docs the lane needs learn
what the proof showed. The mature reference is the zelynic estate:
its night-logo-sig-1 pass (`dff6e1aa`) documented the logo's
detached signature lane, and its registry-verdict pass (`b7e33bb`)
wrote the sig contract for a crates.io install. This audit mirrors
both onto zylaxion's own verified truth, which differs from the
sibling's in one honest place (the registry verdict's verified
depth count) and agrees with it everywhere else. Head commit at
audit time: `6b1ba6d` — the owner's own signing pass, which landed
`assets/zylaxion-original-logo-2026.png.asc` and left the docs
behind (signature-assets.md still described three sidecar lanes and
no `.asc`; VERIFY_RELEASE.md had no registry verdict contract).

## What was verified live (the proof, not the claim)

1. **The logo's detached signature is real and Good.** An isolated
   throwaway keyring (`mktemp -d` GNUPGHOME) imported the
   repo-pinned anchor `assets/gpg/maintainer-9877FF11433117A3.asc`;
   `gpg --verify assets/zylaxion-original-logo-2026.png.asc
   assets/zylaxion-original-logo-2026.png` returned **Good signature
   from "rezky_nightky (oxyzenQ)
   <130107241+oxyzenQ@users.noreply.github.com>"** (aka the proton
   master UID), exit 0 — signature made 2026-12-15 09:11 UTC by the
   EDDSA key `825D1B98FC8233A21FDF33266CB3A1E31A796990`, the
   SIGN-LOCAL subkey (2-year cycle, expiring 2028-12-01) bound under
   the pinned primary `42A3 798A 67CA A831 A6B3  A926 9877 FF11
   4331 17A3`, with the signature notation `manu=2,2.5+1.12,2,2`
   recorded. The keyring's subkey estate matches the docs: AUTH
   `0051401C...` (2029-12-01), SIGN-LOCAL `825D1B98...`
   (2028-12-01), SIGN-CI `04A4E2E8...` (2029-12-05). The "not
   certified with a trusted signature" warning is the expected
   first-import notice (fingerprint checked out of band, as the
   VERIFY_RELEASE page instructs).
2. **The signed set is green on all three lanes.** `b3sum -c`,
   `sha512sum -c` and the SHAKE256 python check all pass over the
   four tracked rows (both gpg anchors, the demo capture, the
   logo) — the unchanged bytes the `.asc` rides beside.
3. **The crates.io binary answers honestly.** `cargo install
   --locked zylaxion` built the published `v80.6.3` (1m41s, stable
   toolchain, no nightly — the registry-prebuilt lane). On it:
   `zylaxion -V` reports `Build: local-linux-amd64-gnu (2dd6eb0)`,
   `fp=247d2835ac8bde6a status=verified` — the manifest digest the
   fp= section documents, recomputed from a registry build;
   `zylaxion sig` reports **D0-D4 pass, D5 commit-signature
   refused** ("built from a source snapshot without VCS evidence"),
   verdict **TAMPERED, exit 1**. That is the channel's own physics,
   not a defect: a crates.io source tarball carries no `.git`, the
   build stamps `no-vcs` (`build/gpg.rs`), and the fail-closed law
   refuses rather than dilutes the verdict. zelynic's registry
   answer is 4/6 because its D4 row also misses on the registry
   lane; zylaxion's D4 (`tap-object`) is self-contained and passes,
   so the honest registry answer here is 5/6.
4. **The three verdict classes were proven in one run.** The repo's
   own probe (`scripts/audit/tamper-sig-probe.sh`, 2/2 arms PASS)
   on a source build at the signed HEAD: the pristine control arm
   read **AUTHENTIC (6/6 depths verified)**, exit 0; a copy with
   ONE byte flipped inside the embedded tap object refused at
   **D4 tap-object** naming both digests, TAMPERED, exit 1. The
   distinction a verifier needs — a registry build's TAMPERED is
   the missing-provenance shape (integrity rows green), a tamper
   event refuses an integrity depth — is now in the docs because
   the run proved it, not because the prose wanted it.

## The doc drift fixed (each claim above is the source of its text)

1. **assets/signature-assets.md learned the fourth evidence lane**
   (the zelynic `dff6e1aa` shape): a section documenting the
   `.asc` — which key made it, the two-command verification against
   the repo-pinned master key, why the signature stays OUTSIDE the
   three sidecars (evidence ABOUT the PNG, not file bytes), the
   provenance (owner's console, 2026-12-15, commit `6b1ba6d`), and
   the re-signing rule.
2. **docs/VERIFY_RELEASE.md learned the registry verdict contract**
   (the zelynic `b7e33bb` shape): the live 5/6 TAMPERED verdict and
   its no-`.git` cause, the fail-closed law, the tampered-vs-tamper
   distinction with the probe's three-class run as evidence, and
   the two ways to close the gap (the 6/6 release lane or a
   signed-HEAD build).
3. **README.md's crates.io install section carries the
   expectation** — what `sig` answers there and where the contract
   is written once.

## The verdict

The signature lane is complete works, not a gimmick: the owner's
detached signature verifies Good against the repo's own pinned key,
the signed set passes all three checksum lanes, a crates.io-built
binary self-reports its provenance honestly (and honestly refuses
what it cannot prove), and a one-byte tamper is refused by name at
the integrity depth it touched. The docs now tell exactly that
story, in the family's vocabulary, with the live evidence dated.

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

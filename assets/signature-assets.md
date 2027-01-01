<!--
  SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# asset signature checksums

Three-lane evidence checksums for every image under `assets/` and for
the D5 GPG trust anchors under `assets/gpg/` — the authenticity
record for LTS usage. BLAKE3 is the fast primary lane, SHA-512 the
classical independent lane, and SHAKE256 (NIST SHA-3 XOF, fixed
64-byte output) the algorithm-diversity lane: three hash families,
one signed set, so no single digest or toolchain revision stands
between an asset and its proof. A logo that does not reproduce its
digests here is a fake, a duplicate, or a silent re-encode, and none
of those ships: the digests are the one command any release, mirror,
or fork page can run before trusting an image file. A swapped or
re-keyed `gpg/maintainer-9877FF11433117A3.asc` fails by name before
it can vouch for anything. The lane set matches the release
tarballs' own triple-checksum proof (SHA-512 + BLAKE3 + SHAKE256,
[VERIFY_RELEASE.md](../docs/VERIFY_RELEASE.md)) — one evidence
standard across the project.

night-dragon-maintenance-X1 (2026-11-02): every image under `assets/`
(the original logo plate, the status-verbose capture, and the three
donation qr codes) carries a recorded BLAKE3 digest, so a future swap,
duplicate, or re-encoded fake of the logo is detectable against the
committed bytes. The digests were produced with the canonical `b3sum`
CLI and cross-verified against an independent BLAKE3 implementation
before landing. The sibling cosmostrix signature table agrees where
the trees share bytes: `qr/bitcoin.png` and `qr/solana.png` hash
identically in both repositories, which pins the two ledgers to each
other.

night-netrunner-Z1 (2026-11-23) extends the signed set past the
images to the GPG trust anchors: `gpg/maintainer-9877FF11433117A3.asc`
and `gpg/pinned-maintainer-fpr.txt` — the two
files the D5 commit-signature lane reads as its pin (build/gpg.rs
verifies, the runtime policy in src/ebpf/attest/ reports). A swapped
or re-keyed key file now fails `b3sum -c` by name BEFORE it can
vouch for anything, closing the one tamper surface the lane's own
docs left to "a visible diff": the diff is also a checksum mismatch.

night-cyber-blade-1 (2026-12-07) re-keys the trust anchors to the
owner's LTS key: the anchor file is now the new ed25519 primary
`42A3798A67CAA831A6B3A9269877FF11433117A3` (long id
`9877FF11433117A3`), fetched from two independent out-of-band sources
(keyserver.ubuntu.com and the owner's GitHub gpg_keys record, both
imported in isolated keyrings and cross-checked fingerprint set for
fingerprint set — primary, AUTH subkey, both signing subkeys, the
same expiries the owner published). The retired primary
`F5324E0967F104D58CE025F347A50AEF4B65AAC2` and its anchor file are
gone from the tree; its record lives in the git history and the
frozen audits. The release lane signs with the SIGN-CI subkey
`04A4E2E83F008DB5EDD3E3C8FE651912005874A7` pinned by fingerprint in
the release workflow. The zelynic estate still pins the retired
primary until its own migration lands, so the two ledgers' cross-pin
on the anchor rows is paused — the sibling tables stay byte-identical
to the retired key era and remain the honest record of it.

night-art-master-1 (2026-11-29) completes the triple-hash evidence
standard: the SHA-512 and SHAKE256 lanes joined the BLAKE3 lane, each
generated over the identical tracked bytes with the sorted-set rule —
`sha512sum` for the classical lane, and SHAKE256 squeezed to a fixed
64-byte output (128 hex chars; the length is explicit, never the
library default, because output bits are not security bits). The two
anchors' new-lane digests match the zelynic estate's tables
byte-for-byte, so the cross-pin between the two ledgers now holds on
all three lanes, not just BLAKE3. The machine-readable sidecars are
[signature.b3sum](signature.b3sum),
[signature.sha512sum](signature.sha512sum), and
[signature.shake256](signature.shake256), kept in `digest  path`
format so the checks below are the whole protocol.

night-art-master-1 (2026-11-30) completes the provenance layer
around this registry: the identity's raw pick, its two superseded
states, and a byte-identical master twin now live under
[IP-EVIDENCE/](../IP-EVIDENCE/README.md) with their own triple-hash
manifests, and gate-keepers section 15
(`scripts/gates/check-evidence-hashes.sh`) fails the build when
either registry drifts. The two registries pin different bytes by
design: these sidecars pin the live `assets/` estate, the evidence
manifests pin the provenance record.

night-demo-refresh-1 (2026-12-16) re-captures the demo face: the
status-verbose capture was retaken at the owner's console from the
current master's own `status --verbose` render (CachyOS
6.18.67-1-cachyos-lts, the tap attached on the fentry chain, live
typing telemetry), and the file shrank from 323,054 to 95,037 bytes.
The demo row is the only change across the three sidecar lanes — the
two anchor rows and the logo row stayed byte-identical — and the
whole signed set re-verified clean on all three lanes
(`b3sum -c`, `sha512sum -c`, the SHAKE256 check) before this commit
landed, with the logo's detached `.asc` still outside the set.

night-demo-refresh-2 (2026-12-19) re-captures the demo face again,
from the owner's console one kernel minor past the previous refresh
(CachyOS 6.18.68-1-cachyos-lts, still `verified supported`): the
capture now carries the two status renders that refresh predates —
the eight-pin inventory (the `pins (8):` block, `tap_link` through
`relay`, each pin with its one-line role) and the telemetry window
anchor (`telemetry window: since 2026-12-18T19:14Z (1m ago)` under
the accumulated-since-attach header) — and the file grew from
95,037 to 117,385 bytes with them. The demo row is again the only
change across the three sidecar lanes — the two anchor rows and the
logo row stayed byte-identical — and the whole signed set re-verified
row by row on all three lanes before this commit landed, each lane's
tool validated against the untouched logo row first (coreutils
sha512sum, the official BLAKE3 python binding — the reference
implementation `b3sum` wraps — and `hashlib.shake_256` squeezed at
the explicit 64-byte length). The logo's detached `.asc` stays
outside the set, byte-identical.

night-art-master-2 (2027-01-01) lands the owner's 2027 master pick:
the active plate is replaced — landing in place under the 2026
spelling, then renamed by owner call to
`assets/zylaxion-original-logo-2027.png` (night-art-master-3, a
pure rename, the bytes unchanged) — the same 1254x1254 canvas, the
same 68px corner law — with the owner's new artwork. The raw
pick is archived byte-exact at
`IP-EVIDENCE/00-original-master/zylaxion-logo-master-2027.png`, the
superseded state archives as iteration 3, and the house alpha
channel is reused verbatim from the approved master, so the corner
geometry is the pinned mask itself, not a re-derivation. The logo
row below carries the new bytes; every other row of the signed set
is untouched. The logo's detached `.asc` is withdrawn in the same
change — the section below records the withdrawal state; the owner
re-signs the new bytes locally and lands the fresh `.asc` as its
own commit.

## the logo's detached signature (assets/zylaxion-original-logo-2027.png.asc)

The master logo carries a fourth evidence lane the sidecar set does
not and cannot own: a detached OpenPGP signature made by the
owner's local SIGN-LOCAL subkey
(`825D1B98FC8233A21FDF33266CB3A1E31A796990`, the 2-year-cycle
local signing subkey of the pinned master, expiring 2028-12-01 —
the same role [VERIFY_RELEASE.md](../docs/VERIFY_RELEASE.md)
documents for the release tarball lanes, whose signatures ride the
SIGN-CI subkey instead). The signature binds the exact tracked PNG
bytes at commit time, and its verification needs only the
repo-pinned key:

```bash
gpg --import assets/gpg/maintainer-9877FF11433117A3.asc
gpg --verify assets/zylaxion-original-logo-2027.png.asc \
             assets/zylaxion-original-logo-2027.png
```

A `Good signature from "rezky_nightky (oxyzenQ)"` line with the
primary fingerprint
`42A3 798A 67CA A831 A6B3  A926 9877 FF11 4331 17A3` confirms
the logo's provenance end to end — the same trust anchor the
release tarballs and the commit signatures use, no keyserver trip
required. The `.asc` itself stays OUTSIDE the three sidecars and
the signed set on purpose: a signature over the logo is evidence
ABOUT the PNG, not an image or a trust anchor, and the sidecars
pin file bytes, not OpenPGP armor.

night-art-master-2 (2027-01-01) withdraws the detached signature:
the owner's 2027 master pick replaced the signed bytes, and the
`.asc` over the retired state was removed in the same change
rather than left dangling — a stale signature fails verification
exactly as it should, and a withdrawal states itself instead of
pretending. The retired signature (cut 2026-12-15 at the owner's
console, commit `6b1ba6d`) lives in the git history. The owner
re-signs the new plate at their console with
`gpg --local-user ... --armor --detach-sign` and lands the fresh
`.asc` as its own commit — the same protocol the sibling estates
run — and this section resumes its verification role the day that
commit lands.

night-art-master-4 (2027-01-01) ends the withdrawal: the owner
re-signed the 2027 plate at their console with
`gpg --local-user '825D1B98FC8233A21FDF33266CB3A1E31A796990!'
--armor --detach-sign` and landed the fresh
`assets/zylaxion-original-logo-2027.png.asc` as their own commit
(`69d1a7e`). Verified live before this section resumed: the `.asc`
checks Good against the repo-pinned key in an isolated keyring, the
signature packet binds via the SIGN-LOCAL subkey under the pinned
master fingerprint, and all three sidecar lanes still pass over the
unchanged signed set — the `.asc` stays OUTSIDE the three sidecars
by design. The withdrawal paragraph above stays as the honest
history; this section's verification recipe is the whole protocol
again.

Tools: `cargo install b3sum` (the BLAKE3 team's canonical CLI),
`sha512sum` (coreutils), and any SHA-3 implementation with an
explicit output length (Python's `hashlib.shake_256` below).

Verify the whole signed set in one run from the repo root — any
mismatch means the file on disk no longer matches the signed asset:

```bash
b3sum -c assets/signature.b3sum
sha512sum -c assets/signature.sha512sum
python3 -c "import hashlib,sys; bad=[p for l in open('assets/signature.shake256') for d,p in [l.strip().split('  ',1)] if hashlib.shake_256(open(p,'rb').read()).hexdigest(64)!=d]; print(bad or 'SHAKE256: all OK'); sys.exit(bool(bad))"
```

| file | bytes | blake3 |
|------|-------|--------|
| gpg/maintainer-9877FF11433117A3.asc | 2,395 | `ed1bc60b5ef7abbdb6dc281af7111ba6b7cb0769c9c97221f681407cdf25bb89` |
| gpg/pinned-maintainer-fpr.txt | 40 | `82e5cf3a2f5d54cde3ac6023c164444c6a0841b0c37a5aef2429cea95a05b14f` |
| zylaxion-demo-status-verbose.png | 117,385 | `d187a3784ff44c42f6c9b7735e200d74b6681958485cb27c93ccb3e136a0c28b` |
| zylaxion-original-logo-2027.png | 1,175,715 | `5e860e1c2c2eef36b58b651ac3222b1cdb9dc1d7ce6ef883510d81c7aa272d01` |

night-business-1 (2026-12-01): the three donation QR codes left the
tree and this signed set — their addresses are retired and the wallets
behind them were deleted, so the addresses have no owner anymore (the
full warning lives in the README's support policy and
COMMERCIAL_LICENSE.md section 7; never send funds to any address seen
earlier). Their table rows and sidecar lines are withdrawn; the
cross-pin those two rows carried against the sibling estate's QR bytes
no longer applies. night-cyber-blade-1 (2026-12-07) re-keys the two
gpg anchor rows to the LTS key; the anchor digests above are the LTS
era's.

The status-verbose capture is pinned on the same terms as the logo:
it is the README's demo face, so a re-encoded or substituted capture
is detectable against the committed bytes too.

When an asset legitimately changes, refresh the matching row in the
same commit that replaces the file, and regenerate all three sidecar
lanes over the new bytes (the commands above are the whole ritual;
[tools.md](tools.md) carries the toolkit that produced the assets).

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

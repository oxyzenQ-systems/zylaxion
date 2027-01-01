<!--
  SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->
# zylaxion Documentation Map

Every document in this tree, with the reading path that fits your
situation. The rule that keeps this tree honest: source code is the
single source of truth — a doc that disagrees with the tree is wrong,
and a PR fixing the doc is welcome (open one; the gate-keepers keep
the tree English-only and header-complete).

## I want to...

### ...run zylaxion

The [README](../README.md) is the user manual: install, the
service setup, the command surface, the compiled preset registry,
presets. Start there; come back here when you want depth.

### ...choose a deployment shape (desktop, server, fleet)

[FAQ.md](FAQ.md) — the usage question bank: the best daily desktop
lane, the server build shapes, and the ultra-scale answers
(fleets, kiosks, CI) with the mechanism that verifies each one.

### ...verify a downloaded binary

[VERIFY_RELEASE.md](VERIFY_RELEASE.md) — the three checksum families
(SHA-512, BLAKE3-256, and the quantum-resistant SHAKE256), the GPG
signature lane when the release carries signatures, and the smoke
check that compares the binary's own `Build:` label against the
tarball's name.

### ...contribute

[CONTRIBUTING.md](../CONTRIBUTING.md) — build prerequisites, the
one-package structure, the gate discipline. [CLA.md](../CLA.md) — the
dual-license contribution grant (one `Signed-off-by:` line accepts
it). [CODE_OF_CONDUCT.md](../CODE_OF_CONDUCT.md) — the community
conduct contract: the pledge, the standards, the enforcement ladder.
[RULES.md](RULES.md) — the non-negotiables in their shortest
form. [AI_AGENTS_READ_THIS.md](../AI_AGENTS_READ_THIS.md) — the
stop-and-read for AI coding agents: the scraping and
closed-source reimplementation lanes this repository refuses,
stated before any code is read.

### ...report a security issue

[SECURITY.md](../SECURITY.md) — the private reporting route, the
scope (including the input-data discipline: no key content persists,
no network in the audio path), and what is deliberately out of scope.
[audit-night-internal-audit-1.md](audits/audit-night-internal-audit-1.md) —
the standing end-to-end security classification (2026-12-01): the
malware/spyware/ransomware/backdoor threat classes walked with
evidence, the complete write/network/spawn/persistence inventories,
the accepted-posture findings ledger, and the re-runnable
verification battery a skeptic can execute per head commit.

### ...check whether the claims are real

[CREDIBILITY.md](CREDIBILITY.md) — the credibility ledger, the file a
skeptic reads first: the verification battery with the exact
re-runnable command per claim, what the rootless instruments cannot
prove (and which CI lanes carry it instead), the dated misses the
internal audit found and fixed, and the deliberate scope lines that
are decisions, not defects.
[audit-night-independent-7.md](audits/audit-night-independent-7.md) — the
lane estate honesty re-verification (2026-12-12): the ruleset, the
CI board and the wholesale gate suite re-read live, the one stale
bypass claim caught and reconciled, the actions-pin engine verified
functional and kept original, and the un-blessed weekly pull
request gap named for the expiry law.
[audit-night-independent-9.md](audits/audit-night-independent-9.md) — the
sig depth-matrix honesty verification (2026-12-12): the pinned
maintainer key verified live against a real signed release commit in
an isolated keyring, the zejtron gold standard cloned and diffed
side by side, the family exit law (rows pass / unavailable /
refused, TAMPERED names the refusing depth, both non-authentic
classes exit 1) ported whole, and the re-runnable battery.
[audit-night-depth-cleanup-Z-2.md](audits/audit-night-depth-cleanup-Z-2.md)
— the master depth cleaning pass over the living set (2026-12-15,
post-night-frontier-Z9): the below-floor leg's fingerprint-row
promise re-cut to the machine's shape across five sites plus the
energy header's tier promise, the LTS shelf list completed with
PROOF 8/10/11/12, entry 56's suite count re-scoped to the stable
included-core truth, and every refused sweep finding recorded with
its reason.
[audit-night-depth-cleanup-Z-2-reverify.md](audits/audit-night-depth-cleanup-Z-2-reverify.md)
— the re-verification of that pass at the new HEAD (2026-12-16,
post-hardening-1 and post-infra-1): the countable shelf re-proven
(345 tests, 41 files, 24 presets, 60 contiguous ledger entries),
the marker and path-existence sweeps clean with every hit
classified as a documented residual, and the two new lanes' doc
coverage completed (the README gate-suite row and the
section-count single-home verified).
[audit-night-masterclass-elegance-1.md](audits/audit-night-masterclass-elegance-1.md)
— the nanosecond claim's independent re-verification at v80.7.2
(2026-12-18): the one full-ns lane re-walked line by line, the
epoch pairing confirmed against the upstream kernel source
(`bpf_ktime_get_ns` = `ktime_get_mono_fast_ns`, the
CLOCK_MONOTONIC timekeeper), five fresh instrument runs across two
independent implementations resolving 21-25 ns deltas, the
saturating_sub drain matched to the kernel's own documented
fast-ns caveat, and the kernel half carried by the e2e guest legs
green at the audited head.

### ...license zylaxion commercially

[COMMERCIAL_LICENSE.md](../COMMERCIAL_LICENSE.md) — the dual-license
contract, tiers, payment, verification. zylaxion is AGPL-3.0-only OR
Commercial (night-ux-orion-2) for
open use; the commercial lane exists for the uses copyleft cannot
honestly cover. [TRADEMARK.md](../TRADEMARK.md) — the trademark and
intellectual property contract beside the license: the owner row,
the name and mark usage, and the fork/derivative boundary branding
and redistribution must respect. [PUBLICATION_POLICY.md](../PUBLICATION_POLICY.md)
— the official channels for business contact and the approaches
this project declines by design.

### ...maintain the project

[MAINTENANCE.md](MAINTENANCE.md) — the maintainer lane: the version
ladder (`scripts/dev/version-to.sh`), the release pipeline, the
gate-keepers, and the honest ledgers (the 600-line-law debt list).
[oQs-BW1.md](oQs-BW1.md) — the maintenance bot's one protocol
(oQs-BW1 — oxyzenQ-systems Bot Work 1): the repos-for-ci
address pool, the failover resolver and the Sunday refresher, so no
CI lane marries a hardcoded server again.
[KERNEL_COMPATIBILITY.md](KERNEL_COMPATIBILITY.md) — the kernel floor
and the per-distro bpffs layouts the tap meets, each entry resolved
with its evidence.

### ...understand the design

[PHILOSOPHY.md](PHILOSOPHY.md) — why the boring and stealth.
[INNOVATIONS.md](INNOVATIONS.md) — the innovation ledger: every
mechanism the engine and tap carry, the problem it kills, and the
file where the truth lives.
[EBPF_ONLY_VS_DAEMON.md](EBPF_ONLY_VS_DAEMON.md) — the honest ledger
of the eBPF-only bet: what the daemon deletion wins, what it costs,
and who the trade serves.
[UNPRIVILEGED_BPF_STANCE.md](UNPRIVILEGED_BPF_STANCE.md) — the
kernel's unprivileged-bpf shutdown measured against the tree: what
the sysctl gates per kernel era, why the attach-once / pinned-consumer
design survives it, and the posture-law follow-up the evidence asks
for.
[CO_RE_PORTABILITY.md](CO_RE_PORTABILITY.md) — the CO-RE question
answered with forensics: why the shipped object targets a single
kernel build, what an aya migration would buy, and the one property
that would reopen the case.
[OQS_ZADC_AUDIT.md](OQS_ZADC_AUDIT.md),
[OQS_ZADC_LTS.md](OQS_ZADC_LTS.md) and
[OQS_ZADC_SECURITY.md](OQS_ZADC_SECURITY.md) — the oQs-ZADC engine's
evidence shelf: the headless before/after render audit, the
six-proof stability and resource oven record, and the hardening pass
that closed every named residual.
[BRANDING.md](BRANDING.md) — the palette contract (brand purple
`#A855F7`, the CLI color tiers) and the immutable-master LTS
governance. The asset proofs live beside the artwork:
[`assets/signature-assets.md`](../assets/signature-assets.md) — the
three-lane (BLAKE3 / SHA-512 / SHAKE256) checksum record for every
image and trust anchor, with the re-runnable verification protocol —
and [`assets/tools.md`](../assets/tools.md) — the toolkit and the
digest-refresh ritual that reproduce the asset shapes and sidecars.
[MASTER-ASSET-GOVERNANCE.md](MASTER-ASSET-GOVERNANCE.md) — the
owner's permanent standard for the visual identity: the frozen master
logo, the evidence system, and the gate that protects it.
[BRAND_ORIGIN.md](../BRAND_ORIGIN.md) — the signed-name origin record
for the zylaxion brand: creator, first documented adoption
(2026-06-16, the first commit's own `trademark.md`), and the
provenance evidence map, with the OpenTimestamps existence receipt
riding beside it.
[QA.md](../QA.md) — verified answers,
one question one honest answer. [GLOSSARY.md](GLOSSARY.md) — the
vocabulary. [an-honor-to-curiosity.md](../an-honor-to-curiosity.md)
— the signed honor record.

## The frozen-record class

[audits/](audits/) holds the audit narratives and the v6.0.0-era
records (`audit-night-*.md`, `audit-v6.0.0*.md`,
`release-readiness-v6.0.0.md`), beside [archive/](archive/) and
`CHANGELOG.md` (root). They are history: never rewritten, and a new
audit round appends a new file under `audits/` instead of editing
one. The gate-keepers exclude the class from the
emoji/language/markdown-lint lanes by name, because history is never
rewritten to satisfy a linter. New facts get new entries, not edited
ones.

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

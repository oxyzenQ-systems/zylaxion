<!--
  SPDX-FileCopyrightText: 2025-2027 rezky_nightky (oxyzenQ)
  SPDX-License-Identifier: AGPL-3.0-only OR Commercial
-->

# The master conversion recipe

The active master is produced on the 1254x1254 canvas with the
round-corner alpha-mask recipe the repository's asset toolkit
documents (`assets/tools.md`) - the same recipe the sibling estates
of the owner's project family carry. Given an input state and the
same ImageMagick build, the recipe re-renders the same visual result.

```sh
magick input.png \
  \( -size 1254x1254 xc:none -fill white \
     -draw 'roundrectangle 0,0 1253,1253 68,68' \) \
  -alpha off -compose CopyOpacity -composite \
  output.png
```

- Canvas: 1254x1254; a white rounded rectangle spans the full canvas
  with a 68-pixel corner radius, composed as the alpha mask
  (`CopyOpacity`) - the corners become transparent, every interior
  pixel keeps its original color.
- Input: the raw artwork pick (1,638,174 bytes, 1254x1254), recorded
  in `00-original-master/`.
- Output: the selected master (1,347,996 bytes, 1254x1254), recorded
  in `02-selected-master/` and active until the 2027 plate, whose
  seat is now `assets/zylaxion-original-logo-2027.png`.

Honesty notes, on purpose:

- Every recorded state in this evidence system shares the same
  1254x1254 canvas; the two archived iterations are the owner's
  approved export passes between the pick and the final master, not
  re-derivations from the pick. The evidence system pins the approved
  bytes themselves through the three hash lanes in `manifests/` - it
  does not claim byte-reproducibility of any intermediate pass.
- Byte-identity across ImageMagick versions is deliberately not
  claimed - encoder metadata can differ between builds - because the
  evidence system does not need it: the master's integrity is carried
  by the three hash lanes, which pin the approved bytes, not a
  re-rendering of them.

The 2027 upgrade (night-art-master-2, 2027-01-01): the owner's new
pick (`00-original-master/zylaxion-logo-master-2027.png`, 1,168,642
bytes, 1254x1254) is masked to the active master under the same
1254x1254 / 68px round-corner law. The production run reused the
approved master's alpha channel verbatim instead of re-deriving the
mask - the corner geometry is the pinned mask itself, bit for bit,
so no re-derivation can drift - with the new artwork's RGB composed
underneath after the four corner squares verified content-free. The
toolkit on the production host was PIL (numpy composition,
ImageMagick absent there); the `magick` recipe above remains the
toolkit law and reproduces the same shape on any host that carries
it.

The master is the owner's approved rendering of the original pick -
one master, one recipe, no reinterpretations.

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

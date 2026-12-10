# Xlaunch Agent — Binary Releases

Installable binaries for the Xlaunch Agent harness. The source lives in the private
`Northlatch-Labs-LLC/xlaunch-agent` repository; this public repo exists to publish
artifacts and the trust anchors that verify them.

## Install (macOS / Linux)

```bash
curl -fsSL https://xlaunch.work/install.sh | sh
```

Why no security warning: `curl` does not set macOS's quarantine attribute, so Gatekeeper
never triggers (Lapcat, "Distributing Mac apps without notarization"). Integrity comes from
minisign signatures below — stronger than a store badge, because you can verify it yourself.

## Trust model — no Apple account, no certificate authority, no third party

Every artifact ships with:

| File | Meaning |
|---|---|
| `<artifact>` | the release payload |
| `<artifact>.minisig` | minisign 2.x SLH-DSA signature (Key ID 83A4AE69D2D44192) |
| `<artifact>.sha256` | SHA-256 checksum |

The **only** trust anchor is this repo's public key: [`xlaunch.pub`](./xlaunch.pub).
It is also mirrored at `https://xlaunch.work/.well-known/xlaunch.pub`.

Verify anything:

```bash
minisign -V -p xlaunch.pub -m <artifact>
```

Key compromise procedure: if the signing key is ever lost or compromised, a new key is
generated, published here AND in the next release notes, and the old key is moved to
`keys-retired/` with the date. Trust is never silent.

## CI — free, public-repo runners

`.github/workflows/release-smoke.yml` downloads the latest release anonymously on
6 free GitHub-hosted runners (macOS arm64/x64, Windows x64/arm64, Linux x64/arm64),
verifies the minisign signature, boots the binary, and runs one real command.
Green badge = "runs out of the box" proven on real hardware, on every release.

## Rollback

Downgrading is a first-class flow: see [ROLLBACK.md](./ROLLBACK.md).

## Signing (maintainer side)

`sign-release.sh` signs on the operator's Mac only. The private key never touches git,
CI, or any other machine. Losing the Mac means re-keying via the compromise procedure —
by design, there is no escrow.

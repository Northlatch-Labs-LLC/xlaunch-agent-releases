#!/usr/bin/env bash
# install.sh — Xlaunch install via curl channel. NO Gatekeeper dialog.
#
# WHY THIS WORKS WITHOUT APPLE NOTARIZATION:
# macOS Gatekeeper only inspects files carrying the com.apple.quarantine xattr,
# which browsers/IM apps add on download. curl does NOT set that attribute
# (Lapcat, "Distributing Mac apps without notarization", 2021). Installing via
# curl therefore produces a clean first launch with zero dialogs and zero bypass
# tricks. Trust comes from minisign 2.x (SLH-DSA) signatures, not from any CA or Apple.
#
# Usage:
#   curl -fsSL https://xlaunch.work/install.sh | sh
#
# Env overrides:
#   XLAUNCH_VERSION   specific release tag (default: latest)
#   XLAUNCH_DIR       install dir for the CLI (default: ~/.local/bin)
#   XLAUNCH_APP       "1" to also fetch the desktop .dmg (opened for manual drag)
#
# Repo: https://github.com/Northlatch-Labs-LLC/xlaunch-agent-releases

set -eu

REPO="Northlatch-Labs-LLC/xlaunch-agent-releases"
RAW_KEY_URL="https://raw.githubusercontent.com/${REPO}/main/xlaunch.pub"
API_BASE="https://api.github.com/repos/${REPO}"
DL_BASE="https://github.com/${REPO}/releases"
DEST_CLI="${XLAUNCH_DIR:-$HOME/.local/bin}"
WANT_APP="${XLAUNCH_APP:-0}"

say() { printf 'install: %s\n' "$*"; }
die() { printf 'install: ERROR: %s\n' "$*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || die "curl required"
command -v shasum >/dev/null 2>&1 || die "shasum required"
command -v minisign >/dev/null 2>&1 || {
  say "minisign not found — one-time install (Homebrew, community, free)"
  if command -v brew >/dev/null 2>&1; then
    brew install -q minisign || die "brew install minisign failed"
  else
    die "install minisign first (https://github.com/jedisct1/minisign/releases — or brew)"
  fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1. Trust anchor FIRST, before any artifact exists.
say "fetching public key (trust anchor)"
curl -fsSL "$RAW_KEY_URL" -o "$TMP/xlaunch.pub" || die "cannot fetch public key"
grep -q "minisign" "$TMP/xlaunch.pub" || die "fetched key does not look like a minisign key"

# 2. Resolve latest release tag.
if [ -n "${XLAUNCH_VERSION:-}" ]; then TAG="$XLAUNCH_VERSION"; else
  say "resolving latest release"
  TAG="$(curl -fsSL "$API_BASE/releases/latest" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1)"
  [ -n "$TAG" ] || die "cannot resolve latest release tag"
fi
say "release: $TAG"

# 3. OS/arch -> asset name (CLI binaries; .dmg handled separately).
OS="$(uname -s)"; ARCH="$(uname -m)"
case "$OS:$ARCH" in
  Darwin:arm64) ASSET="xlaunch-cli-macos-arm64" ;;
  Darwin:x86_64) ASSET="xlaunch-cli-macos-x64" ;;
  Linux:x86_64) ASSET="xlaunch-cli-linux-x64" ;;
  Linux:aarch64|Linux:arm64) ASSET="xlaunch-cli-linux-arm64" ;;
  *) die "unsupported platform: $OS/$ARCH (desktop .dmg may still exist for macOS)" ;;
esac

# 4. Download artifact + signature + checksum.
say "downloading $ASSET ($TAG)"
BASE_URL="$DL_BASE/download/$TAG"
curl -fL --progress-bar "$BASE_URL/$ASSET"      -o "$TMP/$ASSET"        || die "artifact download failed"
curl -fsSL "$BASE_URL/$ASSET.minisig"           -o "$TMP/$ASSET.minisig" || die "signature download failed"
curl -fsSL "$BASE_URL/$ASSET.sha256"            -o "$TMP/$ASSET.sha256"  2>/dev/null || true

# 5. VERIFY BEFORE EXECUTE. minisig is the authority; sha256 is a bonus check.
say "verifying signature"
(cd "$TMP" && minisign -V -p xlaunch.pub -x "$ASSET.minisig" -m "$ASSET") || die "SIGNATURE VERIFICATION FAILED — DO NOT INSTALL"
if [ -s "$TMP/$ASSET.sha256" ]; then
  (cd "$TMP" && shasum -a 256 -c "$ASSET.sha256") >/dev/null 2>&1 && say "sha256 OK" || say "sha256 file mismatch/absent (minisig remains authoritative)"
fi

# 6. Install CLI.
mkdir -p "$DEST_CLI"
install -m 0755 "$TMP/$ASSET" "$DEST_CLI/xlaunch"
say "installed CLI: $DEST_CLI/xlaunch"
case ":$PATH:" in
  *":$DEST_CLI:"*) ;;
  *) say "NOTE: $DEST_CLI is not on PATH — add:  export PATH=\"$DEST_CLI:\$PATH\"" ;;
esac

# 7. Optional desktop app (dmg needs one manual drag; curl keeps it quarantine-free).
if [ "$WANT_APP" = "1" ]; then
  case "$OS" in
    Darwin)
      DMG="Xlaunch-${TAG#xlaunch-v}-mac-$([ "$ARCH" = arm64 ] && echo arm64 || echo x64).dmg"
      say "downloading desktop app: $DMG"
      curl -fL --progress-bar "$BASE_URL/$DMG" -o "$HOME/Downloads/$DMG" || die "dmg download failed"
      (cd "$HOME/Downloads" && curl -fsSL "$BASE_URL/$DMG.minisig" -o "$DMG.minisig" \
        && minisign -V -p "$TMP/xlaunch.pub" -x "$DMG.minisig" -m "$DMG") || die "dmg signature verify failed"
      say "verified dmg at ~/Downloads/$DMG — open it and drag Xlaunch to Applications"
      open "$HOME/Downloads/$DMG" || true
      ;;
  esac
fi

say "DONE. Verify any time:"
say "  $DEST_CLI/xlaunch --version"
say "Trust chain: https://github.com/$REPO (xlaunch.pub) — key fingerprint in README."

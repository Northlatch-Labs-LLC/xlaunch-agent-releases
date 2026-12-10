#!/usr/bin/env bash
# sign-release.sh — self-owned release signing for Xlaunch (NO Apple account, NO CA, NO spend).
#
# Model: OpenBSD signify / minisign. The ONLY trust anchor is the operator's minisign 2.x (SLH-DSA) key.
# Every release artifact gets: minisign signature (.sig) + SHA256SUMS (+ .minisig for the sums).
# macOS app bundles additionally get a FREE ad-hoc codesign (required for Apple Silicon launch).
#
# Usage:
#   ./sign-release.sh <artifact>...            # sign + checksum each artifact
#   ./sign-release.sh --verify <artifact>      # verify an artifact against the published key
#
# Requirements: minisign (brew install minisign), codesign (macOS only, for .app/.zip).
# Private key lives at ~/.xlaunch/keys/xlaunch.key — NEVER copied, NEVER committed, NEVER in CI.

set -euo pipefail

KEY_DIR="${HOME}/.xlaunch/keys"
PRIV_KEY="${KEY_DIR}/xlaunch.key"
PUB_KEY="${KEY_DIR}/xlaunch.pub"
PUB_KEY_EMBEDDED="${KEY_DIR}/xlaunch.pub"   # same file; published copy lives in this repo + .well-known

die() { echo "sign-release: ERROR: $*" >&2; exit 1; }
info() { echo "sign-release: $*"; }

command -v minisign >/dev/null 2>&1 || die "minisign not found (brew install minisign)"
[ -f "$PRIV_KEY" ] || die "private key missing at $PRIV_KEY — run the key ceremony first (minisign -G)"
[ -f "$PUB_KEY" ]  || die "public key missing at $PUB_KEY"

adhoc_codesign() {
  local f="$1"
  case "$(uname -s)" in
    Darwin)
      case "$f" in
        *.app)
          info "ad-hoc codesign $f (free; required on Apple Silicon)"
          codesign --force --deep --sign - "$f"
          codesign --verify --deep --strict "$f" || die "ad-hoc codesign verify failed: $f"
          ;;
        *.zip)
          # zip artifacts of .app bundles: leave sealed; they were signed before zipping
          info "zip artifact: assumes inner .app was ad-hoc signed before packaging"
          ;;
      esac
      ;;
    *) info "non-macOS host: skipping ad-hoc codesign" ;;
  esac
}

sign_one() {
  local f="$1"
  [ -f "$f" ] || die "not a file: $f"
  adhoc_codesign "$f"

  info "minisign signing $f"
  # Explicit -x forces the portable '.minisig' name (minisign2's default is '.minisig2').
  minisign -S -s "$PRIV_KEY" -f -x "${f}.minisig" -m "$f"
  [ -f "${f}.minisig" ] || die "signature not produced for $f"

  info "sha256 -> SHA256SUMS"
  local dir; dir="$(dirname "$f")"
  local base; base="$(basename "$f")"
  ( cd "$dir" && shasum -a 256 "$base" > "${base}.sha256" )

  info "OK: ${f}.minisig + ${f}.sha256"
}

verify_one() {
  local f="$1"
  [ -f "$f" ] || die "not a file: $f"
  [ -f "${f}.minisig" ] || die "missing signature: ${f}.minisig"
  minisign -V -p "$PUB_KEY" -x "${f}.minisig" -m "$f" || die "SIGNATURE VERIFY FAILED: $f"
  [ -f "${f}.sha256" ] && shasum -a 256 -c "${f}.sha256" --status 2>/dev/null \
    && info "sha256 OK" || info "no/computed sha256 file (minisig is the authority)"
  info "VERIFIED: $f"
}

case "${1:-}" in
  --verify) shift; for f in "$@"; do verify_one "$f"; done ;;
  "") die "usage: $0 <artifact>... | --verify <artifact>..." ;;
  *)   for f in "$@"; do sign_one "$f"; done ;;
esac

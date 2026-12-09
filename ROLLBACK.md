# ROLLBACK.md — How to go back to a previous Xlaunch version

**No Apple account. No certificates. No spend. Trust = minisign signatures from the published
public key.** Every Xlaunch release since beta.6 carries a `.minisig` + `.sha256` next to every
artifact at https://github.com/Northlatch-Labs-LLC/xlaunch-agent-releases/releases

## 0. One-time: get the public key (your trust anchor)

```bash
curl -fsSL https://raw.githubusercontent.com/Northlatch-Labs-LLC/xlaunch-agent-releases/main/xlaunch.pub -o ~/.xlaunch.pub
brew install minisign   # once
```

## 1. Find the version you want to go back to

Open https://github.com/Northlatch-Labs-LLC/xlaunch-agent-releases/releases — every release is
listed newest-first with its tag, e.g. `xlaunch-v0.3.0-beta.5`. Note the tag.

## 2a. Rollback the CLI (most common)

```bash
export XLAUNCH_VERSION="xlaunch-v0.3.0-beta.5"        # <- the tag you chose
curl -fsSL https://xlaunch.work/install.sh | sh       # same script, pinned version
unset XLAUNCH_VERSION
xlaunch --version                                     # expect: 0.3.0-beta.5
```

## 2b. Rollback the desktop app (macOS)

```bash
# download the older dmg + its signature
cd ~/Downloads
BASE="https://github.com/Northlatch-Labs-LLC/xlaunch-agent-releases/releases/download/xlaunch-v0.3.0-beta.5"
curl -fLO "$BASE/Xlaunch-0.3.0-beta.5-mac-arm64.dmg"          # or -mac-x64.dmg on Intel
curl -fLO "$BASE/Xlaunch-0.3.0-beta.5-mac-arm64.dmg.minisig"
minisign -V -p ~/.xlaunch.pub -m Xlaunch-0.3.0-beta.5-mac-arm64.dmg   # MUST say "comment: ...signature..."
# install: open the dmg, drag to Applications, REPLACE when asked
```

First-open note: the app is ad-hoc signed (free). If you downloaded it with a BROWSER (not curl),
macOS may show a one-time warning — right-click → Open once. Installed via install.sh, no warning.

## 3. Verify what you got

```bash
xlaunch --version
# macOS app: codesign -dv /Applications/Xlaunch.app 2>&1 | head -3   (Identifier=Xlaunch)
```

## 4. Session data is preserved

Rolling back does NOT touch `~/.xlaunch/` (memory, keys, missions). Only the program changes.
Downgrading the harness does not downgrade your workspace data.

## 5. When NOT to roll back

If the new version broke something, ALSO file it (gh issue on the private repo, or note to the
operator). Rollback buys stability; the bug still needs a real fix in the next release.

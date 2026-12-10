cask "xlaunch" do
  version "0.3.0-beta.6"
  sha256 arm:   "d692f4a868f1d1b7c89ba7b7977bc54558d1f41a7c546bb0638943fe59a5c98a",
         intel: "510c37444dc390896d2cf9889f051f3df6c4cf4d51957caa2e6a21b34c667ec0"

  url "https://github.com/Northlatch-Labs-LLC/xlaunch-agent-releases/releases/download/xlaunch-v0.3.0-beta.6/xlaunch-cli-#{Hardware::CPU.intel? ? "macos-x64" : "macos-arm64"}"
  name "Xlaunch"
  desc "Agent harness CLI: sessions, skills, subagents, workflows"
  homepage "https://xlaunch.work"

  livecheck do
    url :url
    strategy :github_latest do |json|
      json["tag_name"].sub(%r{^xlaunch-v}, "")
    end
  end

  binary "#{staged_path}/xlaunch-cli-#{Hardware::CPU.intel? ? "macos-x64" : "macos-arm64"}", target: "xlaunch"

  zap trash: "~/.xlaunch"
end

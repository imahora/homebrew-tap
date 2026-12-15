cask "imahora-screensaver" do
  version "1.0.0"
  sha256 "f262769dafff4154a0251b32a2ce0244e2ce563d2474f719d1c95bb464103a13"

  url "https://github.com/imahora/homebrew-tap/releases/download/v#{version}/imahora-screensaver.zip"
  name "imahora"
  desc "Screen saver with the exact time over the live sky"
  homepage "https://imahora.com/screensaver/"

  depends_on :macos

  screen_saver "imahora.saver"

  zap trash: "~/Library/Containers/com.apple.ScreenSaver.Engine.legacyScreenSaver/Data/Library/Preferences/ByHost/com.imahora.screensaver.*"

  caveats <<~EOS
    Choose imahora in System Settings > Wallpaper > Screen Saver...,
    at the bottom under Other (before macOS 26: System Settings > Screen Saver).
  EOS
end

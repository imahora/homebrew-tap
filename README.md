# imahora screen saver and wallpaper

A macOS screen saver (and a Windows wallpaper for Lively) that shows [imahora](https://imahora.com): the exact time over the live sky of the place where you are, with the sun, the moon, the stars and the weather where they really are.

Free, no account, no ads.

## Install on macOS

Download [imahora-screensaver.zip](https://github.com/imahora/homebrew-tap/releases/latest/download/imahora-screensaver.zip), open it and double-click `imahora.saver`. macOS asks whether to install it for you only or for all users; System Settings opens.

Then choose **imahora**: **System Settings > Wallpaper**, click **Screen Saver…**, at the bottom of the list under **Other**. (Before macOS 26: **System Settings > Screen Saver**.) If it is not there, quit and reopen System Settings.

The screen saver is signed with an Apple Developer ID and notarized by Apple.

With [Homebrew](https://brew.sh):

```bash
brew install --cask imahora/tap/imahora-screensaver
```

## Options

System Settings > Wallpaper > Screen Saver… > imahora > **Options…**

- **Place**: empty shows the sky where you are (approximate, from your internet connection). To show another place, choose it on imahora.com and paste the address from your browser. City pages such as `https://imahora.com/italy/rome/` work too.
- **Clock**: automatic (as your Mac), 24-hour or 12-hour.

On macOS 26, if the Options button does nothing, close and reopen System Settings (a macOS bug).

## Uninstall

```bash
brew uninstall --cask imahora-screensaver
```

Or right-click imahora in the screen savers and choose Delete.

## Windows: Lively Wallpaper

The same sky as a desktop wallpaper for [Lively Wallpaper](https://github.com/lively-community/lively) (free):

1. Download [imahora-lively.zip](https://github.com/imahora/homebrew-tap/releases/latest/download/imahora-lively.zip).
2. Drag the zip onto the Lively window (or **Add Wallpaper** > choose the file) and set it.
3. Right-click it in the Lively library and choose **Customise**: the same **Place** and **Clock** options as the screen saver.

The package is in [lively/](lively/).

## Privacy

The screen saver and the wallpaper open https://imahora.com and nothing else. imahora counts visits anonymously, without cookies; details at https://imahora.com/privacy/.

## Build from source

Needs only the Xcode Command Line Tools (`xcode-select --install`):

```bash
screensaver/build.sh
```

It builds `imahora.saver` for Apple silicon and Intel, signs it ad hoc and makes the zip. A release build is signed with a Developer ID and notarized: `IMH_SIGN="Developer ID Application" screensaver/build.sh` (see the top of the script).

## License

Apache License 2.0. Based on [WebViewScreenSaver](https://github.com/liquidx/webviewscreensaver) by Alastair Tse and contributors; changes listed in [NOTICE](NOTICE).

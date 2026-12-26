# Kid Lock

A tiny macOS menu bar app that locks the keyboard, so small hands can't type, close windows or change the volume on your Mac. The trackpad and mouse keep working.

## Features

- Lock or unlock with one click on the menu bar icon, or with **⌃⌥⌘L** (Control + Option + Command + L)
- Blocks typing, keyboard shortcuts such as ⌘Q, and media, volume and brightness keys
- Keyboard brightness slider in the right-click menu
- Shows a floating "Keyboard locked" box with an **Unlock** button
- Optional **Start at Login**
- No network access, and nothing you type is stored

## Requirements

- macOS 13 or later
- Swift compiler, from the Xcode Command Line Tools (`xcode-select --install`)

## Install

```bash
git clone https://github.com/jayasuryaobbu/KidLock.git
cd KidLock
sh build.sh
open ~/Applications/KidLock.app
```

`build.sh` runs the tests, builds the app and installs it in `~/Applications`, replacing any earlier copy.

The first time, allow the app to block keys: open **System Settings → Privacy & Security → Accessibility** and turn on **KidLock**.

## Usage

| To | Do this |
| --- | --- |
| Lock or unlock | Click the menu bar icon, or press ⌃⌥⌘L |
| Change keyboard brightness | Right-click the icon and drag the slider |
| Unlock with the mouse | Click **Unlock** in the floating box |
| Start automatically | Right-click the icon → **Start at Login** |
| Quit | Right-click the icon → **Quit Kid Lock** |

## Limitations

- The **power / Touch ID button** can't be blocked.
- While a **password field** is active, macOS hides keystrokes from other apps, so keys can get through. The floating box warns you when this happens.
- The brightness slider uses a private macOS framework (CoreBrightness), so a macOS update could break it. macOS may also change the brightness by itself.
- The app is signed only for local use. After rebuilding, you may need to remove it from the Accessibility list and add it again.

## How it works

Kid Lock installs a [Quartz event tap](https://developer.apple.com/documentation/coregraphics/cgevent) that receives keyboard events before other apps do, and discards them while locked. Key releases are let through so that no key stays stuck down.

| File | Purpose |
| --- | --- |
| `main.swift` | Menu bar item, floating box and event tap |
| `StatusIcon.swift` | Keyboard icon with a closed or open lock |
| `KeyFilter.swift` | Rules for which events are blocked |
| `tests/main.swift` | Tests for those rules |
| `KeyboardBacklight.swift` | Reads and sets keyboard brightness |
| `BlueSliderCell.swift` | Blue fill for the brightness slider |
| `build.sh` | Test, build and install |

## Uninstall

Turn off **Start at Login** if you enabled it, quit the app, move `~/Applications/KidLock.app` to the Trash, and remove it from the Accessibility list.

## License

[MIT](LICENSE)

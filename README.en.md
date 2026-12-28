# Memory-Cleaner （滚）

<p align="center"><a href="README.md">简体中文</a> | <strong>English</strong></p>


One tap, no UI. Tap the **滚** icon and it immediately terminates
background user-app processes, shows a notification with the result,
and exits back to the home screen. Built for
[TrollStore](https://github.com/opa334/TrollStore) on iOS 16.

## How it works

- On launch (black launch screen, no interface) it enumerates installed
  user apps and running processes, matches processes to app bundles,
  and terminates them via an embedded root helper
  (`com.apple.private.persona-mgmt`).
- Itself, TrollStore apps, and system processes are never touched.
- A local notification reports how many apps were cleaned and roughly
  how much memory was freed. Allow notifications on first launch;
  without permission it cleans silently.

Note: iOS keeps suspended apps in memory as cache and reclaims it
automatically under pressure. Killing background apps frees memory
immediately but can make the next launch of those apps slower.

## Install

Download `Gun.ipa` from the latest
[Release](https://github.com/Jiong-Vip/Memory-Cleaner/releases) and
install it with TrollStore. A normal sideload will not grant the
required entitlements.

## Disclaimer

- This project is **not affiliated with, endorsed by, or sponsored by
  Apple Inc.** Apple, iOS, and iPhone are trademarks of Apple Inc.
- This software uses private APIs and elevated entitlements, provided
  for personal, educational, and research use only.
- Terminating other apps can lose unsaved state in those apps.
  **Use at your own risk.** The author is not responsible for any
  damage to your device, data, or TrollStore installation.

## License

[MITNC-1.1](LICENSE) (MIT + No Capture). Source-available, not OSI
open source.

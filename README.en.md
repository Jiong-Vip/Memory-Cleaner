# Memory-Cleaner （滚）

<p align="center"><a href="README.md">简体中文</a> | <strong>English</strong></p>


One tap to clean. Tap the **滚** icon and a full-screen image shows
the progress while all background app processes are terminated; the
result is shown in-app, then it exits back to the home screen. Built for
[TrollStore](https://github.com/opa334/TrollStore) on iOS 16.

## How it works

- On launch it enumerates all installed apps and running processes,
  matches processes to app bundles, sends SIGTERM, then rechecks and
  SIGKILLs survivors.
- Scope: user, sideloaded, TrollStore, and Apple apps. Itself,
  TrollStore itself, and system processes are never touched.
- The result (apps, processes, approx. memory freed) is shown in-app
  for about 1.2 seconds, then it exits. No notification.

Note: iOS keeps suspended apps in memory as cache and reclaims it
automatically under pressure. Killing background apps frees memory
immediately but can make the next launch of those apps slower.

## Install

Download `Gun.ipa` from the latest
[Release](https://github.com/Jiong-Vip/TrollStore-Memory-Cleaner/releases) and
install it with TrollStore. A normal sideload will not grant the
required entitlements.

## Contact

Questions and feedback via the Telegram two-way bot: [@Drzo_Talk_Bot](https://t.me/Drzo_Talk_Bot)
(Messages are forwarded to me personally; never send passwords, tokens, or other secrets. Replies are best-effort.)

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

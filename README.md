# GTA V Legacy on Whisky: free-roam configuration

Portable configuration for running a licensed copy of **GTA V Legacy** in
single-player Story Mode through Whisky on Apple Silicon macOS.

It uses Wine MSync and DXMT, disables BattlEye, starts the Rockstar Launcher,
and loads the standalone `SkipIntro.asi` mod through the Script Hook V ASI
loader. The completed-story save used during verification is intentionally not
included.

## Included

- `play-gtav.sh` and `GTA V Free Roam.command`: launchers with no machine-specific paths.
- `commandline.txt`: GTA startup options.
- `dxmt.conf`: DXMT compatibility settings.
- `config/settings-low-latency.xml`: fullscreen, VSync-off graphics profile.

## Not included

This repository does **not** contain GTA V files, Rockstar credentials, saves,
Whisky bottle data, hardware identifiers, or compiled mod binaries.

For the intro-skip mod, get `SkipIntro.asi` from the
[upstream project](https://github.com/grasmanek94/SkipIntro), verify its
checksum, and place it beside `GTA5.exe`. The build used for verification had
SHA-256 `7758dd338f06ab5037f0667d335f0bc101c51347d29485d11e3b138912c866cf`.

## Setup

1. Install Whisky and create a Windows 10 bottle. Install Rockstar Games Launcher and your own licensed GTA V Legacy copy.
2. Copy `env.example` to `.env`, then set the three required paths.
3. Place `commandline.txt` and `dxmt.conf` in your GTA V game folder. Add `dinput8.dll` from [Script Hook V](http://www.dev-c.com/gtav/scripthookv/) and `SkipIntro.asi` beside `GTA5.exe`.
4. Copy `config/settings-low-latency.xml` to `Documents/Rockstar Games/GTA V/settings.xml` inside the bottle.
5. Load `.env` in your shell and run `./play-gtav.sh`, or configure the variables in your preferred launcher before opening `GTA V Free Roam.command`.

The configuration is for Story Mode only. Do not use mod files in GTA Online.

## Notes

`SkipIntro.asi` was verified as loading through `asiloader.log` and reaching Story Mode free roam. Script Hook V trainers such as Menyoo and Native Trainer were not included because they stall in this Whisky Wine runtime. OpenIV’s archive editor and `OpenIV.asi` also do not load successfully in this Whisky Wine runtime, so archive-replacement mods are not part of this verified setup.

For lowest input latency, use fullscreen and the supplied VSync-off settings.

# GTA V Legacy on Whisky with Story Mode mods

Portable configuration for running a licensed copy of **GTA V Legacy** in
single-player Story Mode through Whisky on Apple Silicon macOS.

It uses Wine MSync and DXMT, disables BattlEye, starts the Rockstar Launcher,
and loads the standalone `SkipIntro.asi` mod through the Script Hook V ASI
loader. The completed-story save used during verification is intentionally not
included.

**Before you start:** [what works on Apple Silicon](docs/apple-silicon-status.md)
compares the current apps and graphics layers, and says which claims are verified.

## Included

- `install-config.sh`: copies the config files into place, with a dry run and backups.
- `check-setup.sh`: checks the setup without starting Wine.
- `play-gtav.sh` and `GTA V Free Roam.command`: launchers with no machine-specific paths.
- `commandline.txt`: GTA startup options.
- `dxmt.conf`: DXMT compatibility settings.
- `config/settings-low-latency.xml`: fullscreen, VSync-off graphics profile.
- `fiber-fix/`: source for the Script Hook V compatibility fix used here.
- `tests/`: automatic checks for the scripts and the fiber fix.

## Not included

This repository does **not** contain GTA V files, Rockstar credentials, saves,
Whisky bottle data, hardware identifiers, or compiled mod binaries.

For the intro-skip mod, get `SkipIntro.asi` from the
[upstream project](https://github.com/grasmanek94/SkipIntro), verify its
checksum, and place it beside `GTA5.exe`. The build used for verification had
SHA-256 `7758dd338f06ab5037f0667d335f0bc101c51347d29485d11e3b138912c866cf`.

## Setup

1. Install Whisky and create a Windows 10 bottle. Install Rockstar Games Launcher and your own licensed GTA V Legacy copy.
2. Copy `env.example` to `.env`, then set the paths. The scripts read `.env` themselves, and values you have already exported win.
3. Run `./install-config.sh --dry-run`, then `./install-config.sh`. It copies `commandline.txt` and `dxmt.conf` into the game folder and `config/settings-low-latency.xml` to `Documents/Rockstar Games/GTA V/settings.xml` inside the bottle.
4. For mods, add `dinput8.dll` from [Script Hook V](http://www.dev-c.com/gtav/scripthookv/) and `SkipIntro.asi` beside `GTA5.exe`.
5. Run `./check-setup.sh`. It checks the paths and files without starting Wine.
6. Run `./play-gtav.sh` or open `GTA V Free Roam.command`. Both run the same check first and stop if something required is missing.

The installer never overwrites a file that differs unless you pass `--force`, which saves a `.bak-<time>` copy first. It refuses to write through symlinks. If your bottle links Documents to your Mac's own folder, use `--skip-settings` and copy the settings file yourself. If the bottle has several Windows users, choose one with `--profile NAME`. It does not install GTA V, mods or any binaries.

The settings file came from an M1 Max and uses 960×600 at 47 Hz. Change the resolution and refresh rate in the game to suit your display.

For trainers, also install the original `ScriptHookV.dll` from the supported build below. With a MinGW-w64 cross-compiler available, run `sh fiber-fix/build.sh` and copy the resulting `000_WhiskyFiberFix.asi` beside `GTA5.exe`. Add `NativeTrainer.asi` from the Script Hook V download (F4 opens it), or the Legacy version of [GigarazorLp Story Menu](https://www.gta5-mods.com/scripts/gigarazorlp-mod-trainer-enhanced-for-gtav) (F5 or Insert). Keep one trainer installed while checking the setup.

`WhiskyFiberFix.log` should say `ACTIVE`. The companion checks the original DLL's full checksum before changing one instruction in memory. It leaves the DLL on disk untouched; remove the companion to undo the fix. An unsupported build is refused and needs a new compatibility check. Do not apply the old diagnostic NOP patch as well.

Giga also needs Microsoft's `d3dx11_43.dll`: Wine's built-in version aborts when the menu loads its first image. Install `cabextract`, then run `GTA_V_GAME_DIR="/path/to/your/game" sh install-menu-directx.sh`; this script does not read `.env`. This extracts the x64 library from the [Microsoft June 2010 DirectX runtime](https://www.microsoft.com/en-us/download/details.aspx?id=8109). The launcher selects it with `d3dx11_43=n,b`. No Microsoft binaries are included here.

The configuration is for Story Mode only. Do not use mod files in GTA Online.

## Notes

Native Trainer opened and teleported the player inside Story Mode. Giga's full menu subsequently opened with the permanent companion fix and Microsoft's image-loader library. The apparent loading stall was a crash when Script Hook V read the main fiber pointer directly from `gs:0x20`. On this macOS Wine build, that offset contains unrelated macOS thread data. Reading the Windows TEB through `gs:0x30`, then its fiber field at `+0x20`, avoids that problem. The first successful test preserved the pointer returned by `ConvertThreadToFiber` instead.

This was tested with GTA V Legacy 1.0.3889.0 and Script Hook V's July 15, 2026 build, SHA-256 `126be57ca9dca00e471f9de611766009c900aad88f89ae6c2926ec62e5aaeb4f`. Other builds need their own verification.

OpenIV’s archive editor and `OpenIV.asi` did not load successfully in this Whisky Wine runtime, so archive-replacement mods are not part of this verified setup.

For lowest input latency, use fullscreen and the supplied VSync-off settings.

Giga's controller bindings are **hold LB + D-pad Right** to open or close, **D-pad** to navigate, **A** to select, and **B** to go back. Closing the menu returns to gameplay. The Xbox Bluetooth controller is detected as XInput player 1, and gameplay was confirmed working by the user after the launcher changes below.

The launcher enables background controller events and selects SDL's Xbox HIDAPI backend with `SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS=1`, `SDL_JOYSTICK_MFI=0`, `SDL_JOYSTICK_HIDAPI=1`, and `SDL_JOYSTICK_HIDAPI_XBOX=1`. Restart the bottle after changing these so Wine's controller service inherits them. This combination was verified; the individual variables were not tested separately.

The native HID experiment was removed because it mapped the right stick and triggers incorrectly. If you applied that experiment, remove its `EnableHidraw` value under `HKLM\System\CurrentControlSet\Services\winebus` before restarting. A fresh setup does not need that registry change.

Use Giga's Settings → Profile → Save All Settings to persist the mod options. It writes `GigarazorSettings.dat` and `ExtrasSettings.dat` under `%LOCALAPPDATA%\BroMenu`. Keep these and GTA's profile settings in a local backup; they are not included in this public repository.

## Tests

`bash tests/run.sh` tests the scripts against temporary folders with a stand-in for Wine. `bash tests/fiber-fix-wine.sh` builds the fiber fix and runs it under real Wine; it needs MinGW-w64 and Wine. Neither starts GTA V, so a pass says nothing about whether the game runs.

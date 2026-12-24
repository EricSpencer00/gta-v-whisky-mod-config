# GTA V on Apple Silicon: what works (24 December 2026)

This page says what is known, who found it, and how sure it is. No game was run
to write it: the work was done on a Linux machine without a Mac.

| Label | Meaning |
|---|---|
| **Verified on a Mac** | The repository owner saw it work on their own M1 Max (August–September 2026). Not repeated for this page. |
| **Checked in source** | Read from the project's code or its released binaries for this page. |
| **Reported** | Someone else says it works or fails. Not reproduced here. |
| **Unknown** | No good evidence found. |

## Short answer

- **GTA V Legacy, Story Mode:** possible, using DXMT for graphics and
  `-nobattleye`. It is verified with this repository's setup. Reports from other
  people are mixed.
- **GTA V Enhanced, Story Mode:** needs Direct3D 12, so it needs D3DMetal, not
  DXMT. Current reports of success depend on extra unofficial DLLs. This
  repository does not support it.
- **GTA Online:** does not work, because BattlEye does not run under Wine.
- **If you want the least work:** try CrossOver. A search summary of CodeWeavers'
  page gave a "Runs Great" Mac rating, last tested with 26.3.0. The page itself
  could not be opened for this review, so check it first.

## Which app to use

| Option | State | GTA V evidence |
|---|---|---|
| [Whisky-App/Whisky](https://github.com/Whisky-App/Whisky) | Archived May 2025. Based on CrossOver 22.1.1. | This repository's default runtime path points at its folder. |
| [EricSpencer00/Whisky](https://github.com/EricSpencer00/Whisky) | Wine 11.0 from CrossOver 26.3.0, MoltenVK 1.4.2, DXVK 2.7.1, own DXMT build. | Legacy boots and renders. In August, Story Mode loading [was still unresolved there](https://github.com/EricSpencer00/Whisky/blob/main/docs/gtav-launch-triage.md); this repository recorded it working on 6 September. |
| [frankea/Whisky](https://github.com/frankea/Whisky) | Active. App 3.10.6, stable engine 4.8.11 (Wine 11.19, DXMT 0.80), needs macOS 15. | Mixed, see below. |
| [Highball](https://github.com/gauthierpiarrette/highball) | Active. CrossOver 26.3 based engine. | One 16-minute "playable, minor issues" report on an M4 Pro with DXMT. The maintainer assumed it was Legacy. |
| [Sikarugir](https://github.com/Sikarugir-App/Sikarugir) | Wrapper tool with DXMT and D3DMetal switches, needs macOS 14.6. | None found. |
| CrossOver | Commercial. 26.3.0 is dated 21 July 2026. | See the short answer. |

The archived app is the weakest base for a new setup. This repository's mod
results were recorded on the owner's own runtime, whose DXMT version was not
written down, so moving to another app means
checking again.

## Which graphics layer to use

The Rockstar launcher and the game have different needs.

| Layer | Launcher | Legacy (Direct3D 11) | Enhanced (Direct3D 12) |
|---|---|---|---|
| DXMT | Reported working in some builds, crashing in others | **Verified on a Mac** | Not possible: Direct3D 12 is not in DXMT releases |
| D3DMetal (Apple) | Reported failing: it lacks the Direct3D 10.1 device the launcher draws with | Little evidence found | Reported working with extra DLLs |
| DXVK + MoltenVK | Reported failing | No clear result: on frankea/Whisky, turning it on stopped the launcher first | Not applicable |

If the launcher fails while the game's layer is right, set the launcher's layer
separately. [frankea/Whisky #389](https://github.com/frankea/Whisky/pull/389)
describes the registry values it uses to give `Launcher.exe` Wine's own
Direct3D with the OpenGL renderer. The maintainer saw the launcher sign in and
open its main window that way, but did not test GTA V. Those values are not
applied by this repository.

### DXMT versions

- **0.41** fixed fog and **0.51** fixed tessellation in GTA V Legacy, according to
  the [release notes](https://github.com/3Shain/dxmt/releases). Avoid older builds.
- **0.81** (8 December 2026) is the newest release. No GTA V entry appears in the
  notes for 0.70 to 0.81.
- The [DXMT wiki](https://github.com/3Shain/dxmt/wiki/Device-System-Runtime-Specifications)
  asks for macOS 14 at least and recommends macOS 15.

## This repository's settings, checked

| Setting | Finding | Label |
|---|---|---|
| `d3d11.ignoreMapFlagNoWait` | Supported since DXMT 0.30. | Checked in source |
| `d3d11.maxFeatureLevel` | **Only in DXMT 0.81 or newer**, and in the EricSpencer00/dxmt fork. The 0.74 and 0.80 releases do not contain the option and ignore it silently. | Checked in source and in the 0.74 and 0.80 DLLs |
| `DXMT_UNSUPPORTED_MTLAYER` | Did something only in DXMT 0.40 to 0.51, where it exposed `ID3D11Multithread`. Since 0.60 that is always on and the variable is ignored. Kept for old runtimes. | Checked in source |
| `DXMT_CONFIG_FILE` | Read by current DXMT. | Checked in source |
| The four `SDL_JOYSTICK_*` variables | All are real SDL 2 hint names. The set was verified together with an Xbox controller; no variable was tested alone. | Checked in source; verified on a Mac |
| `WINEMSYNC=1` | Part of the working setup. In the August tests it did not fix the Story Mode hang by itself. | Verified on a Mac, as part of the set |
| `MVK_CONFIG_LOG_LEVEL=0` | Only makes MoltenVK quieter. DXMT does not use MoltenVK. | Checked in source |
| `-nobattleye` | Used by this setup and by reporters elsewhere. | Verified on a Mac |
| `settings-low-latency.xml` | Written on an M1 Max: 960×600 at 47 Hz, lowest quality. Set your own resolution and refresh rate in the game. | Verified on that Mac only |

`check-setup.sh` looks inside your installed DXMT and warns about any option in
`dxmt.conf` that it does not know.

## Known problems

**Stuck at "Entering Story Mode".** There is more than one cause:

- With Script Hook V installed, a wrong fiber pointer stalls loading. The
  [fiber fix](../fiber-fix/INSTALL.md) solved this. Verified on a Mac.
- Without mods, the August tests on the Whisky fork hung with audio on and off,
  on external and internal disks, and with `WINEMSYNC=1`. No single fix was
  recorded.
- [A 2023 Heroic report](https://github.com/Heroic-Games-Launcher/HeroicGamesLauncher/issues/2618)
  was solved by turning on esync and accepting the macOS microphone prompt. It is
  worth checking System Settings → Privacy & Security → Microphone. Not tested
  here.

**Freeze or crash in the intro.** On frankea/Whisky, one person reported Legacy
"now working" on an M4 with 3.10.2, and another still had crashes and freezes on
19 December. That [issue is open](https://github.com/frankea/Whisky/issues/382).

**"NVIDIA" fix.** Disabling `nvapi64` or pretending to be an AMD card is
sometimes suggested. The Whisky fork first recorded it as a fix, then retracted
it: 3 of 3 later runs still crashed. It is not used here.

**Starting `GTA5.exe` directly.** The game stops itself after about 72 seconds.
Start it through the Rockstar launcher, as `play-gtav.sh` does.

**Enhanced.** [frankea/Whisky #408](https://github.com/frankea/Whisky/issues/408)
reports Story Mode playable on an M2 Max with D3DMetal 2.1 and three
user-written DLLs. About 1 start in 10 still closed after roughly 83 seconds.

## What is changing

- **Rosetta 2.** All of these runtimes are Intel programs. Apple says Rosetta is
  [available through macOS 27](https://developer.apple.com/documentation/apple-silicon/about-the-rosetta-translation-environment),
  and after that it will keep "a subset of Rosetta functionality aimed at
  supporting older unmaintained gaming titles, that rely on Intel-based
  frameworks". Whether Wine will be covered is **unknown**. Do not update to
  macOS 28 before checking.
- **MoltenVK.** Khronos [deprecated it in October 2026](https://github.com/KhronosGroup/MoltenVK/blob/main/README.md)
  and recommends KosmicKrisp on Apple Silicon. The community still maintains
  MoltenVK. Legacy on DXMT does not depend on either.
- **Game Porting Toolkit 4.** Apple now
  [promotes it](https://developer.apple.com/games/game-porting-toolkit/) with
  Metal 4 support in the evaluation environment. No GTA V Legacy result was found.

## State of the forks

Compared with upstream on 24 December 2026:

| Fork | State | Suggested next step |
|---|---|---|
| EricSpencer00/dxmt | 12 commits of its own, 261 behind. Upstream has since added its own `SwapDeviceContextState` and DXGI surface support. A trial merge conflicts in `d3d11_context_impl.cpp` and `d3d11_resource.hpp`. | Rebase on 0.81. Drop the overlapping commits and keep the ones that draw into another process's window, which the Rockstar launcher needs. |
| EricSpencer00/Whisky | Newest commit 13 September. | Rebuild the bundle with the rebased DXMT, then retest Legacy. |
| EricSpencer00/MoltenVK | No changes of its own, 36 behind. | Nothing to maintain. The Whisky bundle can keep using release 1.4.2. |

DXMT's `AGENTS.md` says AI must not be used to write code contributed to that
project. Do not send AI-written patches there.

## Please test on a Mac

These need real hardware, in this order:

1. Run `./check-setup.sh` and note the DXMT warnings.
2. Start vanilla Legacy without mods and enter Story Mode. Record the Mac, macOS
   version, app version and DXMT version.
3. If the check says `d3d11.maxFeatureLevel` is ignored, repeat with DXMT 0.81.
   The game will then see feature level 11_0 instead of 11_1, which may change
   its behaviour.
4. Add Script Hook V and the fiber fix, and check that the log says `ACTIVE`.
5. Remove one `SDL_JOYSTICK_*` variable at a time to find out which are needed.

## Sources that could not be read

The network used for this review blocked codeweavers.com, support.apple.com,
khronos.org and macstories.net. Statements about CrossOver come from search
summaries only.

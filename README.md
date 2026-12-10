# Rogue Trader on a Steam Machine in 4K

This project lets you play Warhammer 40,000: Rogue Trader at 3840x2160 on a Steam Machine.
The game renders at a lower resolution. FSR 3.1 makes the 3840x2160 image.
The FSR rows in the graphics menu of the game control the upscaler.

With the recommended settings (the Ultra preset with Medium reflections, FSR 3.1 Balanced, vertical sync on
every second frame), the game runs at a stable 30 fps. In the heaviest scenes that we tested,
the GPU needs 27.3 ms of the 33.3 ms of each frame.
Measured on a Steam Machine (AMD RDNA3, 8 GB), SteamOS, Proton. For the details, see [docs/settings.md](docs/settings.md).

## How it works

```
Rogue Trader (Direct3D 11, Proton, DXVK)
  -> EnhancedGraphics mod: renders at the FSR mode resolution and gives color, depth, motion vectors and jitter
     to the DLSS API
     -> OptiScaler (dxgi.dll): catches the DLSS calls and runs FSR 3.1 for Direct3D 11
        -> 3840x2160 frame
```

The mod uses the DLSS API of NVIDIA, but no NVIDIA GPU is necessary.
OptiScaler replaces DLSS with FSR 3.1. The NVIDIA files have these functions:

- The build uses the headers and libraries of the NVIDIA DLSS SDK. They define the API.
- The game folder must have the NVIDIA DLSS runtime as `nvngx.dll`. Without this file, the NGX start fails before
  OptiScaler can catch it. The DLSS code in this file does not run on AMD GPUs.

## Contents

| Folder | Contents |
|---|---|
| `mod/` | The pinned upstream version of the EnhancedGraphics mod and one patch with all our changes. |
| `install/` | Scripts for the Steam Machine: install and remove the mod, OptiScaler and the NVIDIA runtime. |
| `tools/` | Scripts for a computer: get the mod source, build the C# part, make the patch. |
| `docs/` | Settings, fixes and test procedures. |

This repository does not contain binary files or code from other projects.
The scripts download each dependency from its official source and check its SHA-256.

## Install

Before you start:

1. Install Rogue Trader in Steam.
2. Start the game one time, then close it. The game makes its data folder.

On the Steam Machine:

1. Get a release package, or make one (see [Build](#build)). Extract it.
2. Close the game.
3. Run `install/install.sh`. It also writes the recommended graphics settings of the game.
4. In Steam, open Rogue Trader > Properties > General > Launch Options. Type:
   `WINEDLLOVERRIDES="dxgi=n,b" %command%`
5. Start the game.

To remove all changes, close the game and run `install/uninstall.sh`. It also puts back your graphics settings.

For the recommended game and Steam settings and the measurements, see [docs/settings.md](docs/settings.md).

## Build

The mod has two parts:

- The native part (C++, `EnhancedGraphics_Native.dll`). GitHub Actions builds it with MSVC on each push.
  The DLL is in the `EnhancedGraphics_Native` artifact of the `build` workflow.
- The C# part (`EnhancedGraphics.dll`). It needs the assemblies of the game, thus you build it on your computer.

To build the C# part:

1. Install the .NET SDK 8 or later.
2. Copy the game folder (or only `WH40KRT_Data/Managed/`) and the `UnityModManager` folder of the game data to your computer.
3. Run these commands:

   ```bash
   tools/mod-checkout.sh
   tools/build-managed.sh <game folder> <UnityModManager folder>
   ```

The output is in `out/EnhancedGraphics/`.

To make the release package, run `tools/package.sh <path to EnhancedGraphics_Native.dll>`.
The output is `out/rogue-trader-steam-machine.tar.gz`.

To change the mod:

1. Run `tools/mod-checkout.sh`. The upstream source with the patch goes into `mod/work/`.
2. Change the files in `mod/work/`.
3. Run `tools/mod-export.sh`. The script writes all changes into `mod/patches/enhancedgraphics.patch`.

## Fixes in the mod

See [docs/fixes.md](docs/fixes.md).

## License

The files in this repository have the MIT license. See [LICENSE](LICENSE).

The upstream EnhancedGraphics mod has no license. This repository does not contain its source code.
`tools/mod-checkout.sh` downloads the source from the upstream repository.
The release package has a build of the upstream mod with the patch of this repository.
OptiScaler has the GPL-3.0 license. The NVIDIA DLSS SDK and runtime have the NVIDIA RTX SDK license.
The install script downloads these files from their official sources.

Warhammer 40,000: Rogue Trader is a product of Owlcat Games. This project has no relation to Owlcat Games,
Games Workshop, NVIDIA, AMD or the OptiScaler team.

# Rogue Trader on a Steam Machine in 4K

This project lets you play Warhammer 40,000: Rogue Trader at 3840x2160 on a Steam Machine.
The game renders at a lower resolution. FSR 3.1 makes the 3840x2160 image.
The FSR rows in the graphics menu of the game control the upscaler.

With the Steam Machine preset of the mod (the Ultra preset with Medium reflections, FSR 3.1 Balanced, vertical
sync on every second frame), the game runs at a stable 30 fps. In the heaviest scenes that we tested,
the GPU needs 27.3 ms of the 33.3 ms of each frame.
Measured on a Steam Machine (AMD RDNA3, 8 GB), SteamOS, Proton. For the details, see [docs/settings.md](docs/settings.md).

## Why 4K

This project is for a 4K TV. At 3840x2160, the GPU is too slow to render the full image at 30 fps:
in combat, each frame needs 50.9 ms, but 30 fps gives only 33.3 ms. Thus an upscaler is necessary.

At 1920x1080, you do not need this project. FSR 3.1 Performance renders at 1920x1080 and also makes
the 3840x2160 image, and it needs only 22.7 ms in combat.

## How it works

```
Rogue Trader (Direct3D 11, Proton, DXVK)
  -> EnhancedGraphics mod: renders at the FSR mode resolution and gives color, depth, motion vectors, jitter
     and a cloth mask to the DLSS API
     -> OptiScaler (dxgi.dll): catches the DLSS calls and runs FSR 3.1 for Direct3D 11
        -> 3840x2160 frame
```

The mod uses the DLSS API of NVIDIA. On AMD GPUs, OptiScaler catches these calls and runs FSR 3.1.
The NVIDIA files have these functions:

- The build uses the headers and libraries of the NVIDIA DLSS SDK. They define the API.
- The game folder must have the NVIDIA DLSS runtime as `nvngx.dll`. Without this file, the NGX start fails before
  OptiScaler can catch it. The DLSS code in this file does not run on AMD GPUs.

## Contents

| Folder | Contents |
|---|---|
| `mod/` | The pinned upstream version of the EnhancedGraphics mod and one patch with all our changes. |
| `install/` | Scripts for the Steam Machine: install and remove the mod, OptiScaler and the NVIDIA runtime. |
| `tools/` | Scripts for a computer: get the mod source, build the C# part, make the patch and the release package. |
| `docs/` | Settings, measurements and fixes. |

This repository does not contain binary files. The patch contains parts of the source of the upstream mod
(see [License](#license)).
The install script downloads OptiScaler and the NVIDIA runtime from their official sources and checks their SHA-256.
The build scripts get the upstream mod and the NVIDIA DLSS SDK at pinned git commits.

## Install

Before you start:

1. Install Rogue Trader in Steam.
2. Start the game one time, then close it. The game makes its data folder.

On the Steam Machine:

1. Download `rogue-trader-steam-machine-4k.tar.gz` from
   [Releases](https://github.com/romankurakin/rogue-trader-steam-machine-4k/releases), or make the package
   (see [Build](#build)). Extract it.
2. Close the game.
3. Run `install/install.sh`. It also selects the graphics quality "Steam Machine", the preset of the mod with
   the recommended settings.
4. Start the game.

Keep the extracted folder. You need its `install/uninstall.sh` to remove the mod or to install a new version.

You do not need a launch option in Steam. Proton uses the dxgi.dll of DXVK and sets dxgi to native. Wine loads
a native DLL from the game folder first, thus the game loads the dxgi.dll of OptiScaler.

To remove all changes, close the game and run `install/uninstall.sh`. It also puts back your graphics settings.
The download cache (`~/.cache/rogue-trader-steam-machine-4k`) stays. You can remove it.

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
The output is `out/rogue-trader-steam-machine-4k.tar.gz`.

To change the mod:

1. Run `tools/mod-checkout.sh`. The upstream source with the patch goes into `mod/work/`.
2. Change the files in `mod/work/`.
3. Run `tools/mod-export.sh`. The script writes all changes into `mod/patches/enhancedgraphics.patch`.

## Fixes in the mod

See [docs/fixes.md](docs/fixes.md).

## License

Our own files have the MIT license (see [LICENSE](LICENSE)): the scripts in `install/` and `tools/`,
the CI workflow and the documents.

The EnhancedGraphics mod is the work of other authors:

- The original mod: Seamato (cstamford on GitHub).
  [GitHub](https://github.com/cstamford/RogueTrader_DLSS),
  [Nexus Mods](https://www.nexusmods.com/warhammer40kroguetrader/mods/184).
- The continuation that this project uses: BradyBrenot.
  [GitHub](https://github.com/BradyBrenot/RogueTrader_DLSS),
  [Nexus Mods](https://www.nexusmods.com/warhammer40kroguetrader/mods/447).

The repositories of the mod have no license file. On Nexus Mods, the authors give these terms: you can share and
change the mod, but you must not get money from it. `mod/patches/enhancedgraphics.patch` contains parts of the
source of the mod and our changes to it. The patch and each build of the mod (for example, the release package)
have the terms of the mod authors, not the MIT license. Do not sell them, and do not use them to get money.

This repository does not contain NVIDIA software. The CI build downloads the NVIDIA DLSS SDK from NVIDIA.
The install script downloads the DLSS runtime (`nvngx_dlss.dll`) from the official NVIDIA repository to your
computer. The NVIDIA RTX SDK license applies to these files, not the license of this project.
The support for GPUs from other companies comes from OptiScaler, a different project with the GPL-3.0 license.

Warhammer 40,000: Rogue Trader is a product of Owlcat Games. This project has no relation to Owlcat Games,
Games Workshop, NVIDIA, AMD or the OptiScaler team, and they do not endorse it. NVIDIA and DLSS are trademarks
of NVIDIA Corporation. AMD and FSR are trademarks of Advanced Micro Devices, Inc.

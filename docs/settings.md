# Game and Steam settings

These settings give 30 fps with equal frame times at 3840x2160 on a Steam Machine (AMD RDNA3, 8 GB)
and a 60 Hz TV without VRR.

`install/install.sh` writes the game settings from `install/game-settings.ini` into `general_settings.json`.
`install/uninstall.sh` puts back the values from before the install.

## Steam

| Setting | Value | Reason |
|---|---|---|
| Launch Options | `WINEDLLOVERRIDES="dxgi=n,b" %command%` | Proton loads the dxgi.dll of OptiScaler from the game folder. |
| Frame rate limit (Performance menu) | No limit | The vertical sync of the game limits the frame rate to 30 fps. |

## Game: Options > Graphics

The values are the values of the Ultra preset, with these changes:

| Setting | Value | Reason |
|---|---|---|
| Graphics quality | Custom | The values are not the same as a preset. |
| Vertical sync | Every second frame | 30 fps on a 60 Hz TV. The frame times are more equal than with the frame rate limit of the game (see [Frame pacing](#frame-pacing)). |
| FSR version | FSR 3.1 | The mod adds this row. FSR 3.1 uses the data of many frames, thus edges flicker less than with FSR 1. |
| FSR mode | Balanced | The mod renders at 2258x1270. Quality and Ultra quality are too slow for 30 fps in the heaviest scenes. |
| FSR sharpness | 0.65 | The sharpness after the upscale. It applies to FSR 3.1 and FSR 1. 0.65 is the nearest to native 3840x2160 (see [FSR sharpness](#fsr-sharpness)). |
| Reflections | Medium | In our tests, this setting had the largest effect on the frame rate. Medium keeps a margin for 30 fps. |

With FSR 3.1, the antialiasing rows are not available, because FSR 3.1 does the antialiasing.
With FSR 1, the game uses its own antialiasing.

The graphics quality presets of the game do not change vertical sync, the frame rate limit and the FSR rows.
For example, if you select Ultra, FSR mode stays Balanced and vertical sync stays Every second frame.
The game then shows Ultra, because only these rows are different from the preset.

## Mod

The mod has no settings. The graphics menu of the game controls it.
Push Ctrl+F10 to see the status of the mod: the upscaler and the render resolution.

## Measurements

Measured on the Steam Machine with the recommended settings.
The frame times are from the Steam performance overlay (MangoHud log). The GPU time is the GPU busy percentage
multiplied by the frame time.

Note: the `fps` value in the statistics of gamescope is not the frame rate of the game. In our tests it was
approximately 30% too high.

| Scene | Settings | Frame rate | GPU time for each frame |
|---|---|---|---|
| Bridge of the voidship | No frame rate limit | 36.6 fps | 25.4 ms |
| Bridge of the voidship | No frame rate limit, FSR mode Performance | 40.0 fps | not measured |
| Bridge of the voidship | Recommended (30 fps) | 30.0 fps | 26.3 ms |
| Combat in the Machine Cathedral | Recommended (30 fps) | 30.0 fps | 27.3 ms |
| Combat in the Machine Cathedral | Recommended, FSR version FSR 1 | 30.0 fps | 26.3 ms |

At 30 fps, each frame has 33.3 ms. In the heaviest scenes that we tested, the GPU needs 27.3 ms.

### Frame pacing

Bridge of the voidship, 20 s, the same settings with two different limits:

| Limit | Mean frame time | Standard deviation | Longest frame |
|---|---|---|---|
| Vertical sync: Every second frame | 33.3 ms | 3.1 ms | 43.6 ms |
| Frame rate limit of the game: 30 | 33.4 ms | 3.3 ms | 51.9 ms |

### FSR sharpness

Bridge of the voidship, game paused, FSR 3.1 Balanced. For each value, we compared 8 frames with native
3840x2160 (FSR off). The sharpening amplifies the differences between adjacent pixels. Thus it also amplifies
the checkerboard pattern on objects that the game dithers, and the flicker.

| Value | GPU time of the upscaler | Fine detail, compared with native | Flicker, compared with native | Image |
|---|---|---|---|---|
| 0 | 3.2 ms | 55% | 68% | Soft |
| 0.65 | 3.7 ms | 92% | 86% | Nearest to native |
| 0.92 (default) | 3.7 ms | 159% | 129% | Checkerboard pattern on candles and floors |
| 1 | 3.7 ms | 213% | 179% | Strong checkerboard pattern on all surfaces |

All values above 0 have the same cost: the same shader runs. At 30 fps, the value has no effect on the
frame rate. The default 0.92 of the game is the default of Unity for FSR 1, which has a different scale.

## OptiScaler: Insert

install.sh sets the DirectX 11 upscaler to FSR 3.1. You can select a different upscaler in the OptiScaler menu.
Measured on the Steam Machine, in the bridge of the voidship:

| Upscaler | GPU time of the upscaler | Image |
|---|---|---|
| FSR 2.2.1 | 2.4 ms | Checkerboard pattern on objects that the game dithers (for example, candles in front of the camera) |
| FSR 3.1 | 3.3 ms | Almost no checkerboard pattern |
| XeSS | 7.9 ms | No checkerboard pattern, but too slow |

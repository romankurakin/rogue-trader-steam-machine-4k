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
| Vertical sync | Every second frame | 30 fps on a 60 Hz TV. The TV shows each frame for two refreshes (see [Frame pacing](#frame-pacing)). |
| Frame rate limit | Off | Vertical sync limits the frame rate. |
| FSR version | FSR 3.1 | The mod adds this row. FSR 3.1 uses the data of many frames, thus edges flicker less than with FSR 1. |
| FSR mode | Balanced | The mod renders at 2258x1270. In combat, the GPU needs 27.3 ms of the 33.3 ms of each frame. Quality needs 31.7 ms and Ultra quality 38.8 ms (see [Measurements](#measurements)). |
| FSR sharpness | 0.70 | The sharpness after the upscale. It applies to FSR 3.1 and FSR 1. 0.70 is the nearest to native 3840x2160 (see [FSR sharpness](#fsr-sharpness)). |
| Reflections | Medium | In our tests, this setting had the largest effect on the frame rate. Medium keeps a margin for 30 fps. |

With FSR 3.1, the antialiasing rows are not available, because FSR 3.1 does the antialiasing.
With FSR 1, the game uses its own antialiasing.

The graphics quality presets of the game do not change vertical sync, the frame rate limit, the upscaler and the
FSR rows.
For example, if you select Ultra, FSR mode stays Balanced and vertical sync stays Every second frame.
The game then shows Ultra, because only these rows are different from the preset.

## Mod

The mod has no settings. The graphics menu of the game controls it.
Push Ctrl+F10 to see the status of the mod: the upscaler and the render resolution.

## Measurements

### Method

All tests use the same values:

- Steam Machine (AMD RDNA3, 8 GB), SteamOS, output 3840x2160 to a 60 Hz TV without VRR.
  Gamescope does not allow tearing.
- Game 1.7.1.2308 with the settings of this page. Only the values in the tables change.
  FSR sharpness was 0.65. All values above 0 have the same cost (see [FSR sharpness](#fsr-sharpness)).
- Two scenes from saves, with the camera of the save and no input:
  - Bridge of the voidship, game paused. All frames are the same.
  - Combat in the Machine Cathedral, turn of the player. The game waits for input.
- For each condition, 3 runs of 20 s, each run in a different order, after one warm-up run of all conditions.
  The tables show the median of the 3 runs. The 3 runs of a condition differ by less than 0.7 ms of GPU time.

The results:

- Frame rate and frame times: from the Steam performance overlay (MangoHud log).
- GPU time for each frame: the GPU busy percentage multiplied by the frame time.
- GPU clock and temperature: in all runs without a limit, the GPU clock was 2.23 to 2.30 GHz and the junction
  temperature was 86 to 89 °C. Thus the GPU did not decrease its clock because of heat.

Note: the `fps` value in the statistics of gamescope is not the frame rate of the game. In our tests it was
approximately 30% too high.

### No frame rate limit

Vertical sync Off, no frame rate limit. The GPU time is the cost of each mode.

| Mode | Render resolution | Bridge: GPU time | Bridge: frame rate | Combat: GPU time | Combat: frame rate |
|---|---|---|---|---|---|
| Native (FSR mode Off) | 3840x2160 | 47.4 ms | 21.1 fps | 50.9 ms | 19.7 fps |
| FSR 3.1 Ultra quality | 2953x1661 | 36.7 ms | 27.2 fps | 38.8 ms | 25.8 fps |
| FSR 3.1 Quality | 2560x1440 | 30.4 ms | 32.9 fps | 31.7 ms | 31.5 fps |
| FSR 3.1 Balanced | 2258x1270 | 26.3 ms | 37.5 fps | 27.3 ms | 36.1 fps |
| FSR 3.1 Performance | 1920x1080 | 22.6 ms | 40.0 fps | 22.7 ms | 40.0 fps |
| FSR 1 Balanced | 2265x1274 | 22.2 ms | 40.0 fps | 22.8 ms | 40.0 fps |

At 30 fps, each frame has 33.3 ms. Native and Ultra quality are too slow. Quality needs 31.7 ms in combat,
thus the margin is small. Balanced keeps a margin of 6 ms.

At almost the same render resolution, FSR 3.1 costs 4.1 to 4.5 ms more than FSR 1 with the antialiasing of the game.

Gamescope shows each frame at a refresh of the TV. Thus at a GPU time of 22 to 23 ms, the TV shows 2 frames in
3 refreshes: 40.0 fps.

### 30 fps

Vertical sync Every second frame, combat in the Machine Cathedral:

| Mode | Frame rate | Standard deviation | Longest frame | GPU busy | GPU clock |
|---|---|---|---|---|---|
| Native (FSR mode Off) | 19.7 fps | 0.1 ms | 51.2 ms | 100% | 2.29 GHz |
| FSR 3.1 Quality | 30.0 fps | 1.7 ms | 38.2 ms | 95% | 2.31 GHz |
| FSR 3.1 Balanced | 30.0 fps | 3.0 ms | 40.5 ms | 83% | 2.09 GHz |
| FSR 1 Balanced | 30.0 fps | 3.4 ms | 43.3 ms | 80% | 1.68 GHz |

When the GPU has time that it does not use, it decreases its clock. Thus at 30 fps, the GPU busy percentage and
the GPU clock show the margin. At a decreased clock, the GPU time is not the cost of the mode. For the cost,
see [No frame rate limit](#no-frame-rate-limit).

### Frame pacing

Combat in the Machine Cathedral, FSR 3.1 Balanced, 3 runs of 20 s for each limit:

| Limit | Mean frame time | Standard deviation | 99th percentile | Longest frame |
|---|---|---|---|---|
| Vertical sync: Every second frame | 33.3 ms | 3.0 ms | 38.8 ms | 40.5 ms |
| Frame rate limit of the game: 30 | 33.3 ms | 2.9 ms | 38.7 ms | 64.6 ms |

The two limits give almost the same frame times. The frame rate limit of the game had one frame of 64.6 ms.
With vertical sync, the TV shows each frame for two refreshes. The frame rate limit of the game does not
synchronize the frames with the refreshes of the TV.

### FSR sharpness

Bridge of the voidship, game paused, FSR 3.1 Balanced. For each value, we compared 8 frames with native 3840x2160
(FSR off), in 4 areas of the image. Fine detail is the mean local contrast. Flicker is the change of each pixel
between the 8 frames. Similarity is the SSIM with the native image.

| Value | Fine detail, compared with native | Flicker, compared with native | Similarity (SSIM) |
|---|---|---|---|
| 0.50 | 78% | 83% | 0.9500 |
| 0.55 | 81% | 84% | 0.9513 |
| 0.60 | 85% | 87% | 0.9525 |
| 0.65 | 91% | 89% | 0.9533 |
| 0.70 | 97% | 95% | 0.9537 |
| 0.75 | 105% | 99% | 0.9532 |
| 0.80 | 115% | 106% | 0.9514 |

0.70 is the nearest to native: the similarity is the highest, and the fine detail and the flicker are a little
lower than native. The sharpening amplifies the differences between adjacent pixels. Thus it also amplifies the
checkerboard pattern on objects that the game dithers. Above 0.70, this pattern is stronger than native.

In an earlier test of the same scene, 0 gave 55% fine detail (a soft image). The default 0.92 of the game gave
159% (a strong checkerboard pattern). 0.92 is the default of Unity for FSR 1, which has a different scale.

The upscaler needs 3.2 ms at 0 and 3.7 ms at all values above 0, because the same shader runs.
At 30 fps, the value has no effect on the frame rate.

## OptiScaler: Insert

install.sh sets the DirectX 11 upscaler to FSR 3.1. You can select a different upscaler in the OptiScaler menu.
Measured on the Steam Machine, in the bridge of the voidship, FSR mode Performance (1920x1080 to 3840x2160):

| Upscaler | GPU time of the upscaler | Image |
|---|---|---|
| FSR 2.2.1 | 2.4 ms | Checkerboard pattern on objects that the game dithers (for example, candles in front of the camera) |
| FSR 3.1 | 3.3 ms | Almost no checkerboard pattern |
| XeSS | 7.9 ms | No checkerboard pattern, but too slow |

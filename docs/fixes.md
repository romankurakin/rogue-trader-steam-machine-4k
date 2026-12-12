# Fixes in the mod

This project changes the EnhancedGraphics mod v2.2, the version on Nexus Mods (the upstream commit is in
`mod/upstream.env`). The `Info.json` file of that source has the version number 2.1.0.
All the changes are in `mod/patches/enhancedgraphics.patch`. This page tells what each change does and why.

## Rendering (C# part)

- **Output texture.** The upscaler writes into the non-scaled camera color buffer.
  Before, it wrote into `CameraResolveColorBuffer`. When the main camera is the last camera of the stack,
  that buffer is the back buffer. Then the passes after the upscale read a texture that no pass wrote.
- **Soft particles.** The motion vector passes are at the same position as in the game: before the depth pyramid,
  the reflections and the fog. Before, they were at the end of the queue. The motion vector pass sets the live depth
  buffer as the global depth texture and does not set it back. Thus soft particles (for example, the steam near the
  chandelier on the bridge) read the wrong depth.
- **Camera setup after TAA.** The mod adds this pass when it is missing. Before, the check was always true,
  and the pass was never added.
- **Other cameras.** Only the main camera makes the shared upscale texture and sets its size. It does this in all
  frames, also when the mod does not upscale. Before, other cameras (for example, the character preview in the
  inventory) changed its size too, and the GPU memory was allocated again in each frame.
- **Veil and psychic effects.** The temporary texture of these effects has the display resolution.
  Before, it had the render resolution, and the effects made the frame blurry.
- **First frame of a camera.** On a new camera buffer, the previous view-projection matrix is the current one.
  Before, the first frame had incorrect motion vectors.
- **Particle scale.** The `FixParticleScale` option and its pass are gone. The pass set the global
  `_ScreenParams` to the display size before the transparent objects. Some particles use this value for their size,
  but other shaders (the combat grid fill, soft particles, distortion) use it to read the depth at the render size.
  All these objects are in one draw list, so one value cannot be correct for all of them. Without the pass,
  particles look the same as with the FSR 1 of the game at the same render scale.
- **Outlines.** The outline pass (for example, the green outline when the mouse is on a character) stays at its
  position in the game queue, after the upscale. Its textures have the display resolution, thus the outline is
  1 pixel wide, the same as without the upscale. The upstream mod moved the pass before the upscale, because the
  outline was not stable after the upscale. The likely cause was the jitter: the pass used the jittered camera matrices.
  Now the camera setup after TAA (see above) removes the jitter before the pass. Before the upscale, the outline
  was 2 to 3 pixels wide and soft. If the game compares the outline with the depth of the scene, the pass stays
  before the upscale, because that depth has the render resolution. When the mod does not upscale, the outline
  pass goes back to its position in the game queue.
- **Sharpening.** When the mod upscales, the last copy of the game to the screen does not sharpen the frame.
  FSR 3.1 already sharpens it with the value of "FSR sharpness". In the upstream mod, only the game sharpened
  the frame, because the mod sent 0 to FSR 3.1. The first version of this project sent the value to FSR 3.1 too,
  and the frame got sharpened two times (see [One sharpening](settings.md#one-sharpening)).
- **Viewport size.** The mod changes the viewport size only for the main camera and only when it upscales.
- **Camera cuts.** The upscaler does not use the history of the previous frames after a camera change,
  after a frame without the camera (for example, a loading screen), after a large camera jump, turn or zoom,
  or after a frame without an upscale. Before, the old frames showed as ghosts after a cut.
- **Fallback copy.** If the upscaler cannot run, the mod copies the frame without a color space change.
- **Small window.** The jitter calculation does not divide by zero when the window size is 0x0.
- **Settings.** The mod has no settings of its own. The upstream values that describe the buffers of the game
  (motion vector scale, jitter scale, flags, mip bias offset) are constants now. The Vanilla choice,
  the custom resolution and the debug options are gone. The graphics menu of the game controls the mod
  (see [Graphics menu](#graphics-menu)). If NGX fails, the mod uses the renderer of the game.
- **Unload.** In a debug build, the unload function also removes the frame callback. The release build cannot
  unload the mod.

## Performance

The GPU sets the frame rate on the Steam Machine. These changes make the GPU time shorter and keep the image.
We measured the time of each pass with Direct3D 11 timestamp queries in the bridge of the voidship and in a combat,
FSR mode Quality.

- **Final copy of the main camera.** After the upscale, the frame has the display resolution, but the game still
  sends it through the pass of its FSR 1. That pass copies the frame into a temporary texture and back, and adds
  the dithering of the game. The mod does not run this pass when the frame fills the full buffer. The last camera
  of the stack (the UI camera) adds the dithering when it writes the frame to the back buffer.
- **NaN filter input.** The NaN filter reads the color texture of the game directly. Before, it read a copy of the
  texture. This saves 0.3 ms.
- **Post-processing of the UI camera.** The UI camera comes after the main camera. The game runs the
  post-processing again for it on the full 3840x2160 frame: StopNaN (it also changes the frame to sRGB), the Uber
  pass (it changes the frame back) and Daltonization (the brightness, the contrast and the color blind modes).
  When no volume setting can change the frame, the mod does not record these passes. This is the case with the
  default display settings. When you change the gamma, the brightness, the contrast or a color blind mode, the
  passes run again. The UI camera needs 1.3 ms instead of 3.1 ms. The frame time goes from 29.3 ms to 27.7 ms on
  the bridge and from 30.6 ms to 29.0 ms in the combat. The difference in the image is 0.6 of one 8-bit level.
  This is less than the noise of the dithering between two frames. The skipped passes round the colors through an
  8-bit color table, thus the frame without them is a little more accurate.

## Graphics menu

The mod adds the row "FSR version" (FSR 3.1 or FSR 1) above "FSR mode" in the graphics menu of the game.
The other FSR rows of the game apply to both versions:

- "FSR mode" selects the preset of FSR 3.1: Performance, Balanced, Quality or Ultra quality. When it is Off,
  the game renders at the display resolution and the mod does not upscale.
- "FSR sharpness" goes to FSR 3.1 as its sharpness value. Before, the mod sent 0, and FSR 3.1 did not sharpen.
  Only the game sharpened the frame, in its last copy to the screen. Now only FSR 3.1 sharpens the frame.
- With FSR 3.1, the antialiasing rows are not available, because FSR 3.1 does the antialiasing.
- With FSR 1, or when FSR 3.1 cannot start, the game uses its own renderer.

The game saves the value as `settings.graphics.fsr-version` in `general_settings.json`.

The graphics quality presets keep the current values of vertical sync, the frame rate limit, the upscaler,
"FSR mode" and "FSR sharpness". Before, the Ultra preset set FSR mode to Off and vertical sync to Every frame.
The game shows the name of the preset when only these rows are different from the preset.
The game applies the saved preset each time that it starts, before it loads the mods.
Thus the mod keeps a copy of these rows in `general_settings.json` (the keys that start with
`enhanced-graphics.`) and sets the rows from the copy again. The uninstaller removes these keys.
The row has the same line at the left side as the other rows that the quality preset controls.
The title, the tooltip and the reasons for unavailable rows have texts in all the languages of the game.

The mod adds the graphics quality preset "Steam Machine" at the end of the list. It has the values of
[Game: Options > Graphics](settings.md#game-options--graphics): the Ultra preset with the changes for the
Steam Machine, the FSR rows included. The game saves the preset as the text "100" in
`settings.graphics.quality`. At each start, the mod sets the values of the preset again, as the game does
for its own presets. If you change a row, the game shows Custom. The uninstaller puts back the graphics
quality that you had before the install.

## Game exit

The game crashes after its quit procedure, also without mods. Then Unity shows its crash window.
The crash is in the shutdown of Unity: Unity releases objects that the game did not release
(for example compute buffers and a culling group), and a call goes to memory that is not valid.

When the quit procedure of the game is complete, the mod stops the process:

- During a game: after `Runner.OnApplicationQuit`. This runs `Game.HandleQuit`, which saves the game
  in Ironman mode, saves the preferences, and closes the logs and the area data.
- In the main menu: in `Application.quitting`. The main menu has no `Runner`.

Before it stops the process, the mod waits for a save in progress and saves the preferences.

## Cloth mask

The game moves cloth (capes, robes, banners) with a physics simulation on the GPU.
The motion vectors do not include this movement. Thus the upscaler uses old history for the cloth,
and the cloth leaves trails.

The mod draws the visible cloth into a mask at the render resolution. It uses the outline shader of the game,
because that shader supports the cloth vertex data. The scene depth removes the cloth that other objects hide.
The mask goes to OptiScaler as the reactive mask. FSR 3.1 then uses less history for these pixels.

The mask is always on. It marks only these parts:

- Cloth on the layers that the main camera draws. The character preview in the inventory is not in the mask.
- With GPU simulation, only the parts of a mesh that use the cloth data. Armor in the same mesh is not in the mask.

When the game time stops, the mod does not draw the mask. The cloth does not move, and the upscaler can use all
of its history.

## Upscaler (native part)

- **Status.** The DLL tells the C# part if NGX is ready, failed or did not start.
  If NGX fails, the mod uses the renderer of the game. Before, the C# part used a guess.
- **Frame packets.** For each frame, the DLL keeps the textures and the settings in a packet with a number.
  The render thread runs the packet with that number. Before, the DLL kept only one waiting call and ignored the
  calls that came while it waited. Thus the render thread could use the textures of a different frame.
- **Feature on the render thread.** The DLL makes the upscaler feature on the render thread.
  A new feature starts with an empty history.
- **NaN filter.** Before the upscale, a compute shader makes a pixel with NaN or infinite values black and limits
  the color to 64512 (the largest value of the 10-bit float channel). Without the filter, one incorrect pixel can
  spread through the history as a black area.
- **Texture sizes.** The DLL makes the feature with the sizes of the textures in each packet. When the preset
  changes, a frame with textures of the old size still gets an upscale.
- **Clean state.** The DLL makes the feature and runs the NaN filter and the upscaler in a clean Direct3D 11 state.
  Then it sets the state of the game back. OptiScaler does not set back all the state that it changes.
- **Typeless mask.** If the mask has a typeless format, the DLL copies it into an `R8_UNORM` texture.
  OptiScaler cannot read typeless formats.
- **Log file.** The DLL writes `EnhancedGraphics_Native.log` in the mod folder.
- **Leaks.** The quality mode query, the device start and the interface name text do not leak objects.
  After a failure, the DLL releases the packets that will not run.
- **Game exit.** The DLL does not release its Direct3D 11 objects when it unloads. At that time the device can be
  gone, and a release can crash the game.

## OptiScaler settings

`install/optiscaler-overrides.ini` changes these values in `OptiScaler.ini`:

- `Dx11Upscaler=fsr31`: use the native Direct3D 11 FSR 3.1. It does not need the Direct3D 12 bridge.
- `DisableReactiveMask=false`: use the cloth mask of the mod.
- `LogToFile=true`, `LogLevel=2`: write `OptiScaler.log` in the game folder.
- `DisableSplash=true`: do not show the startup message of OptiScaler ("Insert for menu").

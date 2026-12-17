# OBS Studio

This module installs OBS Studio with the plugins used for horizontal
multistreaming and a vertical layout:

- Aitum Multistream for additional horizontal destinations
- Aitum Vertical Canvas for the 1080x1920 canvas
- PipeWire screen/audio capture
- Vulkan/OpenGL game capture in separate **Fortnite**, **CS2**, and
  **Minecraft** scenes
- PipeWire application audio capture for each game, Discord, and music
- Vertical callouts for the CS2 kill feed and Fortnite inventory
- Source Record (for optional per-source recordings)

The Home Manager activation seeds a `Streaming` profile and scene collection
only when the corresponding files do not already exist. OBS keeps writing to
those files normally after the first activation, so later rebuilds do not
overwrite changes made in the OBS UI.

## First launch

1. Start OBS.
2. The starting scene is **Starting Soon**. Switch to **Main** and approve the
   PipeWire screen-capture dialog the first time. The **Display Capture**
   source feeds both the horizontal and vertical Main scenes and will remember
   the selected monitor after that.
3. Switch to the **Fortnite**, **CS2**, or **Minecraft** scene. Each has its
   own game capture and Game Audio source, the matching hidden **Phone
   Camera**, **Discord Audio**, and **Music (Zen)**. On Linux, game capture
   uses `obs-vkcapture`; the game must be started with capture enabled:
   - **CS2:** open **Steam -> Library -> Counter-Strike 2 -> Properties ->
     General -> Launch Options** and enter:

     ```text
     env OBS_VKCAPTURE=1 %command%
     ```

     The capture source is set to the executable `cs2`.
   - **Fortnite:** the capture source is set to `GameThread`, matching the
     existing setup; start it with capture enabled the same way as before.
   - **Minecraft:** Modrinth's sandboxed environment does not see the profile
     Vulkan layer directory, and OpenGL needs a preload. In the Modrinth
     instance settings, under the Java/memory section's environment variables,
     use the set for the renderer selected in Minecraft:

     **Vulkan renderer (26.3 option):**

     | Variable | Value |
     |---|---|
     | `OBS_VKCAPTURE` | `1` |
     | `VK_ADD_IMPLICIT_LAYER_PATH` | `/etc/profiles/per-user/juevigrace/share/vulkan/implicit_layer.d` |

     **OpenGL renderer:**

     | Variable | Value |
     |---|---|
     | `OBS_VKCAPTURE` | `1` |
     | `LD_PRELOAD` | `/etc/profiles/per-user/juevigrace/lib/obs_glcapture/libobs_glcapture.so` |

     Use only the matching set (`LD_PRELOAD` is not needed for Vulkan, and
     `VK_ADD_IMPLICIT_LAYER_PATH` is not needed for OpenGL). Leave the
     launch-hook wrapper empty. Modrinth passes these variables only to the
     Minecraft process it spawns, so Modrinth itself is not captured. Start OBS
     first and restart Minecraft after saving. The capture source is set to
     `java`; the audio source also matches `java`.

   Fully restart the game after changing how it is launched. For other Vulkan
   games, use `env OBS_VKCAPTURE=1 %command%`; for other OpenGL games, use
   `obs-gamecapture %command%`. If the source properties show a different
   executable name, select it in the Game Capture source.
4. In the **Aitum Vertical** dock, confirm the scene list contains
   **Starting Soon (Vertical)**, **Main (Vertical)**, **Fortnite (Vertical)**,
   **CS2 (Vertical)**, **Minecraft (Vertical)**, **BRB (Vertical)**, and
   **Ending (Vertical)**. Switching the main scene should switch the vertical
   scene through the linked-scene button.
5. Check **Audio Mixer**: **Desktop Audio** is muted by design. **Microphone**
   uses the default input; each game's Game Audio source, **Discord Audio**,
   and **Music (Zen)** are PipeWire application captures. Change their target
   apps in the source properties if needed.

## Audio routing

The mix is split so music can be heard everywhere except YouTube:

| Source | Track 1 | Track 2 |
|---|---|---|
| Microphone | yes | yes |
| Fortnite Game Audio (`Unreal Engine`) | yes | yes |
| CS2 Game Audio (`cs2`) | yes | yes |
| Minecraft Game Audio (`java`) | yes | yes |
| Discord Audio | yes | yes |
| Music (Zen) | yes | no |
| Desktop Audio | muted | muted |

Track 1 is used by the main Twitch output, Aitum **Kick**, and vertical
**TikTok** (Restream). Track 2 is used by Aitum **YouTube** and vertical
**YouTube**. That keeps the music off both YouTube outputs while sending it to
the other destinations.

The extra audio sources are OBS **Application Audio Capture (PipeWire)**
sources:

- **Fortnite Game Audio** matches `Unreal Engine` and is only present in the
  **Fortnite** scene.
- **CS2 Game Audio** matches `cs2` and is only present in the **CS2** scene.
- **Minecraft Game Audio** matches `java` and is only present in the
  **Minecraft** scene. Modrinth's Minecraft process reports `java` to
  PipeWire; if another Java process also plays audio, it would match too.
- **Discord Audio** matches Discord and is present in every horizontal scene.
- **Music (Zen)** matches Zen Browser (`zen-beta`) and is present in every
  horizontal scene. It captures the whole browser's audio, so use it for
  YouTube Music and keep other audio out of Zen if you do not want it streamed.

Game audio is deliberately not captured in **Main**, matching the Windows
setup where only the game scenes have game audio. If you want game audio in
**Main** too, add the relevant game audio source to that scene.

## Voice filters

The **Microphone** source has an OBS-only filter chain. OBS lists filters
top-to-bottom but applies them bottom-to-top, so the audio path is:

1. **3-Band Equalizer** with **Low** at `-5 dB` (cuts air-conditioning rumble
   and proximity boom)
2. **Gain** at `+2 dB`
3. **Noise Suppression** using RNNoise
4. **Expander** in **Gate** mode: `4:1`, `-42 dB`, `25 ms` attack,
   `200 ms` release, RMS detector
5. **Compressor**: `3:1`, `-18 dB`, `10 ms` attack, `100 ms` release
6. **Limiter**: `-3 dB`, `60 ms` release

The OBS mic fader stays at `0 dB`; adjust the **Gain** filter first if speech
is too quiet or too loud. If breathing or AC noise is still audible in the
pauses, raise the **Expander** threshold in `2 dB` steps; if the first word
gets cut off, lower it again. The **Low** EQ band can go to `-10 dB` if rumble
persists, but `-5 dB` keeps more body in the voice. The Noise Suppression
level slider only applies to Speex; RNNoise ignores it.

Monitoring is off in the seed. If you need to hear the processed signal while
testing, set the Microphone to **Monitor Only** and use headphones; **Monitor
and Output** lets you hear yourself but is easy to mistake for echo or
background noise. These filters affect only OBS, not Discord, Steam, or other
applications.

## Horizontal stream keys

The main OBS output is configured for Twitch. This is the video encoder that
Aitum reuses for the other horizontal outputs, so start the main OBS stream
first.
The main Twitch output uses audio Track 1. The Aitum **YouTube** entry is
configured for Track 2, so music is not sent to YouTube; **Kick** uses Track 1.
Change these in the Aitum output settings if your routing changes.

1. Open **Settings -> Stream**, paste the Twitch stream key, and apply.
2. Open the **Aitum Multistream** dock and paste the keys for **Kick** and
   **YouTube**.
3. Start OBS streaming (Twitch), then start the Kick and YouTube buttons in the
   Aitum dock.

TikTok is intentionally not a horizontal destination: it receives only the
vertical canvas as portrait video through Restream (see Vertical layout).

The Aitum entries are intentionally seeded with empty keys. Never commit a
stream key to this repository. OBS stores them in:

- `~/.config/obs-studio/basic/profiles/Streaming/service.json`
- `~/.config/obs-studio/plugin_config/aitum-multistream/config.json`

## Vertical layout

The **Aitum Vertical** dock runs a separate `1080x1920` canvas with seven
seeded scenes: **Starting Soon (Vertical)**, **Main (Vertical)**,
**Fortnite (Vertical)**, **CS2 (Vertical)**, **Minecraft (Vertical)**,
**BRB (Vertical)**, and **Ending (Vertical)**. Each horizontal scene is linked
to its vertical counterpart, so switching the main scene also switches the
vertical scene. The links can be changed with the chain button in the vertical
dock.

**Main (Vertical)** reuses the horizontal **Display Capture** source and
scales it to cover the vertical canvas, cropping the sides. Each game's
vertical scene uses that game's own Game Capture source, arranged like the
previous Game vertical layout: the capture fills the lower 1080x1335 game
area, while the top 585 px is left free for the hidden **Phone Camera**.
Approve the PipeWire dialog once for **Display Capture**; each game capture is
a separate source.

### Vertical game callouts

**CS2 (Vertical)** and **Fortnite (Vertical)** contain a second scene item
using the same Game Capture source, cropped to a HUD region and placed on top
inside the game area with 24 px margins. In OBS the two items have the same
name because they share a source; the later (top) item in the scene list is
the cropped callout.

- **CS2 (Vertical) — kill feed:** crops the source to x `1380..1920`,
  y `0..300` (540x300, the top-right of the 1080p game) and displays it at
  450x250 in the top-right corner of the game area, at `(606, 609)`. This
  keeps the kill feed visible even though the vertical crop cuts off the right
  side of the game.
- **Fortnite (Vertical) — inventory:** crops the source to x `1320..1920`,
  y `900..1080` (600x180, the bottom-right of the 1080p game) and displays it
  at 480x144 in the bottom-left corner of the game area, at `(24, 1752)`.
  This keeps the inventory/HUD visible even though the vertical crop cuts off
  the right side of the game.
- **Minecraft (Vertical)** has no extra callout.

The callout crops assume a 1920x1080 game capture and default HUD layout. If
the resolution or HUD changes, adjust the crop and position of the second
Game Capture item in OBS.

The vertical canvas is seeded with **YouTube** and **TikTok** destinations.
Enter the stream keys in the vertical canvas settings; the YouTube URL is
pre-filled, and TikTok is configured for Restream at
`rtmp://live.restream.io/live`. Paste the Restream stream key for the stream
setup where TikTok is enabled with **Stream orientation** set to **Portrait**.
Set the orientation before going live; Restream locks it while live.

Do not also send the horizontal canvas to the same Restream key. Restream
accepts one publisher per stream key, and the second connection is closed with
error `-3`. Restream's stream page may still label the single incoming track as
Landscape even when it is the 1080x1920 portrait video; the Portrait tab only
appears when using Enhanced Broadcasting with separate landscape and portrait
tracks. Add more vertical destinations from the Aitum Vertical settings if
needed. The vertical settings are stored in:

- `~/.config/obs-studio/plugin_config/vertical-canvas/config.json`

The vertical encoder uses the main OBS encoder settings and follows the main
profile's video/audio bitrate. Vertical streaming is not started automatically;
use the vertical dock's stream button after the main stream is running.
Vertical **YouTube** uses audio Track 2 (no music), while vertical **TikTok**
uses Track 1 (with music), matching the horizontal routing.

The seeded profile also enables Twitch Enhanced Broadcasting with the Aitum
Vertical canvas as its additional canvas. That sends the vertical canvas to
Twitch as an extra track on the main Twitch stream, separately from the Aitum
vertical YouTube/TikTok outputs. Disable it in **Settings -> Stream** if you do
not want OBS to send the vertical canvas to Twitch.

Do not send the horizontal and vertical feeds to the same platform/account at
the same time. Most platforms allow only one live ingest per channel; use the
vertical destinations for platforms that are not receiving the horizontal
stream.

## Bandwidth and encoding

The seeded horizontal output is 1920x1080 at 60 fps, 6000 kbps video and
160 kbps audio. Aitum sends one encoded video stream to two additional
destinations, so three horizontal destinations use roughly 18 Mbps upload.
The vertical canvas uses its own 6000 kbps encode and sends one copy to each
enabled vertical destination, so the default two destinations add roughly
12 Mbps.
Twitch Enhanced Broadcasting may add another track to the Twitch upload; OBS
negotiates that track with Twitch. Lower the bitrate in
**Settings -> Output** if the connection cannot sustain that.
Recording uses the main horizontal output; the vertical canvas is not
recorded by default.

The simple output mode requests NVIDIA NVENC (H.264). If NVENC is unavailable
on a machine, change **Settings -> Output -> Video Encoder** to `x264`; the
scene/profile seed remains valid.

## Re-seeding

The activation never overwrites existing OBS files. To start over from these
seeds (this deletes all OBS settings and scenes), quit OBS and run:

```sh
rm -rf ~/.config/obs-studio
./scripts/rebuild
```

Back up anything you want to keep from `~/.config/obs-studio` first.

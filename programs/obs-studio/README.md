# OBS Studio

This module installs OBS Studio with the plugins used for horizontal
multistreaming and a vertical layout:

- Aitum Multistream for additional horizontal destinations
- Aitum Vertical Canvas for the 1080x1920 canvas
- PipeWire screen/audio capture
- Vulkan/OpenGL game capture in a separate **Game** scene
- PipeWire application audio capture for game, Discord, and music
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
3. Switch to the new **Game** scene. It contains a **Game Capture** source and
   the same **Phone Camera** source as **Main**, hidden. On Linux, Game Capture
   uses `obs-vkcapture`; the game must be started with the capture layer
   enabled. For CS2 in Steam, open **Steam -> Library -> Counter-Strike 2 ->
   Properties -> General -> Launch Options** and enter:

   ```text
   env OBS_VKCAPTURE=1 %command%
   ```

   Then fully restart CS2. This is per game; repeat for any other game you want
   to capture. For OpenGL games, use `obs-gamecapture %command%` instead. For
   non-Steam launchers (Heroic, Lutris, standalone), set `OBS_VKCAPTURE=1` in
   the game's environment or launch it through `obs-gamecapture`.
4. In the **Aitum Vertical** dock, confirm the scene list contains
   **Starting Soon (Vertical)**, **Main (Vertical)**, **Game (Vertical)**,
   **BRB (Vertical)**, and **Ending (Vertical)**. Switching the main scene
   should switch the vertical scene through the linked-scene button.
5. Check **Audio Mixer**: **Desktop Audio** is muted by design. **Microphone**
   uses the default input; **Game Audio**, **Discord Audio**, and
   **Music (Zen)** are PipeWire application captures. Change their target apps
   in the source properties if needed.

## Audio routing

The mix is split so music can be heard everywhere except YouTube:

| Source | Track 1 | Track 2 |
|---|---|---|
| Microphone | yes | yes |
| Game Audio (`cs2`) | yes | yes |
| Discord Audio | yes | yes |
| Music (Zen) | yes | no |
| Desktop Audio | muted | muted |

Track 1 is used by the main Twitch output, Aitum **Kick**, and vertical
**TikTok** (Restream). Track 2 is used by Aitum **YouTube** and vertical
**YouTube**. That keeps the music off both YouTube outputs while sending it to
the other destinations.

The three extra audio sources are OBS **Application Audio Capture (PipeWire)**
sources:

- **Game Audio** matches the `cs2` application and is only present in the
  **Game** scene.
- **Discord Audio** matches Discord and is present in every horizontal scene.
- **Music (Zen)** matches Zen Browser (`zen-beta`) and is present in every
  horizontal scene. It captures the whole browser's audio, so use it for
  YouTube Music and keep other audio out of Zen if you do not want it streamed.

Game audio is deliberately not captured in **Main**, matching the Windows
setup where only the game scene has game audio. If you want game audio in
**Main** too, add the **Game Audio** source to that scene.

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

The **Aitum Vertical** dock runs a separate `1080x1920` canvas with five
seeded scenes: **Starting Soon (Vertical)**, **Main (Vertical)**,
**Game (Vertical)**, **BRB (Vertical)**, and **Ending (Vertical)**. Each
horizontal scene is linked to its vertical counterpart, so switching the main
scene also switches the vertical scene. The links can be changed with the chain
button in the vertical dock.

**Main (Vertical)** reuses the horizontal **Display Capture** source and
scales it to cover the vertical canvas, cropping the sides. **Game (Vertical)**
does the same with the **Game Capture** source, so the vertical output follows
you into the Game scene. Approve the PipeWire dialog once for **Display
Capture**; Game Capture is a separate source.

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

# Credits

## Fonts

- **Tiny5** by Stefan Gissio and the Tiny5 Project Authors — SIL Open Font License 1.1.
  Source: https://github.com/Gissio/font_tiny5 (via the @fontsource/tiny5 package). Used for all game text (`ui/fonts/tiny5.ttf`, licence in `ui/fonts/OFL.txt`).
- **Signal Pixel SC**, a modified version of **Fusion Pixel Font** (8px proportional, Simplified Chinese)
  by TakWolf — SIL Open Font License 1.1. Source: https://github.com/TakWolf/fusion-pixel-font (via the
  @fontsource/fusion-pixel-8px-proportional-sc package, v5.3.0). Changes: converted from WOFF2 to TTF,
  vertical line metrics set to match Tiny5 (ascent 700, descent 200 of 800 units), and renamed, since the
  OFL reserves the name "Fusion Pixel". Fallback behind Tiny5 for Chinese text
  (`ui/fonts/signal_pixel_sc.ttf`, licence in `ui/fonts/OFL-fusion-pixel.txt`).

## Sound effects

- All sound effects in `audio/sfx/` were generated for this game by `tools/sfx/generate_sfx.js`
  (run with `node tools/sfx/generate_sfx.js`; every sound is seeded and reproducible).
- Most sounds are synthesized with **bfxrlib** from **Bfxr2** by Stephen Lavelle (increpare) — MIT License.
  Source: https://github.com/increpare/bfxr2 (`lib/bfxrlib.min.js`). The library also bundles Apache-2.0
  SfxrSynth-derived DSP and CC0 Adventure Kid waveform data; its licence is in `tools/sfx/bfxrlib-LICENSE`
  and the notices embedded in `tools/sfx/bfxrlib.min.js`.
- The wind, rain, water, room hum, Geiger counter, siren, flame, beam and thunder-rumble layers are
  written from scratch in the same script.

## Music

- All music in `audio/music/` was generated for this game with **Stable Audio 3 Medium** (Stability AI) in ComfyUI,
  from the prompts and seeds in `tools/music/tracks.json` (workflows built by `tools/music/build_workflows.py`).
  The raw output was trimmed, loudness-matched and made loopable by `tools/music/process_music.py`.
  The Stability AI Community License leaves ownership of the output with the creator and is free for commercial use
  below USD 1M yearly revenue; output may not be used to create a new foundational model
  (https://stability.ai/license, checked December 2026).

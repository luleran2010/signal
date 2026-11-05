# Credits

## Fonts

- **Tiny5** by Stefan Gissio and the Tiny5 Project Authors — SIL Open Font License 1.1.
  Source: https://github.com/Gissio/font_tiny5 (via the @fontsource/tiny5 package). Used for all game text (`ui/fonts/tiny5.ttf`, licence in `ui/fonts/OFL.txt`).

## Sound effects

- All sound effects in `audio/sfx/` were generated for this game by `tools/sfx/generate_sfx.js`
  (run with `node tools/sfx/generate_sfx.js`; every sound is seeded and reproducible).
- Most sounds are synthesized with **bfxrlib** from **Bfxr2** by Stephen Lavelle (increpare) — MIT License.
  Source: https://github.com/increpare/bfxr2 (`lib/bfxrlib.min.js`). The library also bundles Apache-2.0
  SfxrSynth-derived DSP and CC0 Adventure Kid waveform data; its licence is in `tools/sfx/bfxrlib-LICENSE`
  and the notices embedded in `tools/sfx/bfxrlib.min.js`.
- The wind, rain, water, room hum, Geiger counter, siren, flame, beam and thunder-rumble layers are
  written from scratch in the same script.

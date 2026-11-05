#!/usr/bin/env node
// Signal sound-effect generator.
//
// Renders every game sound effect from bfxrlib (Bfxr2 by Stephen Lavelle, MIT; see bfxrlib-LICENSE)
// plus a few hand-written DSP generators (wind, rain, Geiger counter, siren, water) and writes
// 16-bit mono 44.1 kHz WAVs into audio/sfx/.
//
// Every sound is reproducible: bfxr presets are seeded with the sound's own name (or the "seed"
// field), and the custom generators use a seeded random number generator.
//
// Usage (from the project root):
//   node tools/sfx/generate_sfx.js              # regenerate everything
//   node tools/sfx/generate_sfx.js player_jump  # regenerate only the named sounds
//
// To change a sound, edit its entry in SOUNDS below. Layer fields:
//   synth, preset  - a bfxr synth and preset id (bfxr.synths() / bfxr.presets(synth))
//   seed           - optional; defaults to "<file name>#<layer index>". Change it to roll a new variant.
//   pitch          - semitones (resampling, so it also changes length)
//   gain           - linear gain for this layer
//   delay          - seconds before the layer starts
//   max            - cut the layer to this many seconds (with a short fade-out)
//   minLen         - re-roll the seed until the raw sound is at least this many seconds long
//   custom         - name of a generator in CUSTOM instead of synth/preset
// Sound fields: layers, max (final length cap), loop (seconds; makes a seamless loop of that length),
//   level ("ui" | "soft" | "normal" | "loud" | "ambience") sets the loudness target,
//   peak (dBFS, optional) caps the peak for very spiky sounds such as the Geiger clicks.

'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const HERE = __dirname;
const OUT_DIR = path.resolve(HERE, '..', '..', 'audio', 'sfx');
const RATE = 44100;

// ---------------------------------------------------------------------------------------------
// Sound list
// ---------------------------------------------------------------------------------------------

const SOUNDS = {
  // --- Player -------------------------------------------------------------------------------
  player_jump: { layers: [{ synth: 'Bfxr', preset: 'jump', max: 0.35 }], level: 'soft' },
  player_land: { layers: [
    { synth: 'Footsteppr', preset: 'gravel', pitch: -4, max: 0.25 },
    { synth: 'Clonkr', preset: 'rubber_thud', gain: 0.5, max: 0.25 }], level: 'soft' },
  player_footstep: { layers: [{ synth: 'Footsteppr', preset: 'gravel', max: 0.25 }], level: 'soft' },
  player_hurt: { layers: [{ synth: 'Bfxr', preset: 'hit_hurt', minLen: 0.15, max: 0.3 }], level: 'loud' },
  player_death: { layers: [
    { synth: 'Bfxr', preset: 'hit_hurt', pitch: -7, minLen: 0.15, max: 0.4 },
    { synth: 'Jinglr', preset: 'failure', gain: 0.7, delay: 0.2, max: 1.4 }], level: 'normal' },
  melee_swing: { layers: [{ synth: 'Whooshr', preset: 'sword_swing', max: 0.35 }], level: 'soft' },
  melee_swing_heavy: { layers: [{ synth: 'Whooshr', preset: 'heavy_swing', max: 0.5 }], level: 'normal' },
  melee_hit: { layers: [
    { synth: 'Clonkr', preset: 'wood_knock', pitch: -5, max: 0.3 },
    { synth: 'Bfxr', preset: 'hit_hurt', gain: 0.5, max: 0.2 }], level: 'loud' },
  gun_pistol_shot: { layers: [
    { synth: 'Bfxr', preset: 'explosion', pitch: 7, minLen: 0.25, max: 0.3 },
    { synth: 'Boomr', preset: 'tiny_pop', gain: 0.7, max: 0.3 }], level: 'loud' },
  gun_shotgun_shot: { layers: [
    { synth: 'Boomr', preset: 'grenade', pitch: 4, max: 0.6 },
    { synth: 'Bfxr', preset: 'explosion', pitch: 2, gain: 0.6, max: 0.4 }], level: 'loud' },
  gun_rifle_shot: { layers: [
    { synth: 'Bfxr', preset: 'explosion', pitch: 10, max: 0.35 },
    { synth: 'Boomr', preset: 'distant_charge', pitch: 3, gain: 0.5, max: 0.5 }], level: 'loud' },

  // --- Guns and pickups ---------------------------------------------------------------------
  gun_empty: { layers: [{ synth: 'Machinr', preset: 'camera_shutter', pitch: 3, max: 0.15 }], level: 'soft' },
  gun_switch: { layers: [{ synth: 'Rustlr', preset: 'equip_gear', max: 0.4 }], level: 'soft' },
  pickup_item: { layers: [{ synth: 'Bfxr', preset: 'pickup_coin', max: 0.35 }], level: 'normal' },
  pickup_intel: { layers: [
    { synth: 'Rustlr', preset: 'page_turn', max: 0.4 },
    { synth: 'Jinglr', preset: 'discovery', gain: 0.6, delay: 0.1, max: 1.2 }], level: 'normal' },
  pickup_weapon: { layers: [
    { synth: 'Rustlr', preset: 'equip_gear', max: 0.4 },
    { synth: 'Bfxr', preset: 'powerup', gain: 0.6, delay: 0.1, max: 0.7 }], level: 'normal' },
  pickup_health: { layers: [{ synth: 'Bfxr', preset: 'powerup', minLen: 0.35, max: 0.6 }], level: 'normal' },
  radiation_cure: { layers: [
    { synth: 'Squishr', preset: 'gulp', max: 0.5 },
    { synth: 'Choirr', preset: 'angelic', gain: 0.5, delay: 0.2, max: 1.2 }], level: 'normal' },

  // --- Enemies ------------------------------------------------------------------------------
  enemy_creature_hit: { layers: [
    { synth: 'Squishr', preset: 'wet_splat', max: 0.3 },
    { synth: 'Bfxr', preset: 'hit_hurt', pitch: -3, gain: 0.4, max: 0.2 }], level: 'normal' },
  enemy_creature_death: { layers: [
    { synth: 'Crittr', preset: 'cave_beast', pitch: 4, max: 0.7 },
    { synth: 'Squishr', preset: 'wet_splat', pitch: -4, gain: 0.6, max: 0.4 }], level: 'normal' },
  enemy_human_hit: { layers: [
    { synth: 'Bfxr', preset: 'hit_hurt', pitch: -4, minLen: 0.12, max: 0.25 },
    { synth: 'Clonkr', preset: 'rubber_thud', gain: 0.6, max: 0.25 }], level: 'normal' },
  enemy_human_death: { layers: [
    { synth: 'Bfxr', preset: 'hit_hurt', pitch: -9, max: 0.4 },
    { synth: 'Bouncr', preset: 'heavy_tumble', gain: 0.7, delay: 0.15, minLen: 0.4, max: 0.8 }], level: 'normal' },
  crawler_skitter: { layers: [{ synth: 'Swarmr', preset: 'scarabs', max: 0.6 }], level: 'soft' },
  glow_hound_growl: { layers: [{ synth: 'Crittr', preset: 'woof', pitch: -6, minLen: 0.5, max: 0.9 }], level: 'normal' },
  husk_radiation_burst: { layers: [
    { synth: 'Boomr', preset: 'implosion', max: 1.0 },
    { synth: 'Zappr', preset: 'static_spark', gain: 0.5, delay: 0.2, max: 0.8 }], level: 'loud' },
  spitter_spit: { layers: [
    { synth: 'Squishr', preset: 'wet_splat', pitch: 5, minLen: 0.25, max: 0.3 },
    { synth: 'Whooshr', preset: 'fast_projectile', gain: 0.4, max: 0.3 }], level: 'normal' },
  acid_sizzle: { layers: [{ synth: 'Squishr', preset: 'bubbling_potion', max: 0.9 }], level: 'soft' },
  raider_rifle_shot: { layers: [
    { synth: 'Bfxr', preset: 'explosion', pitch: 8, max: 0.35 },
    { synth: 'Boomr', preset: 'distant_charge', pitch: 1, gain: 0.5, max: 0.5 }], level: 'loud' },
  raider_shield_block: { layers: [{ synth: 'Clonkr', preset: 'metal_clang', max: 0.6 }], level: 'normal' },
  grenade_bounce: { layers: [{ synth: 'Bouncr', preset: 'metal_ball', max: 0.6 }], level: 'soft' },
  explosion: { layers: [
    { synth: 'Boomr', preset: 'grenade', max: 1.6 },
    { synth: 'Fractr', preset: 'stone_collapse', gain: 0.35, delay: 0.1, max: 1.2 }], level: 'loud' },
  drone_beam_loop: { layers: [
    { custom: 'beam_hum' }], loop: 1.5, level: 'soft' },

  // --- Bosses -------------------------------------------------------------------------------
  boss_brood_mother_roar: { layers: [
    { synth: 'Crittr', preset: 'insect_call', pitch: -8, max: 1.6 },
    { synth: 'Crittr', preset: 'cave_beast', gain: 0.7, max: 1.6 }], level: 'loud' },
  boss_brood_mother_spawn: { layers: [
    { synth: 'Squishr', preset: 'springy_goo', max: 0.7 },
    { synth: 'Swarmr', preset: 'scarabs', gain: 0.5, delay: 0.2, max: 0.8 }], level: 'normal' },
  boss_kiln_captain_roar: { layers: [
    { synth: 'Crittr', preset: 'cave_beast', pitch: 3, max: 1.2 },
    { synth: 'Machinr', preset: 'engine_trouble', gain: 0.4, max: 1.2 }], level: 'loud' },
  boss_kiln_captain_flame_loop: { layers: [
    { custom: 'flame' }], loop: 2.0, level: 'normal' },
  boss_kiln_warlord_roar: { layers: [
    { synth: 'Crittr', preset: 'cave_beast', pitch: -5, max: 1.8 },
    { synth: 'Choirr', preset: 'ominous', gain: 0.5, max: 1.8 }], level: 'loud' },
  boss_kiln_warlord_slam: { layers: [
    { synth: 'Boomr', preset: 'demolition', max: 1.2 },
    { synth: 'Clonkr', preset: 'metal_clang', pitch: -7, gain: 0.6, max: 0.8 }], level: 'loud' },
  boss_leviathan_roar: { layers: [
    { synth: 'Crittr', preset: 'ghost_whale', pitch: -5, max: 2.0 },
    { synth: 'Crittr', preset: 'cave_beast', pitch: -8, gain: 0.6, max: 2.0 }], level: 'loud' },
  boss_leviathan_splash: { layers: [
    { synth: 'Squishr', preset: 'wet_splat', pitch: -10, max: 1.0 },
    { synth: 'Boomr', preset: 'depth_charge', gain: 0.7, max: 1.2 }], level: 'loud' },
  boss_defeated: { layers: [
    { synth: 'Boomr', preset: 'implosion', gain: 0.6, max: 1.0 },
    { synth: 'Jinglr', preset: 'victory', delay: 0.4, max: 2.5 }], level: 'normal' },

  // --- Level objects and hazards ------------------------------------------------------------
  checkpoint: { layers: [{ synth: 'Jinglr', preset: 'checkpoint', max: 1.5 }], level: 'normal' },
  level_complete: { layers: [{ synth: 'Jinglr', preset: 'puzzle_solved', max: 2.5 }], level: 'normal' },
  door_open: { layers: [{ synth: 'Machinr', preset: 'heavy_door', max: 1.5 }], level: 'normal' },
  platform_crack: { layers: [{ synth: 'Fractr', preset: 'ice_crack', pitch: -7, max: 0.5 }], level: 'soft' },
  platform_collapse: { layers: [{ synth: 'Fractr', preset: 'stone_collapse', max: 1.2 }], level: 'normal' },
  crusher_slam: { layers: [
    { synth: 'Clonkr', preset: 'dungeon_gate', pitch: -3, max: 0.8 },
    { synth: 'Boomr', preset: 'barrel', gain: 0.4, max: 0.6 }], level: 'loud' },
  debris_impact: { layers: [
    { synth: 'Fractr', preset: 'stone_collapse', pitch: 3, max: 0.6 },
    { synth: 'Clonkr', preset: 'rubber_thud', gain: 0.6, max: 0.3 }], level: 'normal' },
  alarm_siren: { layers: [{ custom: 'siren' }], loop: 2.0, level: 'normal' },
  transmitter_signal: { layers: [{ synth: 'Signlr', preset: 'derelict_beacon', max: 2.0 }], level: 'normal' },
  thunder: { layers: [
    { synth: 'Boomr', preset: 'distant_charge', pitch: -8, max: 3.0 },
    { custom: 'rumble', gain: 0.7 }], level: 'loud' },

  // --- Loops --------------------------------------------------------------------------------
  drone_hover_loop: { layers: [{ synth: 'Machinr', preset: 'tiny_motor', pitch: -3 }], loop: 1.0, level: 'soft' },
  radiation_geiger_loop: { layers: [{ custom: 'geiger' }], loop: 3.0, level: 'soft', peak: -12 },
  conveyor_loop: { layers: [{ synth: 'Machinr', preset: 'clockwork', pitch: -5 }], loop: 2.0, level: 'soft' },
  crane_motor_loop: { layers: [{ synth: 'Machinr', preset: 'rusty_winch', pitch: -3 }], loop: 2.0, level: 'soft' },
  ambience_wind_loop: { layers: [{ custom: 'wind' }], loop: 12.0, level: 'ambience' },
  ambience_storm_loop: { layers: [{ custom: 'wind', gain: 1.0, seed: 'storm-wind' }, { custom: 'rain', gain: 0.6 }],
    loop: 12.0, level: 'ambience' },
  ambience_haven_loop: { layers: [{ custom: 'room_hum' }], loop: 8.0, level: 'ambience' },
  ambience_docks_loop: { layers: [{ custom: 'water' }, { custom: 'wind', gain: 0.35, seed: 'docks-wind' }],
    loop: 12.0, level: 'ambience' },

  // --- UI and Haven -------------------------------------------------------------------------
  ui_move: { layers: [{ synth: 'Bfxr', preset: 'blip_select', max: 0.1 }], level: 'ui' },
  ui_confirm: { layers: [{ synth: 'Jinglr', preset: 'confirm', max: 0.6 }], level: 'ui' },
  ui_back: { layers: [{ synth: 'Jinglr', preset: 'dismiss', max: 0.5 }], level: 'ui' },
  ui_pause: { layers: [{ synth: 'Signlr', preset: 'radar_blip', max: 0.4 }], level: 'ui' },
  workshop_craft: { layers: [
    { synth: 'Machinr', preset: 'servo', max: 0.5 },
    { synth: 'Clonkr', preset: 'metal_clang', gain: 0.5, delay: 0.35, max: 0.5 }], level: 'normal' },
  npc_talk: { layers: [{ synth: 'Bfxr', preset: 'blip_select', pitch: -7, max: 0.07 }], level: 'ui' },
};

// Loudness targets (RMS of the loudest 50 ms window, dBFS) and the peak ceiling.
const LEVELS = { ui: -20, soft: -18, normal: -15, loud: -12, ambience: -24 };
const PEAK_CEILING = Math.pow(10, -1 / 20); // -1 dBFS

// ---------------------------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------------------------

function loadBfxr() {
  globalThis.window = globalThis;
  vm.runInThisContext(fs.readFileSync(path.join(HERE, 'bfxrlib.min.js'), 'utf8'));
  return globalThis.bfxr;
}

function rng(seedText) { // mulberry32 seeded from a string hash
  let h = 1779033703 ^ seedText.length;
  for (let i = 0; i < seedText.length; i++) { h = Math.imul(h ^ seedText.charCodeAt(i), 3432918353); h = (h << 13) | (h >>> 19); }
  let a = h >>> 0;
  return () => { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

function resample(x, semitones) {
  if (!semitones) return x;
  const ratio = Math.pow(2, semitones / 12);
  const n = Math.max(1, Math.floor(x.length / ratio));
  const y = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const p = i * ratio, j = Math.floor(p), f = p - j;
    y[i] = (x[j] || 0) * (1 - f) + (x[j + 1] || 0) * f;
  }
  return y;
}

function trimSilence(x, rel = 0.003) {
  let peak = 0; for (const v of x) peak = Math.max(peak, Math.abs(v));
  const thresh = Math.max(1e-4, peak * rel); // about -50 dB below the sound's own peak
  let s = 0, e = x.length - 1;
  while (s < x.length && Math.abs(x[s]) < thresh) s++;
  while (e > s && Math.abs(x[e]) < thresh) e--;
  return x.subarray(Math.max(0, s - 32), Math.min(x.length, e + 64));
}

function cut(x, seconds, fade = 0.03) {
  const n = Math.min(x.length, Math.round(seconds * RATE));
  const y = Float32Array.from(x.subarray(0, n));
  if (n < x.length) {
    const f = Math.min(n, Math.round(fade * RATE));
    for (let i = 0; i < f; i++) y[n - 1 - i] *= i / f;
  }
  return y;
}

function makeLoop(x, seconds) {
  // Tile the source to seconds + crossfade, then crossfade the tail into the head.
  const n = Math.round(seconds * RATE);
  const xf = Math.min(Math.round(0.25 * n), Math.round(0.5 * RATE));
  const src = x.length ? x : new Float32Array(1);
  const long = new Float32Array(n + xf);
  if (src.length >= long.length) long.set(src.subarray(0, long.length));
  else {
    // Tile with short crossfades so the source repeats smoothly.
    const cf = Math.min(Math.round(src.length / 4), 2048);
    let pos = 0;
    while (pos < long.length) {
      for (let i = 0; i < src.length && pos + i < long.length; i++) {
        let g = 1;
        if (pos > 0 && i < cf) g = i / cf;
        if (i >= src.length - cf) g *= (src.length - i) / cf;
        long[pos + i] += src[i] * g;
      }
      pos += src.length - cf;
    }
  }
  const y = Float32Array.from(long.subarray(0, n));
  for (let i = 0; i < xf; i++) {
    const t = i / xf;
    y[i] = y[i] * Math.sqrt(t) + long[n + i] * Math.sqrt(1 - t);
  }
  return y;
}

function master(x, level, isLoop, peakDb) {
  if (!isLoop) {
    x = trimSilence(x);
    const f = Math.min(64, x.length); // tiny fade-in against clicks
    for (let i = 0; i < f; i++) x[i] *= i / f;
  }
  let dc = 0; for (const v of x) dc += v; dc /= x.length || 1;
  const y = Float32Array.from(x, v => v - dc);
  const win = Math.round(0.05 * RATE);
  let best = 0, acc = 0;
  for (let i = 0; i < y.length; i++) {
    acc += y[i] * y[i];
    if (i >= win) acc -= y[i - win] * y[i - win];
    best = Math.max(best, acc);
  }
  const rms = Math.sqrt(best / Math.min(win, y.length)) || 1e-9;
  let peak = 0; for (const v of y) peak = Math.max(peak, Math.abs(v));
  const target = Math.pow(10, LEVELS[level || 'normal'] / 20);
  let gain = target / rms;
  if (peakDb !== undefined) gain = Math.min(gain, Math.pow(10, peakDb / 20) / (peak || 1e-9));
  // Soft-limit anything that would exceed the ceiling.
  for (let i = 0; i < y.length; i++) {
    const v = y[i] * gain;
    y[i] = Math.abs(v) <= 0.8 ? v : Math.sign(v) * (0.8 + (PEAK_CEILING - 0.8) * Math.tanh((Math.abs(v) - 0.8) / (PEAK_CEILING - 0.8)));
  }
  return y;
}

function writeWav(file, x) {
  const n = x.length, buf = Buffer.alloc(44 + n * 2);
  buf.write('RIFF', 0); buf.writeUInt32LE(36 + n * 2, 4); buf.write('WAVE', 8);
  buf.write('fmt ', 12); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(RATE, 24); buf.writeUInt32LE(RATE * 2, 28); buf.writeUInt16LE(2, 32); buf.writeUInt16LE(16, 34);
  buf.write('data', 36); buf.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) buf.writeInt16LE(Math.round(Math.max(-1, Math.min(1, x[i])) * 32767), 44 + i * 2);
  fs.writeFileSync(file, buf);
}

// Simple filters for the custom generators.
function onePoleLP(cutoffHz) { const a = Math.exp(-2 * Math.PI * cutoffHz / RATE); let z = 0; return v => (z = v * (1 - a) + z * a); }
function bandPass(freq, q) { // RBJ biquad, recomputed per sample when freq changes
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  return (v, f = freq) => {
    const w = 2 * Math.PI * f / RATE, al = Math.sin(w) / (2 * q), c = Math.cos(w), a0 = 1 + al;
    const y = (al * v - al * x2 - (-2 * c) * y1 - (1 - al) * y2) / a0;
    x2 = x1; x1 = v; y2 = y1; y1 = y; return y;
  };
}

// ---------------------------------------------------------------------------------------------
// Custom generators (all seeded; length in seconds)
// ---------------------------------------------------------------------------------------------

const CUSTOM = {
  wind(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    let brown = 0; const bp = bandPass(400, 0.7), lp = onePoleLP(1800);
    const p1 = r() * 6.28, p2 = r() * 6.28;
    for (let i = 0; i < n; i++) {
      const t = i / RATE;
      brown = (brown + (r() * 2 - 1) * 0.02) * 0.998;
      const gust = 0.55 + 0.3 * Math.sin(2 * Math.PI * t / 5.3 + p1) + 0.15 * Math.sin(2 * Math.PI * t / 2.1 + p2);
      const whistle = bp(r() * 2 - 1, 300 + 350 * gust);
      y[i] = (lp(brown * 6) * 0.8 + whistle * 0.25) * gust;
    }
    return y;
  },
  rain(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    const lp = onePoleLP(5000); let hp = 0;
    for (let i = 0; i < n; i++) {
      let v = r() * 2 - 1;
      const l = lp(v); v = v - l * 0.6; hp = v;
      y[i] = hp * 0.15;
      if (r() < 0.0009) { // single drop
        const d = Math.round(RATE * (0.004 + r() * 0.006)), a = 0.3 + r() * 0.5;
        for (let k = 0; k < d && i + k < n; k++) y[i + k] += a * (r() * 2 - 1) * (1 - k / d);
      }
    }
    return y;
  },
  geiger(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    let t = 0;
    while (true) {
      t += -Math.log(1 - r()) / 9; // ~9 clicks per second, Poisson
      const i = Math.round(t * RATE); if (i >= n) break;
      const d = Math.round(RATE * 0.0025), a = 0.6 + r() * 0.4;
      for (let k = 0; k < d && i + k < n; k++) y[i + k] += a * (k < 3 ? 1 : (r() * 2 - 1)) * Math.exp(-k / (d / 4));
    }
    return y;
  },
  siren(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    let ph = 0;
    for (let i = 0; i < n; i++) {
      const t = i / RATE, sweep = 0.5 - 0.5 * Math.cos(2 * Math.PI * t / len);
      ph += 2 * Math.PI * (420 + 380 * sweep) / RATE;
      y[i] = Math.tanh(2.5 * Math.sin(ph)) * 0.5 + Math.sin(2 * ph) * 0.15;
    }
    return y;
  },
  beam_hum(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    let ph = 0;
    for (let i = 0; i < n; i++) {
      const t = i / RATE, wob = 1 + 0.02 * Math.sin(2 * Math.PI * 6 * t);
      ph += 2 * Math.PI * 220 * wob / RATE;
      const saw = ((ph / (2 * Math.PI)) % 1) * 2 - 1;
      y[i] = saw * 0.25 + Math.sin(ph * 2) * 0.2 + (r() * 2 - 1) * 0.05 * (1 + Math.sin(2 * Math.PI * 13 * t));
    }
    return y;
  },
  flame(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    const lp = onePoleLP(900), lp2 = onePoleLP(3500);
    for (let i = 0; i < n; i++) {
      const v = r() * 2 - 1;
      const roar = lp(v) * 3, hiss = (lp2(v) - lp(v)) * 0.6;
      const crackle = r() < 0.002 ? (r() * 2 - 1) * 0.8 : 0;
      y[i] = roar * (0.8 + 0.2 * Math.sin(i / RATE * 2 * Math.PI * 7)) + hiss + crackle;
    }
    return y;
  },
  room_hum(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    const lp = onePoleLP(250); let brown = 0;
    for (let i = 0; i < n; i++) {
      const t = i / RATE;
      brown = (brown + (r() * 2 - 1) * 0.02) * 0.997;
      y[i] = Math.sin(2 * Math.PI * 50 * t) * 0.25 + Math.sin(2 * Math.PI * 100 * t) * 0.12
        + Math.sin(2 * Math.PI * 150 * t) * 0.05 + lp(brown * 8) * 0.6;
    }
    return y;
  },
  water(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    const bp = bandPass(500, 0.8), lp = onePoleLP(700); let brown = 0;
    const p = r() * 6.28;
    for (let i = 0; i < n; i++) {
      const t = i / RATE;
      brown = (brown + (r() * 2 - 1) * 0.02) * 0.997;
      const swell = Math.pow(0.5 + 0.5 * Math.sin(2 * Math.PI * t / 3.7 + p), 2);
      y[i] = (lp(brown * 6) * 0.7 + bp(r() * 2 - 1, 300 + 500 * swell) * 0.35) * (0.3 + 0.7 * swell);
      if (r() < 0.0004) { // lapping plip
        const d = Math.round(RATE * 0.03), f = 600 + r() * 900;
        for (let k = 0; k < d && i + k < n; k++) y[i + k] += 0.25 * Math.sin(2 * Math.PI * (f + k * 8) * k / RATE) * (1 - k / d);
      }
    }
    return y;
  },
  rumble(len, r) {
    const n = Math.round(len * RATE), y = new Float32Array(n);
    const lp = onePoleLP(120); let brown = 0;
    for (let i = 0; i < n; i++) {
      const t = i / RATE;
      brown = (brown + (r() * 2 - 1) * 0.03) * 0.998;
      const env = Math.min(1, t / 0.15) * Math.exp(-t / (len * 0.35));
      y[i] = lp(brown * 10) * env;
    }
    return y;
  },
};

// ---------------------------------------------------------------------------------------------
// Render
// ---------------------------------------------------------------------------------------------

function renderSound(bfxr, name, spec) {
  const loopLen = spec.loop;
  const parts = spec.layers.map((L, idx) => {
    const seed = L.seed || `${name}#${idx}`;
    let x;
    if (L.custom) x = CUSTOM[L.custom]((loopLen || 3) + 0.6, rng(seed));
    else {
      // minLen: if the seeded preset is too short, try "<seed>/2", "<seed>/3", ... until it is long enough.
      x = trimSilence(bfxr.render(bfxr.preset(L.synth, L.preset, seed)));
      for (let k = 2; L.minLen && x.length < L.minLen * RATE && k <= 40; k++)
        x = trimSilence(bfxr.render(bfxr.preset(L.synth, L.preset, `${seed}/${k}`)));
    }
    x = resample(x, L.pitch || 0);
    if (L.max) x = cut(x, L.max);
    if (loopLen) x = makeLoop(x, loopLen);
    return { x, gain: L.gain ?? 1, delay: loopLen ? 0 : Math.round((L.delay || 0) * RATE) };
  });
  const len = Math.max(...parts.map(p => p.x.length + p.delay));
  let mix = new Float32Array(len);
  for (const p of parts) for (let i = 0; i < p.x.length; i++) mix[p.delay + i] += p.x[i] * p.gain;
  if (spec.max) mix = cut(mix, spec.max);
  return master(mix, spec.level, !!loopLen, spec.peak);
}

function main() {
  const bfxr = loadBfxr();
  if (bfxr.sampleRate !== RATE) throw new Error(`bfxr sample rate ${bfxr.sampleRate} != ${RATE}`);
  fs.mkdirSync(OUT_DIR, { recursive: true });
  const only = process.argv.slice(2);
  const names = only.length ? only : Object.keys(SOUNDS);
  for (const name of names) {
    const spec = SOUNDS[name];
    if (!spec) { console.error(`unknown sound: ${name}`); process.exitCode = 1; continue; }
    const y = renderSound(bfxr, name, spec);
    writeWav(path.join(OUT_DIR, name + '.wav'), y);
    let peak = 0; for (const v of y) peak = Math.max(peak, Math.abs(v));
    console.log(`${name.padEnd(30)} ${(y.length / RATE).toFixed(2).padStart(6)} s  peak ${(20 * Math.log10(peak || 1e-9)).toFixed(1)} dB${spec.loop ? '  (loop)' : ''}`);
  }
}

main();

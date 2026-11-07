"""Turns raw Stable Audio output (tools/music/raw/<track>.flac) into game-ready loops (audio/music/<track>.ogg).

For each track: trim leading/trailing silence, cut the fade-out ending, match loudness (RMS target), then fold the last
`crossfade` seconds over the start with an equal-power crossfade so the file loops without a seam,
and encode Ogg Vorbis. Needs ffmpeg and numpy.

Usage: python3 process_music.py [track ...]
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
RAW = HERE / "raw"
OUT = HERE.parent.parent / "audio" / "music"
RATE = 44100
CROSSFADE_S = 3.0
TARGET_RMS_DB = -18.0
PEAK_LIMIT = 0.95
SILENCE_DB = -50.0
## The generated tracks end with a fade-out; cut from the last second that is still within
## this many dB of the track's typical (median) loudness, so the loop doesn't dip at the seam.
OUTRO_DROP_DB = 9.0


def decode(path: Path) -> np.ndarray:
    pcm = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"],
        check=True, capture_output=True).stdout
    return np.frombuffer(pcm, dtype=np.float32).reshape(-1, 2).copy()


def encode(audio: np.ndarray, path: Path) -> None:
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", "-",
         "-c:a", "libvorbis", "-q:a", "5", str(path)],
        input=audio.astype(np.float32).tobytes(), check=True)


def trim_silence(a: np.ndarray) -> np.ndarray:
    level = np.abs(a).max(axis=1)
    loud = np.nonzero(level > 10 ** (SILENCE_DB / 20))[0]
    return a[loud[0]:loud[-1] + 1] if len(loud) else a


def cut_outro(a: np.ndarray) -> np.ndarray:
    secs = len(a) // RATE
    rms = np.array([np.sqrt(np.mean(a[i * RATE:(i + 1) * RATE] ** 2)) + 1e-9 for i in range(secs)])
    db = 20 * np.log10(rms)
    keep = np.nonzero(db > np.median(db) - OUTRO_DROP_DB)[0]
    end = (keep[-1] + 1) * RATE if len(keep) else len(a)
    return a[:end]


def normalize(a: np.ndarray) -> np.ndarray:
    rms = np.sqrt(np.mean(a ** 2)) + 1e-9
    a = a * (10 ** (TARGET_RMS_DB / 20) / rms)
    peak = np.abs(a).max()
    return a * (PEAK_LIMIT / peak) if peak > PEAK_LIMIT else a


def make_loop(a: np.ndarray) -> np.ndarray:
    n = int(CROSSFADE_S * RATE)
    t = np.linspace(0.0, np.pi / 2, n)[:, None]
    out = a[:-n].copy()
    out[:n] = a[:n] * np.sin(t) + a[-n:] * np.cos(t)
    return out


def main() -> None:
    tracks = json.loads((HERE / "tracks.json").read_text(encoding="utf-8"))["tracks"]
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or list(tracks):
        src = RAW / f"{name}.flac"
        if not src.exists():
            print("missing", src)
            continue
        a = make_loop(normalize(cut_outro(trim_silence(decode(src)))))
        encode(a, OUT / f"{name}.ogg")
        print(f"{name}: {len(a) / RATE:.1f} s")


if __name__ == "__main__":
    main()

"""Builds one ComfyUI API workflow per track in tracks.json (Stable Audio 3 Medium, no Qwen reprompt).

Usage: python3 build_workflows.py [track ...]   -> workflows/<track>.json
Each workflow records the checkpoint, prompt and seed, as the project guidelines ask.
"""
import json
import sys
from pathlib import Path

HERE = Path(__file__).parent
CKPT = "stable_audio_3_medium.safetensors"
TEXT_ENCODER = "t5gemma_b_b_ul2.safetensors"


def workflow(name: str, t: dict) -> dict:
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": CKPT}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": TEXT_ENCODER, "type": "stable_audio", "device": "default"}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 0], "text": t["prompt"]}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["2", 0], "text": ""}},
        "5": {"class_type": "EmptyLatentAudio", "inputs": {"seconds": float(t["seconds"]), "batch_size": 1}},
        "6": {"class_type": "KSampler", "inputs": {
            "model": ["1", 0], "positive": ["3", 0], "negative": ["4", 0], "latent_image": ["5", 0],
            "seed": t["seed"], "steps": t.get("steps", 8), "cfg": 1.0,
            "sampler_name": "lcm", "scheduler": "simple", "denoise": 1.0}},
        "7": {"class_type": "VAEDecodeAudio", "inputs": {"samples": ["6", 0], "vae": ["1", 2]}},
        "8": {"class_type": "SaveAudio", "inputs": {"audio": ["7", 0], "filename_prefix": f"signal/{name}"}},
    }


def main() -> None:
    tracks = json.loads((HERE / "tracks.json").read_text(encoding="utf-8"))["tracks"]
    names = sys.argv[1:] or list(tracks)
    out = HERE / "workflows"
    out.mkdir(exist_ok=True)
    for n in names:
        (out / f"{n}.json").write_text(json.dumps(workflow(n, tracks[n]), indent=2), encoding="utf-8")
        print("wrote", out / f"{n}.json")


if __name__ == "__main__":
    main()

"""Write a ComfyUI API workflow for Signal character art (house style).

Usage: python3 tools/art/make_character_workflow.py SPEC.json OUT.json
SPEC: {"prefix": "chars_design", "negative": "...", "items": [{"name", "prompt", "seeds": [..]}]}
"""
import json
import sys

BASE_NEG = ("blurry, photo, photorealistic, 3d render, text, letters, watermark, signature, logo, "
            "jpeg artifacts, multiple views, character sheet, frame, border, background scenery, "
            "cropped, out of frame, two people, crowd")


def build(spec: dict) -> dict:
    wf = {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "zavychromaxl_v100.safetensors"}},
        "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1],
              "lora_name": "pixel-art-xl-v1.1.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
        "3": {"class_type": "LoraLoader", "inputs": {"model": ["2", 0], "clip": ["2", 1],
              "lora_name": "Hyper-SDXL-8steps-CFG-lora.safetensors", "strength_model": 0.8, "strength_clip": 0.8}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1],
              "text": BASE_NEG + (", " + spec["negative"] if spec.get("negative") else "")}},
    }
    n = 10
    for item in spec["items"]:
        w, h = item.get("size", [832, 1216])
        for seed in item["seeds"]:
            p, l, k, d, s = (str(n + i) for i in range(5))
            wf[p] = {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": item["prompt"]}}
            wf[l] = {"class_type": "EmptyLatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}}
            wf[k] = {"class_type": "KSampler", "inputs": {"model": ["3", 0], "positive": [p, 0], "negative": ["5", 0],
                     "latent_image": [l, 0], "seed": seed, "steps": 8, "cfg": 5.0, "sampler_name": "euler",
                     "scheduler": "sgm_uniform", "denoise": 1.0}}
            wf[d] = {"class_type": "VAEDecode", "inputs": {"samples": [k, 0], "vae": ["1", 2]}}
            wf[s] = {"class_type": "SaveImage", "inputs": {"images": [d, 0],
                     "filename_prefix": f"signal/{spec['prefix']}/{item['name']}_s{seed}"}}
            n += 10
    return wf


if __name__ == "__main__":
    spec = json.load(open(sys.argv[1]))
    json.dump(build(spec), open(sys.argv[2], "w"), indent=1)
    print(sys.argv[2], len(spec["items"]), "items")

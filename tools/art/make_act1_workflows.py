"""Write the ComfyUI workflows for the Act 1 art (levels 2 to 4 and the first map fragment).

Usage: python3 tools/art/make_act1_workflows.py
House style: ZavyChroma XL + pixel-art-xl + Hyper-SDXL 8-step, CFG 5, euler / sgm_uniform.
Each workflow is saved in tools/art/workflows/ so every asset keeps its prompt and seed.
Act 1 shares the grey dawn sky of level 1 (art/backgrounds/bg_level01_sky.png).
"""
import json
from pathlib import Path

OUT = Path(__file__).resolve().parent / "workflows"
NEG = ("blurry, photo, photorealistic, 3d render, text, letters, words, numbers, watermark, signature, logo, "
       "jpeg artifacts, multiple views, frame, border, people, person")
SIL_FAR = "flat dark grey silhouette, backlit against a bright pale overcast sky, high contrast"
SIL_NEAR = "very dark silhouette, backlit against a bright pale overcast sky, high contrast"
TEX = "flat even lighting, tileable game texture"

SETS = {
    "level02_art": [
        ("bg_level02_far", 1536, 640, 4301, "pixel art, 2d side-scrolling game background layer, distant burned suburb after nuclear war, rows of houses with pitched roofs, dead trees and leaning power poles, " + SIL_FAR),
        ("bg_level02_near", 1536, 640, 4302, "pixel art, 2d side-scrolling game background layer, burned-out two-storey houses with collapsed roofs, charred picket fence, dead garden trees, " + SIL_NEAR),
        ("tex_level02_ground", 1024, 1024, 4303, "pixel art, seamless texture, top-down view of dry grey ash-covered soil with dead grass tufts and small stones, " + TEX),
        ("tex_level02_planks", 1024, 1024, 4304, "pixel art, seamless texture, charred blackened wooden floorboards with burnt brown edges, horizontal boards, " + TEX),
    ],
    "level03_art": [
        ("bg_level03_far", 1536, 640, 4311, "pixel art, 2d side-scrolling game background layer, distant collapsed elevated highway overpasses with broken spans and tall concrete pillars, abandoned trucks, " + SIL_FAR),
        ("bg_level03_near", 1536, 640, 4312, "pixel art, 2d side-scrolling game background layer, snapped concrete highway overpass on thick pillars, dangling rebar, wrecked cars hanging off the edge, " + SIL_NEAR),
        ("tex_level03_ground", 1024, 1024, 4313, "pixel art, seamless texture, top-down view of cracked dark grey asphalt road surface with gravel and patches of rubble, " + TEX),
        ("tex_level03_girder", 1024, 1024, 4314, "pixel art, seamless texture, rusty orange steel girder beam with rows of rivets, horizontal, " + TEX),
    ],
    "level04_art": [
        ("bg_level04_far", 1344, 768, 4321, "pixel art, 2d side-scrolling game background, inside an abandoned subway tunnel, curved wall of grimy square tiles, rusted cables and pipes along the wall, very dim blue-grey darkness"),
        ("bg_level04_near", 1536, 640, 4322, "pixel art, 2d side-scrolling game background layer, row of concrete subway station pillars and arches with hanging cables, " + SIL_NEAR),
        ("tex_level04_ground", 1024, 1024, 4323, "pixel art, seamless texture, old dark stone brick tunnel wall with damp grime, " + TEX),
        ("tex_level04_grate", 1024, 1024, 4324, "pixel art, seamless texture, rusted dark metal floor grating walkway, horizontal, " + TEX),
        ("doc_map_fragment", 1024, 1024, 4325, "pixel art, torn piece of an old military paper map, worn yellowed paper with creases, hand-drawn coastline, rivers and roads, small circles linked by a dotted line, plain dark background, no text, no letters"),
    ],
}


def workflow(items: list) -> dict:
    w = {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "zavychromaxl_v100.safetensors"}},
        "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1], "lora_name": "pixel-art-xl-v1.1.safetensors", "strength_model": 1.0, "strength_clip": 1.0}},
        "3": {"class_type": "LoraLoader", "inputs": {"model": ["2", 0], "clip": ["2", 1], "lora_name": "Hyper-SDXL-8steps-CFG-lora.safetensors", "strength_model": 0.8, "strength_clip": 0.8}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": NEG}},
    }
    for n, (name, width, height, seed, prompt) in enumerate(items):
        b = 10 * (n + 1)
        w[str(b)] = {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": prompt}}
        w[str(b + 1)] = {"class_type": "EmptyLatentImage", "inputs": {"width": width, "height": height, "batch_size": 1}}
        w[str(b + 2)] = {"class_type": "KSampler", "inputs": {
            "model": ["3", 0], "positive": [str(b), 0], "negative": ["5", 0], "latent_image": [str(b + 1), 0],
            "seed": seed, "steps": 8, "cfg": 5.0, "sampler_name": "euler", "scheduler": "sgm_uniform", "denoise": 1.0}}
        w[str(b + 3)] = {"class_type": "VAEDecode", "inputs": {"samples": [str(b + 2), 0], "vae": ["1", 2]}}
        w[str(b + 4)] = {"class_type": "SaveImage", "inputs": {"images": [str(b + 3), 0], "filename_prefix": f"signal/{name}"}}
    return w


if __name__ == "__main__":
    for set_name, items in SETS.items():
        path = OUT / f"{set_name}.json"
        path.write_text(json.dumps(workflow(items), indent=1))
        print("wrote", path.name, [i[0] for i in items])

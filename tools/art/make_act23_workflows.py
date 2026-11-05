"""Write the ComfyUI workflows for the Act 2 and 3 art (levels 5 to 10, skies, document pictures).

Usage: python3 tools/art/make_act23_workflows.py
House style as in make_act1_workflows.py (ZavyChroma XL + pixel-art-xl + Hyper-SDXL 8-step, CFG 5).
Act 2 has its own orange-haze sky, Act 3 a green-black storm sky (plan: one light per act).
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_act1_workflows import OUT, SIL_FAR, SIL_NEAR, TEX, workflow  # noqa: E402

HAZE_FAR = "flat dark brown silhouette, backlit against a bright hazy orange sky, high contrast"
HAZE_NEAR = "very dark silhouette, backlit against a bright hazy orange sky, high contrast"
STORM_FAR = "flat black silhouette, backlit against a glowing sickly green storm sky, high contrast"
STORM_NEAR = "pitch black silhouette, backlit against a glowing sickly green storm sky, high contrast"

SETS = {
    "act2_skies": [
        ("bg_act2_sky", 1536, 832, 4501, "pixel art, 2d game background, wide dusty orange hazy sky after nuclear war, pale sun disk behind thick dust, soft layered amber clouds, no ground, no buildings"),
        ("bg_act3_sky", 1536, 832, 4502, "pixel art, 2d game background, wide dark storm sky, churning black and dark green clouds, faint green glow on the horizon, distant lightning, no ground, no buildings"),
    ],
    "level05_art": [
        ("bg_level05_far", 1536, 640, 4511, "pixel art, 2d side-scrolling game background layer, distant ruined nuclear power plant, cooling towers and tall smokestacks, " + HAZE_FAR),
        ("bg_level05_near", 1536, 640, 4512, "pixel art, 2d side-scrolling game background layer, abandoned factory, tangled pipes, storage tanks and catwalks on steel frames, " + HAZE_NEAR),
        ("tex_level05_ground", 1024, 1024, 4513, "pixel art, seamless texture, stained dark industrial concrete floor slabs with oil stains and bolts, " + TEX),
        ("tex_level05_catwalk", 1024, 1024, 4514, "pixel art, seamless texture, yellow and black painted steel catwalk grating, horizontal, worn paint, " + TEX),
    ],
    "level06_art": [
        ("bg_level06_far", 1536, 640, 4521, "pixel art, 2d side-scrolling game background layer, distant flooded harbour with tall cargo cranes and a half-sunk container ship, " + HAZE_FAR),
        ("bg_level06_near", 1536, 640, 4522, "pixel art, 2d side-scrolling game background layer, stacked rusty shipping containers and wooden pier posts at the waterline, " + HAZE_NEAR),
        ("tex_level06_ground", 1024, 1024, 4523, "pixel art, seamless texture, wet dark concrete quay blocks with rust streaks and barnacles, " + TEX),
        ("tex_level06_planks", 1024, 1024, 4524, "pixel art, seamless texture, weathered grey wooden pier planks with iron nails, horizontal boards, " + TEX),
    ],
    "level07_art": [
        ("bg_level07_far", 1344, 768, 4531, "pixel art, 2d side-scrolling game background, inside an underground military bunker archive, long concrete corridor, rows of metal filing cabinets and shelves, dim orange emergency lights"),
        ("tex_level07_ground", 1024, 1024, 4533, "pixel art, seamless texture, grey poured concrete bunker wall blocks with stains and form lines, " + TEX),
        ("tex_level07_plate", 1024, 1024, 4534, "pixel art, seamless texture, olive green military steel floor plate with diamond tread pattern, horizontal, " + TEX),
        ("doc_relay_plans", 1024, 1024, 4535, "pixel art, old military blueprint on blue paper, schematic of a tall radio relay tower with lattice and dish antennas, white lines, worn creased paper, plain dark background, no text, no letters"),
    ],
    "level08_art": [
        ("bg_level08_far", 1536, 640, 4541, "pixel art, 2d side-scrolling game background layer, distant fortified scrap metal fort on a hill, wooden watchtowers, spiked walls and smoke, " + HAZE_FAR),
        ("bg_level08_near", 1536, 640, 4542, "pixel art, 2d side-scrolling game background layer, barricade of corrugated sheet metal, sharpened stakes and burnt car wrecks, " + HAZE_NEAR),
        ("tex_level08_ground", 1024, 1024, 4543, "pixel art, seamless texture, packed brown dirt with scattered rusty scrap metal and bolts, " + TEX),
        ("tex_level08_scrap", 1024, 1024, 4544, "pixel art, seamless texture, welded rusty scrap metal sheets with rivets and red paint, horizontal, " + TEX),
    ],
    "level09_art": [
        ("bg_level09_far", 1536, 640, 4551, "pixel art, 2d side-scrolling game background layer, vast glassed nuclear crater, stumps of melted skyscrapers on the far rim, " + STORM_FAR),
        ("bg_level09_near", 1536, 640, 4552, "pixel art, 2d side-scrolling game background layer, twisted fused steel beams and jagged black glass shards sticking out of the ground, " + STORM_NEAR),
        ("tex_level09_ground", 1024, 1024, 4553, "pixel art, seamless texture, cracked black volcanic glass ground with faint green glowing cracks, " + TEX),
        ("tex_level09_slab", 1024, 1024, 4554, "pixel art, seamless texture, melted and fused grey metal slab, horizontal, " + TEX),
    ],
    "level10_art": [
        ("bg_level10_far", 1536, 640, 4561, "pixel art, 2d side-scrolling game background layer, distant mountain ridge and a lone tall lattice radio tower on the summit, " + STORM_FAR),
        ("bg_level10_near", 1536, 640, 4562, "pixel art, 2d side-scrolling game background layer, close-up steel lattice of a radio tower, crossed diagonal beams and cables, " + STORM_NEAR),
        ("tex_level10_ground", 1024, 1024, 4563, "pixel art, seamless texture, weathered concrete tower foundation blocks with rusted bolts, " + TEX),
        ("tex_level10_girder", 1024, 1024, 4564, "pixel art, seamless texture, rusted red lattice steel girder with cross bracing and rivets, horizontal, " + TEX),
    ],
    "act3_sky_v2": [
        ("bg_act3_sky", 1536, 832, 4591, "pixel art, 2d game background, wide panorama of low heavy storm clouds in long horizontal bands, dark slate grey and dark green, a sickly green glow along the horizon, thin rain streaks, empty sky, no ground, no trees, no buildings"),
    ],
    "level09_art_v2": [
        ("bg_level09_far", 1536, 640, 4581, "pixel art, 2d side-scrolling game background layer, distant skyline of melted burnt skyscraper stumps and broken towers on the rim of a nuclear crater, flat dark silhouette, backlit against a bright pale grey-green sky, high contrast"),
        ("bg_level09_near", 1536, 640, 4582, "pixel art, 2d side-scrolling game background layer, foreground of jagged black glass shards, twisted steel beams and bent street lamps sticking out of the ground, very dark silhouette, backlit against a bright pale grey-green sky, high contrast"),
    ],
    "menu_art": [
        ("pic_title", 1536, 832, 4601, "pixel art, 2d game title screen background, a lone survivor with a backpack standing on a hill of rubble at dusk, seen from behind, looking at a distant tall radio tower on the horizon, ruined city silhouettes, dusty amber sky with a pale sun, wide empty sky in the upper half, no text"),
        ("pic_route_map", 1024, 640, 4602, "pixel art, top-down old hand-drawn paper map of a wild ruined region, a coastline with a harbour on the left side, a winding river, a road network, a large round crater in the north, mountains along the top edge, forests, worn yellowed paper with creases and stains, no text, no letters, no labels"),
    ],
    "ending_art": [
        ("pic_northlight", 1536, 832, 4571, "pixel art, 2d game illustration, a walled city on a hill at dusk with warm lights in many windows, a tall radio mast with a red light, snowy pine forest, calm sky with first stars, hopeful"),
        ("doc_ship_photo", 1024, 1024, 4572, "pixel art, faded old photograph of a cargo ship deck with a radio mast, sepia tones, torn corners, plain dark background, no text"),
    ],
}

if __name__ == "__main__":
    for set_name, items in SETS.items():
        path = OUT / f"{set_name}.json"
        path.write_text(json.dumps(workflow(items), indent=1))
        print("wrote", path.name, [i[0] for i in items])

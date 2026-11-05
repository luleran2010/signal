"""Build all Signal character sprite sheets and Godot SpriteFrames resources.

Usage: python3 tools/art/draw_characters.py [--preview DIR]
Writes art/characters/<name>.png (one row per animation, frames left to right) and
art/characters/<name>_frames.tres (SpriteFrames with one AtlasTexture per frame).
Sprites are drawn in code (tools/art/char_rig.py + draw_*.py) on the Signal 32 palette, using the
house-style ComfyUI concepts in tools/art_tests/raw/characters/ as design reference: at 32 px
tall, downscaled AI images turn to noise, so characters are hand-placed pixels.
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import draw_act1_enemies  # noqa: E402
import draw_bosses  # noqa: E402
import draw_brood_mother  # noqa: E402
import draw_enemies  # noqa: E402
import draw_player  # noqa: E402
import draw_raiders  # noqa: E402
import draw_residents  # noqa: E402
from char_rig import ROOT  # noqa: E402

OUT = ROOT / "art" / "characters"

# name -> (frame size, {animation: (frames, fps, loop)})
def characters() -> dict:
    p = draw_player.build()
    e = draw_enemies.build()
    r = draw_residents.build()
    a = draw_act1_enemies.build()
    b = draw_brood_mother.build()
    hound = {"run": 10, "glow": 6, "charge": 12, "pant": 4, "die": 8}
    spit = {"walk": 5, "spit": 8, "die": 8}
    crawl = {"hang": 3, "drop": 1, "walk": 10, "die": 8}
    boss = {"idle": 3, "walk": 6, "screech": 6, "dig": 10, "charge": 10, "stun": 4, "die": 6}
    once = {"die", "spit", "drop"}
    player_fps = {"idle": (4, True), "run": (12, True), "jump": (1, False), "fall": (6, True),
                  "melee": (20, False), "shoot": (1, False), "shoot_up": (1, False),
                  "run_shoot": (12, True), "run_shoot_up": (12, True), "air_shoot": (1, False),
                  "air_shoot_down": (1, False),
                  "shoot_down": (1, False), "shoot_ddiag": (1, False), "run_shoot_down": (12, True),
                  "air_shoot_ddiag": (1, False), "hurt": (1, False), "roll": (14, True),
                  "dead": (1, False)}
    rd = draw_raiders.build()
    raider_fps = {
        "raider_grunt": {"walk": 7, "windup": 1, "swing": 14, "cower": 9, "die": 8},
        "raider_rifleman": {"walk": 6, "aim": 1, "shoot": 14, "die": 8},
        "raider_shield": {"walk": 5, "bash": 10, "die": 8},
        "raider_grenadier": {"walk": 6, "windup": 1, "throw": 10, "die": 8},
        "scout_drone": {"fly": 16, "die": 10},
    }
    once_r = {"die", "swing", "shoot", "bash", "throw", "windup", "aim"}
    raiders = {name: ((draw_raiders.DRONE_W, draw_raiders.DRONE_H) if name == "scout_drone" else (draw_raiders.W, draw_raiders.H),
                      {k: (rd[name][k], fps, k not in once_r) for k, fps in anims.items()})
               for name, anims in raider_fps.items()}
    bo = draw_bosses.build()
    lev_fps = {"idle": 3, "spit": 8, "slam": 1, "stun": 4, "die": 5}
    cap_fps = {"walk": 5, "flame": 10, "shield": 4, "call": 3, "die": 5}
    once_b = {"die", "slam"}
    war_fps = {"walk": 5, "windup": 1, "swing": 12, "aim": 1, "shoot": 14, "leap": 1, "land": 1, "roar": 4, "throw": 8, "die": 5}
    once_w = {"die", "swing", "shoot", "throw"}
    bosses = {
        "leviathan": ((draw_bosses.LEV_W, draw_bosses.LEV_H), {k: (bo["leviathan"][k], fps, k not in once_b) for k, fps in lev_fps.items()}),
        "kiln_captain": ((draw_bosses.CAP_W, draw_bosses.CAP_H), {k: (bo["kiln_captain"][k], fps, k not in once_b) for k, fps in cap_fps.items()}),
        "kiln_warlord": ((draw_bosses.WAR_W, draw_bosses.WAR_H), {k: (bo["kiln_warlord"][k], fps, k not in once_w) for k, fps in war_fps.items()}),
    }
    return raiders | bosses | {
        "player": ((draw_player.W, draw_player.H),
                   {k: (p[k], fps, loop) for k, (fps, loop) in player_fps.items()}),
        "ash_rat": ((draw_enemies.RAT_W, draw_enemies.RAT_H), {"run": (e["rat_run"], 10, True), "die": (e["rat_die"], 10, False)}),
        "husk": ((draw_enemies.HUSK_W, draw_enemies.HUSK_H), {"walk": (e["husk_walk"], 6, True), "die": (e["husk_die"], 10, False)}),
        "glow_hound": ((draw_act1_enemies.HOUND_W, draw_act1_enemies.HOUND_H),
                       {k: (a["glow_hound"][k], fps, k not in once) for k, fps in hound.items()}),
        "spitter": ((draw_act1_enemies.SPIT_W, draw_act1_enemies.SPIT_H),
                    {k: (a["spitter"][k], fps, k not in once) for k, fps in spit.items()}),
        "crawler": ((draw_act1_enemies.CRAWL_W, draw_act1_enemies.CRAWL_H),
                    {k: (a["crawler"][k], fps, k not in once) for k, fps in crawl.items()}),
        "brood_mother": ((draw_brood_mother.W, draw_brood_mother.H),
                         {k: (b[k], fps, k not in once) for k, fps in boss.items()}),
        "guard": ((draw_residents.W, draw_residents.H), {"idle": (r["guard_idle"], 2, True)}),
        "medic": ((draw_residents.W, draw_residents.H), {"idle": (r["medic_idle"], 2, True)}),
        "mechanic": ((draw_residents.W, draw_residents.H), {"idle": (r["mechanic_idle"], 2, True)}),
    }


def _existing_uid(path: Path) -> str:
    """Keep the UID Godot assigned to an existing resource, so scenes referencing it stay valid."""
    if path.exists():
        first = path.read_text().split("\n", 1)[0]
        if 'uid="' in first:
            return ' uid="' + first.split('uid="')[1].split('"')[0] + '"'
    return ""


def write_sheet(name: str, size: tuple, anims: dict, out: Path = OUT) -> None:
    fw, fh = size
    cols = max(len(fr) for fr, _, _ in anims.values())
    sheet = Image.new("RGBA", (fw * cols, fh * len(anims)))
    subs, entries = [], []
    for row, (anim, (frames, fps, loop)) in enumerate(anims.items()):
        refs = []
        for i, fr in enumerate(frames):
            sheet.alpha_composite(fr.img, (i * fw, row * fh))
            sid = f"{anim}_{i}"
            subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("sheet")\n'
                        f"region = Rect2({i * fw}, {row * fh}, {fw}, {fh})\n")
            refs.append(f'{{\n"duration": 1.0,\n"texture": SubResource("{sid}")\n}}')
        entries.append(f'{{\n"frames": [{", ".join(refs)}],\n"loop": {"true" if loop else "false"},\n'
                       f'"name": &"{anim}",\n"speed": {float(fps)}\n}}')
    out.mkdir(parents=True, exist_ok=True)
    sheet.save(out / f"{name}.png")
    res_dir = "res://" + out.relative_to(ROOT).as_posix()
    uid = _existing_uid(out / f"{name}_frames.tres")
    tres = (f'[gd_resource type="SpriteFrames" load_steps={len(subs) + 2} format=3{uid}]\n\n'
            f'[ext_resource type="Texture2D" path="{res_dir}/{name}.png" id="sheet"]\n\n'
            + "\n".join(subs) + f'\n[resource]\nanimations = [{", ".join(entries)}]\n')
    (out / f"{name}_frames.tres").write_text(tres)
    print(f"wrote {out.relative_to(ROOT).as_posix()}/{name}.png {sheet.size} + {name}_frames.tres ({len(subs)} frames)")


def main() -> None:
    for name, (size, anims) in characters().items():
        write_sheet(name, size, anims)


if __name__ == "__main__":
    main()

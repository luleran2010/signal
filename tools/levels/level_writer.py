"""Writes a Signal level scene (.tscn) from a compact Python description.

Used by tools/levels/build_act1_levels.py to lay out the first versions of levels 2 to 4.
Positions: blocks, gates and crumble platforms in 16 px tiles (x, y of the top-left corner);
everything else in pixels. Ground level is y = 0, up is negative.
Once written, a level is an ordinary scene: edit it in Godot (re-running the builder overwrites it).
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
T = 16

SCENES = {
    "block": "res://levels/objects/block.tscn",
    "crumble": "res://levels/objects/crumble_platform.tscn",
    "rad": "res://levels/objects/radiation_zone.tscn",
    "kill": "res://levels/objects/kill_zone.tscn",
    "sign": "res://levels/objects/sign.tscn",
    "pickup": "res://levels/objects/pickup.tscn",
    "intel": "res://levels/objects/intel_pickup.tscn",
    "cp": "res://levels/objects/checkpoint.tscn",
    "exit": "res://levels/objects/level_exit.tscn",
    "debris": "res://levels/objects/falling_debris.tscn",
    "lamp": "res://levels/objects/lamp.tscn",
    "gate": "res://levels/objects/gate.tscn",
    "arena": "res://levels/objects/boss_arena.tscn",
    "backdrop": "res://levels/objects/parallax_backdrop.tscn",
    "player": "res://player/player.tscn",
    "hud": "res://ui/hud.tscn",
    "rat": "res://enemies/ash_rat/ash_rat.tscn",
    "husk": "res://enemies/husk/husk.tscn",
    "hound": "res://enemies/glow_hound/glow_hound.tscn",
    "spitter": "res://enemies/spitter/spitter.tscn",
    "crawler": "res://enemies/crawler/crawler.tscn",
    "brood": "res://enemies/bosses/brood_mother/brood_mother.tscn",
    "weapon": "res://levels/objects/weapon_pickup.tscn",
    "grunt": "res://enemies/raiders/raider_grunt.tscn",
    "rifleman": "res://enemies/raiders/raider_rifleman.tscn",
    "shield": "res://enemies/raiders/raider_shield.tscn",
    "grenadier": "res://enemies/raiders/raider_grenadier.tscn",
    "drone": "res://enemies/raiders/scout_drone.tscn",
}
GROUPS = ["Terrain", "Hazards", "Lights", "Signs", "Pickups", "Intel", "Checkpoints", "Gates", "Enemies"]


def v2(x, y) -> str:
    return f"Vector2({x:g}, {y:g})"


class Level:
    def __init__(self, node_name: str, level_id: str, next_level: str, camera: tuple, terrain: str):
        self.node_name, self.level_id, self.next_level, self.camera = node_name, level_id, next_level, camera
        self.ext = {"level": ("Script", "res://levels/level.gd"), "terrain": ("Resource", terrain)}
        self.root_props: list = []
        self.nodes = {g: [] for g in GROUPS}
        self.tail: list = []
        self.names: set = set()

    # --- helpers --------------------------------------------------------
    def _scene(self, key: str) -> str:
        self.ext.setdefault(key, ("PackedScene", SCENES[key]))
        return key

    def _tex(self, path: str) -> str:
        key = "tex_" + Path(path).stem
        self.ext.setdefault(key, ("Texture2D", path))
        return key

    def _node(self, group: str, name: str, key: str, pos: tuple, props: list) -> None:
        assert name not in self.names, name
        self.names.add(name)
        parent = "." if group == "" else group
        lines = [f'[node name="{name}" parent="{parent}" instance=ExtResource("{self._scene(key)}")]',
                 f"position = {v2(*pos)}"] + props
        (self.tail if group == "" else self.nodes[group]).append("\n".join(lines))

    # --- terrain ----------------------------------------------------------
    def block(self, name, tx, ty, w, h, one_way=False, top=True):
        props = ['style = ExtResource("terrain")', f"size_tiles = Vector2i({w}, {h})"]
        if one_way:
            props.append("one_way = true")
        if not top:
            props.append("draw_top = false")
        self._node("Terrain", name, "block", (tx * T, ty * T), props)

    def crumble(self, name, tx, ty, w, h=1):
        self._node("Terrain", name, "crumble", (tx * T, ty * T),
                   ['style = ExtResource("terrain")', f"size_tiles = Vector2i({w}, {h})"])

    def gate(self, name, tx, ty, w, h, look="shutter", closed=True):
        self._node("Gates", name, "gate", (tx * T, ty * T),
                   [f"size_tiles = Vector2i({w}, {h})", f'look = "{look}"', f"closed = {'true' if closed else 'false'}"])

    # --- hazards and objects -----------------------------------------------
    def rad(self, name, x, y, w, h, per_second=None):
        props = [f"size = {v2(w, h)}"] + ([f"radiation_per_second = {per_second:g}"] if per_second else [])
        self._node("Hazards", name, "rad", (x, y), props)

    def kill(self, x, y, w, h=32):
        self._node("Hazards", "KillZone", "kill", (x, y), [f"size = {v2(w, h)}"])

    def debris(self, name, x, y, **kw):
        self._node("Hazards", name, "debris", (x, y), [f"{k} = {val}" for k, val in kw.items()])

    def lamp(self, name, x, y=0, lit=False, switchable=True):
        props = (["lit = true"] if lit else []) + ([] if switchable else ["switchable = false"])
        self._node("Lights", name, "lamp", (x, y), props)

    def sign(self, name, x, y, key):
        self._node("Signs", name, "sign", (x, y), [f'text_key = "{key}"'])

    def pickup(self, name, x, y, kind="food"):
        self._node("Pickups", name, "pickup", (x, y), [] if kind == "food" else [f'kind = "{kind}"'])

    def weapon(self, name, x, y, weapon_id):
        self._node("Pickups", name, "weapon", (x, y), [f'weapon_id = &"{weapon_id}"'])

    def intel(self, name, x, y, doc):
        self._node("Intel", name, "intel", (x, y), [f'document_id = &"{doc}"'])

    def checkpoint(self, name, x, y=0):
        self._node("Checkpoints", name, "cp", (x, y), [])

    def enemy(self, name, kind, x, y=0, **kw):
        self._node("Enemies", name, kind, (x, y), [f"{k} = {val}" for k, val in kw.items()])

    def arena(self, x, y, w, h, boss, gates, lamps, burrows):
        name = "BossArena"
        self.names.add(name)
        paths = ", ".join(f'NodePath("../Gates/{g}")' for g in gates)
        lpaths = ", ".join(f'NodePath("../Lights/{l}")' for l in lamps)
        lines = [f'[node name="{name}" parent="." instance=ExtResource("{self._scene("arena")}")]',
                 f"position = {v2(x, y)}", f"size = {v2(w, h)}",
                 f'boss_path = NodePath("../Enemies/{boss}")',
                 f"gate_paths = Array[NodePath]([{paths}])", f"lamp_paths = Array[NodePath]([{lpaths}])"]
        self.tail.append("\n".join(lines))
        for i, (bx, by) in enumerate(burrows):
            self.tail.append(f'[node name="Burrow{i + 1}" type="Marker2D" parent="BossArena"]\nposition = {v2(bx - x, by - y)}')

    def exit(self, x, y, w=48, h=48):
        self._node("", "LevelExit", "exit", (x, y), [f"size = {v2(w, h)}"])

    def backdrop(self, layers, **props):
        keys = ", ".join(f'ExtResource("{self._tex(p)}")' for p in layers)
        self.backdrop_props = [f"layers = Array[Texture2D]([{keys}])"] + [f"{k} = {val}" for k, val in props.items()]

    # --- output -------------------------------------------------------------
    def write(self, player: tuple, path: str, dark: bool = False) -> None:
        self._scene("backdrop"), self._scene("player"), self._scene("hud")
        out = ["[gd_scene format=3]", "\n".join(f'[ext_resource type="{typ}" path="{p}" id="{key}"]'
                                                for key, (typ, p) in self.ext.items())]
        cx, cy, cw, ch = self.camera
        out.append(f'\n[node name="{self.node_name}" type="Node2D"]\nscript = ExtResource("level")\n'
                   f'level_id = &"{self.level_id}"\nnext_level = &"{self.next_level}"\n'
                   f"camera_limits = Rect2i({cx}, {cy}, {cw}, {ch})" + ("\ndark = true" if dark else ""))
        out.append(f'[node name="ParallaxBackdrop" parent="." instance=ExtResource("backdrop")]\n' + "\n".join(self.backdrop_props))
        for g in GROUPS:
            out.append(f'[node name="{g}" type="Node2D" parent="."]')
            out.extend(self.nodes[g])
        out.extend(self.tail)
        out.append(f'[node name="Player" parent="." instance=ExtResource("player")]\nposition = {v2(*player)}')
        out.append('[node name="HUD" parent="." instance=ExtResource("hud")]')
        target = ROOT / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("\n\n".join(out) + "\n")
        print("wrote", path, f"({sum(len(n) for n in self.nodes.values()) + len(self.tail)} nodes)")

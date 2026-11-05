"""First layouts of Act 3: level 9 (The Dead Zone) and level 10 (Relay Tower).

Usage: python3 tools/levels/build_act3_levels.py [level_09|level_10 ...]
Writes levels/level_NN/level_NN.tscn. See level_writer.py for units. Re-running overwrites the
scene, so once a level is tuned in the Godot editor, edit the scene there instead.
Act 3 light: green-black storm (art/backgrounds/bg_act3_sky.png).
"""
import sys

from level_writer import T, Level

SKY3 = "res://art/backgrounds/bg_act3_sky.png"
BG = "res://art/backgrounds/"


def level_09() -> None:
    """The Dead Zone: constant radiation outside shelters, gusts and lightning, the rifle."""
    L = Level("Level09", "level_09", "level_10", (0, -224, 170 * T, 288), "res://data/terrain/level09.tres")
    L.backdrop([SKY3, BG + "bg_level09_far.png", BG + "bg_level09_near.png"])
    L.block("WallLeft", -2, -14, 2, 18)
    L.block("Ground1", 0, 0, 30, 4)
    L.block("Mound1", 16, -2, 4, 2)
    L.block("Ground2", 33, 0, 27, 4)
    L.block("SpireStep", 54, -1, 1, 1)
    L.block("GlassSpire", 55, -3, 2, 3)
    L.block("Ground3", 60, 0, 4, 4)
    L.block("PlateauStep", 61, -1, 3, 1)
    L.block("Plateau", 64, -3, 26, 7)
    L.block("BusBody", 82, -5, 3, 2)
    L.block("BusRoof", 85, -7, 3, 1, one_way=True)
    L.block("Ground4", 90, 0, 14, 4)
    L.block("CarWreck", 98, -2, 4, 2)
    L.block("Ground5", 107, 0, 63, 4)
    L.block("CampCrateStep", 139, -1, 1, 1)
    L.block("CampCrate", 140, -3, 3, 3)
    L.block("WallRight", 170, -14, 2, 18)
    L.shelter("Shelter1", 1 * T, 0, 9 * T)
    L.shelter("Shelter2", 44 * T, 0, 8 * T)
    L.shelter("Shelter3", 74 * T, -48, 7 * T)
    L.shelter("Shelter4", 112 * T, 0, 8 * T)
    L.shelter("Shelter5", 156 * T, 0, 8 * T)
    L.storm(radiation_per_second=5.0)
    L.kill(-32, 96, 174 * T)
    L.sign("SignStorm", 4 * T, 0, "SIGN_STORM")
    L.sign("SignRifle", 12 * T, 0, "SIGN_RIFLE")
    L.sign("SignLightning", 24 * T, 0, "SIGN_LIGHTNING")
    L.sign("SignGust", 29 * T, 0, "SIGN_GUST")
    L.weapon("Rifle", 8 * T, -10, "rifle")
    L.pickup("Cure1", 6 * T, -8, "cure")
    L.pickup("Ammo1", 18 * T, -40, "ammo")
    L.pickup("Cure2", 47 * T, -8, "cure")
    L.pickup("Food1", 40 * T, -8)
    L.pickup("Devices1", 70 * T, -56, "devices")
    L.pickup("Cure3", 77 * T, -56, "cure")
    L.pickup("Ammo2", 94 * T, -8, "ammo")
    L.pickup("Cure4", 115 * T, -8, "cure")
    L.pickup("Ammo3", 128 * T, -8, "ammo")
    L.pickup("Devices2", 141 * T, -56, "devices")
    L.pickup("Cure5", 159 * T, -8, "cure")
    L.pickup("Food2", 162 * T, -8)
    L.intel("StoryBroadcast", 100 * T, -44, "doc_l09_broadcast")
    L.intel("HiddenJournal", 86 * T, -124, "doc_l09_journal")
    L.checkpoint("CheckpointShelter2", 45 * T)
    L.checkpoint("CheckpointPlateau", 76 * T, -48)
    L.checkpoint("CheckpointShelter4", 113 * T)
    L.checkpoint("CheckpointCamp", 155 * T)
    L.enemy("Hound1", "hound", 22 * T)
    L.enemy("Husk1", "husk", 38 * T)
    L.enemy("Spitter1", "spitter", 55 * T + 8, -48)
    L.enemy("Hound2", "hound", 70 * T, -48)
    L.enemy("Husk2", "husk", 86 * T, -48)
    L.enemy("Spitter2", "spitter", 100 * T, -32)
    L.enemy("Hound3", "hound", 122 * T)
    L.enemy("Shield1", "shield", 132 * T)
    L.enemy("Rifleman1", "rifleman", 141 * T + 8, -48)
    L.enemy("Grunt1", "grunt", 146 * T)
    L.enemy("Drone1", "drone", 150 * T, -90)
    L.enemy("Grunt2", "grunt", 152 * T)
    L.exit(170 * T - 48, -48)
    L.write((40, 0), "levels/level_09/level_09.tscn")


# Zig-zag girders: x of the left end, bouncing between the tower legs.
ZIG = [3, 9, 15, 21, 27, 33, 27, 21, 15, 9]


def level_10() -> None:
    """Relay Tower: the climb up Relay 7 (girders, rotten girders, drones, riflemen on the landings).
    Boss: the Kiln Warlord on the top deck; then key the transmitter."""
    top = -56  # deck row (tiles)
    L = Level("Level10", "level_10", "", (-32, top * T - 160, 40 * T + 64, -top * T + 224), "res://data/terrain/level10.tres")
    L.backdrop([BG + "bg_level10_far.png", BG + "bg_level10_near.png"], scroll_x="Array[float]([0.05, 0.25])",
               scroll_y="Array[float]([0.02, 0.06])", bottom_offset="Array[float]([0.0, 0.0])")
    L.block("WallLeft", -2, top - 8, 2, -top + 12, top=False)
    L.block("WallRight", 40, top - 8, 2, -top + 12, top=False)
    L.block("Base", 0, 0, 40, 4)
    rotten = {5, 6, 13, 14, 22}
    landings = {8: "Landing1", 17: "Landing2"}
    for i in range(27):
        y = -2 * (i + 1)
        if i in landings:
            L.block(landings[i], 4, y, 32, 1, one_way=True)
            continue
        x = ZIG[(i + 4) % len(ZIG)]
        if i == 26:
            L.block("Girder27", 1, y, 7, 1, one_way=True)
        elif i in rotten:
            L.crumble(f"Rotten{i + 1}", x, y, 5)
        else:
            L.block(f"Girder{i + 1}", x, y, 5, 1, one_way=True)
    # A side ledge off the climb (the deserter's note), reached from girder 11.
    L.block("SideLedge", 34, -24, 4, 1, one_way=True)
    # Top deck, upper girders only the Warlord's landings break (one-way: he is taller than the gap
    # under them, and a solid block would push him down through the deck), and the transmitter.
    L.block("Deck", 1, top, 38, 1, one_way=True)
    L.crumble("Upper1", 8, top - 2, 4, player_triggered=False, one_way=True)
    L.crumble("Upper2", 18, top - 2, 4, player_triggered=False, one_way=True)
    L.crumble("Upper3", 28, top - 2, 4, player_triggered=False, one_way=True)
    L.transmitter("Transmitter", 35 * T, top * T)
    L.storm(radiation_per_second=0.0, gust_interval="Vector2(9999, 9999)", lightning_interval="Vector2(4.0, 7.0)")
    for i, (yy, xx) in enumerate(((-14, 12), (-30, 20), (-44, 14))):
        L.debris(f"Debris{i + 1}", xx * T, (yy - 10) * T, interval="Vector2(2.0, 3.2)")
    L.sign("SignTower", 6 * T, 0, "SIGN_TOWER")
    L.sign("SignWarlord", 5 * T, top * T, "SIGN_WARLORD")
    L.pickup("Ammo1", 10 * T, -8, "ammo")
    L.pickup("Cure1", 30 * T, -8, "cure")
    L.pickup("AmmoL1", 20 * T, -18 * T - 8, "ammo")
    L.pickup("CureL1", 24 * T, -18 * T - 8, "cure")
    L.pickup("FoodSide", 36 * T, -24 * T - 8)
    L.pickup("AmmoL2", 12 * T, -36 * T - 8, "ammo")
    L.pickup("CureL2", 28 * T, -36 * T - 8, "cure")
    L.pickup("AmmoTop", 3 * T, -54 * T - 8, "ammo")
    L.pickup("CureTop", 5 * T, -54 * T - 8, "cure")
    L.intel("StoryKeeper", 32 * T, -36 * T - 12, "doc_l10_keeper")
    L.intel("HiddenNote", 37 * T, -24 * T - 12, "doc_l10_note")
    L.checkpoint("CheckpointLanding1", 8 * T, -18 * T)
    L.checkpoint("CheckpointLanding2", 8 * T, -36 * T)
    L.checkpoint("CheckpointTop", 2 * T, -54 * T)
    L.enemy("Drone1", "drone", 20 * T, -10 * T)
    L.enemy("Rifleman1", "rifleman", 30 * T, -18 * T)
    L.enemy("Grunt1", "grunt", 14 * T, -18 * T)
    L.enemy("Drone2", "drone", 18 * T, -27 * T)
    L.enemy("Grenadier1", "grenadier", 24 * T, -36 * T)
    L.enemy("Shield1", "shield", 16 * T, -36 * T)
    L.enemy("Drone3", "drone", 22 * T, -46 * T)
    L.enemy("Warlord", "warlord", 20 * T, top * T)
    L.arena(6 * T, top * T - 128, 33 * T, 128, "Warlord", [], [], [(31 * T, top * T)])
    L.write((40, 0), "levels/level_10/level_10.tscn")


if __name__ == "__main__":
    wanted = [a for a in sys.argv[1:] if not a.startswith("--")] or ["level_09", "level_10"]
    wanted = [w for w in wanted if not w.startswith("--")]
    for name in wanted:
        globals()[name]()

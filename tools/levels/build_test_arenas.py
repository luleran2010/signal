"""Small test arenas for the automated smoke tests (not part of the game).

Usage: python3 tools/levels/build_test_arenas.py
Writes tools/tests/arenas/raider_arena.tscn: flat ground, a ledge for the grenadier, one of each raider.
"""
from level_writer import T, Level

SKY = "res://art/backgrounds/bg_level01_sky.png"


def raider_arena() -> None:
    L = Level("RaiderArena", "test_arena", "", (0, -200, 120 * T, 264), "res://data/terrain/level01.tres")
    L.backdrop([SKY])
    L.block("WallLeft", -2, -12, 2, 16)
    L.block("Ground", 0, 0, 120, 4)
    L.block("Ledge", 88, -6, 8, 6)
    L.block("WallRight", 120, -12, 2, 16)
    L.enemy("Grunt", "grunt", 14 * T)
    L.enemy("Rifleman", "rifleman", 40 * T)
    L.enemy("Shield", "shield", 64 * T)
    L.enemy("Grenadier", "grenadier", 92 * T, -6 * T)
    L.enemy("Drone", "drone", 104 * T, -5 * T)
    L.weapon("Shotgun", 4 * T, -8, "shotgun")
    L.weapon("Rifle", 6 * T, -8, "rifle")
    L.write((24, 0), "tools/tests/arenas/raider_arena.tscn")


if __name__ == "__main__":
    raider_arena()

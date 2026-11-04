"""Signal Haven residents: guard, medic, mechanic. 32 x 40 frames, facing right, 4-frame idle.

Design reference: tools/art_tests/raw/characters/guard_s5401, medic_s5501, mechanic_s5601.
"""
from char_rig import Frame, arm, leg

W, H = 32, 40
GROUND = 39
SKIN = {"S": "sunset", "s": "dusk 3", "o": "ink"}

GUARD_LEGEND = dict(SKIN, M="steel 3", m="steel 2", N="steel 4", h="rust 3",
                    V="ash 4", v="ash 3", b="rust 1", T="rust 3", t="rust 2", p="ash 5")
GUARD = [
    "....mMMMm....",
    "...mMMNNMm...",
    "..mmmmmmmmmm.",
    "..hhSSSSSs...",
    "..hhSSSoSS...",
    "..hhSSSSSSS..",
    "..hh.SSSSs...",
    "..h...sSs....",
    "....vVVVVv...",
    "...vVVVVVVv..",
    "...vVpVVVVv..",
    "...vVVVVVVv..",
    "...vVVVVVVv..",
    "...vVVVVVVv..",
    "...bbbbbbbb..",
    "...tTTTTTTt..",
]

MEDIC_LEGEND = dict(SKIN, g="ash 6", G="ash 5", y="ash 5", L="steel 4", W="bone", w="ash 6",
                    R="blood 2", c="steel 2", b="rust 2")
MEDIC = [
    "....gggg.....",
    "...gggggg....",
    "...gSSSSS....",
    "...gSLoLL....",
    "...gSSSSSS...",
    "...gGGGGs....",
    "....GGGG.....",
    "....wWcWw....",
    "...wWWcWWw...",
    "...wRRWWWw...",
    "...wRRWWWWw..",
    "...wWWWWWWw..",
    "...wWWWWWWw..",
    "...wWWWWWWw..",
    "...wWWWWWWw..",
    "...wWWWWWWw..",
    "...wWWW.WWw..",
    "...ww.....w..",
]

MECH_LEGEND = dict(SKIN, k="shadow", K="ash 1", q="steel 4", Q="steel 3",
                   O="amber", d="rust 5", e="pale amber", u="steel 2", b="rust 1", y="ash 5")
MECH = [
    ".....kkkk.....",
    "....kQqqQk....",
    "...kkKKKKkk...",
    "...kkSSSSS....",
    "...kSSSoSS....",
    "...kSSSSSSS...",
    "....SSSSSs....",
    ".....sSSs.....",
    "...uOuuuuOu...",
    "..uuOuuuuOuu..",
    "..uuOOOOOOuu..",
    "..uuOdOOOOOu..",
    "...OOOOOOOO...",
    "...bbybbbbb...",
    "...OOOOOOOO...",
    "...OOOOOOOO...",
]


def _frame(body, legend, x0, y0, bob, legs, arms, extra=None) -> Frame:
    f = Frame(W, H)
    for hip, knee, foot, trouser, boot in legs:
        leg(f, hip, knee, foot, trouser, boot)
    if extra:
        extra(f, bob, "behind")
    f.blit(body, legend, x0, y0 + bob)
    for sh, el, hand, sleeve, glove in arms:
        arm(f, (sh[0], sh[1] + bob), (el[0], el[1] + bob), (hand[0], hand[1] + bob), sleeve, glove)
    if extra:
        extra(f, bob, "front")
    f.outline()
    return f


def _idle(make) -> list:
    return [make(b) for b in (0, 0, 1, 1)]


def guard() -> list:
    def rifle(f: Frame, bob: int, layer: str) -> None:
        if layer == "front":  # held upright in front of the body
            f.line((20, 10 + bob), (20, 30 + bob), "ash 3")
            f.line((21, 22 + bob), (21, 30 + bob), "rust 3")
            f.put(20, 9 + bob, "ash 5")

    def make(bob: int) -> Frame:
        legs = [((15, 26), (15, 32), (14, GROUND), "rust 2", "rust 1"),
                ((17, 26), (18, 32), (18, GROUND), "rust 3", "rust 1")]
        arms = [((17, 18), (18, 22), (20, 24), "steel 2", "rust 1")]
        return _frame(GUARD, GUARD_LEGEND, 9, 10, bob, legs, arms, rifle)
    return _idle(make)


def medic() -> list:
    def satchel(f: Frame, bob: int, layer: str) -> None:
        if layer == "front":
            f.line((14, 18 + bob), (19, 25 + bob), "rust 2")
            f.rect(12, 25 + bob, 4, 4, "rust 3")
            f.rect(12, 25 + bob, 4, 1, "rust 2")

    def make(bob: int) -> Frame:
        legs = [((15, 28), (15, 33), (14, GROUND), "steel 2", "rust 2"),
                ((17, 28), (18, 33), (18, GROUND), "steel 3", "rust 2")]
        arms = [((17, 18), (17, 22), (18, 26), "ash 6", "sunset")]
        return _frame(MEDIC, MEDIC_LEGEND, 9, 9, bob, legs, arms, satchel)
    return _idle(make)


def mechanic() -> list:
    def wrench(f: Frame, bob: int, layer: str) -> None:
        if layer == "front":
            f.line((21, 25 + bob), (23, 32 + bob), "ash 5")
            f.put(22, 33 + bob, "ash 6")
            f.put(24, 33 + bob, "ash 6")
            f.put(24, 32 + bob, "ash 5")

    def make(bob: int) -> Frame:
        legs = [((14, 26), (14, 32), (13, GROUND), "rust 4", "rust 1"),
                ((17, 26), (18, 32), (18, GROUND), "rust 5", "rust 1")]
        arms = [((18, 19), (20, 22), (21, 25), "steel 2", "rust 1")]
        return _frame(MECH, MECH_LEGEND, 9, 10, bob, legs, arms, wrench)
    return _idle(make)


def build() -> dict:
    return {"guard_idle": guard(), "medic_idle": medic(), "mechanic_idle": mechanic()}

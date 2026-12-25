"""Que lleva cada sonido. R(nombre, familia, volumen en LUFS del trozo mas fuerte, tomas, como se hace la toma i). Lo entrecomillado dentro de orig() es una grabacion
CC0 (CREDITOS.md); lo demas se hace aqui con las piezas. Los volumenes van por familias, en hazlo.py: aqui solo se dice cuanto se aparta cada uno."""
import numpy as np
from base import FR
from piezas import *

S = {}


def R(nombre, familia, lufs, tomas, hace, **op):
    assert nombre not in S, nombre
    S[nombre] = dict(familia=familia, lufs=lufs, tomas=tomas, hace=hace, **op)


def de(*l):
    """La grabacion que toca a cada toma"""
    return lambda i: l[i % len(l)]


# ================================================================ los golpes
_flojos, _medios, _fuertes = de("hit12", "hit18", "hit16", "hit14"), de("hit03", "hit10", "hit13", "hit15"), de("hit08", "hit34", "hit20", "hit36")

R("golpe_flojo", "golpes", -24, 4, lambda i: capas(
    (altos(orig(_flojos(i), 1.18, 0.15, baja=0.08), 330, 3), 1.0), (banda(ruido(0.03), 1400, 5200) * cae(0.03, 0.03), 0.8)))
R("golpe_medio", "golpes", -20, 4, lambda i: satura(capas(
    (orig(_medios(i), 1.05, 0.30, baja=0.18), 1.0), (pum(0.22, 170, 78, 0.18), 0.45), (banda(ruido(0.03), 900, 4200) * cae(0.03, 0.03), 0.6)), 1.4))
R("golpe_fuerte", "golpes", -15, 4, lambda i: satura(capas(
    (orig(_fuertes(i), 0.88, 0.60, baja=0.4), 1.0), (pum(0.7, 135, 44, 0.60), 1.15), (altos(orig(_flojos(i), 0.8, 0.12), 700), 0.55),
    (bajos(ruido(0.55, 2), 420) * cae(0.55, 0.5, 0.01), 0.5)), 2.2), fuerte=1)
R("remate", "golpes", -15.5, 2, lambda i: satura(capas(
    (orig(de("hit21", "hit35")(i), 0.72, 0.9, baja=0.6), 1.0), (pum(1.0, 110, 33, 0.95), 1.2), (modos(0.9, [(71, .8, .8), (113, .5, .6), (168, .4, .45), (251, .25, .3)]), 0.6),
    (orig(de("crack07", "crack08")(i), 0.8, 0.25), 0.4), (barre(ruido(0.8, 1), 900, 140, 0.8) * cae(0.8, 0.7, 0.03), 0.5, 0.05)), 2.0), fuerte=1)
R("parado", "golpes", -19, 3, lambda i: capas(      # seco y con un timbre corto, de hoja contra hoja: que no se confunda con dar en una pared
    (orig(de("wood_hit_09", "wood_hammer_02", "wood_hit_08")(i), 1.1, 0.12), 0.5), (metal(0.42, [1180, 1320, 1240][i], 0.32, 8), 0.9), (modos(0.42, [([590, 660, 620][i], 1, 0.3)]), 0.35),
    (banda(ruido(0.03), 1200, 5200) * cae(0.03, 0.03), 0.8), (pum(0.14, 240, 130, 0.10), 0.5)))
R("golpe_bronce", "golpes", -18, 3, lambda i: capas(
    (campana(0.95, [352, 396, 330][i], 0.85, 1.05), 0.8), (orig(de("hammer_04", "metal_hit_03", "hammer_04")(i), 0.8, 0.2), 0.5), (pum(0.2, 190, 90, 0.16), 0.5)))
R("golpe_cristal", "golpes", -20, 3, lambda i: capas(
    (cristal(0.5, [1720, 1980, 1560][i], 0.40), 0.55), (orig(de("sfx100v2_glass_02", "sfx100v2_glass_05", "glass_02")(i), 0.85, 0.4), 0.7), (pum(0.16, 260, 130, 0.12), 0.6)))
R("golpe_piedra", "golpes", -19, 2, lambda i: capas(
    (orig(de("bfh1_rock_hit_01", "bfh1_rock_falling_08")(i), 0.7, 0.3), 0.8), (pum(0.3, 160, 70, 0.24), 0.8), (orig(de("stones_04", "sfx100v2_stones_01")(i), 0.8, 0.35), 0.45, 0.03)))
R("golpe_tela", "golpes", -21, 2, lambda i: capas((bajos(orig(_medios(i), 0.9, 0.25), 900), 1.0), (orig(de("cloth4", "cloth2")(i), 1.0, 0.3), 0.6)))
R("golpe_papel", "golpes", -21, 2, lambda i: capas((orig(de("bookPlace1", "bookPlace3")(i), 1.0, 0.25), 1.0), (orig(de("paper_01", "paper_02")(i), 1.1, 0.3), 0.6)))
R("golpe_madera", "golpes", -19, 2, lambda i: capas((orig(de("wood_hit_08", "wood_slam_04")(i), 0.85, 0.35), 1.0), (madera(0.3, [240, 210][i], 0.2), 0.5), (pum(0.2, 170, 80, 0.16), 0.5)))
R("choque", "golpes", -18, 2, lambda i: satura(capas(
    (orig(de("impactMetal_001", "impactMetal_003")(i), 0.9, 0.5, baja=0.3), 0.6), (soplo(0.4, 5200, 500, 0.05, 0.9), 0.8), (pum(0.4, 230, 60, 0.32), 0.9), (cristal(0.35, 1300, 0.25, 5), 0.2)), 1.5))
R("choque_empate", "golpes", -18, 2, lambda i: satura(capas(
    (orig(de("impactMetal_002", "impactMetal_004")(i), 0.7, 0.45, baja=0.3), 0.6), (soplo(0.45, 2600, 180, 0.04, 0.9), 0.9), (pum(0.45, 160, 48, 0.4), 1.0)), 1.5))
R("esquiva", "golpes", -25, 2, lambda i: capas((soplido(0.26, [2600, 3000][i], 0.45, 0.6), 1.0), (tono(0.12, 900, 1500) * cae(0.12, 0.1, 0.01), 0.08, 0.05)))
R("cae", "golpes", -20, 3, lambda i: capas(
    (orig(de("bfh1_hit_02", "bfh1_hit_07", "misc_03")(i), [0.95, 0.9, 0.8][i], 0.5, baja=0.3), 1.0), (orig(de("cloth3", "cloth1", "dropLeather")(i), 0.9, 0.4), 0.7, 0.02),
    (granos(0.4, 16, lambda k, u: banda(ruido(0.03), 700, 3600) * cae(0.03, 0.03) * az(.2, 1) * (1 - u)), 0.35, 0.03)))
R("pared", "golpes", -22, 3, lambda i: capas(
    (orig(de("bfh1_rock_falling_07", "bfh1_rock_falling_04", "bfh1_rock_falling_08")(i), 0.85, 0.35), 0.8), (orig(de("wood_hammer_02", "bfh1_hit_07", "wood_hit_09")(i), 0.8, 0.25), 0.9), (pum(0.2, 150, 80, 0.16), 0.5)))

# ================================================================ lo que se rompe
R("rompe_madera", "rompe", -21, 4, lambda i: capas(
    (orig(de("bfh1_wood_breaking_03", "wood_breaking_01", "bfh1_wood_breaking_04", "wood_breaking_02")(i), 0.95, 0.5), 1.0),
    (orig(de("bfh1_wood_hit_03", "wood_hit_08", "bfh1_wood_hit_01", "wood_slam_04")(i), 0.95, 0.3), 0.8), (orig(de("wood_falling_03", "wood_falling_02", "bfh1_wood_falling_02", "wood_falling_04")(i), 1.0, 0.45), 0.5, 0.10)))
R("rompe_madera_grande", "rompe", -18, 3, lambda i: capas(
    (orig(de("crack08", "crack09", "crack10")(i), 0.9, 1.1, baja=0.6), 1.0), (orig(de("impactwood14", "impactwood23", "impactwood24")(i), 0.9, 0.9, baja=0.5), 0.8, 0.02), (pum(0.4, 130, 52, 0.34), 0.5)))
R("rompe_piedra", "rompe", -20, 3, lambda i: capas(
    (orig(de("bfh1_rock_breaking_02", "bfh1_rock_breaking_03", "bfh1_rock_breaking_01")(i), 0.85, 0.7), 1.0), (pum(0.3, 150, 62, 0.25), 0.7), (orig(de("stones_01", "stones_02", "sfx100v2_stones_02")(i), 0.9, 0.5), 0.45, 0.09)))
R("rompe_piedra_grande", "rompe", -17, 2, lambda i: satura(capas(
    (orig(de("bfh1_rock_breaking_01", "bfh1_rock_falling_01")(i), 0.62, 1.1), 1.0), (pum(0.7, 110, 38, 0.6), 1.0), (orig(de("bfh1_rock_falling_02", "bfh1_rock_falling_03")(i), 0.7, 0.9), 0.7, 0.15)), 1.4))
R("rompe_vidrio", "rompe", -22, 3, lambda i: capas(
    (orig(de("bfh1_glass_breaking_01", "bfh1_glass_breaking_03", "bfh1_glass_breaking_04")(i), 0.9, 0.7), 1.0), (orig(de("bfh1_glass_falling_02", "bfh1_glass_falling_04", "bfh1_glass_falling_03")(i), 0.95, 0.5), 0.45, 0.12)))
R("rompe_barro", "rompe", -21, 3, lambda i: capas(
    (orig(de("dishes_01", "dishes_02", "dishes_04")(i), 0.68, 0.55), 1.0), (orig(de("bfh1_rock_falling_06", "bfh1_rock_falling_05", "item_stone_02")(i), 0.75, 0.4), 0.5, 0.03), (orig(de("pot_01", "pot_02", "pot_01")(i), 0.7, 0.2), 0.5)))
R("rompe_hierro", "rompe", -20, 3, lambda i: capas(
    (orig(de("bfh1_metal_falling_01", "metal_falling_01", "bfh1_metal_falling_02")(i), 0.85, 0.9, baja=0.4), 1.0), (metal(0.6, [310, 280, 350][i], 0.45), 0.4), (pum(0.2, 170, 80, 0.16), 0.5)))
R("rompe_tela", "rompe", -23, 2, lambda i: capas(
    (granos(0.42, 90, lambda k, u: banda(ruido(0.012), 900 + 1800 * u, 5200) * cae(0.012, 0.012) * az(.4, 1)), 0.9), (orig(de("cloth4", "cloth2")(i), 0.95, 0.4), 0.8), (orig("paper_ripped_-_1", 0.7, 0.4), 0.35)))
R("rompe_saco", "rompe", -22, 2, lambda i: capas(
    (orig(de("cloth1", "cloth3")(i), 0.8, 0.4), 1.0), (granos(0.6, 160, lambda k, u: altos(ruido(0.006), 2500) * cae(0.006, 0.006) * az(.1, 1) * (1 - u) ** 1.5), 0.8, 0.05), (pum(0.16, 150, 80, 0.13), 0.6)))
R("rompe_papel", "rompe", -23, 2, lambda i: capas((orig(de("paper_crushed_-_1", "paper_crushed_-_2")(i), 1.0, 0.7), 0.9), (orig("paper_ripped_-_1", [1.0, 0.85][i], 0.5), 0.8, 0.02)))
R("rompe_planta", "rompe", -23, 3, lambda i: capas(
    (granos(0.5, 80, lambda k, u: banda(ruido(0.03, 0.5), 1800, 7000) * cae(0.03, 0.03, 0.004) * az(.2, 1) * (1 - u)), 0.8), (orig(de("wood_cracking_02", "wood_cracking_04", "wood_cracking_03")(i), 0.9, 0.25), 0.9), (orig(de("wood_cracking_01", "wood_cracking_03", "wood_cracking_02")(i), 1.1, 0.2), 0.4, 0.09)))
R("rompe_aleteo", "rompe", -26, 2, lambda i: granos(0.7, 1, lambda k, u: sum(np.pad(barre(ruido(0.09, 1), 500, 1500, 0.9) * cuerpo(0.09, 0.03, 0.05) * (1 - 0.09 * j), (n(0.075 * j * [1, 1.12][i]), n(1) - n(0.075 * j * [1, 1.12][i]))) for j in range(8)), lambda u: 0.0))
R("crater", "grande", -15.5, 3, lambda i: satura(capas(
    (pum(1.0, [105, 95, 88][i], 32, 0.95), 1.3), (bajos(orig(de("lowFrequency_explosion_000", "lowFrequency_explosion_001", "explosionCrunch_002")(i), 0.9, 1.1, baja=0.6), 1800), 0.8), (orig(de("bfh1_rock_falling_01", "bfh1_rock_falling_03", "stones_03")(i), 0.72, 1.0), 0.55, 0.12)), 1.8))
R("explosion", "grande", -14.5, 3, lambda i: satura(capas(
    (orig(de("cannon_02", "explosionCrunch_000", "cannon_01")(i), 0.85, 1.2, baja=0.7), 1.0), (pum(1.1, 150, 34, 1.0), 1.1), (barre(ruido(1.1, 1), 3200, 160, 1.0) * cae(1.1, 0.95, 0.004), 0.8)), 2.0))

# ---------------------------------------------------------------- una casa que se cae (Derrumbes): sin grabaciones
def _piedra(k, u):
    f = az(170, 620)
    return (modos(0.11, [(f, 1, .06), (f * 1.83, .6, .045), (f * 3.4, .35, .03)]) + banda(ruido(0.11), f * 2, f * 10) * cae(0.11, .045) * .7) * az(.2, 1)


def _tablazo(k, u):
    return madera(0.16, az(120, 330), 0.10) * az(.35, 1)


R("cruje", "rompe", -20, 2, lambda i: capas(      # la viga que se queja, cada vez mas seguido, y el yeso que cae
    (granos(0.75, 30, lambda k, u: madera(0.08, [210, 160][i] * az(.7, 1.9), 0.05) * az(.25, 1) * (.35 + .65 * u), lambda u: u ** .6), 1.0),
    (tiembla(barre(ruido(0.8, 1), [230, 180][i], [120, 95][i], 0.35) * cuerpo(0.8, 0.22, 0.35), [21, 17][i], 0.85), 0.9),
    (granos(0.8, 110, lambda k, u: banda(ruido(0.007), 2200, 7000) * cae(0.007, 0.006) * az(.1, .8)), 0.22, 0.12)), calidad=16, suena=16000)
R("derrumbe", "grande", -14, 1, lambda i: satura(capas(      # cruje y cede; a los 0,4 s da en el suelo la planta baja y a los 0,98 la de arriba (Derrumbes.PILLA y LLEGA); y lo que rueda
    (pum(1.0, 125, 34, 0.8), 1.3, 0.38), (pum(1.4, 98, 27, 1.25), 2.1, 0.96),
    (barre(ruido(2.6, 1), 1900, 150, 1.1) * curva(2.6, [(0, .3), (.02, .5), (.13, .4), (.155, .9), (.30, .45), (.36, .5), (.38, 1), (.60, .45), (.82, .14), (1, 0)]), 1.0),
    (granos(1.1, 26, _tablazo, lambda u: u ** .8), 0.75), (granos(2.4, 180, _piedra, lambda u: (.15 + .85 * u) if u > .3 else u * .8), 0.85, 0.06),
    (granos(1.5, 34, lambda k, u: cristal(0.18, az(1700, 3600), 0.10, 4) * az(.1, .7)), 0.16, 0.45)), 1.7), calidad=20)

# ================================================================ las armas y el Temple
R("sable", "armas", -25, 3, lambda i: capas((soplido(0.30, [2900, 3300, 2600][i], 0.4, 0.55), 1.0), (orig(de("sword.3", "sword.6", "sword.4")(i), 0.8, 0.35), 0.35)))
R("sable_da", "armas", -21, 3, lambda i: capas(
    (orig(de("knifeSlice", "knifeSlice2", "blade_03")(i), 0.9, 0.35), 0.9), (altos(orig(_medios(i), 1.1, 0.2), 200), 0.7), (metal(0.3, [1450, 1600, 1320][i], 0.2, 6), 0.16)))
R("carga", "armas", -23, 1, lambda i: capas((soplo(0.55, 500, 2600, 0.7, 0.7), 1.0), (orig("sword.8", 0.75, 0.6), 0.3, 0.1)))
R("quite", "armas", -19, 2, lambda i: capas((orig(de("sword_clash.5", "sword_clash.2")(i), 0.72, 0.7), 1.0), (campana(0.7, [820, 760][i], 0.6), 0.3), (pum(0.15, 220, 120, 0.12), 0.5)))
R("remolino", "armas", -22, 2, lambda i: capas((soplido(0.38, [1700, 2000][i], 0.5, 0.7), 1.0), (orig(de("sword.7", "sword.1")(i), 0.65, 0.4), 0.3)))
R("tajofinal_aviso", "armas", -22, 1, lambda i: capas((orig("drawKnife3", 0.8), 0.7), (tono(0.7, 880, 1320) * cuerpo(0.7, 0.55, 0.12), 0.10), (barre(ruido(0.7, 0.5), 700, 5200, 0.4) * cuerpo(0.7, 0.62, 0.06), 0.7)))
R("tajofinal", "armas", -16.5, 1, lambda i: satura(capas((soplo(0.55, 6500, 300, 0.04, 0.9), 1.0), (orig("sword_clash.3", 0.6, 0.9), 0.5), (pum(0.7, 150, 40, 0.6), 1.0), (campana(0.9, 520, 0.8), 0.25)), 1.6), fuerte=1)
R("media_luna", "armas", -20, 2, lambda i: capas((soplo(0.42, 4200, 700, 0.06, 0.6), 1.0), (campana(0.7, [990, 1110][i], 0.55), 0.22), (orig(de("sword.8", "sword.5")(i), 0.7, 0.4), 0.4)))
R("ronda", "armas", -22, 1, lambda i: capas((campana(0.8, 1046, 0.7), 0.7), (campana(0.9, 830, 0.8), 0.7, 0.22), (orig("creak2", 0.9, 0.4), 0.35, 0.05)))
R("fusil", "armas", -17, 3, lambda i: satura(capas(
    (orig(de("shot_01", "cannon_04", "shot_01")(i), [0.95, 1.1, 0.88][i], 0.6, baja=0.4), 1.0), (pum(0.35, 190, 55, 0.28), 0.9), (banda(ruido(0.5, 0.5), 300, 3500) * cae(0.5, 0.4), 0.7)), 2.0))
R("fusil_apunta", "armas", -28, 2, lambda i: capas((orig(de("metalClick", "metalLatch")(i), 0.85, 0.3), 1.0), (orig("tools_07", 0.8, 0.2), 0.4, 0.12)))
R("culatazo", "armas", -20, 2, lambda i: capas((orig(de("wood_hit_09", "wood_slam_04")(i), 0.95, 0.25), 1.0), (orig(_medios(i), 0.95, 0.25), 0.8)))
R("perdigones", "armas", -16, 1, lambda i: satura(capas((orig("shot_01", 0.75, 0.8, baja=0.5), 1.0), (orig("explosionCrunch_001", 1.0, 0.5), 0.6), (pum(0.5, 170, 45, 0.42), 1.0)), 2.0))
R("mecha", "armas", -27, 1, lambda i: capas((orig("tools_12", 0.9, 0.2), 0.5), (tiembla(altos(ruido(0.75), 3200), 31, 0.5) * cuerpo(0.75, 0.05, 0.3), 0.7, 0.05)))
R("gancho", "armas", -24, 1, lambda i: soplo(0.32, 500, 2400, 0.75, 0.7))
R("golpe_aire", "cuerpo", -28, 3, lambda i: soplido(0.20, [1500, 1750, 1300][i], 0.45, 0.75))
R("pisoton", "armas", -16.5, 1, lambda i: satura(capas((pum(0.7, 130, 38, 0.6), 1.2), (orig("slam_02", 0.8, 0.5), 0.8), (orig("bfh1_rock_falling_02", 0.8, 0.5), 0.6, 0.05)), 1.8), fuerte=1)
R("plantar", "armas", -23, 1, lambda i: capas((campana(0.9, 165, 0.8, 0.9), 0.8), (soplo(0.35, 300, 900, 0.7), 0.6), (orig("metal_slam_01", 0.7, 0.4), 0.4)))
R("quiebro", "armas", -25, 1, lambda i: capas((soplo(0.34, 900, 5200, 0.25, 0.5), 1.0), (tono(0.3, 700, 2100) * cae(0.3, 0.26, 0.02), 0.10)))
R("mandato_carga", "armas", -24, 1, lambda i: capas(      # tres segundos como mucho: latidos cada vez mas juntos sobre un grave que crece
    (bajos(tono(3.0, 46, 62, "sierra"), 260) * curva(3.0, [(0, 0), (.1, .25), (1, 1)]), 0.6), (barre(ruido(3.0, 1), 180, 700, 0.5) * curva(3.0, [(0, 0), (.4, .4), (1, 1)]), 0.5),
    *[(pum(0.3, 82, 44, 0.24), 0.9 + 0.1 * k, t) for k, t in enumerate([0.05, 0.27, 0.95, 1.16, 1.72, 1.92, 2.35, 2.52, 2.8])]))
R("mandato", "armas", -15, 1, lambda i: satura(capas(      # un vacio hacia dentro, el hundimiento y, encima, un vidrio helado que no se resuelve
    (reves(soplo(0.16, 5000, 400, 0.05)), 0.5), (pum(2.0, 74, 27, 1.9), 1.3, 0.14), (bajos(ruido(1.6, 2), 240) * cae(1.6, 1.4, 0.02), 0.7, 0.14),
    *[(tono(2.2, f, f * 0.985) * cae(2.2, 2.1, 0.12 + 0.05 * k) * (1 - .3 * np.sin(2 * np.pi * (3.1 + k) * reloj(2.2)) ** 2), 0.105, 0.16 + 0.03 * k) for k, f in enumerate([1244.5, 1318.5, 1864.7, 1975.5, 2793.8])],
    (vocal(1.9, np.linspace(118, 98, n(1.9)), [(420, 90, 1), (760, 110, .6), (2500, 300, .12)], 0.10, 0.012) * cuerpo(1.9, 0.5, 1.2), 0.05, 0.16)), 1.3), fuerte=1)
R("instante", "armas", -20, 1, lambda i: capas((soplo(0.9, 3800, 160, 0.08, 0.6), 0.9), (tono(1.0, 620, 150) * cae(1.0, 0.95, 0.02), 0.25), *[(pum(0.35, 74, 40, 0.3), 0.8, t) for t in (0.45, 0.66)]))

# ================================================================ moverse
R("paso_piedra", "pasos", -30, 4, lambda i: capas((orig(de("Fantozzi-StoneL1", "Fantozzi-StoneR1", "Fantozzi-StoneL3", "Fantozzi-StoneR2")(i), 1.0, 0.2), 1.0), (pum(0.08, 170, 90, 0.07), 0.25)))
R("paso_arena", "pasos", -32, 4, lambda i: orig(de("Fantozzi-SandL1", "Fantozzi-SandR1", "Fantozzi-SandL2", "Fantozzi-SandR3")(i), 0.95, 0.24))
R("paso_tierra", "pasos", -31, 4, lambda i: capas((bajos(orig(de("Fantozzi-SandL3", "Fantozzi-SandR2", "Fantozzi-SandL2", "Fantozzi-SandR3")(i), 0.75, 0.2), 2400), 0.8), (orig(de("footstep05", "footstep09", "footstep06", "footstep04")(i), 0.95, 0.16), 0.8)))
R("paso_hierba", "pasos", -32, 4, lambda i: capas(
    (granos(0.17, 26, lambda k, u: banda(ruido(0.022, 0.5), 2200, 6500) * cae(0.022, 0.022, 0.004) * az(.2, 1) * np.sin(np.pi * min(1, u + .15))), 1.0), (bajos(orig(de("footstep05", "footstep09", "footstep06", "footstep04")(i), 0.85, 0.14), 420), 0.55)))
R("paso_madera", "pasos", -30, 4, lambda i: orig(de("sfx100v2_footstep_wood_01", "sfx100v2_footstep_wood_02", "sfx100v2_footstep_wood_03", "sfx100v2_footstep_wood_04")(i), 1.0, 0.22))
R("voltereta", "cuerpo", -27, 2, lambda i: capas((orig(de("cloth2", "cloth4")(i), 1.0, 0.4), 0.9), (soplido(0.42, 900, 0.4, 0.9), 0.7), (orig(de("Fantozzi-SandL1", "Fantozzi-SandR1")(i), 0.8, 0.3), 0.6, 0.16)))
R("salto", "cuerpo", -29, 2, lambda i: capas((soplo(0.24, 400, 1300, 0.6, 0.8), 0.9), (orig(de("cloth4", "cloth2")(i), 1.1, 0.2), 0.6)))
R("aterriza", "cuerpo", -26, 2, lambda i: capas((orig(de("bfh1_wood_hit_02", "misc_03")(i), 0.95, 0.22), 1.0), (orig(de("Fantozzi-SandL2", "Fantozzi-SandR2")(i), 0.9, 0.25), 0.7)))

# ================================================================ la interfaz: corta y sin agudos
def nota(f, seg=0.5, v=1.0):
    """Una tecla de madera con algo de campana: con esto se hacen los avisos"""
    return (modos(seg, [(f, 1, seg * .9), (f * 2, .28, seg * .5), (f * 3.93, .20, seg * .22), (f * 9.2, .05, .06)], 0.002)) * v


R("toque", "interfaz", -29, 1, lambda i: orig("drop_003", 1.0, 0.14))
R("no", "interfaz", -29, 1, lambda i: capas((bajos(tono(0.10, 208, forma="tri"), 900) * cae(0.10, 0.12, 0.004), 1.0), (bajos(tono(0.13, 165, forma="tri"), 800) * cae(0.13, 0.14, 0.004), 1.0, 0.085)))
R("cambia", "interfaz", -29, 1, lambda i: capas((orig("switch_007", 1.0, 0.2), 0.8), (soplo(0.12, 900, 1900, 0.5), 0.35)))
R("pagina", "interfaz", -28, 2, lambda i: orig(de("bookFlip2", "bookFlip3")(i), 0.95, 0.4))
R("rumbo", "interfaz", -25, 1, lambda i: capas((orig("bookPlace2", 1.0, 0.25), 0.8), (nota(440, 0.5), 0.4, 0.05), (nota(659.3, 0.6), 0.35, 0.17)))
R("nivel", "interfaz", -21, 1, lambda i: eco(capas(*[(nota(f, 0.75), 0.6, 0.085 * k) for k, f in enumerate([293.7, 440, 493.9, 740, 880])], (soplo(0.5, 600, 5000, 0.8, 0.5), 0.18), (nota(1174.7, 0.9), 0.32, 0.46)), 0.5, 0.25))
R("aprende", "interfaz", -23, 1, lambda i: eco(capas((nota(554.4, 0.5), 0.6), (nota(830.6, 0.6), 0.6, 0.10), (cristal(0.5, 2200, 0.4, 5), 0.07, 0.10)), 0.4, 0.25))
R("encargo", "interfaz", -22, 1, lambda i: capas((orig("bookPlace1", 0.8, 0.25), 1.0), (nota(392, 0.5), 0.5, 0.12), (nota(587.3, 0.5), 0.5, 0.24), (nota(784, 0.8), 0.5, 0.36)))
R("cofre", "interfaz", -21, 1, lambda i: capas((orig("metalLatch", 0.9, 0.25), 0.7), (orig("creak2", 1.0, 0.5), 0.45, 0.08), (orig("handleCoins", 1.0, 0.7), 0.5, 0.42), *[(nota(f, 0.7), 0.35, 0.5 + 0.08 * k) for k, f in enumerate([523.3, 698.5, 880])]))
R("llave", "interfaz", -21, 1, lambda i: capas((orig("keys_05", 0.9, 0.5), 0.55), *[(nota(f, 0.9), 0.45, 0.25 + 0.11 * k) for k, f in enumerate([349.2, 523.3, 587.3, 880])]))
R("faro", "interfaz", -20, 1, lambda i: capas((orig("spell_fire_03", 0.8, 1.2, baja=0.6), 0.6), *[(tono(2.0, f) * cuerpo(2.0, 0.9, 1.0), 0.13, 0.25) for f in (196, 293.7, 392, 493.9)], (gong(2.0, 98, 1.8), 0.5, 0.2)))
R("derrota", "interfaz", -20, 1, lambda i: capas((pum(1.2, 80, 34, 1.1), 0.9), *[(nota(f, 1.1), 0.5, 0.25 + 0.30 * k) for k, f in enumerate([293.7, 246.9, 185])], (gong(1.9, 73, 1.7), 0.5, 0.05)))
R("campana_barco", "interfaz", -23, 1, lambda i: capas((campana(1.5, 640, 1.4), 1.0), (campana(1.7, 640, 1.6), 0.8, 0.34)))
R("fase", "grande", -17, 1, lambda i: satura(capas((pum(0.9, 100, 45, 0.8), 1.2), (pum(0.7, 120, 60, 0.5), 0.8, 0.20), (gong(1.6, 110, 1.5), 0.7), (soplo(0.6, 300, 2500, 0.8), 0.5)), 1.4))
# el golpe de atencion de un dueno: uno por color, siempre el mismo. Se distinguen por timbre y por altura, no por fuerza
R("aviso_0", "voces", -20, 1, lambda i: capas((madera(0.2, 760, 0.16), 1.0), (madera(0.2, 760, 0.16), 0.9, 0.11)))                                                      # dos toques de madera
R("aviso_1", "voces", -20, 1, lambda i: capas((campana(0.7, 988, 0.65), 1.0), (campana(0.7, 1318, 0.6), 0.7, 0.09)))                                                       # campanita que sube
R("aviso_2", "voces", -20, 1, lambda i: satura(capas((pum(0.35, 240, 120, 0.3), 1.0), (pum(0.4, 240, 120, 0.34), 1.0, 0.15), (banda(ruido(0.05), 800, 3000) * cae(.05, .05), 0.4)), 1.8))      # tambor doble
R("aviso_3", "voces", -20, 1, lambda i: bajos(tono(0.42, curva(0.42, [(0, 380), (.2, 440), (1, 446)]), forma="sierra"), 1900) * cuerpo(0.42, 0.03, 0.16))                  # trompa
R("aviso_4", "voces", -20, 1, lambda i: capas((gong(0.8, 150, 0.7), 0.9), (metal(0.2, 520, 0.16), 0.25), (gong(1.0, 112, 0.95), 1.0, 0.16), (metal(0.2, 390, 0.16), 0.25, 0.16)))                      # chapa grave, dos golpes que bajan

# ================================================================ las voces: silabas sin sentido
_BOCA = {"a": (760, 1250, 2550), "e": (500, 1800, 2500), "i": (300, 2250, 2950), "o": (520, 880, 2450), "u": (330, 760, 2250)}


def silaba(i, f, boca, seg):
    """Consonante, una vocal que se desliza a otra y cierra"""
    a, b = [("o", "a"), ("e", "a"), ("a", "o"), ("u", "e"), ("i", "o")][i]
    seg *= [1.0, 0.88, 1.12, 0.94, 1.06][i]
    m = n(seg)
    u = np.clip(np.linspace(-0.2, 1.5, m), 0, 1)
    fs = [(np.interp(u, [0, 1], [_BOCA[a][k] * boca, _BOCA[b][k] * boca]), [80, 110, 170][k], [1, .7, .3][k]) for k in range(3)]
    tono_ = f * np.interp(np.linspace(0, 1, m), [0, .25, 1], [0.94, 1.06, [0.90, 0.98, 0.86, 1.02, 0.93][i]])
    v = vocal(seg, tono_, fs, 0.02) * cuerpo(seg, 0.018, seg * 0.45)
    c = banda(ruido(0.03), [300, 1500, 400, 900, 2200][i] * boca, [1400, 4200, 1800, 3000, 6000][i]) * cae(0.03, 0.035, 0.003)
    return capas((c, np.abs(v).max() * 0.5), (v, 1.0, 0.012))


R("voz_grave", "voces", -30, 5, lambda i: bajos(silaba(i, 108, 0.94, 0.15), 4200))
R("voz_media", "voces", -30, 5, lambda i: bajos(silaba(i, 196, 1.10, 0.13), 5000))
R("voz_aguda", "voces", -31, 5, lambda i: bajos(silaba(i, 285, 1.22, 0.115), 5600))

# ================================================================ el sitio
R("gaviota", "sitio", -31, 3, lambda i: corta(orig(de("Seagull Ambient 1", "Seagull Ambient 2", "Seagull Ambient 3")(i), 1.0), 1.3, 0.4))
R("barco_cruje", "sitio", -31, 3, lambda i: bajos(orig(de("creak1", "creak2", "creak3")(i), 0.62, 1.0, baja=0.3), 2600))
R("vela", "sitio", -31, 2, lambda i: capas((orig(de("cloth3", "cloth1")(i), 0.6, 0.7), 1.0), (soplido(0.7, 500, 0.3, 0.9, 1.0), 0.5)))

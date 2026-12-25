"""Las 17 frutas: cada una, su timbre, para saber con los ojos cerrados con cual te atacan. Los momentos en que suena cada cosa, en guiones/sonido/habilidades.gd"""
import numpy as np
from base import FR
from piezas import *
from recetas import R, de, _flojos, _medios


def grano(f0, f1, seg=0.012):
    return lambda k, u: banda(ruido(seg), f0, f1) * cae(seg, seg, 0.001) * az(.25, 1)


# ---------------------------------------------------------------- Panal: cristal y zumbido
def zumbido(seg, f=118):
    return tiembla(bajos(tono(seg, f, forma="sierra") + 0.7 * tono(seg, f * 1.013, forma="sierra"), 1500), 23, 0.6)


R("panal_sale", "habilidad", -22, 2, lambda i: capas((zumbido(0.6, [118, 126][i]) * cuerpo(0.6, 0.12, 0.4), 0.55), *[(cristal(0.6, f, 0.5, 5), 0.32, 0.05 * k) for k, f in enumerate([1180, 1575, 2100])], (soplo(0.3, 900, 3200, 0.6), 0.25)))
R("panal_lanza", "habilidad", -21, 1, lambda i: capas((soplo(0.45, 700, 2600, 0.3, 0.6), 0.7), (zumbido(0.45, 150) * cuerpo(0.45, 0.05, 0.35), 0.5), (cristal(0.5, 1575, 0.4, 5), 0.4)))
R("panal_da", "habilidad", -18, 2, lambda i: satura(capas((cristal(0.6, [880, 1010][i], 0.45, 8), 0.8), (pum(0.35, 190, 62, 0.28), 1.0), (orig(de("sfx100v2_glass_03", "sfx100v2_glass_02")(i), 0.7, 0.5), 0.6)), 1.3))
R("panal_acaba", "habilidad", -26, 1, lambda i: capas((granos(0.55, 14, lambda k, u: cristal(0.2, 2400 - 900 * u + az(-200, 200), 0.16, 4) * az(.3, 1)), 0.8), (zumbido(0.4, 105) * cae(0.4, 0.4, 0.01), 0.3)))
R("panal_prensa", "habilidad", -23, 1, lambda i: capas(      # encoge durante tres segundos: el zumbido sube y el vidrio cruje cada vez mas junto
    (zumbido(3.0) * 0 + tiembla(bajos(tono(3.0, 92, 208, "sierra"), 1300), 19, 0.6) * curva(3.0, [(0, 0), (.08, .45), (.9, 1), (1, .2)]), 0.55),
    (granos(3.0, 34, lambda k, u: cristal(0.16, 1300 + 1600 * u, 0.12, 4) * (.25 + .75 * u), lambda u: u ** 0.6), 0.55)))
R("panal_aplasta", "habilidad", -15.5, 1, lambda i: satura(capas((orig("bfh1_glass_breaking_06", 0.75, 0.9), 0.9), (pum(0.7, 150, 40, 0.6), 1.2), (cristal(0.7, 700, 0.6, 9), 0.5)), 1.5), fuerte=1)

# ---------------------------------------------------------------- Forja: hierro al rojo
def siseo(seg):
    return altos(ruido(seg), 3800) * cae(seg, seg * .9, 0.01)


R("forja_filo", "habilidad", -23, 2, lambda i: capas((soplido(0.30, [2100, 2500][i], 0.35, 0.6), 0.9), (metal(0.45, [640, 720][i], 0.4, 10), 0.35), (siseo(0.3), 0.12)))
R("forja_da", "habilidad", -18, 3, lambda i: capas((metal(0.55, [410, 460, 372][i], 0.42, 14), 0.75), (orig(de("hammer_01", "hammer_02", "hammer_03")(i), 0.7, 0.35), 0.6), (pum(0.25, 180, 75, 0.2), 0.7), (siseo(0.45), 0.2, 0.02)))
R("forja_tiro", "habilidad", -22, 3, lambda i: capas((orig(de("shot_02", "shot_03", "sfx100v2_hit_03")(i), 1.0, 0.13), 0.9), (metal(0.16, [900, 980, 840][i], 0.10, 7), 0.45), (pum(0.12, 190, 90, 0.10), 0.7)))
R("forja_gira", "habilidad", -26, 1, lambda i: capas((tiembla(bajos(tono(0.4, 60, 190, "sierra"), 1400), 34, 0.7) * cuerpo(0.4, 0.2, 0.15), 0.6), (orig("tools_04", 0.9, 0.4), 0.4)))
R("forja_canon", "habilidad", -16.5, 1, lambda i: satura(capas((orig("cannon_01", 0.85, 1.0, baja=0.5), 1.0), (pum(0.6, 150, 42, 0.5), 1.0), (metal(0.7, 290, 0.6, 12), 0.4, 0.02)), 1.6))
R("forja_carga", "habilidad", -25, 1, lambda i: capas((metal(0.5, 330, 0.4, 10), 0.5), (orig("metal_close_01", 0.8, 0.5), 0.6), (siseo(0.6)[::-1] * 1.0, 0.3)))
R("forja_vuelta", "habilidad", -22, 2, lambda i: capas((soplido(0.42, [1100, 1300][i], 0.5, 0.7), 1.0), (metal(0.45, 505, 0.4, 9), 0.22), (tono(0.42, 150, 210, "tri") * cuerpo(0.42, 0.2, 0.2), 0.12)))
R("forja_cadena", "habilidad", -22, 1, lambda i: capas((granos(0.6, 22, lambda k, u: metal(0.07, az(1500, 2600), 0.05, 5) * az(.4, 1)), 0.8), (orig("chain_03", 0.75, 0.6), 0.5), (soplo(0.35, 600, 2200, 0.2), 0.6)))

# ---------------------------------------------------------------- Tinta: liquido espeso
def burbuja(seg, f0, f1):
    return tono(seg, f0, f1, curva_=0.6) * cuerpo(seg, 0.006, seg * .8)


def gluglu(seg, cuantas, f=240):
    return granos(seg, cuantas, lambda k, u: burbuja(az(.05, .11), f * az(.7, 1.3), f * az(1.5, 2.4)) * az(.4, 1))


R("tinta_trazo", "habilidad", -23, 2, lambda i: capas((orig(de("slime_08", "slime_03")(i), 0.75, 0.4), 0.8), (bajos(soplido(0.34, [900, 1100][i], 0.4, 0.8), 2200), 0.8), (gluglu(0.3, 4), 0.25)))
R("tinta_da", "habilidad", -20, 2, lambda i: capas((orig(de("slime_10", "slime_04")(i), 0.72, 0.5), 1.0), (orig(de("mud_14", "mud_12")(i), 0.7, 0.4), 0.7), (burbuja(0.14, 330, 110), 0.4), (gluglu(0.4, 5, 190), 0.3, 0.06)))
R("tinta_charco", "habilidad", -22, 1, lambda i: capas((orig("mud_03", 0.75, 0.7), 1.0), (gluglu(0.7, 9, 170), 0.5, 0.05), (burbuja(0.2, 260, 90), 0.6)))
R("tinta_bucea", "habilidad", -21, 1, lambda i: capas((orig("mud_18", 0.8, 0.6), 0.9), (barre(ruido(0.6, 1), 1600, 160, 0.7) * cae(0.6, 0.55, 0.02), 0.8), (gluglu(0.6, 10, 200), 0.45, 0.1)))
R("tinta_brota", "habilidad", -18, 1, lambda i: satura(capas((orig("splash_04", 0.75, 0.9), 1.0), (orig("slime_09", 0.65, 0.6), 0.8), (pum(0.4, 140, 52, 0.34), 0.8), (gluglu(0.5, 6, 220), 0.3, 0.12)), 1.3))
R("tinta_doble", "habilidad", -23, 1, lambda i: capas((burbuja(0.22, 140, 520), 0.8), (burbuja(0.18, 180, 640), 0.7, 0.13), (orig("slime_15", 0.8, 0.4), 0.6)))
R("tinta_marea", "habilidad", -18, 1, lambda i: capas((bajos(barre(ruido(1.5, 1), 240, 1500, 0.9) * cuerpo(1.5, 0.45, 0.9), 2400), 1.2), (pum(0.9, 90, 42, 0.8), 0.6, 0.35), (gluglu(1.4, 20, 150), 0.4), (orig("splash_04", 0.6, 1.1), 0.5, 0.35)))

# ---------------------------------------------------------------- Zarza: madera que cruje
def cruje(seg, cuantos, f=300):
    """La rama que se dobla: chasquidos cada vez mas juntos"""
    return granos(seg, cuantos, lambda k, u: madera(0.05, f * az(.7, 1.8), 0.035) * az(.3, 1), lambda u: u ** .7)


hojas = lambda seg, c: granos(seg, c, lambda k, u: banda(ruido(0.03, 0.5), 2000, 6800) * cae(0.03, 0.03, 0.005) * az(.2, 1))
R("zarza_latigo", "habilidad", -21, 2, lambda i: capas((cruje(0.22, 12, 420), 0.7), (soplo(0.2, 700, 3800, 0.8, 0.6), 0.7), (banda(ruido(0.04), 1500, 7000) * cae(0.04, 0.04), 1.0, 0.18), (orig(de("wood_cracking_02", "wood_cracking_04")(i), 1.0, 0.2), 0.7, 0.17)))
R("zarza_da", "habilidad", -20, 2, lambda i: capas((orig(de("bfh1_wood_breaking_01", "bfh1_wood_breaking_04")(i), 0.85, 0.3), 0.9), (hojas(0.3, 34), 0.45), (altos(orig(_medios(i), 1.0, 0.2), 150), 0.7)))
R("zarza_brota", "habilidad", -22, 1, lambda i: capas((orig("tree_creak", 1.25, 0.9, baja=0.3), 0.7), (cruje(0.7, 26, 260), 0.8), (hojas(0.8, 90), 0.4), (pum(0.3, 110, 60, 0.25), 0.4)))
R("zarza_tiro", "habilidad", -24, 2, lambda i: capas((burbuja(0.07, [520, 600][i], 190), 0.9), (madera(0.1, 520, 0.07), 0.6), (hojas(0.12, 8), 0.3)))
R("zarza_cepo", "habilidad", -18, 1, lambda i: satura(capas((orig("crack06", 0.95, 0.9, baja=0.4), 0.9), (cruje(0.5, 22, 220), 0.6), (pum(0.4, 130, 50, 0.34), 0.8), (orig("bfh1_rock_falling_02", 0.8, 0.5), 0.5, 0.05)), 1.2))
R("zarza_jardin", "habilidad", -24, 1, lambda i: capas((hojas(1.0, 130), 0.6), (cruje(0.6, 12, 380), 0.35), *[(modos(0.7, [(f, 1, .6), (f * 3, .15, .2)]), 0.18, 0.12 + 0.09 * k) for k, f in enumerate([392, 523, 659])]))
R("zarza_muerde", "habilidad", -16, 1, lambda i: satura(capas((orig("crack07", 0.85, 0.6, baja=0.3), 1.0), (orig("chop", 0.6, 0.35), 0.9), (pum(0.5, 140, 44, 0.42), 1.0), (orig("slime_10", 0.7, 0.4), 0.4, 0.05), (hojas(0.4, 40), 0.3)), 1.5), fuerte=1)
R("zarza_abre", "habilidad", -21, 1, lambda i: capas((barre(ruido(0.55, 1), 160, 620, 0.6) * cuerpo(0.55, 0.45, 0.08), 0.9), (cruje(0.55, 28, 190), 0.9), (orig("creak3", 0.6, 0.55), 0.5)))

# ---------------------------------------------------------------- Pendulo: tictac y campana
def tic(f=2300, v=1.0):
    return capas((madera(0.05, f * .5, 0.03), 0.6 * v), (metal(0.07, f, 0.04, 6), 0.5 * v))


R("pendulo_aguja", "habilidad", -23, 2, lambda i: capas((tic([2300, 2050][i]), 0.9), (soplo(0.22, 1600, 4200, 0.3, 0.45), 0.5, 0.02), (metal(0.3, 1500, 0.22, 6), 0.22, 0.02)))
R("pendulo_da", "habilidad", -20, 2, lambda i: capas((tic(1500), 1.0), (campana(0.7, [587, 659][i], 0.6), 0.7), (pum(0.15, 200, 95, 0.12), 0.6)))
R("pendulo_remanso", "habilidad", -22, 1, lambda i: capas(*[(tic(2300 * 0.86 ** k), 1.0 - 0.07 * k, 0.09 * k * (1 + 0.16 * k)) for k in range(7)], (tono(1.3, 420, 120) * cae(1.3, 1.2, 0.03), 0.28), (campana(1.2, 294, 1.1), 0.22)))
R("pendulo_rebobina", "habilidad", -21, 1, lambda i: capas((reves(campana(1.0, 440, 0.9)), 0.6), *[(tic(1400 * 1.09 ** k), 0.5 + 0.06 * k, 0.05 + 0.92 * (1 - (1 - k / 11) ** .55)) for k in range(11)], (tono(1.0, 160, 640) * cuerpo(1.0, 0.9, 0.05), 0.2)))
R("pendulo_pausa", "habilidad", -20, 1, lambda i: capas((tic(2300), 1.0), (tic(1900), 1.0, 0.14), (tic(2300), 0.9, 0.28), (corta(campana(0.8, 784, 0.9), 0.30, 0.02), 0.9, 0.42), (cristal(0.5, 2600, 0.4, 4), 0.15, 0.42)))
R("pendulo_carga", "habilidad", -24, 1, lambda i: capas((orig("multiwind1", 1.0, 0.9), 0.7), *[(tic(1700 + 120 * k), 0.6, 0.10 * k) for k in range(9)]))
R("pendulo_campanada", "habilidad", -16, 1, lambda i: capas((campana(2.2, 220, 2.1, 1.05), 1.0), (campana(2.0, 221.5, 1.9), 0.4), (metal(0.25, 900, 0.18), 0.35), (pum(0.35, 160, 70, 0.3), 0.8)), fuerte=1)

# ---------------------------------------------------------------- Nimbo: trueno
def chasca(seg, cuantos, f=2600):
    """La chispa: descargas cortas, secas y desiguales"""
    return granos(seg, cuantos, lambda k, u: banda(ruido(0.009), f * .4, f * 3) * cae(0.009, 0.007) * az(.2, 1) ** 2 * (1 - .6 * u))


R("nimbo_chispa", "habilidad", -21, 3, lambda i: satura(capas((chasca(0.26, 60, [2600, 3000, 2300][i]), 1.0), (tiembla(tono(0.2, 1900, 260, "sierra"), 90, 0.9) * cae(0.2, 0.18), 0.16), (pum(0.12, 260, 90, 0.1), 0.4)), 1.6))
R("nimbo_da", "habilidad", -19, 2, lambda i: satura(capas((chasca(0.35, 80, 1900), 0.9), (banda(ruido(0.3, 0.5), 180, 2600) * cae(0.3, 0.22, 0.001), 0.8), (pum(0.25, 190, 60, 0.2), 0.7)), 1.6))
R("nimbo_viento", "habilidad", -23, 1, lambda i: capas((barre(ruido(1.1, 1), lambda u: 380 + 900 * np.sin(np.pi * min(1, u * 1.15)) ** 2, None, 0.6) * cuerpo(1.1, 0.18, 0.7), 1.2), (barre(ruido(1.1, 0.5), lambda u: 1500 + 1300 * np.sin(np.pi * u), None, 0.22) * cuerpo(1.1, 0.3, 0.7), 0.4)))
R("nimbo_centella", "habilidad", -20, 1, lambda i: satura(capas((soplo(0.3, 900, 6200, 0.15, 0.7), 0.9), (chasca(0.35, 90, 3200), 0.8), (pum(0.3, 210, 60, 0.24), 0.6)), 1.5))
R("nimbo_nube", "habilidad", -24, 1, lambda i: capas((bajos(orig("sfx100v2_thunder_01", 1.3, 1.5, desde=1.2, baja=1.0), 700), 1.0), (barre(ruido(1.0, 1), 300, 700, 0.8) * cuerpo(1.0, 0.4, 0.6), 0.5)))
R("nimbo_rayo", "habilidad", -18, 2, lambda i: satura(capas((chasca(0.16, 60, 3000), 1.0), (banda(ruido(0.9, 1), 70, 900) * cae(0.9, 0.7, 0.004), 1.0, 0.02), (pum(0.6, 120, 40, 0.5), 0.8, 0.02)), 1.7))
R("nimbo_tormenta", "habilidad", -14.5, 1, lambda i: satura(capas((chasca(0.3, 120, 2600), 0.9), (orig("sfx100v2_thunder_01", 1.0, 2.2, baja=1.4), 1.2, 0.03), (pum(1.0, 110, 32, 0.95), 1.0, 0.02)), 2.0), fuerte=1)

# ---------------------------------------------------------------- Geoda: piedra y vidrio
R("geoda_puno", "habilidad", -23, 2, lambda i: capas((soplo(0.18, 500, 1700, 0.6), 0.7), (cristal(0.35, [1350, 1500][i], 0.28, 5), 0.35, 0.03)))
R("geoda_da", "habilidad", -18, 3, lambda i: satura(capas((orig(de("bfh1_rock_hit_01", "bfh1_rock_falling_08", "stones_04")(i), 0.75, 0.3), 0.8), (cristal(0.5, [1250, 1430, 1120][i], 0.42, 7), 0.6), (pum(0.28, 170, 62, 0.23), 0.9)), 1.3))
R("geoda_grieta", "habilidad", -18.5, 1, lambda i: satura(capas((orig("bfh1_rock_breaking_01", 0.85, 0.9), 0.9), *[(cristal(0.4, 900 + 210 * k, 0.32, 6), 0.5, 0.05 + 0.07 * k) for k in range(5)], (pum(0.5, 130, 45, 0.42), 0.9)), 1.3))
R("geoda_crece", "habilidad", -21, 1, lambda i: capas(*[(cristal(0.5, 780 * 1.19 ** k, 0.4, 6), 0.5, 0.055 * k) for k in range(7)], (granos(0.6, 26, lambda k, u: orig("bfh1_rock_hit_01", az(.9, 1.5), 0.08) * az(.2, .7)), 0.7)))
R("geoda_prisma", "habilidad", -22, 1, lambda i: capas(*[(tono(1.2, f) * (0.7 + 0.3 * np.sin(2 * np.pi * (6 + k) * reloj(1.2))) * cuerpo(1.2, 0.06, 0.5), 0.2 / (1 + .3 * k)) for k, f in enumerate([1046, 1568, 2093, 2637])], (banda(ruido(1.2), 2500, 7000) * cuerpo(1.2, 0.05, 0.5), 0.12), (cristal(0.6, 1568, 0.5), 0.3)))
R("geoda_cae", "habilidad", -20, 1, lambda i: capas((soplo(0.5, 2600, 240, 0.8, 0.7), 0.9), (cristal(0.5, 640, 0.5, 6), 0.25)))
R("geoda_menhir", "habilidad", -14.5, 1, lambda i: satura(capas((pum(0.9, 120, 34, 0.8), 1.3), (orig("bfh1_rock_breaking_01", 0.6, 1.1), 0.8), (cristal(1.1, 520, 0.95, 10), 0.7), (orig("bfh1_glass_falling_02", 0.7, 0.8), 0.35, 0.1)), 1.6), fuerte=1)
R("geoda_rompe", "habilidad", -20, 1, lambda i: capas((orig("bfh1_glass_breaking_04", 0.7, 0.8), 0.9), (orig("bfh1_rock_falling_03", 0.9, 0.7), 0.6, 0.04), (cristal(0.6, 900, 0.5), 0.4)))

# ---------------------------------------------------------------- Orbita: un hueco grave
def hueco(seg, f0, f1, v=4.5):
    """Un tubo enorme y vacio"""
    f = curva(seg, [(0, f0), (1, f1)]) * (1 + 0.02 * np.sin(2 * np.pi * v * reloj(seg)))
    return tono(seg, f) + 0.35 * tono(seg, f * 1.5) + 0.22 * tono(seg, f * 2.02) + 0.25 * banda(ruido(seg, 1), min(f0, f1) * .8, max(f0, f1) * 2.2)


R("orbita_lanza", "habilidad", -22, 2, lambda i: hueco(0.38, [210, 235][i], [340, 380][i], 9) * cuerpo(0.38, 0.05, 0.28))
R("orbita_da", "habilidad", -19, 2, lambda i: satura(capas((hueco(0.45, [185, 165][i], 82) * cae(0.45, 0.42, 0.003), 1.0), (orig(de("stones_04", "bfh1_rock_falling_08")(i), 0.7, 0.25), 0.6), (pum(0.3, 150, 55, 0.25), 0.7)), 1.3))
R("orbita_anillo", "habilidad", -23, 1, lambda i: capas((hueco(1.0, 96, 128) * cuerpo(1.0, 0.3, 0.5), 0.8), (tiembla(banda(ruido(1.0, 1), 200, 1500), 7, 0.8) * cuerpo(1.0, 0.25, 0.5), 0.9)))
R("orbita_suelta", "habilidad", -20, 1, lambda i: capas((hueco(0.6, 120, 300) * cuerpo(0.6, 0.06, 0.45), 0.8), (orig("bfh1_rock_falling_03", 0.8, 0.7), 0.5), (soplo(0.5, 400, 1600, 0.2, 0.9), 0.7)))
R("orbita_honda", "habilidad", -20, 1, lambda i: capas(*[(hueco(0.42, 130 + 40 * k, 100 + 45 * k) * cuerpo(0.42, 0.2, 0.2), 0.8, 0.27 * k) for k in range(4)], (barre(ruido(1.1, 1), 300, 900, 0.7) * cuerpo(1.1, 0.7, 0.25), 0.6)))
R("orbita_flota", "habilidad", -22, 1, lambda i: capas((hueco(1.5, 95, 260, 5) * cuerpo(1.5, 0.35, 0.9), 0.9), (hueco(1.5, 143, 392, 6) * cuerpo(1.5, 0.6, 0.8), 0.3)))
R("orbita_cae", "habilidad", -16.5, 1, lambda i: satura(capas((hueco(0.6, 260, 62) * cae(0.6, 0.55, 0.003), 0.9), (pum(0.7, 120, 38, 0.6), 1.2), (orig("bfh1_rock_falling_02", 0.7, 0.6), 0.5, 0.05)), 1.5), fuerte=1)
R("orbita_traga", "habilidad", -20, 1, lambda i: capas((hueco(2.7, 62, 118, 3) * curva(2.7, [(0, 0), (.2, .5), (1, 1)]), 0.9), (barre(ruido(2.7, 1), 220, 1500, 0.5) * curva(2.7, [(0, 0), (.3, .4), (.97, 1), (1, 0)]), 0.9)))
R("orbita_estalla", "habilidad", -14, 1, lambda i: satura(capas((pum(1.5, 130, 26, 1.4), 1.4), (hueco(1.4, 200, 46) * cae(1.4, 1.3, 0.003), 0.8), (barre(ruido(1.2, 1), 2400, 120, 0.9) * cae(1.2, 1.0, 0.004), 0.9)), 1.8), fuerte=1)

# ---------------------------------------------------------------- Verbena: trompetillas y petardos
def trompetilla(seg, f0, f1, pedo=0.35):
    """El matasuegras: una lengueta de carton que tartamudea"""
    f = curva(seg, [(0, f0 * .8), (.12, f0), (.8, f1), (1, f1 * .82)])
    x = tono(seg, f, forma="sierra")
    return pico(bajos(tiembla(x, 34, pedo), 3000), 1300, 7) * cuerpo(seg, 0.02, 0.07)


R("verbena_soplo", "habilidad", -22, 3, lambda i: capas((trompetilla(0.32, [392, 440, 370][i], [466, 392, 494][i]), 0.9), (banda(ruido(0.32), 900, 4000) * cuerpo(0.32, 0.03, 0.2), 0.2)))
R("verbena_da", "habilidad", -22, 2, lambda i: capas((orig(de("squeak toy - squeak1", "squeak toy - squeak3")(i), 1.0, 0.22), 0.6), (madera(0.12, [420, 470][i], 0.08), 0.6)))
R("verbena_petardo", "habilidad", -18, 2, lambda i: satura(capas((orig(de("shot_03", "shot_02")(i), 0.9, 0.25), 1.0), (pum(0.16, 260, 100, 0.13), 0.8), (granos(0.4, 26, grano(1500, 7000)), 0.35, 0.06)), 1.6))
R("verbena_globo", "habilidad", -24, 1, lambda i: capas(*[(tono(0.13, 520 + 60 * k, 700 + 70 * k, "tri") * cuerpo(0.13, 0.02, 0.08), 0.4, 0.13 * k) for k in range(5)], (granos(0.7, 40, lambda k, u: tono(0.012, 900 + 700 * u, forma="tri") * cae(.012, .012) * az(.2, 1)), 0.4)))
R("verbena_pincha", "habilidad", -20, 1, lambda i: capas((orig("sfx100v2_hit_03", 0.9, 0.12), 1.0), (trompetilla(0.5, 620, 210, 0.6) * cae(0.5, 0.5, 0.01), 0.4, 0.04)))
R("verbena_pinata", "habilidad", -22, 1, lambda i: capas((trompetilla(0.16, 523, 523), 0.7), (trompetilla(0.30, 659, 659), 0.7, 0.17), (orig("card-fan-1", 1.0, 0.5), 0.4), (madera(0.15, 330, 0.12), 0.5, 0.02)))
R("verbena_tarta", "habilidad", -18, 1, lambda i: capas((orig("mud_05", 0.8, 0.5), 1.0), (orig("slime_10", 0.9, 0.4), 0.7), (trompetilla(0.55, 349, 175, 0.5), 0.35, 0.10), (pum(0.2, 170, 70, 0.17), 0.6)))

# ---------------------------------------------------------------- Hilvan: hilo y tijera
def hilo(seg, f0, f1):
    """El hilo que corre por la tela: un zurrido fino"""
    return granos(seg, int(seg * 260), lambda k, u: banda(ruido(0.006), f0 * (f1 / f0) ** u, 2.4 * f0 * (f1 / f0) ** u) * cae(.006, .006) * az(.3, 1))


def tijera(f=2100):
    return capas((orig("sword_clash.5", 1.15, 0.12), 0.5), (metal(0.22, f, 0.16, 8), 0.5), (hilo(0.12, 2400, 4200), 0.6))


R("hilvan_puntada", "habilidad", -23, 3, lambda i: capas((hilo(0.17, 1500, [3300, 3700, 3000][i]), 1.0), (metal(0.16, [2300, 2600, 2050][i], 0.10, 5), 0.3), (orig("cloth4", 1.4, 0.12), 0.35)))
R("hilvan_da", "habilidad", -21, 2, lambda i: capas((orig(de("cloth4", "cloth2")(i), 1.2, 0.2), 0.8), (altos(orig(_flojos(i), 1.1, 0.16), 200), 0.8), (metal(0.14, 2500, 0.09, 4), 0.2)))
R("hilvan_hilo", "habilidad", -22, 1, lambda i: capas((hilo(0.45, 1300, 4200), 1.0), (soplo(0.35, 900, 3000, 0.3, 0.5), 0.5), (metal(0.25, 2400, 0.2, 5), 0.25)))
R("hilvan_tensa", "habilidad", -21, 1, lambda i: capas((modos(0.6, [(196 * k, 1 / k, 0.5 / k ** .5) for k in range(1, 12)]), 0.8), (hilo(0.2, 2000, 3600), 0.5)))
R("hilvan_parche", "habilidad", -23, 1, lambda i: capas(*[(orig("cloth2", 1.0 + .08 * k, 0.22), 0.8, 0.17 * k) for k in range(3)], *[(hilo(0.14, 1700, 3400), 0.8, 0.05 + 0.17 * k) for k in range(3)]))
R("hilvan_alfiler", "habilidad", -22, 2, lambda i: granos(0.34, 14, lambda k, u: metal(0.10, az(2700, 4300), 0.07, 4) * az(.3, 1)))
R("hilvan_abre", "habilidad", -21, 1, lambda i: capas((orig("drawKnife2", 0.75, 0.55), 0.9), (metal(0.6, 830, 0.5, 9), 0.3), (soplo(0.5, 700, 2600, 0.8, 0.5), 0.4)))
R("hilvan_corta", "habilidad", -16.5, 1, lambda i: satura(capas((tijera(1250), 1.0), (orig("sword_clash.2", 0.62, 0.5), 0.8, 0.015), (metal(0.7, 610, 0.55, 12), 0.45, 0.02), (pum(0.3, 190, 65, 0.24), 0.9)), 1.4), fuerte=1)

# ---------------------------------------------------------------- Pliego: papel
R("pliego_dobla", "habilidad", -24, 2, lambda i: capas((orig(de("paper_sound_-_1", "paper_sound_-_2")(i), 1.0, 0.4), 1.0), (banda(ruido(0.05), 1800, 7000) * cae(0.05, 0.05, 0.004), 0.6, 0.12)))
R("pliego_avion", "habilidad", -24, 2, lambda i: capas((orig(de("bookFlip3", "bookFlip2")(i), 1.25, 0.24), 0.9), (soplo(0.26, 1300, 3400, 0.3, 0.5), 0.6)))
R("pliego_da", "habilidad", -21, 3, lambda i: altos(capas((orig(de("card-place-1", "bookPlace3", "card-place-2")(i), 1.0, 0.22), 1.0), (orig(de("paper_01", "paper_03", "paper_04")(i), 1.2, 0.25), 0.7), (altos(orig(_flojos(i), 1.2, 0.13), 250), 0.5)), 160, 3))
R("pliego_abanico", "habilidad", -20, 1, lambda i: capas((granos(0.2, 16, lambda k, u: orig("card-place-2", az(1.1, 1.6), 0.05) * az(.5, 1)), 0.9), (soplido(0.4, 1700, 0.4, 0.8), 0.9), (orig("card-fan-1", 1.0, 0.6), 0.7)))
R("pliego_caja", "habilidad", -21, 1, lambda i: capas((orig("bookPlace1", 0.6, 0.4), 1.0), (orig("card-shove-2", 0.8, 0.5), 0.6), (pum(0.2, 150, 90, 0.16), 0.5)))
R("pliego_grulla", "habilidad", -23, 1, lambda i: capas((orig("paper_sound_-_4", 1.0, 0.8), 0.6), *[(barre(ruido(0.17, 0.5), 700, 1900, 0.8) * cuerpo(0.17, 0.06, 0.1), 0.9, 0.12 + 0.24 * k) for k in range(3)]))
R("pliego_tigre", "habilidad", -18, 1, lambda i: capas((tiembla(barre(ruido(1.0, 0.5), lambda u: 420 + 700 * np.sin(np.pi * u), None, 0.7), 41, 0.85) * cuerpo(1.0, 0.18, 0.6), 1.2), (tiembla(bajos(tono(1.0, curva(1.0, [(0, 95), (.3, 150), (1, 80)]), forma="sierra"), 900), 41, 0.7) * cuerpo(1.0, 0.2, 0.6), 0.5), (orig("paper_crushed_-_1", 0.85, 0.9), 0.6)))
R("pliego_arruga", "habilidad", -24, 1, lambda i: orig("paper_crushed_-_2", 0.95, 0.7))

# ---------------------------------------------------------------- Siesta: blando, y un despertador
def boing(seg, f):
    return tono(seg, f * (1 + 0.16 * np.sin(2 * np.pi * 9 * reloj(seg)) * np.exp(-5 * reloj(seg)))) * cae(seg, seg, 0.004)


def beee(f, seg=0.42):
    m = n(seg)
    return tiembla(vocal(seg, f * np.interp(np.linspace(0, 1, m), [0, .2, 1], [.95, 1.03, .92]), [(620, 120, 1), (1750, 160, .7), (2700, 260, .3)], 0.03), 13, 0.6) * cuerpo(seg, 0.04, 0.16)


R("siesta_almohada", "habilidad", -24, 2, lambda i: capas((bajos(soplido(0.28, [600, 700][i], 0.45, 0.9, 1), 1500), 1.0), (orig("cloth3", 0.9, 0.3), 0.6)))
R("siesta_da", "habilidad", -20, 2, lambda i: capas((bajos(ruido(0.25, 1), 520) * cae(0.25, 0.2, 0.006), 1.0), (pum(0.2, 150, 80, 0.17), 0.8), (orig(de("cloth1", "cloth3")(i), 0.85, 0.3), 0.8)))
R("siesta_bostezo", "habilidad", -22, 1, lambda i: vocal(1.15, curva(1.15, [(0, 170), (.35, 235), (1, 118)]), [(curva(1.15, [(0, 420), (.4, 820), (1, 400)]), 110, 1), (curva(1.15, [(0, 900), (.4, 1250), (1, 760)]), 140, .7), (2500, 260, .18)], 0.12, 0.01) * cuerpo(1.15, 0.3, 0.55))
R("siesta_manta", "habilidad", -24, 1, lambda i: capas((orig("cloth1", 0.8, 0.8), 1.0), (bajos(soplo(0.7, 900, 260, 0.4, 0.9, 1), 1400), 0.6), *[(modos(0.8, [(f, 1, .7), (f * 2, .2, .3)], 0.02), 0.13, 0.15 + 0.16 * k) for k, f in enumerate([392, 329.6, 261.6])]))
R("siesta_oveja", "habilidad", -22, 2, lambda i: capas((beee([330, 375][i]), 0.8), (boing(0.3, 210), 0.35)))
R("siesta_bote", "habilidad", -24, 1, lambda i: capas((boing(0.32, 240), 0.8), (bajos(ruido(0.12, 1), 700) * cae(.12, .1), 0.6)))
R("siesta_tictac", "habilidad", -24, 1, lambda i: capas(*[(tic(2700 if k % 2 else 2300), 0.9, 0.24 * k) for k in range(10)]))
R("siesta_timbre", "habilidad", -17, 1, lambda i: capas(*[(campana(0.16, 1480 if k % 2 else 1720, 0.3), 0.7, 0.045 * k) for k in range(20)], (pum(0.3, 170, 70, 0.25), 0.6)))

# ---------------------------------------------------------------- Azar: dados y naipes
R("azar_dado", "habilidad", -21, 2, lambda i: capas((orig(de("dice-throw-1", "dice-throw-2")(i), 0.8, 0.8), 1.0), (soplo(0.2, 700, 2200, 0.4), 0.3)))
R("azar_da", "habilidad", -20, 2, lambda i: capas((orig(de("die-throw-1", "die-throw-3")(i), 0.75, 0.3), 1.0), (madera(0.18, 520, 0.12), 0.6), (altos(orig(_medios(i), 1.1, 0.2), 170), 0.7)))
R("azar_naipe", "habilidad", -23, 3, lambda i: capas((orig(de("card-slide-1", "card-slide-3", "card-slide-5")(i), 1.1, 0.25), 0.9), (soplo(0.18, 1500, 3800, 0.3, 0.5), 0.5)))
R("azar_ruleta", "habilidad", -22, 1, lambda i: capas((barre(ruido(2.3, 0.5), 2300, 900, 0.35) * curva(2.3, [(0, 0), (.05, 1), (.8, .5), (1, 0)]), 0.5), *[(madera(0.05, 1500 - 11 * k, 0.03), 0.8 - 0.008 * k, 2.2 * (1 - (1 - k / 34) ** 0.62)) for k in range(34)]))
R("azar_bola", "habilidad", -20, 1, lambda i: capas(*[(madera(0.09, 1250 - 60 * k, 0.05), 1.0 - 0.13 * k, t) for k, t in enumerate([0, 0.09, 0.15, 0.19, 0.22])], (orig("chips-collide-1", 1.0, 0.4), 0.7, 0.16)))
R("azar_cambiazo", "habilidad", -21, 1, lambda i: capas((orig("card-fan-2", 1.0, 0.7), 0.9), (soplido(0.5, 2200, 0.5, 0.7), 0.7), (nota2(523), 0.25, 0.30), (nota2(784), 0.25, 0.38)))
R("azar_palanca", "habilidad", -20, 1, lambda i: capas((orig("wood_slam_01", 0.8, 0.4), 0.9), (orig("lock_open_01", 0.9, 0.5), 0.6), *[(tic(1500), 0.5, 0.35 + 0.07 * k) for k in range(17)]))
R("azar_monedas", "habilidad", -18, 1, lambda i: capas((granos(0.9, 42, lambda k, u: metal(0.14, az(2300, 3900), 0.11, 4) * az(.3, 1) * (1 - .5 * u)), 0.7), (orig("item_coins_04", 0.9, 1.0), 0.8), (pum(0.3, 150, 60, 0.25), 0.7)))


def nota2(f):
    return modos(0.4, [(f, 1, .35), (f * 2, .3, .2), (f * 3.9, .15, .08)], 0.002)


# ---------------------------------------------------------------- Gambito: piezas sobre un tablero
def pieza(f, seg=0.3):
    """Una pieza de madera maciza que se planta en el tablero"""
    return capas((madera(seg, f, 0.16), 1.0), (modos(seg, [(f * .5, 1, .14), (f * 1.49, .4, .08)]), 0.6), (banda(ruido(0.02), 1200, 5000) * cae(.02, .02), 0.4))


R("gambito_mueve", "habilidad", -23, 2, lambda i: capas((bajos(banda(ruido(0.3, 0.5), 350, 2600) * cuerpo(0.3, 0.05, 0.12), 2600), 0.7), (pieza([330, 370][i]), 0.9, 0.02)))
R("gambito_da", "habilidad", -19, 2, lambda i: satura(capas((pieza([250, 280][i], 0.35), 1.1), (pum(0.25, 170, 70, 0.2), 0.8), (orig("wood_hit_08", 0.9, 0.25), 0.6)), 1.2))
R("gambito_alfil", "habilidad", -22, 1, lambda i: capas((soplo(0.4, 600, 2300, 0.4, 0.6), 0.8), (pieza(440), 0.8), (pieza(495), 0.5, 0.09)))
R("gambito_caballo", "habilidad", -21, 1, lambda i: capas(*[(pieza(f, 0.14), 0.9, t) for f, t in ((520, 0), (430, 0.08), (520, 0.22), (430, 0.30))], (soplo(0.6, 500, 1700, 0.7), 0.5, 0.1)))
R("gambito_torre", "habilidad", -21, 1, lambda i: capas((tiembla(banda(ruido(0.8, 1), 90, 1100), 17, 0.6) * cuerpo(0.8, 0.1, 0.25), 1.2), *[(pieza(190 + 26 * k, 0.2), 0.7, 0.14 * k) for k in range(5)]))
R("gambito_cae", "habilidad", -16.5, 1, lambda i: satura(capas((pieza(150, 0.6), 1.2), (pum(0.6, 120, 42, 0.5), 1.1), (orig("wood_slam_01", 0.6, 0.6), 0.8), (orig("impactwood14", 0.9, 0.7, baja=0.4), 0.5, 0.02)), 1.5), fuerte=1)
R("gambito_tablero", "habilidad", -21, 1, lambda i: capas(*[(pieza([392, 440, 494, 587, 659, 784][k], 0.2), 0.7 + .04 * k, 0.075 * k) for k in range(6)], (pum(0.5, 95, 60, 0.4), 0.5)))
R("gambito_jaque", "habilidad", -14.5, 1, lambda i: satura(capas((pieza(110, 0.9), 1.3), (pum(0.9, 110, 32, 0.85), 1.3), (gong(1.2, 130, 1.1), 0.4), (orig("impactwood24", 0.75, 1.0, baja=0.5), 0.7)), 1.7), fuerte=1)

# ---------------------------------------------------------------- Idolo: piedra enorme y un gong
def muele(seg, f=90):
    """Dos bloques que se arrastran"""
    return tiembla(banda(ruido(seg, 1.4), f, f * 14), 11, 0.55)


R("idolo_mano", "habilidad", -21, 2, lambda i: capas((muele(0.4, [95, 110][i]) * cuerpo(0.4, 0.2, 0.15), 1.2), (bajos(soplo(0.36, 260, 900, 0.7, 0.9, 1), 1500), 0.8)))
R("idolo_da", "habilidad", -17, 2, lambda i: satura(capas((orig(de("bfh1_rock_breaking_02", "bfh1_rock_falling_01")(i), 0.6, 0.6), 0.9), (pum(0.55, 125, 40, 0.48), 1.2), (gong(0.8, [98, 110][i], 0.75), 0.35)), 1.5))
R("idolo_llama", "habilidad", -20, 1, lambda i: capas((gong(1.6, 82, 1.5), 1.0), (muele(0.8) * cuerpo(0.8, 0.5, 0.2), 0.6), (soplo(0.6, 2000, 200, 0.85, 0.8, 1), 0.7)))
R("idolo_palma", "habilidad", -13.5, 1, lambda i: satura(capas((pum(1.2, 110, 28, 1.1), 1.4), (orig("bfh1_rock_breaking_01", 0.5, 1.2), 0.9), (gong(1.8, 73, 1.7), 0.7), (orig("bfh1_rock_falling_01", 0.65, 1.1), 0.5, 0.15)), 1.9), fuerte=1)
R("idolo_plegaria", "habilidad", -19, 1, lambda i: capas((orig("item_stone_01", 0.7, 0.7), 1.0), (gong(1.6, 123, 1.5), 0.9), (pum(0.3, 140, 60, 0.25), 0.7)))
R("idolo_mirada", "habilidad", -20, 1, lambda i: capas((tiembla(bajos(tono(0.55, 72, 84, "sierra"), 1100), 27, 0.5) * cuerpo(0.55, 0.05, 0.3), 0.8), (muele(0.55, 160) * cuerpo(0.55, 0.05, 0.3), 1.0), (banda(ruido(0.55), 1500, 5200) * cuerpo(0.55, 0.05, 0.3), 0.15)))
R("idolo_despierta", "habilidad", -16.5, 1, lambda i: capas((gong(2.4, 65, 2.3), 1.2), (muele(1.6, 60) * cuerpo(1.6, 0.7, 0.7), 1.1), (pum(1.1, 80, 30, 1.0), 0.9), (orig("bfh1_rock_falling_03", 0.6, 1.2), 0.4, 0.3)), fuerte=1)

# ---------------------------------------------------------------- Abismo: agua honda
def hondo(x, f=900):
    return bajos(x, f, 3)


R("abismo_medusa", "habilidad", -23, 2, lambda i: capas((burbuja(0.26, [150, 175][i], 420), 0.8), (burbuja(0.2, 230, 560), 0.5, 0.1), (hondo(orig("bubble_01", 0.8, 0.5)), 0.6)))
R("abismo_da", "habilidad", -19, 2, lambda i: capas((hondo(orig(de("splash_09", "splash_10")(i), 0.6, 0.4), 1500), 0.9), (pum(0.35, 150, 48, 0.3), 1.0), (gluglu(0.4, 6, 150), 0.4, 0.05)))
R("abismo_presion", "habilidad", -19, 1, lambda i: capas((hondo(orig("splash_04", 0.5, 1.0)), 0.7), *[(pum(0.45, 74, 40, 0.4), 1.0, t) for t in (0.0, 0.5)], (hondo(barre(ruido(1.0, 1), 500, 130, 0.6) * cuerpo(1.0, 0.2, 0.5)), 0.9)))
R("abismo_brota", "habilidad", -20, 1, lambda i: capas((hondo(barre(ruido(1.0, 1), 120, 700, 0.8) * cuerpo(1.0, 0.7, 0.25)), 1.2), (gluglu(1.0, 22, 120), 0.6), (pum(0.8, 58, 46, 0.7), 0.6)))
R("abismo_azota", "habilidad", -19, 2, lambda i: capas((bajos(soplo(0.2, 1500, 300, 0.1, 0.8, 1), 1600), 0.6), (orig(de("splash_12", "splash_13")(i), 0.6, 0.6), 0.7, 0.01), (pum(0.4, 130, 45, 0.34), 1.0)))
R("abismo_burbuja", "habilidad", -23, 1, lambda i: capas((burbuja(0.6, 110, 300), 0.7), (gluglu(0.7, 14, 260), 0.6), (hondo(ruido(0.7, 1) * cuerpo(0.7, 0.2, 0.4), 600), 0.4)))
R("abismo_revienta", "habilidad", -17.5, 1, lambda i: satura(capas((orig("splash_01", 0.7, 1.0), 0.9), (burbuja(0.18, 420, 90), 0.8), (pum(0.45, 160, 45, 0.38), 1.0)), 1.3))
R("abismo_canta", "habilidad", -20, 1, lambda i: eco(capas((hondo(vocal(1.3, curva(1.3, [(0, 70), (.35, 124), (.7, 98), (1, 58)]), [(230, 80, 1), (520, 120, .5), (900, 200, .2)], 0.05, 0.01), 1000) * cuerpo(1.3, 0.3, 0.6), 1.0), (pum(1.2, 50, 36, 1.1), 0.5), (gluglu(1.0, 12, 110), 0.25)), 0.7, 0.4, 900))
R("abismo_ballena", "habilidad", -13.5, 1, lambda i: satura(capas((orig("splash_04", 0.42, 1.6), 1.0), (orig("splash_01", 0.55, 1.4), 0.8, 0.03), (pum(1.4, 95, 27, 1.3), 1.4), (bajos(ruido(1.5, 1), 800) * cae(1.5, 1.2, 0.02), 0.8), (gluglu(1.2, 16, 130), 0.3, 0.3)), 1.7), fuerte=1)

# ---------------------------------------------------------------- Eclipse: un acorde que se apaga
def acorde(seg, notas, vida, sube=0.01, abre=1.0):
    """Voces que se van cerrando: los agudos se apagan antes"""
    t = reloj(seg)
    y = np.zeros(len(t))
    for f in notas:
        for k in range(1, 8):
            y += np.sin(2 * np.pi * f * k * t * (1 + 0.0008 * k) + az(0, 6)) / k ** 1.3 * np.exp(-6.9 * t / (vida / k ** (0.7 / abre)))
    s = n(sube)
    y[:s] *= np.linspace(0, 1, s) ** 1.5
    return y / len(notas)


_LUNA, _SOL = [146.8, 220, 261.6, 329.6], [174.6, 261.6, 349.2, 440]
R("eclipse_rayo", "habilidad", -21, 2, lambda i: capas((acorde(0.5, [f * [2, 2.245][i] for f in _LUNA], 0.45, 0.004), 1.0), (soplo(0.25, 5000, 1200, 0.05, 0.5), 0.35)))
R("eclipse_da", "habilidad", -19, 2, lambda i: capas((acorde(0.5, [f * [1, 1.122][i] for f in _LUNA], 0.45, 0.002), 1.0), (pum(0.3, 150, 55, 0.25), 0.8), (altos(orig(_medios(i), 0.9, 0.2), 180), 0.4)))
R("eclipse_luna", "habilidad", -21, 1, lambda i: capas((tiembla(acorde(1.0, _LUNA, 1.2, 0.05), 7.5, 0.75), 1.0), (tiembla(soplo(0.9, 1500, 700, 0.3, 0.6), 7.5, 0.8), 0.6)))
R("eclipse_aureola", "habilidad", -23, 1, lambda i: acorde(1.5, [146.8, 220, 293.7, 440], 2.4, 0.35, 0.6) * cuerpo(1.5, 0.3, 0.8))
R("eclipse_sol", "habilidad", -21, 1, lambda i: capas((reves(acorde(0.7, _SOL, 0.9, 0.05)), 1.0), (soplo(0.7, 2600, 380, 0.8, 0.7, 1), 0.7)))
R("eclipse_posa", "habilidad", -15, 1, lambda i: satura(capas((acorde(1.4, [f * .5 for f in _SOL] + [349.2], 1.3, 0.002), 1.2), (pum(0.9, 120, 36, 0.8), 1.1), (barre(ruido(1.2, 1), 2200, 220, 0.9) * cae(1.2, 1.0, 0.004), 0.6)), 1.4), fuerte=1)
R("eclipse_oscurece", "habilidad", -18, 1, lambda i: capas((acorde(2.6, [73.4, 110, 146.8, 174.6, 220, 329.6], 2.5, 0.25, 0.7), 1.2), (tono(2.2, 330, 82) * cae(2.2, 2.1, 0.2), 0.3), (bajos(ruido(2.0, 2), 300) * cuerpo(2.0, 0.6, 1.2), 0.5)))
R("eclipse_asoma", "habilidad", -21, 1, lambda i: capas((reves(acorde(0.72, [587, 880, 1174.7], 0.9, 0.01)), 1.0), (soplo(0.72, 700, 5200, 0.9, 0.5), 0.5)))
R("eclipse_diamante", "habilidad", -13.5, 1, lambda i: satura(capas((acorde(1.8, [146.8, 220, 293.7, 440, 587.3, 880], 1.7, 0.002, 1.4), 1.2), (pum(1.2, 130, 30, 1.1), 1.2), (soplo(0.9, 6500, 400, 0.03, 0.9), 0.6)), 1.5), fuerte=1)

# ================================================================ las veinte de docs/FRUTAS_NUEVAS_2.md: sin grabaciones, solo con piezas
# Lo que comparten: un resbalon, que silba hacia abajo y acaba de culo en el suelo
R("resbala", "habilidad", -21, 1, lambda i: capas((tono(0.42, 1350, 420, "tri", 0.7) * tiembla(cuerpo(0.42, 0.02, 0.10), 17, 0.35), 0.55), (banda(ruido(0.40, 0.5), 700, 3000) * cuerpo(0.40, 0.05, 0.2), 0.35),
    (pum(0.24, 190, 78, 0.2), 1.0, 0.42), (bajos(ruido(0.16, 1), 900) * cae(0.16, 0.14), 0.7, 0.42)))

# ---------------------------------------------------------------- Macedonia: fruta madura que se parte, cocos huecos y una ensaladera de loza
def jugo(seg, cuantos, f=520):
    return capas((granos(seg, cuantos, lambda k, u: madera(0.035, f * az(.6, 1.9), 0.022) * az(.3, 1) * (1 - .6 * u), lambda u: u ** 1.7), 0.8), (banda(ruido(seg, 0.4), 500, 3800) * cae(seg, seg * .8, 0.003), 0.55), (gluglu(seg, max(3, cuantos // 3), 330), 0.45, 0.02))


R("macedonia_lanza", "habilidad", -24, 2, lambda i: capas((soplido(0.24, [1250, 1500][i], 0.45, 0.6), 0.8), (tono(0.08, [400, 470][i], [820, 930][i], "tri", 0.6) * cuerpo(0.08, 0.003, 0.06), 0.7)))
R("macedonia_revienta", "habilidad", -19, 2, lambda i: satura(capas((jugo(0.42, 20, [470, 560][i]), 1.0), (pum(0.2, [230, 260][i], 85, 0.17), 1.0)), 1.3))
R("macedonia_muerde", "habilidad", -25.5, 2, lambda i: capas((granos(0.16, 9, lambda k, u: madera(0.03, az(500, 1500), 0.018) * az(.4, 1)), 1.0), (banda(ruido(0.14, 0.4), 700, 3600) * cae(0.14, 0.12, 0.002), 0.6)))
R("macedonia_coco", "habilidad", -20, 2, lambda i: capas((modos(0.24, [([540, 610][i], 1, .15), ([1290, 1440][i], .5, .09), ([2150, 2380][i], .25, .05)]), 1.0), (modos(0.2, [([500, 565][i], 1, .10), (1180, .4, .06)]), 0.45, 0.11), (pum(0.12, 240, 120, 0.1), 0.6)))
R("macedonia_gong", "habilidad", -16, 1, lambda i: satura(capas((campana(1.2, 246, 1.1, 0.95), 1.0), (campana(0.9, 371, 0.8, 0.9), 0.45, 0.004), (madera(0.12, 380, 0.09), 0.9), (pum(0.35, 150, 60, 0.3), 0.7)), 1.3), fuerte=1)

# ---------------------------------------------------------------- Derribo: motor de obra, hierro gordo y cascote
def motor(seg, f, sube=1.0):
    r = curva(seg, [(0, f), (.35, f * sube), (1, f * .8)])
    return bajos(tiembla(tono(seg, r, forma="sierra") + 0.6 * tono(seg, r * 1.51, forma="cuadrada"), 21, 0.5), 1500)


def chatarra(seg, f, cuantos):
    return granos(seg, cuantos, lambda k, u: metal(0.09, f * az(.7, 1.7), 0.06, 6) * az(.3, 1) * (1 - .5 * u), lambda u: u ** 1.5)


R("derribo_cazo", "habilidad", -21.5, 2, lambda i: capas((motor(0.36, [70, 82][i], 1.5) * cuerpo(0.36, 0.02, 0.15), 0.8), (altos(ruido(0.24), 3200) * cuerpo(0.24, 0.05, 0.12), 0.35), (metal(0.4, [300, 345][i], 0.28, 12), 0.5, 0.11), (chatarra(0.3, 900, 7), 0.35, 0.12)))
R("derribo_martillo", "habilidad", -20, 2, lambda i: satura(capas(*[(pum(0.055, 230, 95, 0.05), 1.0, 0.042 * k) for k in range(6)], *[(metal(0.05, [780, 860][i] * az(.95, 1.05), 0.035, 7), 0.6, 0.042 * k) for k in range(6)], (banda(ruido(0.27, 0.5), 300, 2600) * cuerpo(0.27, 0.01, 0.06), 0.5)), 1.4))
R("derribo_motor", "habilidad", -20.5, 1, lambda i: capas((motor(0.8, 58, 2.1) * cuerpo(0.8, 0.05, 0.3), 1.0), (chatarra(0.75, 1200, 24), 0.6), (altos(ruido(0.5), 2600) * cuerpo(0.5, 0.2, 0.25), 0.2, 0.25)))
R("derribo_bola", "habilidad", -14.5, 1, lambda i: satura(capas((pum(0.8, 135, 38, 0.72), 1.3), (metal(1.0, 148, 0.85, 14), 0.7), (chatarra(0.7, 700, 16), 0.45, 0.05), (barre(ruido(0.6, 1), 2600, 260, 0.9) * cae(0.6, 0.5), 0.6)), 1.6), fuerte=1)

# ---------------------------------------------------------------- Caracol: baba, concha hueca y una tuba sin prisa
def tuba(seg, f, f1=None):
    r = curva(seg, [(0, f * .93), (.12, f), (.8, f), (1, f1 or f * .9)])
    return bajos(tono(seg, r, forma="sierra") + 0.35 * tono(seg, r * 2.0, forma="tri"), 1150) * cuerpo(seg, 0.035, seg * .35)


R("caracol_escupe", "habilidad", -22, 2, lambda i: capas((banda(ruido(0.05), 1500, 6500) * cae(0.05, 0.04), 0.7), (burbuja(0.13, [250, 290][i], [640, 720][i]), 0.8, 0.02), (gluglu(0.32, 6, 260), 0.6, 0.06), (bajos(ruido(0.22, 1), 1300) * cae(0.22, 0.18), 0.7, 0.03)))
R("caracol_repta", "habilidad", -24, 2, lambda i: capas((barre(ruido(0.42, 0.8), [700, 850][i], [1700, 1500][i], 0.5) * cuerpo(0.42, 0.12, 0.2), 1.0), (gluglu(0.42, 8, [210, 240][i]), 0.6), (tono(0.36, [310, 350][i], [450, 400][i], "tri") * cuerpo(0.36, 0.15, 0.15), 0.12)))
R("caracol_concha", "habilidad", -20, 2, lambda i: capas((modos(0.3, [([300, 345][i], 1, .2), ([700, 790][i], .6, .12), (1560, .3, .06), (2480, .15, .04)]), 1.0), (pum(0.16, 200, 95, 0.13), 0.7), (gluglu(0.2, 3, 300), 0.2, 0.04)))
R("caracol_salida", "habilidad", -21, 1, lambda i: capas((tuba(0.14, 196), 0.9), (tuba(0.14, 196), 0.9, 0.18), (tuba(0.42, 262, 247), 1.0, 0.36), (madera(0.06, 900, 0.04), 0.4)))
R("caracol_tuba", "habilidad", -17.5, 1, lambda i: capas((tuba(0.62, 98), 1.0), (tuba(0.62, 82.4), 1.0, 0.66), (tuba(1.05, 65.4, 60), 1.15, 1.32), (gluglu(2.2, 16, 130), 0.35, 0.1), (pum(0.5, 80, 45, 0.45), 0.6, 1.32)), fuerte=1)

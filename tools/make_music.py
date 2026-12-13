"""Genere les musiques de BossHide dans assets/music/ (WAV mono 16 bits, boucles sans couture).

Chaque morceau reproduit une boucle de la planche d'ecoute "Musiques BossHide" choisie par
l'utilisateur (menu A, niveaux B avec sa couche tension, roue A, reussite B, avertissement RH A) : meme moteur de synthese (piano electrique FM, flute, vibraphone, basse, nappes,
percussions, reverb de Schroeder), meme generateur aleatoire et memes graines, donc le meme son.
Python standard seulement : relancer le script redonne exactement les memes fichiers.

Une boucle est rendue sur sa longueur plus 4 s, puis la queue est repliee sur le debut : les notes
qui depassent la fin sonnent au debut de la boucle suivante. Les couches d'un meme morceau
(calme et tension) ont la meme longueur a l'echantillon pres et passent par la meme normalisation.

Usage, depuis la racine du projet : python tools/make_music.py
"""

import math
import struct
import wave
from pathlib import Path

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "music"
TAIL = 4  # secondes de queue repliees sur le debut
RMS = 0.14  # volume moyen de la couche calme apres normalisation

TWO_PI = 2 * math.pi


def jround(x):
    """Math.round de JavaScript (les .5 vont vers le haut), pour tomber sur les memes echantillons."""
    return int(math.floor(x + 0.5))


def mtof(m):
    return 440 * 2 ** ((m - 69) / 12)


def rng(seed):
    """Generateur congruentiel de la planche (memes nombres que le JavaScript)."""
    state = [seed & 0xFFFFFFFF]

    def draw():
        state[0] = (state[0] * 1664525 + 1013904223) & 0xFFFFFFFF
        return state[0] / 4294967296

    return draw


def seed_of(name):
    """FNV-1a sur les caracteres du nom, comme seedOf."""
    h = 2166136261
    for c in name:
        h ^= ord(c)
        h = (h * 16777619) & 0xFFFFFFFF
    return h


def lp(cut):
    return 1 - math.exp(-TWO_PI * cut / SR)


def env(t, a, d, r):
    """Attaque lineaire, maintien jusqu'a d, relache lineaire."""
    if t < a:
        return t / a
    if t < d:
        return 1.0
    if t < d + r:
        return 1 - (t - d) / r
    return 0.0


class Bus:
    """Son direct et envoi vers la reverb, sur la longueur de la boucle plus la queue."""

    def __init__(self, length):
        self.dry = [0.0] * length
        self.wet = [0.0] * length
        self.length = length

    def put(self, i, v, send):
        if 0 <= i < self.length:
            self.dry[i] += v
            self.wet[i] += v * send


# ---------- Instruments ----------

def epiano(bus, t0, f, d, a, send=0.3):
    i0, n = jround(t0 * SR), jround((d + 0.4) * SR)
    w = TWO_PI * f
    for i in range(n):
        t = i / SR
        idx = 1.4 * math.exp(-t * 5) + 0.15
        v = math.sin(w * t + idx * math.sin(w * t)) + 0.12 * math.sin(2 * w * t) * math.exp(-t * 3)
        bus.put(i0 + i, v * a * math.exp(-t * 1.3) * env(t, 0.004, d, 0.35), send)


def flute(bus, t0, f, d, a, send=0.4):
    i0, n = jround(t0 * SR), jround((d + 0.3) * SR)
    ph = 0.0
    for i in range(n):
        t = i / SR
        vib = 1 + 0.005 * min(1, t / 0.4) * math.sin(TWO_PI * 5 * t)
        ph += TWO_PI * f * vib / SR
        v = math.sin(ph) + 0.18 * math.sin(2 * ph) + 0.05 * math.sin(3 * ph)
        bus.put(i0 + i, v * a * env(t, 0.06, d, 0.25), send)


def vibes(bus, t0, f, d, a, send=0.35, trem=5.5):
    i0, n = jround(t0 * SR), jround((d + 0.8) * SR)
    w = TWO_PI * f
    for i in range(n):
        t = i / SR
        v = math.sin(w * t) + 0.25 * math.sin(4 * w * t) * math.exp(-t * 9)
        amp = a * math.exp(-t * 2.2) * (1 + 0.22 * math.sin(TWO_PI * trem * t)) * env(t, 0.002, d, 0.6)
        bus.put(i0 + i, v * amp, send)


def bass(bus, t0, f, d, a, send=0.05, thump=0.0):
    i0, n = jround(t0 * SR), jround((d + 0.12) * SR)
    w = TWO_PI * f
    for i in range(n):
        t = i / SR
        ph = f * t % 1
        tri = 4 * abs(ph - 0.5) - 1
        v = math.sin(w * t) + 0.25 * tri + 0.2 * math.sin(2 * w * t) * math.exp(-t * 6)
        v += thump * math.sin(3 * w * t) * math.exp(-t * 40)
        bus.put(i0 + i, v * a * math.exp(-t * 2.2) * env(t, 0.008, d, 0.1), send)


def pad(bus, t0, f, d, a, cut=1100, att=0.5, rel=0.8, trem=0.0, depth=0.0, send=0.5):
    """Deux dents de scie desaccordees, double passe-bas, tremolo optionnel."""
    i0, n, k = jround(t0 * SR), jround((d + rel) * SR), lp(cut)
    y1 = y2 = 0.0
    for i in range(n):
        t = i / SR
        s = ((f * 1.004 * t) % 1) * 2 - 1 + ((f * 0.996 * t) % 1) * 2 - 1
        y1 += (s - y1) * k
        y2 += (y1 - y2) * k
        tr = 1 - depth * (0.5 + 0.5 * math.sin(TWO_PI * trem * t)) if trem else 1
        bus.put(i0 + i, y2 * 0.5 * a * tr * env(t, att, d, rel), send)


def kick(bus, t0, a, send=0.0):
    i0, n = jround(t0 * SR), jround(0.35 * SR)
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += (45 + 75 * math.exp(-t * 28)) / SR
        bus.put(i0 + i, math.sin(TWO_PI * ph) * a * math.exp(-t * 10), send)


def hat(bus, t0, a, r, dec=60, send=0.05):
    i0, n = jround(t0 * SR), jround(6 / dec * SR)
    px = 0.0
    for i in range(n):
        t = i / SR
        x = r() * 2 - 1
        h = x - px
        px = x
        bus.put(i0 + i, h * 0.5 * a * math.exp(-t * dec), send)


def shaker(bus, t0, a, r, send=0.1):
    i0, n, k = jround(t0 * SR), jround(0.09 * SR), lp(7000)
    px = y = 0.0
    for i in range(n):
        t = i / SR
        x = r() * 2 - 1
        h = x - px
        px = x
        y += (h - y) * k
        bus.put(i0 + i, y * a * env(t, 0.012, 0.02, 0.06), send)


def rim(bus, t0, a, r, send=0.2):
    i0, n = jround(t0 * SR), jround(0.06 * SR)
    for i in range(n):
        t = i / SR
        v = math.sin(TWO_PI * 1750 * t) * 0.6 + math.sin(TWO_PI * 420 * t) + (r() * 2 - 1) * 0.3
        bus.put(i0 + i, v * a * math.exp(-t * 70), send)


def brush(bus, t0, a, r, length=0.14, send=0.15):
    i0, n, k = jround(t0 * SR), jround(length * SR), lp(5000)
    y = 0.0
    for i in range(n):
        t = i / SR
        x = r() * 2 - 1
        y += (x - y) * k
        bus.put(i0 + i, y * a * env(t, length * 0.35, length * 0.35, length * 0.65), send)


def svf_step(state, x, fc, q):
    """Filtre a etats de Chamberlin (passe-bas state[0], passe-bande state[1]), frequence variable."""
    f = 2 * math.sin(math.pi * min(fc, SR / 6) / SR)
    state[0] += f * state[1]
    high = x - state[0] - q * state[1]
    state[1] += f * high


def slap(bus, t0, f, d, a, send=0.05):
    """Basse slap : scie + sinus, filtre qui se referme vite, claquement au debut."""
    i0, n = jround(t0 * SR), jround((d + 0.06) * SR)
    st = [0.0, 0.0]
    w = TWO_PI * f
    for i in range(n):
        t = i / SR
        saw = ((f * t) % 1) * 2 - 1
        svf_step(st, saw, 220 + 2600 * math.exp(-t * 22), 0.5)
        v = st[0] * 0.8 + math.sin(w * t) * 0.7 + math.sin(5 * w * t) * math.exp(-t * 60) * 0.5
        bus.put(i0 + i, v * a * math.exp(-t * 2.5) * env(t, 0.003, d, 0.05), send)


def brass(bus, t0, f, d, a, send=0.3):
    """Cuivres synthe : deux scies, filtre qui s'ouvre puis se pose."""
    i0, n = jround(t0 * SR), jround((d + 0.12) * SR)
    st = [0.0, 0.0]
    for i in range(n):
        t = i / SR
        x = ((f * t) % 1) + ((f * 1.006 * t) % 1) - 1
        svf_step(st, x, 600 + 2400 * min(1, t / 0.04) * (0.55 + 0.45 * math.exp(-t * 6)), 0.7)
        bus.put(i0 + i, st[0] * a * env(t, 0.02, d, 0.1), send)


def clap(bus, t0, a, r, send=0.3):
    i0, n = jround(t0 * SR), jround(0.2 * SR)
    st = [0.0, 0.0]
    for i in range(n):
        t = i / SR
        burst = math.exp(-(t % 0.01) * 300) if t < 0.03 else math.exp(-(t - 0.02) * 22)
        svf_step(st, r() * 2 - 1, 1300, 0.6)
        bus.put(i0 + i, st[1] * a * burst, send)


def pluck(bus, t0, f, d, a, r, decay=0.996, dark=0.5, send=0.25, mute=0.08):
    """Corde pincee (Karplus-Strong)."""
    period = max(2, jround(SR / f))
    buf = [0.0] * period
    prev = 0.0
    for k in range(period):
        x = r() * 2 - 1
        prev += (x - prev) * dark
        buf[k] = prev
    i0, n = jround(t0 * SR), jround((d + mute) * SR)
    p = 0
    for i in range(n):
        t = i / SR
        y = buf[p]
        q = (p + 1) % period
        buf[p] = decay * 0.5 * (buf[p] + buf[q])
        p = q
        bus.put(i0 + i, y * a * (1 if t < d else 1 - (t - d) / mute), send)


def pulse(bus, t0, f, d, a, width=0.3, cut=2400, send=0.2, vib=0.004):
    """Onde carree filtree, avec vibrato tardif (attente telephonique, saxo, trompette bouchee)."""
    i0, n, k = jround(t0 * SR), jround((d + 0.08) * SR), lp(cut)
    y = ph = 0.0
    for i in range(n):
        t = i / SR
        ph += f * (1 + vib * math.sin(TWO_PI * 5.5 * t) * min(1, t / 0.3)) / SR
        sq = 1 if (ph % 1) < width else -1
        y += (sq - y) * k
        bus.put(i0 + i, y * a * env(t, 0.01, d, 0.08) * (0.75 + 0.25 * math.exp(-t * 4)), send)


def organ(bus, t0, f, d, a, send=0.25):
    """Orgue a tirettes (0,5 1 2 3 4), cabine tournante, petit clic de touche."""
    i0, n = jround(t0 * SR), jround((d + 0.05) * SR)
    bars = ((0.5, 0.5), (1, 1), (2, 0.6), (3, 0.35), (4, 0.25))
    for i in range(n):
        t = i / SR
        rot = math.sin(TWO_PI * 6.2 * (t0 + t))
        v = 0.0
        for h, g in bars:
            v += g * math.sin(TWO_PI * f * h * t * (1 + 0.0015 * rot))
        v += math.sin(TWO_PI * 2400 * t) * math.exp(-t * 250) * 0.3
        bus.put(i0 + i, v * 0.4 * a * (1 + 0.18 * rot) * env(t, 0.004, d, 0.05), send)


def snap(bus, t0, a, r, send=0.3):
    i0, n, k = jround(t0 * SR), jround(0.08 * SR), lp(3500)
    px = y = 0.0
    for i in range(n):
        t = i / SR
        x = r() * 2 - 1
        h = x - px
        px = x
        y += (h - y) * k
        bus.put(i0 + i, (y * 2.2 + math.sin(TWO_PI * 1300 * t) * 0.25) * a * math.exp(-t * 55), send)


def telephone(x):
    """Ligne telephonique : passe-haut puis passe-bas, applique a la boucle finie."""
    kh, kl = lp(320), lp(3200)
    lo = y = 0.0
    for i in range(len(x)):
        lo += (x[i] - lo) * kh
        h = x[i] - lo
        y += (h - y) * kl
        x[i] = y * 1.6


# ---------- Rendu ----------

def reverb(x, mix):
    """Reverb de Schroeder (4 filtres en peigne, 2 passe-tout) passee deux fois sur la boucle :
    on garde le second passage, deja rempli par la fin de la boucle, pour que la boucle reprenne
    sans couture."""
    length = len(x)
    out = [0.0] * length
    combs = [[[0.0] * n, 0, 0.0] for n in (1557, 1617, 1491, 1422)]
    aps = [[[0.0] * n, 0] for n in (225, 556)]
    for pas in range(2):
        for i in range(length):
            xi = x[i] * 0.25
            s = 0.0
            for c in combs:
                buf, p = c[0], c[1]
                y = buf[p]
                c[2] = y * 0.7 + c[2] * 0.3
                buf[p] = xi + c[2] * 0.8
                c[1] = (p + 1) % len(buf)
                s += y
            for ap in aps:
                buf, p = ap[0], ap[1]
                y = buf[p]
                buf[p] = s + y * 0.5
                ap[1] = (p + 1) % len(buf)
                s = y - s * 0.5
            if pas:
                out[i] = s * mix
    return out


def render_loop(song, write, verb=0.35, post=None):
    """Ecrit le morceau sur L + TAIL s, replie la queue sur le debut, ajoute la reverb, puis
    l'effet post (le combine du telephone) sur la boucle finie."""
    sd = 60 / song["bpm"] / 4
    steps = song["bars"] * song["spb"]
    length = jround(steps * sd * SR)
    bus = Bus(length + TAIL * SR)
    swing = song.get("swing", 0)

    def at(step):
        return step * sd + (swing * sd if swing and step % 4 == 2 else 0)

    write(bus, at, sd, rng(seed_of(song["name"])))
    dry = [0.0] * length
    wet = [0.0] * length
    for i in range(bus.length):
        dry[i % length] += bus.dry[i]
        wet[i % length] += bus.wet[i]
    rv = reverb(wet, verb)
    out = [dry[i] + rv[i] for i in range(length)]
    if post:
        post(out)
    return out


def normalize(layers):
    """Volume moyen de la couche calme ramene a RMS, meme gain pour les autres couches,
    puis saturation douce des cretes."""
    calm = layers[0]
    energy = sum(v * v for v in calm) / len(calm)
    gain = RMS / math.sqrt(energy + 1e-12)
    return [[math.tanh(v * gain) for v in layer] for layer in layers]


def write_wav(path, samples):
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(SR)
        out.writeframes(data)


# ---------- Morceaux ----------

CH = {
    "Fmaj7": [53, 57, 60, 64], "Em7": [52, 55, 59, 62], "A7": [52, 55, 57, 61], "Dm7": [53, 57, 60, 62],
    "G7": [53, 55, 59, 62], "Cmaj7": [52, 55, 59, 60], "Am7": [52, 55, 57, 60],
    "Cm7": [55, 58, 60, 63], "Fm7": [56, 60, 63, 65], "Ab7": [54, 60, 63, 66], "G7b9": [53, 56, 59, 62],
}


def menu_elevator(bus, at, sd, r):
    """Menu A, Musique d'ascenseur : bossa nova, piano electrique, flute, shaker et rimshot."""
    prog = [["Fmaj7"], ["Em7", "A7"], ["Dm7"], ["G7"], ["Cmaj7"], ["Am7"], ["Dm7", "G7"], ["Cmaj7"]]
    roots = {"Fmaj7": 41, "Em7": 40, "A7": 45, "Dm7": 38, "G7": 43, "Cmaj7": 36, "Am7": 45}
    for b, chords in enumerate(prog):
        o = b * 16
        for h, c in enumerate(chords):
            if len(chords) == 1:
                hits = [0, 3, 6, 10, 12]
            else:
                hits = [0, 3, 6] if h == 0 else [8, 11, 14]
            for s in hits:
                for m in CH[c]:
                    epiano(bus, at(o + s), mtof(m), sd * 1.6, 0.07, 0.3)
            rt = roots[c]
            if len(chords) == 1:
                seg = [(0, rt, 5), (6, rt + 7, 2), (8, rt, 5), (14, rt + 7, 2)]
            else:
                seg = [(0, rt, 5), (6, rt + 7, 2)] if h == 0 else [(8, rt, 5), (14, rt + 7, 2)]
            for s, m, n in seg:
                bass(bus, at(o + s), mtof(m), sd * n, 0.32)
        for s in range(16):
            shaker(bus, at(o + s), 0.11 if s % 4 == 2 else (0.045 if s % 2 else 0.07), r)
        for s in (3, 6, 12):
            rim(bus, at(o + s + (1 if b % 2 else 0)), 0.05, r)
    melody = [(0, 69, 6), (6, 72, 2), (8, 76, 8), (16, 74, 4), (20, 72, 2), (22, 71, 2), (24, 73, 8),
              (32, 74, 6), (38, 77, 2), (40, 76, 4), (44, 74, 4), (48, 71, 6), (54, 74, 2), (56, 77, 8),
              (64, 76, 6), (70, 74, 2), (72, 76, 4), (76, 79, 4), (80, 69, 6), (86, 72, 2), (88, 76, 8),
              (96, 77, 4), (100, 76, 2), (102, 74, 2), (104, 71, 4), (108, 74, 4), (112, 72, 12)]
    for s, m, n in melody:
        flute(bus, at(s), mtof(m), sd * n * 0.95, 0.16)


def level_open_space(bus, at, sd, r):
    """Niveaux B, Open space feutre : contrebasse qui marche, vibraphone etouffe, balais."""
    prog = ["Cm7", "Cm7", "Fm7", "Fm7", "Ab7", "G7b9", "Cm7", "G7b9"]
    walk = [[48, 50, 51, 55], [48, 46, 45, 44], [41, 43, 44, 48], [41, 44, 48, 51],
            [44, 48, 51, 42], [43, 47, 50, 53], [48, 51, 55, 46], [43, 44, 47, 50]]
    for b, c in enumerate(prog):
        o = b * 16
        for k, m in enumerate(walk[b]):
            bass(bus, at(o + k * 4), mtof(m), sd * 3.4, 0.42, 0.08, 0.25)
        st = 6 if b % 2 else 0
        for m in CH[c]:
            vibes(bus, at(o + st), mtof(m + 12), sd * 2.5, 0.055, 0.35, 4)
        if b % 2 == 0:
            for m in CH[c]:
                vibes(bus, at(o + 14), mtof(m + 12), sd * 1.2, 0.035, 0.35, 4)
        for s in (4, 12):
            brush(bus, at(o + s), 0.14, r, 0.16)
        for s in range(0, 16, 2):
            brush(bus, at(o + s), 0.035 if s % 4 else 0.05, r, 0.06)


def level_open_space_tension(bus, at, sd, r):
    """Couche Tension des niveaux : nappe grave qui gronde, grosse caisse a chaque temps, ride."""
    roots = [36, 36, 41, 41, 44, 43, 36, 43]
    for b, m in enumerate(roots):
        o = b * 16
        pad(bus, at(o), mtof(m), sd * 15.5, 0.32, cut=380, att=0.3, rel=0.2, trem=3.3, depth=0.5, send=0.2)
        pad(bus, at(o), mtof(m + 13), sd * 15.5, 0.06, cut=900, att=0.8, rel=0.2, send=0.5)
        for s in (0, 4, 8, 12):
            kick(bus, at(o + s), 0.45)
        for s in range(0, 16, 2):
            hat(bus, at(o + s), 0.06 if s % 4 else 0.1, r, 28, 0.15)


def rewards_wheel(bus, at, sd, r):
    """Roue A, Disco des primes : grosse caisse a chaque temps, basse slap en octaves, claps,
    charleston ouvert, cuivres synthe."""
    prog = ["Am7", "D9", "Am7", "D9", "Fmaj7", "E7", "Am7", "E7"]
    chords = {"Am7": [57, 60, 64, 67], "D9": [54, 57, 60, 64], "Fmaj7": [53, 57, 60, 64], "E7": [56, 59, 62, 64]}
    roots = {"Am7": 45, "D9": 38, "Fmaj7": 41, "E7": 40}
    for b, c in enumerate(prog):
        o = b * 16
        rt = roots[c]
        for s in range(0, 16, 2):
            slap(bus, at(o + s), mtof(rt + 12 if s % 4 else rt), sd * 1.3, 0.3 if s % 4 else 0.38)
        for s in (0, 4, 8, 12):
            kick(bus, at(o + s), 0.6)
        for s in (4, 12):
            clap(bus, at(o + s), 0.5, r)
        for s in range(16):
            hat(bus, at(o + s), 0.16 if s % 4 == 2 else 0.05, r, 16 if s % 4 == 2 else 80)
        if b % 2 == 0:
            for s, n in ((0, 2), (6, 1), (10, 3)):
                for m in chords[c]:
                    brass(bus, at(o + s), mtof(m), sd * n, 0.07)
        else:
            for m in chords[c]:
                pad(bus, at(o), mtof(m), sd * 14, 0.05, cut=2200, att=0.3, rel=0.4, send=0.5)
    for s, m, n in ((56, 76, 1), (58, 79, 1), (60, 81, 4), (120, 76, 1), (122, 79, 1), (124, 83, 4)):
        brass(bus, at(s), mtof(m), sd * n, 0.14)


def level_success(bus, at, sd, r):
    """Reussite B, Saxo de la victoire : smooth jazz, saxo synthe content de lui, piano electrique,
    basse souple, claquements de doigts."""
    prog = ["Eb", "Cm", "Ab", "Bb", "Eb", "Cm", "Ab", "Bb"]
    chords = {"Eb": [55, 58, 62, 65], "Cm": [51, 55, 58, 62], "Ab": [55, 60, 63, 67], "Bb": [56, 60, 63, 65]}
    roots = {"Eb": 39, "Cm": 36, "Ab": 44, "Bb": 46}
    for b, c in enumerate(prog):
        o = b * 16
        rt = roots[c]
        for s, n, a in ((0, 7, 0.07), (7, 2, 0.04), (10, 5, 0.05)):
            for m in chords[c]:
                epiano(bus, at(o + s), mtof(m), sd * n, a, 0.35)
        for s, m, n in ((0, rt, 6), (7, rt + 12, 1), (8, rt + 7, 3), (12, rt + 10, 2), (14, rt + 12, 2)):
            bass(bus, at(o + s), mtof(m), sd * n, 0.36, 0.05)
        kick(bus, at(o), 0.4)
        kick(bus, at(o + 10), 0.3)
        for s in (4, 12):
            snap(bus, at(o + s), 0.15, r)
        for s in range(0, 16, 2):
            hat(bus, at(o + s), 0.05, r, 70)
    melody = [(2, 70, 2), (4, 74, 4), (8, 75, 4), (12, 77, 4), (16, 79, 8), (24, 77, 2), (26, 75, 2), (28, 74, 4),
              (32, 72, 6), (38, 75, 2), (40, 79, 4), (44, 80, 4), (48, 77, 12), (66, 70, 2), (68, 74, 2), (70, 75, 2),
              (72, 79, 8), (80, 82, 4), (84, 79, 4), (88, 77, 4), (92, 75, 4), (96, 77, 4), (100, 75, 4), (104, 72, 8),
              (112, 74, 4), (116, 75, 12)]
    for s, m, n in melody:
        pulse(bus, at(s), mtof(m), sd * n * 0.95, 0.13, width=0.42, cut=1700, send=0.35, vib=0.007)


def level_failure(bus, at, sd, r):
    """Avertissement RH A, Valse des RH : valse lente a l'orgue de bureau un peu chancelant."""
    prog = ["Dm", "A7", "Dm", "Gm", "Dm", "Bb", "A7", "Dm"]
    chords = {"Dm": [57, 62, 65], "A7": [55, 61, 64], "Gm": [55, 58, 62], "Bb": [58, 62, 65]}
    roots = {"Dm": 38, "A7": 45, "Gm": 43, "Bb": 46}
    for b, c in enumerate(prog):
        o = b * 12
        bass(bus, at(o), mtof(roots[c]), sd * 3.5, 0.38, 0.1)
        for s in (4, 8):
            for m in chords[c]:
                organ(bus, at(o + s), mtof(m), sd * 2.4, 0.045)
    melody = [(0, 74, 4), (4, 77, 4), (8, 76, 4), (12, 73, 8), (20, 69, 4), (24, 74, 4), (28, 72, 2), (30, 70, 2),
              (32, 69, 4), (36, 70, 8), (44, 67, 4), (48, 69, 4), (52, 74, 4), (56, 77, 4), (60, 77, 6), (66, 74, 2),
              (68, 70, 4), (72, 73, 4), (76, 76, 4), (80, 79, 4), (84, 74, 12)]
    for s, m, n in melody:
        organ(bus, at(s), mtof(m), sd * n * 0.92, 0.12, 0.3)


# Un morceau : son tempo, son nom (sa graine) et ses couches, ecrites dans des fichiers a part.
# Les couches d'un morceau partagent la graine du morceau, comme sur la planche.
SONGS = [
    {
        "song": {"name": "menu_elevator", "bpm": 112, "spb": 16, "bars": 8},
        "layers": [("menu_elevator", menu_elevator)],
    },
    {
        "song": {"name": "level_jazz", "bpm": 100, "spb": 16, "bars": 8, "swing": 0.33},
        "layers": [("level_open_space", level_open_space), ("level_open_space_tension", level_open_space_tension)],
    },
    {
        "song": {"name": "wheel_disco", "bpm": 120, "spb": 16, "bars": 8},
        "layers": [("rewards_wheel", rewards_wheel)],
    },
    {
        "song": {"name": "end_smooth", "bpm": 84, "spb": 16, "bars": 8},
        "layers": [("level_success", level_success)],
    },
    {
        "song": {"name": "end_hrwaltz", "bpm": 84, "spb": 12, "bars": 8},
        "layers": [("level_failure", level_failure)],
    },
]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for entry in SONGS:
        verb = entry.get("verb", 0.35)
        rendered = [render_loop(entry["song"], write, verb, entry.get("post")) for _, write in entry["layers"]]
        for (name, _), samples in zip(entry["layers"], normalize(rendered)):
            write_wav(OUT / f"{name}.wav", samples)
            print(f"{name}.wav  {len(samples) / SR:.2f} s")


if __name__ == "__main__":
    main()

"""Genere les bruitages de BossHide dans assets/sounds/ (WAV mono 16 bits).

Chaque son reproduit une recette de la planche d'ecoute "Bruitages BossHide" (sons de synthese
choisis par l'utilisateur) : oscillateurs, bruit filtre, enveloppes. Python standard seulement,
aleatoire a graine fixe : relancer le script redonne exactement les memes fichiers.

Usage, depuis la racine du projet : python tools/make_sounds.py
"""

import math
import random
import struct
import wave
import zlib
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"
LEAD = 0.005  # petite marge avant le premier son
COEF_BLOCK = 32  # les filtres a frequence variable sont recalcules tous les 32 echantillons


class Mix:
    """Piste mono ou l'on additionne des sons a un instant donne."""

    def __init__(self):
        self.samples = []

    def add(self, at, values):
        start = int((LEAD + at) * RATE)
        end = start + len(values)
        if len(self.samples) < end:
            self.samples.extend([0.0] * (end - len(self.samples)))
        for i, v in enumerate(values):
            self.samples[start + i] += v


def envelope(a, hold, rel, peak):
    """Comme la planche : montee exponentielle, tenue, extinction exponentielle (0,0001 -> pic -> 0,0001)."""
    low = 0.0001
    values = []
    n_a, n_h, n_r = max(1, int(a * RATE)), int(hold * RATE), max(1, int(rel * RATE))
    for i in range(n_a):
        values.append(low * (peak / low) ** (i / n_a))
    values.extend([peak] * n_h)
    for i in range(n_r):
        values.append(peak * (low / peak) ** (i / n_r))
    return values


def glide(f, f2, i, n):
    """Frequence d'un glissement exponentiel de f a f2 sur n echantillons."""
    if f2 == f or n <= 1:
        return f
    return f * (f2 / f) ** (min(i, n) / n)


def path_freq(f, path, t):
    """Frequence d'un trace lineaire [(instant, frequence), ...] partant de f a t = 0."""
    previous_t, previous_f = 0.0, f
    for pt, pf in path:
        if t <= pt:
            return previous_f + (pf - previous_f) * (t - previous_t) / max(pt - previous_t, 1e-9)
        previous_t, previous_f = pt, pf
    return previous_f


class Biquad:
    """Filtre RBJ ; le passe-bande garde un gain de 0 dB au sommet, comme Web Audio."""

    def __init__(self, kind, q):
        self.kind, self.q = kind, q
        self.x1 = self.x2 = self.y1 = self.y2 = 0.0
        self.set(1000.0)

    def set(self, freq):
        freq = min(max(freq, 10.0), RATE * 0.45)
        w = 2 * math.pi * freq / RATE
        cw, sw = math.cos(w), math.sin(w)
        alpha = sw / (2 * self.q)
        if self.kind == "lowpass":
            b0, b1, b2 = (1 - cw) / 2, 1 - cw, (1 - cw) / 2
        elif self.kind == "highpass":
            b0, b1, b2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2
        else:
            b0, b1, b2 = alpha, 0.0, -alpha
        a0, a1, a2 = 1 + alpha, -2 * cw, 1 - alpha
        self.b0, self.b1, self.b2 = b0 / a0, b1 / a0, b2 / a0
        self.a1, self.a2 = a1 / a0, a2 / a0

    def run(self, x):
        y = self.b0 * x + self.b1 * self.x1 + self.b2 * self.x2 - self.a1 * self.y1 - self.a2 * self.y2
        self.x2, self.x1, self.y2, self.y1 = self.x1, x, self.y1, y
        return y


def wave_value(kind, phase):
    p = phase % 1.0
    if kind == "sine":
        return math.sin(2 * math.pi * p)
    if kind == "square":
        return 1.0 if p < 0.5 else -1.0
    if kind == "sawtooth":
        return 2 * p - 1
    return 1 - 4 * abs(p - 0.5)  # triangle


def tone(mix, f, f2=None, kind="sine", at=0.0, dur=0.2, hold=0.0, vol=0.2, a=0.005,
         lp=None, bp=None, q=1.0, vib=0.0, vib_rate=6.0):
    f2 = f2 or f
    env = envelope(a, hold, dur, vol)
    n = len(env)
    filt = None
    if lp or bp:
        filt = Biquad("lowpass" if lp else "bandpass", 0.707 if lp else q)
        filt.set(lp or bp)
    phase, out = 0.0, []
    for i in range(n):
        freq = glide(f, f2, i, n)
        if vib:
            freq += vib * math.sin(2 * math.pi * vib_rate * i / RATE)
        phase += freq / RATE
        x = wave_value(kind, phase)
        if filt:
            x = filt.run(x)
        out.append(x * env[i])
    mix.add(at, out)


def noise(mix, rng, at=0.0, dur=0.1, hold=0.0, vol=0.3, kind="bandpass", f=1000.0, f2=None,
          q=1.0, a=0.003, path=None):
    env = envelope(a, hold, dur, vol)
    n = len(env)
    filt = Biquad(kind, q if kind == "bandpass" else 0.707)
    out = []
    for i in range(n):
        if i % COEF_BLOCK == 0:
            freq = path_freq(f, path, i / RATE) if path else glide(f, f2 or f, i, n)
            filt.set(freq)
        out.append(filt.run(rng.uniform(-1.0, 1.0)) * env[i])
    mix.add(at, out)


# Petits motifs de la planche
def click(mix, rng, at, f=3000.0, vol=0.35):
    noise(mix, rng, at=at, dur=0.014, f=f, q=2.0, vol=vol)


def clunk(mix, rng, at, vol=0.45):
    tone(mix, 120, 70, at=at, dur=0.14, vol=vol)
    noise(mix, rng, at=at, dur=0.05, kind="lowpass", f=900, vol=vol * 0.6)


def step(mix, rng, at, f=420.0, vol=0.55):
    noise(mix, rng, at=at, dur=0.07, kind="lowpass", f=f, vol=vol)


# Touches du digicode : frequences DTMF (ligne, colonne)
DTMF = {
    "1": (697, 1209), "2": (697, 1336), "3": (697, 1477),
    "4": (770, 1209), "5": (770, 1336), "6": (770, 1477),
    "7": (852, 1209), "8": (852, 1336), "9": (852, 1477),
    "0": (941, 1336), "back": (941, 1209),
}


def dtmf(key):
    def recipe(mix, rng):
        low, high = DTMF[key]
        tone(mix, low, dur=0.1, vol=0.09)
        tone(mix, high, dur=0.1, vol=0.09)
    return recipe


def s_step(mix, rng):
    step(mix, rng, 0.0)


def s_search_drawer(mix, rng):
    noise(mix, rng, dur=0.35, f=400, f2=1300, q=4.0, vol=0.35)
    clunk(mix, rng, 0.36, 0.3)


def s_type_keys(mix, rng):
    t = 0.0
    for _ in range(8):
        click(mix, rng, t, rng.uniform(2600, 3600), 0.3)
        t += rng.uniform(0.06, 0.12)


def s_busted(mix, rng):
    for f, at, dur in [(196, 0.0, 0.22), (185, 0.26, 0.22), (147, 0.52, 0.8)]:
        tone(mix, f, kind="sawtooth", at=at, dur=dur, vol=0.22, lp=900, a=0.02)


def s_heartbeat(mix, rng):
    for at in (0.0, 0.18):
        tone(mix, 70, 40, at=at, dur=0.13, vol=0.6)


def s_key_grab(mix, rng):
    for i, f in enumerate([1047, 1319, 1568, 2093]):
        tone(mix, f, kind="triangle", at=i * 0.07, dur=0.25, vol=0.09, a=0.01)


def s_door_unlock(mix, rng):
    click(mix, rng, 0.0, 2500, 0.35)
    clunk(mix, rng, 0.08)
    click(mix, rng, 0.22, 2000, 0.3)


def s_lights_on(mix, rng):
    for f in (523, 659, 784):
        tone(mix, f, dur=1.0, vol=0.06, a=0.01)


def s_code_wrong(mix, rng):
    tone(mix, 140, kind="square", dur=0.45, vol=0.13, lp=1200)


def s_code_right(mix, rng):
    tone(mix, 784, kind="triangle", dur=0.4, vol=0.16)
    tone(mix, 1047, kind="triangle", at=0.14, dur=0.6, vol=0.16)


def s_postit_peel(mix, rng):
    noise(mix, rng, dur=0.18, f=1200, f2=4000, q=2.0, vol=0.25)


def s_quiz_bubble(mix, rng):
    tone(mix, 400, 1300, dur=0.08, vol=0.25)


def s_quiz_right(mix, rng):
    tone(mix, 523, kind="triangle", dur=0.1, vol=0.18)
    tone(mix, 784, kind="triangle", at=0.11, dur=0.4, vol=0.18)


def s_quiz_wrong(mix, rng):
    notes = [(392, 0.0, 0.25), (370, 0.3, 0.25), (349, 0.6, 0.25), (330, 0.9, 0.8)]
    for i, (f, at, dur) in enumerate(notes):
        tone(mix, f, kind="sawtooth", at=at, dur=dur, vol=0.12, lp=1100, a=0.04,
             vib=9.0 if i == 3 else 0.0, vib_rate=5.0)


def s_rush_step(mix, rng):
    step(mix, rng, 0.0, 600, 0.45)


def s_success(mix, rng):
    for i, f in enumerate([523, 659, 784]):
        tone(mix, f, kind="square", at=i * 0.12, dur=0.1, vol=0.07, lp=3000)
    tone(mix, 1047, kind="square", at=0.36, dur=0.5, vol=0.07, lp=3000)


def s_paper_unroll(mix, rng):
    noise(mix, rng, a=0.05, hold=0.5, dur=0.2, f=2500, f2=3500, q=1.5, vol=0.12)


def s_stamp(mix, rng):
    tone(mix, 200, 80, dur=0.1, vol=0.5)
    noise(mix, rng, dur=0.08, f=600, vol=0.3)


def s_clock_in(mix, rng):
    for i in range(5):
        click(mix, rng, i * 0.035, 2600, 0.3)
    clunk(mix, rng, 0.22, 0.4)


def s_click(mix, rng):
    tone(mix, 1200, 600, dur=0.03, vol=0.18)


def s_shredder(mix, rng):
    tone(mix, 55, kind="sawtooth", a=0.05, hold=0.9, dur=0.25, vol=0.14, lp=500)
    noise(mix, rng, a=0.05, hold=0.9, dur=0.25, f=2000, q=1.0, vol=0.12)


def s_coffee(mix, rng):
    noise(mix, rng, a=0.05, hold=0.15, dur=0.25, kind="highpass", f=2500, vol=0.14)


def s_coffee_done(mix, rng):
    # Tasse reposee sur sa soucoupe : petit choc sourd et tintement de porcelaine
    tone(mix, 300, 200, dur=0.05, vol=0.15)
    tone(mix, 2400, at=0.005, dur=0.12, vol=0.08)
    tone(mix, 3600, at=0.005, dur=0.08, vol=0.05)


def s_photo_snap(mix, rng):
    # Nouvelle photo de badge : declic d'appareil photo (obturateur qui s'ouvre puis se ferme)
    noise(mix, rng, dur=0.02, kind="highpass", f=3000, vol=0.35)
    noise(mix, rng, at=0.07, dur=0.04, f=1500, q=1.5, vol=0.3)
    tone(mix, 3000, 4500, at=0.09, dur=0.15, vol=0.025)


def s_focus(mix, rng):
    # Passer d'une option a l'autre : un tic plus discret que le clic
    tone(mix, 1800, 1500, dur=0.025, vol=0.07)


def s_whistle(mix, rng):
    # Le joueur sifflote l'air de rien : trois notes qui montent puis redescendent, un peu de souffle
    for f, at, dur in [(784, 0.0, 0.16), (988, 0.2, 0.16), (880, 0.4, 0.38)]:
        tone(mix, f, at=at, a=0.03, hold=0.05, dur=dur, vol=0.11, vib=9, vib_rate=6)
    noise(mix, rng, a=0.05, hold=0.6, dur=0.2, kind="highpass", f=5000, vol=0.02)


def s_hr_hears(mix, rng):
    # La RH a entendu quelque chose : un petit « hm ? » fredonne qui monte
    tone(mix, 220, 330, kind="triangle", a=0.03, dur=0.25, vol=0.2, lp=900, vib=4, vib_rate=7)


def s_wheel_tick(mix, rng):
    # Un picot de la roue des recompenses passe sous l'aiguille : languette en plastique
    click(mix, rng, 0.0, 3000, 0.22)
    tone(mix, 2200, dur=0.015, vol=0.04)


def s_wheel_win(mix, rng):
    # Nouvelle tenue gagnee : carillon de quatre notes qui montent
    for i, f in enumerate([784, 988, 1175, 1568]):
        tone(mix, f, kind="triangle", at=i * 0.08, a=0.01, dur=0.45, vol=0.08)


def s_wheel_joke(mix, rng):
    # Case blague : « womp womp » doux, deux notes qui tombent
    tone(mix, 330, 311, kind="triangle", a=0.02, dur=0.22, vol=0.14, lp=900)
    tone(mix, 262, 233, kind="triangle", at=0.26, a=0.02, dur=0.45, vol=0.14, lp=900, vib=5, vib_rate=5)


def _rocket(mix, rng, at, vol=0.07):
    noise(mix, rng, at=at, dur=0.32, f=600, f2=2600, q=3, vol=vol)


def _pop(mix, rng, at, vol=0.28):
    tone(mix, 180, 60, at=at, dur=0.12, vol=vol)
    noise(mix, rng, at=at, dur=0.08, kind="lowpass", f=1200, vol=vol * 0.8)


def _crackle(mix, rng, at, n=14, span=0.6, vol=0.07):
    for _ in range(n):
        click(mix, rng, at + rng.uniform(0, span), rng.uniform(4000, 7500), vol)


def s_wheel_epic(mix, rng):
    # Tenue Epic gagnee : une fusee, un pop etouffe, des crepitements fins
    _rocket(mix, rng, 0.0)
    _pop(mix, rng, 0.34)
    _crackle(mix, rng, 0.42)


def s_wheel_legendary(mix, rng):
    # Tenue Legendary gagnee : ta-ta-ta-taaa feutre, puis trois bouquets
    for i, f in enumerate([523, 659, 784]):
        tone(mix, f, kind="triangle", at=i * 0.12, dur=0.1, vol=0.12)
    tone(mix, 1047, kind="triangle", at=0.36, hold=0.3, dur=0.5, vol=0.12)
    for t in [0.55, 0.8, 1.05]:
        _pop(mix, rng, t, 0.22)
        _crackle(mix, rng, t + 0.06, 10, 0.5)


def s_wheel_drumroll(mix, rng):
    # Roulement feutre de caisse claire pendant les 4 s de rotation, qui monte jusqu'a l'arret
    hits = 112
    for i in range(hits):
        noise(mix, rng, at=i * 0.035, dur=0.03, f=1800, q=1, vol=0.02 + 0.06 * i / hits)


SOUNDS = {
    "step": s_step,
    "search_drawer": s_search_drawer,
    "type_keys": s_type_keys,
    "busted": s_busted,
    "heartbeat": s_heartbeat,
    "key_grab": s_key_grab,
    "door_unlock": s_door_unlock,
    "lights_on": s_lights_on,
    "code_wrong": s_code_wrong,
    "code_right": s_code_right,
    "postit_peel": s_postit_peel,
    "quiz_bubble": s_quiz_bubble,
    "quiz_right": s_quiz_right,
    "quiz_wrong": s_quiz_wrong,
    "rush_step": s_rush_step,
    "success": s_success,
    "paper_unroll": s_paper_unroll,
    "stamp": s_stamp,
    "clock_in": s_clock_in,
    "click": s_click,
    "shredder": s_shredder,
    "coffee": s_coffee,
    "coffee_done": s_coffee_done,
    "focus": s_focus,
    "photo_snap": s_photo_snap,
    "whistle": s_whistle,
    "hr_hears": s_hr_hears,
    "wheel_tick": s_wheel_tick,
    "wheel_win": s_wheel_win,
    "wheel_joke": s_wheel_joke,
    "wheel_epic": s_wheel_epic,
    "wheel_legendary": s_wheel_legendary,
    "wheel_drumroll": s_wheel_drumroll,
}
for _key in DTMF:
    SOUNDS["keypad_" + _key] = dtmf(_key)


def write_wav(path, samples):
    # Limiteur doux, comme le compresseur de la planche
    data = b"".join(struct.pack("<h", int(math.tanh(s) * 32767)) for s in samples)
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(data)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, recipe in sorted(SOUNDS.items()):
        mix = Mix()
        # Une graine par nom : ajouter un son ne change pas les autres
        recipe(mix, random.Random(zlib.crc32(name.encode())))
        mix.add(0.0, [0.0] * int(0.02 * RATE))  # silence de fin pour ne rien couper
        write_wav(OUT / f"{name}.wav", mix.samples)
        print(f"{name}.wav  {len(mix.samples) / RATE:.2f} s")


if __name__ == "__main__":
    main()

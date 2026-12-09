"""Synthesize the original After Class score and cues without any samples.

44.1 kHz stereo. Pulse, triangle, and clocked-noise voices are inspired by
8-bit console sound chips. FFmpeg encodes the finished mix as Ogg Vorbis.
"""

from array import array
from functools import lru_cache
import math
from pathlib import Path
import random
import subprocess
import sys
from tempfile import TemporaryDirectory
import wave

ROOT = Path(__file__).resolve().parents[1]
RATE = 44_100
TABLE_SIZE = 1024


def pitch(midi):
    return 440 * 2 ** ((midi - 69) / 12)


@lru_cache(maxsize=None)
def waveform(shape, harmonics):
    duty = .25 if shape == "pulse" else .50
    result = []
    for i in range(TABLE_SIZE):
        phase = math.tau * i / TABLE_SIZE
        if shape == "triangle":
            value = sum((-1) ** (n // 2) * math.sin(n * phase) / (n * n)
                        for n in range(1, harmonics + 1, 2))
        else:
            value = sum(math.sin(math.pi * n * duty) * math.cos(n * phase) / n
                        for n in range(1, harmonics + 1))
        result.append(value)
    peak = max(map(abs, result))
    return tuple(value / peak for value in result)


class Mix:
    def __init__(self, seconds, seed):
        self.frames = round(seconds * RATE)
        self.data = array("f", [0]) * (self.frames * 2)
        self.rng = random.Random(seed)

    def voice(self, start, duration, freq, gain, shape="pulse", pan=0, end=None, decay=0):
        end = freq if end is None else end
        harmonics = max(1, min(15, int(15_000 / max(freq, end))))
        table = waveform(shape, harmonics) if shape != "noise" else None
        offset = round(start * RATE)
        count = min(round(duration * RATE), self.frames - offset)
        if count <= 0:
            return
        attack = min(220, .16 * count)
        release = min(1600, .35 * count)
        left, right = gain * math.sqrt((1 - pan) / 2), gain * math.sqrt((1 + pan) / 2)
        phase = 0.0
        value = 0.0
        for i in range(count):
            fraction = i / count
            hz = freq + (end - freq) * fraction
            if table is None:
                phase += hz / RATE
                if phase >= 1 or i == 0:
                    phase %= 1
                    value = self.rng.choice((-1, 1))
            else:
                value = table[int(phase) & (TABLE_SIZE - 1)]
                phase += hz * TABLE_SIZE / RATE
            envelope = min(1.0, i / attack, (count - 1 - i) / release) * (1 - decay * fraction)
            position = (offset + i) * 2
            self.data[position] += value * envelope * left
            self.data[position + 1] += value * envelope * right

    def note(self, start, duration, midi, level, **kwargs):
        self.voice(start, duration, pitch(midi), level, **kwargs)

    def write(self, name):
        # Preserve the relative mix and leave room for cues over the score.
        peak = max(map(abs, self.data))
        factor = 32767 * min(1.0, .82 / max(peak, .001))
        pcm = array("h", (round(value * factor) for value in self.data))
        if sys.byteorder != "little":
            pcm.byteswap()
        native = ROOT / "game" / "audio" / f"{name}.ogg"
        native.parent.mkdir(parents=True, exist_ok=True)
        with TemporaryDirectory() as tmp:
            wav = Path(tmp) / "mix.wav"
            with wave.open(str(wav), "wb") as stream:
                stream.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
                stream.writeframes(pcm.tobytes())
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis",
                            "-q:a", "5", "-fflags", "+bitexact", str(native)], check=True)
        print(f"{name:12s} {self.frames / RATE:5.2f}s {native.stat().st_size:7,d} bytes", flush=True)


# Eight-bar melodies, arranged for just a lead, arpeggio, bass and noise.
# Entries in each bar are eighth notes, with a value of 0 for a rest.
SCORES = {
    "hall": (108, ("C", "Am", "F", "G"), (
        (72, 0, 76, 79, 81, 79, 76, 0), (72, 74, 76, 0, 79, 76, 74, 0),
        (69, 72, 77, 76, 72, 0, 69, 72), (74, 0, 79, 77, 74, 71, 0, 0),
        (72, 76, 79, 0, 84, 83, 79, 76), (81, 0, 79, 76, 74, 76, 72, 0),
        (77, 76, 72, 69, 72, 0, 77, 76), (74, 79, 83, 81, 79, 74, 71, 0),
    )),
    "math": (144, ("Dm", "Bb", "Gm", "A"), (
        (74, 81, 77, 84, 81, 0, 77, 76), (74, 77, 82, 77, 74, 0, 72, 70),
        (79, 74, 82, 74, 79, 0, 77, 74), (76, 81, 85, 81, 79, 76, 73, 0),
        (74, 77, 81, 86, 84, 81, 77, 0), (82, 81, 77, 74, 70, 74, 77, 0),
        (79, 82, 86, 82, 79, 77, 74, 70), (73, 76, 81, 79, 76, 73, 69, 0),
    )),
    "music": (126, ("F", "C", "Dm", "Bb"), (
        (77, 0, 81, 79, 77, 72, 0, 74), (76, 79, 0, 84, 79, 0, 76, 72),
        (74, 77, 81, 0, 84, 81, 77, 0), (77, 0, 74, 72, 70, 0, 72, 74),
        (77, 81, 0, 84, 86, 84, 81, 77), (79, 0, 76, 79, 84, 83, 79, 0),
        (81, 77, 74, 0, 77, 81, 84, 81), (82, 0, 81, 77, 74, 72, 70, 0),
    )),
    "literature": (98, ("Am", "G", "F", "E"), (
        (69, 0, 76, 74, 72, 0, 76, 79), (74, 71, 0, 67, 74, 0, 79, 77),
        (76, 77, 72, 0, 69, 72, 0, 65), (68, 71, 76, 74, 71, 0, 68, 0),
        (69, 72, 76, 0, 81, 79, 76, 74), (71, 74, 79, 0, 74, 71, 67, 0),
        (69, 72, 77, 76, 72, 69, 65, 0), (68, 71, 76, 77, 76, 71, 68, 0),
    )),
    "science": (132, ("Gm", "Bb", "Dm", "F"), (
        (67, 74, 0, 79, 82, 79, 74, 70), (70, 77, 82, 0, 84, 82, 77, 74),
        (74, 77, 81, 77, 0, 81, 84, 86), (84, 81, 77, 81, 72, 0, 77, 0),
        (79, 82, 86, 0, 84, 82, 79, 74), (77, 0, 82, 84, 86, 84, 82, 77),
        (81, 77, 74, 81, 77, 74, 69, 0), (72, 77, 81, 79, 77, 72, 69, 0),
    )),
    "french": (116, ("F", "Am", "Bb", "C"), (
        (69, 72, 77, 0, 76, 77, 81, 0), (79, 76, 0, 72, 76, 0, 81, 79),
        (77, 74, 70, 0, 74, 77, 82, 0), (79, 76, 72, 0, 74, 76, 79, 0),
        (81, 84, 0, 81, 77, 76, 77, 0), (76, 79, 81, 0, 84, 81, 76, 0),
        (82, 81, 77, 74, 77, 74, 70, 0), (76, 77, 79, 0, 76, 72, 67, 0),
    )),
    "german": (138, ("C", "F", "G", "Am"), (
        (72, 72, 76, 79, 0, 76, 79, 84), (81, 81, 77, 72, 0, 77, 81, 84),
        (83, 79, 74, 74, 79, 0, 83, 86), (84, 81, 76, 0, 72, 76, 81, 0),
        (79, 76, 72, 76, 79, 81, 84, 0), (77, 81, 84, 81, 77, 0, 81, 77),
        (79, 83, 86, 83, 79, 74, 71, 0), (72, 76, 81, 76, 72, 0, 69, 0),
    )),
}
CHORDS = {
    "C": (48, 52, 55), "Am": (45, 48, 52), "F": (41, 45, 48), "G": (43, 47, 50),
    "Dm": (50, 53, 57), "Bb": (46, 50, 53), "Gm": (43, 46, 50),
    "A": (45, 49, 52), "E": (40, 44, 47),
}


def score(name, bpm, progression, melody):
    beat = 60 / bpm
    eighth = beat / 2
    swing = .11 if name in {"music", "french"} else 0
    relaxed = name in {"hall", "literature", "french"}
    mix = Mix(beat * 32, bpm)
    for bar, notes in enumerate(melody):
        chord = CHORDS[progression[bar % len(progression)]]
        for step, note in enumerate(notes):
            time = bar * 4 * beat + (step + (swing if step % 2 else 0)) * eighth
            if note:
                ring = 1.65 if step == 7 or not notes[step + 1] else .78
                mix.note(time, eighth * ring, note, .19, shape="triangle" if name in {"literature", "french"} else "pulse", pan=-.17, decay=.26)
                mix.note(time + eighth * .70, eighth * .52, note, .033, pan=.44, decay=.6)
            if not relaxed or step % 2 == 1:
                interval = (0, 2, 1, 2, 0, 1, 2, 1)[step]
                mix.note(time, eighth * .63, chord[interval] + 12, .10, shape="square", pan=.32, decay=.48)
            if step % 2 == 0:
                bass = chord[0] if step in (0, 4) else chord[2] - 12
                mix.note(time, beat * (.77 if relaxed else .60), bass, .24, shape="triangle")
            if not relaxed or step in (0, 2, 4, 6):
                mix.voice(time, .038, 9500, .052 if step % 2 else .033, "noise", pan=.20, decay=.8)
            if step in (0, 4):
                mix.voice(time, .086, 104, .16, "triangle", end=47, decay=.83)
            elif step in (2, 6):
                mix.voice(time, .074, 5500, .115 if not relaxed else .08, "noise", end=3800, decay=.82)
    mix.write(name)


def effects():
    # Offset, length, starting Hz, finishing Hz, gain and oscillator.
    cues = {
        "select": [(0, .09, 523, 523, .35, "pulse"), (.07, .13, 784, 784, .34, "triangle")],
        "door": [(0, .14, 392, 392, .39, "pulse"), (.12, .19, 587, 587, .38, "pulse"), (.12, .16, 294, 294, .26, "triangle")],
        "jump": [(0, .17, 288, 860, .49, "pulse"), (.01, .12, 144, 410, .20, "triangle")],
        "throw": [(0, .10, 680, 350, .29, "pulse"), (.012, .075, 8700, 3800, .23, "noise")],
        "hurt": [(0, .23, 239, 91, .39, "square"), (0, .16, 3870, 2200, .28, "noise")],
        "hit": [(0, .09, 208, 340, .36, "triangle"), (.008, .064, 7200, 5050, .24, "noise")],
        "checkpoint": [(0, .12, 494, 494, .34, "pulse"), (.10, .22, 659, 659, .35, "pulse"), (.10, .20, 330, 330, .22, "triangle")],
        "attack": [(0, .095, 294, 234, .30, "pulse"), (.075, .13, 221, 175, .38, "triangle")],
    }
    for name in ("clear", "final"):
        melody = (72, 76, 79, 84) if name == "clear" else (69, 72, 76, 81, 79, 84)
        cues[name] = [(i * .13, .15 if i < len(melody) - 1 else .36, pitch(note), pitch(note), .46, "pulse")
                      for i, note in enumerate(melody)]
        cues[name].extend([(0, .24, 131, 131, .30, "triangle"), (.26, .48, 196, 196, .28, "triangle")])
    cues["defeat"] = [(0, .24, 440, 220, .40, "triangle"), (.19, .32, 196, 74, .36, "square")]
    cues["return"] = [(0, .11, 330, 330, .32, "triangle"), (.10, .15, 495, 495, .36, "pulse"),
                      (.24, .20, 660, 660, .31, "triangle")]
    for seed, (name, notes) in enumerate(cues.items()):
        mix = Mix(max(start + length for start, length, *_ in notes) + .026, seed)
        for start, length, hz, end, gain, shape in notes:
            mix.voice(start, length, hz, gain, shape, end=end, decay=.40)
        mix.write(name)


if __name__ == "__main__":
    for title, arrangement in SCORES.items():
        score(title, *arrangement)
    effects()

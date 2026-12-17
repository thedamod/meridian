"""Rebuild the three original seamless loops with Python, NumPy and ffmpeg."""
from pathlib import Path
import subprocess
import numpy as np

RATE = 32000
BARS = 8
OUTPUT = Path(__file__).resolve().parents[1] / "assets/relay"
CHORDS = [
    [(38, 57, 60, 65), (34, 53, 57, 62), (41, 53, 60, 67), (36, 55, 62, 64)],
    [(38, 50, 57, 64), (33, 52, 55, 60), (34, 53, 60, 62), (31, 50, 57, 58)],
    [(41, 57, 60, 67), (36, 55, 60, 64), (38, 57, 62, 65), (34, 53, 60, 69)],
]


def render(zone, name, beat):
    length = round(BARS * 4 * beat * RATE)
    track = np.zeros((length, 2))
    rng = np.random.default_rng(zone)

    def note(midi, start, seconds, amp, pan, bell=False):
        t = np.arange(round(seconds * RATE)) / RATE
        phase = 2 * np.pi * (440 * 2 ** ((midi - 69) / 12)) * t
        if bell:
            signal = np.sin(phase) + .31 * np.sin(phase * 2.004) + .11 * np.sin(phase * 4.016)
            signal *= np.exp(-t * 1.55) * (1 - np.exp(-t * 130))
        else:
            signal = np.sin(phase) + .4 * np.sin(phase * 1.003) + .18 * np.sin(phase * 2)
            signal *= np.sin(np.pi * t / seconds) ** 1.8
        indices = (round(start * beat * RATE) + np.arange(len(t))) % length
        track[indices] += (signal * amp)[:, None] * np.sqrt([1 - pan, pan])

    for bar in range(BARS):
        chord = CHORDS[zone][bar % 4]
        for n, pitch in enumerate(chord):
            note(pitch, bar * 4 - 1 + .09 * n, 6.6 * beat, .115 if not n else .053, .25 + n * .16)
        pattern = [(0, 1), (1.5, 2), (2, 3), (3.5, 2)] if bar % 2 == 0 else [(0, 3), (2.5, 1)]
        for offset, part in pattern:
            note(chord[part] + (12 if bar < 4 or part == 1 else 0),
                 bar * 4 + offset, 5, rng.uniform(.072, .115), rng.uniform(.15, .85), True)
    for delay, gain in [(.37, .24), (.63, .18), (.85, .13), (1.38, .1)]:
        track += np.roll(track[:, ::-1], round(delay * RATE), axis=0) * gain
    stream = (track * (.58 / np.abs(track).max())).astype("<f4")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE),
                    "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    str(OUTPUT / (name + ".ogg"))], input=stream.tobytes(), check=True)


if __name__ == "__main__":
    for i, (name, beat) in enumerate([("water", .92), ("brass", .77), ("sky", 1.04)]):
        render(i, name, beat)

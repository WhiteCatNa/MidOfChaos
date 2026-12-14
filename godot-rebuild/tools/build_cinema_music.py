#!/usr/bin/env python3
"""Render the coastal cinema's original four miniature scores, without samples.

Run with Python 3.10+, numpy, scipy and ffmpeg. Writes WAVs only to --output.
Keep the .wav.import files when replacing a mix to preserve Godot resource IDs.
"""
import argparse
import math
import re
import subprocess
import wave
from pathlib import Path

import numpy as np
from scipy import signal

RATE = 32000
TAU = 2 * math.pi
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(pitch):
    if isinstance(pitch, int):
        return pitch
    return 12 * (int(pitch[-1]) + 1) + NOTE[pitch[0]] + pitch.count("#") - pitch.count("b")


def level(samples):
    proc = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", str(RATE),
         "-ac", "2", "-i", "pipe:0", "-af", "ebur128=peak=true", "-f", "null", "-"],
        input=samples.astype("<f4").tobytes(), stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE, check=True)
    summary = proc.stderr.decode().split("Summary:")[-1]
    return (float(re.search(r"I:\s*(-?[\d.]+) LUFS", summary).group(1)),
            float(re.search(r"Peak:\s*(-?[\d.]+) dBFS", summary).group(1)))


def filter_band(samples, lo, hi):
    sos = signal.butter(2, (lo, hi), btype="bandpass", fs=RATE, output="sos")
    return signal.sosfilt(sos, samples, axis=0)


# Tone partials, amplitude, decay in seconds. Different length silk strings,
# ceramic chimes and felted tines share one small wooden room.
PARTIALS = {
    "felt": ((1, 1, 1.42), (2.0006, .49, .92), (3.002, .14, .53),
             (4.006, .058, .33), (5.016, .038, .26), (7.04, .021, .09)),
    "wire": ((1, 1, .94), (2.001, .47, .42), (3.005, .35, .32),
             (4.011, .12, .21), (6.03, .09, .11), (8.06, .039, .094)),
    "silk": ((1, 1, .52), (2, .37, .27), (3, .14, .21), (4, .054, .12), (5.018, .04, .08)),
    "wood": ((1, 1, .22), (2.002, .085, .16), (3.87, .17, .085), (9.11, .035, .024)),
    "bowl": ((1, 1, .88), (2.002, .24, .46), (2.706, .092, .25),
             (4.27, .032, .18), (5.19, .021, .07)),
    "glass": ((1, 1, 1.24), (2.007, .13, .97), (3.006, .1, .58),
              (4.19, .037, .27), (6.23, .025, .15)),
    "bass": ((1, .94, 1.04), (2.001, .5, .54), (3.002, .19, .27), (4.003, .04, .12)),
}
# Fundamental and pipe harmonics of a reed, a breathy flute and quiet strings.
SUSTAIN = {"flute": (1, .23, .095, .025, .009), "reed": (.91, .10, .27, .035, .10),
           "viola": (.72, .5, .29, .13, .048, .035, .016)}


class Score:
    def __init__(self, name, seconds_per_beat, bars, beats, seed):
        self.name = name
        self.unit = seconds_per_beat
        self.beats = beats
        self.samples = round(RATE * seconds_per_beat * bars * beats)
        self.bus = np.zeros((self.samples, 2))
        self.send = np.zeros_like(self.bus)
        self.rng = np.random.default_rng(seed)

    def add(self, snd, start, pan, wet):
        angle = (min(1, max(-1, pan)) + 1.) * math.pi / 4.
        offset = round(start * RATE) % self.samples
        boundary = min(self.samples - offset, len(snd))
        for ch, amp in enumerate([math.cos(angle), math.sin(angle)]):
            for target, ratio in [(self.bus, 1.), (self.send, wet)]:
                target[offset:offset+boundary, ch] += amp * ratio * snd[:boundary]
                if len(snd) > boundary:
                    target[:len(snd)-boundary, ch] += amp * ratio * snd[boundary:]

    def note(self, instrument, beat, pitch, length, volume, pan=0., wet=.33):
        rng = self.rng
        pitch = midi(pitch)
        freq = 440 * 2**((pitch-69 + rng.normal(0, .018))/12)
        held = length * self.unit
        sustained = instrument in SUSTAIN
        release = {"glass": 1.5, "bowl": 1.25, "viola": .86, "felt": .74,
                   "bass": .28, "wood": .13}.get(instrument, .39)
        t = np.arange(round((held + release) * RATE)) / RATE
        snd = np.zeros_like(t)
        vel = volume * rng.uniform(.95, 1.05)
        if sustained:
            bow = instrument == "viola"
            attack = min(held * .35, .38 if bow else .095)
            rate = rng.uniform(4.2, 5.2)
            vib = np.sin(TAU * rate * t) * np.clip(t/.6, 0, 1) * (.16 if bow else .20)
            phase = TAU * freq * t + vib + .82*(1-np.exp(-12*t))
            for i, gain in enumerate(SUSTAIN[instrument], 1):
                snd += gain * np.sin(i * phase + rng.uniform(0, TAU))
                if bow:
                    snd += gain * .47 * np.sin(i * (phase - TAU*freq*.003*t) + 1.01)
            snd *= (1.-np.exp(-3.2*t/attack)) * (.94 + .06*np.cos(TAU*rate*t-.4))
            breath = filter_band(rng.normal(size=len(t)), 840 if bow else 1400, 4750)
            snd += breath * (.009 if bow else .026) * (1.-np.exp(-65*t))
            snd *= np.exp(-.36*t/(held+.04))
        else:
            strike = {"felt": .011, "wood": .003, "wire": .004, "glass": .008}.get(instrument, .006)
            bend = .085 if instrument == "wire" else .021
            phase = TAU * freq * (t - bend * .024 * np.exp(-t/.024))
            decay = np.clip((310/freq)**.27, .68, 1.37)
            for ratio, gain, tail in PARTIALS[instrument]:
                if ratio*freq > 12700:
                    continue
                theta = phase*ratio + rng.uniform(-.6, .6)
                value = np.sin(theta)
                if instrument in ("felt", "bowl") and ratio < 2.3:
                    value = .68*value + .32*np.sin(theta*1.00165+.22)
                snd += gain*value*np.exp(-t/(decay*tail))
            noise = filter_band(rng.normal(size=len(t)), 380, 3500)
            snd += noise * (.16 if instrument == "wood" else .051) * np.exp(-t/.028)
            snd *= 1.-np.exp(-3.2*t/strike)
        snd *= np.cos(.5*math.pi*np.clip((t-held)/release, 0., 1.))**2
        snd *= np.minimum(t/.001, 1.)
        self.add(snd * vel, beat*self.unit+rng.normal(0, .006), pan+rng.normal(0, .035), wet)

    def melody(self, instrument, bar, notes, gain, pan=.17, wet=.37):
        # Each token gives a pitch and duration. A "-" leaves a rest.
        cursor = 0.
        for token in notes.split():
            key, duration = token.split("/")
            span = float(duration)
            if key != "-":
                accent = 1. if cursor == 0. else .86 if span <= .5 else .94
                self.note(instrument, bar*self.beats+cursor, key, span*.92, gain*accent, pan, wet)
            cursor += span
        if not math.isclose(cursor, self.beats):
            raise ValueError((self.name, bar, cursor, notes))

    def hush(self, pos, length, amp, pan, low, high):
        t = np.arange(round(length*RATE))/RATE
        wavelet = filter_band(self.rng.normal(size=len(t)), low, high)
        self.add(amp*wavelet*np.sin(t/length*math.pi)**2, pos*self.unit, pan, .12)

    def bounce(self, destination):
        # Circular room response also keeps the decay of the last bars alive
        # through the first note. No silent frames at either end of the loop.
        mix = self.bus.copy()
        for ch in (0, 1):
            t = np.arange(round(2.35*RATE))/RATE
            ir = self.rng.normal(size=len(t))*np.exp(-3.46*t)*np.minimum(17*t, 1)
            ir[:round(.016*RATE)] = 0.
            ir = filter_band(ir, 160, 4900)
            ir *= .64/np.linalg.norm(ir)
            for ms, gain in [(23, .24), (41, .135), (78, .11), (91, .084)]:
                ir[round((ms+ch*3)*RATE/1000)] += gain
            room = signal.fftconvolve(ir, self.send[:, ch]*.76 + self.send[:, 1-ch]*.24)
            mix[:, ch] += room[:self.samples]
            mix[:len(room)-self.samples, ch] += room[self.samples:]
        preroll = RATE
        mix = filter_band(np.concatenate((mix[-preroll:],mix)), 39, 9400)[preroll:]
        # Put the seam in the decay, ahead of the accented downbeat and the
        # small timing offsets of the players, without changing bar lengths.
        mix = np.roll(np.tanh(mix*.64), round(RATE*.09), axis=0)
        lufs, peak = level(mix)
        gain = min(-24.6-lufs, -5.8-peak)
        mix *= 10**(gain/20)
        lufs, peak = level(mix)
        pcm = np.rint(mix*32767).astype("<i2")
        jump = np.max(np.abs((mix[0]-mix[-1])))
        q999 = np.quantile(np.abs(np.diff(mix,axis=0)), .999)
        assert -27.8 <= lufs <= -23.7 and peak <= -5.4
        assert jump < q999 and np.isfinite(mix).all()
        print(f"{self.name}  {self.samples/RATE:.1f}s  {lufs:.1f} LUFS  peak {peak:.1f} dBTP  "
              f"seam {jump:.5f}  normal p99.9 {q999:.5f}", flush=True)
        with wave.open(str(destination / (self.name+".wav")), "wb") as wav:
            wav.setnchannels(2)
            wav.setsampwidth(2)
            wav.setframerate(RATE)
            wav.writeframes(pcm.tobytes())


def spring():
    # The crossing. A lilting 3/4 piano phrase, answered across the river.
    s = Score("spring", 1., 12, 3, 1401)
    chords = [
        "D3 A3 E4 F#4", "B2 F#3 A3 D4", "G2 D3 B3 A4", "A2 E3 G3 D4",
        "D3 A3 E4 F#4", "C#3 A3 E4 B4", "B2 D3 A3 F#4", "G2 D3 A3 B3",
        "E3 G3 B3 F#4", "A2 E3 G3 C#4", "D3 A3 F#4 B4", "A2 E3 A3 D4"]
    phrases = [
        "-/1 A4/.5 B4/.5 E5/1", "D5/1.5 A4/.5 F#4/1", "G4/.5 B4/1 A4/.5 E5/1",
        "D5/2 -/1", "F#4/.5 A4/.5 B4/.5 E5/.5 F#5/1", "E5/1 C#5/.5 B4/1 -/.5",
        "A4/1 D5/1 F#4/1", "B4/1.5 A4/.5 -/1", "G4/1 B4/.5 D5/.5 F#5/1",
        "E5/1.5 C#5/.5 A4/1", "D5/1.5 B4/.5 A4/1", "E4/.5 F#4/.5 A4/1 -/1"]
    for i, chord in enumerate(chords):
        root, fifth, third, color = chord.split()
        down = i*3
        s.note("felt", down, root, 2.4, .235, -.23)
        s.note("felt", down+.53, fifth, 1.55, .155, -.26)
        s.note("felt", down+1.52, third, 1.1, .13, -.19)
        if i%4 != 3:
            s.note("silk", down+2.53, color, .62, .105, -.39)
        s.note("viola", down+.06, midi(root)+12, 2.4, .047, -.45)
        s.melody("flute" if i in (2,3,6,7) else "felt", i, phrases[i], .207 if i%4>1 else .27)
        if i in (0,4,8):
            s.note("glass", down+2.05, "A5" if i==0 else "E6", .95, .048, .53)
        s.hush(down, 2.8, .017, (-1)**i*.74, 120, 1440)
    return s


def summer():
    # The sluice. A dry bamboo pulse grows into a chain of answering bowls.
    s = Score("summer", .75, 12, 4, 1402)
    chords = [
        "A2 E3 G3 B3", "G2 D3 B3 E4", "F2 C3 A3 E4", "E2 B2 G3 D4",
        "A2 C3 G3 B3", "C3 G3 D4 E4", "F2 C3 A3 G4", "G2 D3 A3 B3",
        "C3 G3 E4 A4", "B2 G3 D4 A3", "F2 A3 C4 G4", "E2 B2 G3 D4"]
    phrases = [
        "-/1.5 E4/.5 A4/1 B4/1", "D5/.5 B4/.5 G4/1 -/2",
        "-/.5 A4/.5 C5/1 E5/.5 D5/.5 A4/1", "B4/1.5 G4/.5 E4/1 -/1",
        "-/1 E4/.5 A4/.5 C5/.5 B4/.5 G4/1", "E5/1.5 D5/.5 G4/1 -/1",
        "A4/1 G4/.5 C5/.5 E5/1 D5/1", "B4/1 G4/.5 A4/.5 B4/1 -/1",
        "E5/.5 D5/.5 C5/1 G4/.5 A4/1 -/.5", "D5/1.5 B4/1 G4/.5 E4/1",
        "A4/1 C5/.5 E5/.5 G5/1 E5/1", "D5/1 B4/.5 A4/.5 E4/1 -/1"]
    for i, chord in enumerate(chords):
        down = i*4
        notes = chord.split()
        s.note("bass", down, notes[0], 2.25, .24, -.12)
        s.note("wood", down+1.51, notes[1], .55, .17, -.43)
        if i>1:
            s.note("silk", down+2.05, notes[2], .89, .138, -.22)
            s.note("silk", down+3.51, notes[3], .55, .123, -.32)
        if i>=4:
            s.note("viola", down+.11, midi(notes[0])+12, 3.19, .065, .45)
        if i in (0, 1, 3, 6, 8, 9, 10):
            s.note("bowl", down+3.11, midi(notes[2])+24, .73, .046, -.58)
        if 5<=i<=10:
            s.note("bowl", down+1.57, midi(notes[1])+24, .72, .057, .41)
            s.hush(down+.85, 2.6, .021, -.73 if i%2 else .73, 320, 2100)
        s.melody("wire" if i<6 or i>9 else "flute", i, phrases[i], .228)
    return s


def autumn():
    # Home with the moon. Six quavers to a measure. A short refrain comes
    # back more slowly, as the family crosses the bridge.
    s = Score("autumn", 1/3, 18, 6, 1403)
    chords = [
        "G2 D3 B3", "D3 A3 E4", "E3 B3 D4", "C3 G3 E4",
        "G2 D3 A3", "D3 A3 G4", "G2 D3 B3", "A2 E3 C4",
        "E3 B3 G4", "C3 G3 E4", "A2 E3 G4", "D3 A3 F#4",
        "G2 D3 B3", "E3 B3 D4", "C3 G3 E4", "D3 A3 F#4",
        "G2 B3 D4", "D3 A3 G4"]
    phrases = [
        "B4/1 D5/1 E5/1 D5/2 B4/1", "A4/2 F#4/1 A4/2 -/1",
        "B4/1 G4/1 E4/1 G4/1 B4/1 D5/1", "E5/3 G5/1 E5/2",
        "D5/2 B4/1 A4/2 G4/1", "A4/2 F#4/1 D4/2 -/1",
        "G4/3 -/1 D5/1 E5/1", "C5/1 E5/2 A4/2 C5/1",
        "B4/2 G4/1 E4/2 G4/1", "G5/2 E5/1 D5/2 C5/1",
        "A4/1 C5/2 E5/2 G5/1", "F#5/2 E5/1 D5/2 -/1",
        "B4/1 D5/1 E5/1 D5/3", "B4/3 G4/2 E4/1",
        "G4/1 B4/1 D5/1 E5/3", "A4/2 B4/1 A4/2 F#4/1",
        "G4/3 B4/1 A4/1 G4/1", "D4/3 -/3"]
    for i, chord in enumerate(chords):
        down = i*6
        root, fifth, crest = chord.split()
        s.note("bass", down, root, 3, .22, -.08)
        s.note("silk", down+2.05, fifth, 1.9, .17, -.38)
        s.note("silk", down+3, crest, 2., .165, -.31)
        if i not in (6,11,17):
            s.note("silk", down+5.02, fifth, 1., .112, -.36)
        if 5<i<17:
            s.note("viola", down+.07, midi(root)+12, 4.95, .054, .42)
        if i<12:
            s.note("wood", down+.04, "D5", .27, .088, .43)
            s.note("wood", down+.16, "G5", .22, .062, .41)
            if i%3==2:
                s.note("wood", down+4, "D5", .39, .059, .38)
        if i in (3,9,15):
            s.note("bowl", down+1., "E6", 1.55, .034, -.53)
        s.melody("wire" if i<6 else "reed" if i<12 else "flute", i,
                 phrases[i], .237 if i<6 else .181, pan=.12)
    return s


def winter():
    # Net shadows. A bass reed stalks a celesta, then curls up on the rug.
    s = Score("winter", 5/6, 12, 4, 1404)
    chords = [
        "Bb2 F3 A3 D4", "D3 F3 A3 C4", "Eb3 G3 Bb3 D4", "F2 C3 Bb3 A3",
        "G2 D3 Bb3 F4", "C3 Eb3 G3 Bb3", "F2 C3 A3 Eb4", "Bb2 F3 A3 D4",
        "Eb3 G3 Bb3 D4", "D3 A3 Bb3 F4", "C3 G3 Bb3 F4", "F2 C3 A3 Bb3"]
    phrases = [
        "-/1 F5/.5 Bb5/.5 A5/1 D5/1", "C5/.5 D5/.5 F5/1 -/2",
        "G4/1 Bb4/.5 D5/.5 F5/1 G5/1", "A5/.5 G5/.5 F5/1 C5/1 -/1",
        "-/1 D5/.5 G5/.5 F5/.5 D5/1 -/.5", "C5/1.5 G4/.5 Bb4/1 Eb5/1",
        "D5/.5 C5/.5 A4/1 F4/.5 A4/.5 C5/1", "D5/1 F5/.5 Bb5/1 -/1.5",
        "G5/1 F5/1 D5/.5 Bb4/1 -/.5", "A4/.5 D5/.5 F5/1 D5/2",
        "C5/1 G4/.5 Bb4/.5 D5/1 C5/1", "Bb4/2.5 -/1.5"]
    for i, chord in enumerate(chords):
        down = i*4
        root, mid, top, color = chord.split()
        s.note("felt", down, root, 2.1, .216, -.25)
        s.note("felt", down+.51, mid, 1.8, .132, -.35)
        s.note("felt", down+1.03, top, 1.8, .142, -.27)
        s.note("felt", down+2.56, color, 1.52, .125, -.11)
        s.note("viola", down-.03, midi(root)+12, 3., .052, .28)
        if i in (1,3,4,5,7):
            s.note("reed", down+2.8, mid, .52, .129, -.19)
            s.note("wood", down+3.34, top, .7, .152, -.38)
        if i in (0,2,7,9):
            s.note("glass", down+.81, midi(mid)+36, .65, .028, -.52)
        s.melody("glass" if i<4 or i==7 else "silk" if i<7 else "felt",
                 i, phrases[i], .138 if i<4 or i==7 else .216, pan=.21, wet=.47)
        s.hush(down, 3.1, .012, .68, 76, 770)
    return s


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for movement in (spring, summer, autumn, winter):
        movement().bounce(args.output)


if __name__ == "__main__":
    main()

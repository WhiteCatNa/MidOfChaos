#!/usr/bin/env python3
"""Synthesize the coastal herd's short responses with no sampled material.

python3 build_herd_sounds.py --output <directory>
Requires Python 3.10+, numpy and scipy. Preserve .wav.import files on rerender.
"""
import argparse
import math
from pathlib import Path
import wave

import numpy as np
from scipy import signal

RATE = 32000
TAU = math.tau


def time(length):
    return np.arange(round(RATE * length)) / RATE


def arc(t, start, center, end):
    """Smooth pitch curve, with no discontinuities between syllables."""
    u = t / t[-1]
    return (1-u)**2 * start + 2*u*(1-u) * center + u**2 * end


def ramp(t, fade_in, fade_out):
    rise = np.minimum(t / fade_in, 1.)
    fall = np.minimum((t[-1] - t) / fade_out, 1.)
    return (np.sin(math.pi*.5*rise) * np.sin(math.pi*.5*fall)) ** 2


def peak(x):
    return np.max(np.abs(x), initial=1.e-12)


def sine(t, freq):
    return np.sin(TAU * freq * t)


class Call:
    def __init__(self, length, seed):
        self.rng = np.random.default_rng(seed)
        self.buffer = np.zeros(round(RATE*length))

    def add(self, start, x):
        i = round(start * RATE)
        assert i + len(x) <= len(self.buffer)
        self.buffer[i:i+len(x)] += x

    def wind(self, t, low, high):
        noise = self.rng.standard_normal(len(t))
        bandpass = signal.butter(2, [low, high], btype="bandpass", fs=RATE, output="sos")
        y = signal.sosfilt(bandpass, noise)
        return y / peak(y)

    def rustle(self, start, length, gain, low, high, pulses=0):
        t = time(length)
        y = self.wind(t, low, high) * ramp(t, .22*length, .65*length)
        if pulses:
            y *= .7 + .3*sine(t, pulses)
        self.add(start, y*gain)

    def tap(self, start, freq, length, gain, dry=0.):
        t = time(length)
        f = np.cumsum(arc(t, freq*1.08, freq, freq)) * TAU / RATE
        y = np.sin(f)+.31*np.sin(f*2.11)+.11*np.sin(f*3.04)
        if dry:
            y += self.wind(t,650,5500)*dry
        self.add(start, y*ramp(t, .003, .25*length)*np.exp(-t*4.4/length)*gain)

    def sing(self, start, length, pitch, resonance, gain, *,
             flutter=0., speed=6., breath=.16, tremolo=.05, attack=.1, soften=.41):
        t = time(length)
        f = arc(t, *pitch)
        # Low-frequency irregularity and pitch flutter come before the
        # formants, which remain fixed as the fundamental moves.
        f *= 1. + flutter*sine(t, speed) + .011*sine(t, speed*.38) + .004*sine(t,39)
        phi = TAU/RATE * np.cumsum(f)
        y = np.zeros(len(t))
        for h in range(1, min(28, int(8900/f.max()))+1):
            weight = .40 / h**1.5
            for center, width, amount in resonance:
                weight += amount*np.exp(-.5*((h*f-center)/width)**2) / h**.45
            y += weight*np.sin(phi*h+.43*h)
        y /= peak(y)
        y *= 1. + tremolo*sine(t, speed+.36)
        y += self.wind(t, 450, 3800)*breath
        y *= ramp(t, attack*length, soften*length)
        self.add(start, gain*y)

    def reed(self, start, length, pitch, gain, formants, *, wobble=.5, hiss=.44,
             rough=.055, pulses=6., attack=.20, soften=.35):
        """Quiet voiced breath through a moving pair of broad resonances."""
        t = time(length)
        u = t/t[-1]
        drift = self.wind(t, 5., 26.)
        f = arc(t,*pitch)
        f *= 1.+rough*(.97*sine(t,pulses)+.26*sine(t,2.13*pulses)+.82*drift)
        p = np.cumsum(f)/RATE
        # Asymmetric glottal pulses with a soft, noisy release. The noise
        # gets the same moving filter as the harmonic source.
        g = np.mod(p,1.)
        body = np.where(g < .44, np.sin(g*math.pi/.44)**2, 0.)
        source = np.diff(body,prepend=0.)*RATE/(f*5.)
        source += .22*np.sin(TAU*.5*p)*drift + .12*np.sin(TAU*.51*p)
        source *= 1. + .23*self.wind(t, 14., 95.)
        source += hiss*self.wind(t, 140., 4700.)
        opening = np.sqrt(np.sin(np.pi*u).clip(0))
        y = np.zeros(len(t))
        for f0, f1, bandwidth, amp in formants:
            def tube(center):
                b, a=signal.iirpeak(center,center/bandwidth,fs=RATE)
                return signal.lfilter(b,a,source)
            y += amp*((1.-opening)*tube(f0) + opening*tube(f1))
        y += .11*source
        y /= peak(y)
        y *= 1.+wobble*(.41*sine(t,pulses+.21)+.18*sine(t,1.69*pulses)+.21*drift)
        y = np.tanh(1.41*y)/1.2
        y *= ramp(t, attack*length, soften*length)
        self.add(start, gain*y)

    def mix(self, level=-19.5):
        # Very short dark reflections, cut off well before the next response.
        dry = np.pad(self.buffer,(0,round(.077*RATE)))
        tap = signal.sosfilt(signal.butter(1, 3300, 'lowpass', fs=RATE, output="sos"), dry)
        y = dry.copy()
        for dt, db in [(.0132,-20),(.0195,-21),(.0349,-22.5),(.0489,-27),(.074,-30)]:
            i = round(dt*RATE)
            y[i:] += tap[:-i]*10**(db/20)
        y = signal.sosfilt(signal.butter(2, 88, 'highpass', fs=RATE, output="sos"), y)
        y = signal.sosfilt(signal.butter(2, 7600, 'lowpass', fs=RATE, output="sos"), y)
        t = np.arange(len(y))/RATE
        y *= ramp(t,.005,.025)
        y *= min(10**(level/20)/np.sqrt(np.mean(y*y)), .66/peak(y))
        assert np.isfinite(y).all() and .15 < peak(y) < .67
        return np.round(y * 32767).astype("<i2")


def chicken(brown):
    c = Call(.56, 12 if brown else 7)
    notes = [(.005,.12,(369,630,202)),(.165,.10,(351,490,208)),(.283,.20,(281,540,224))] if brown else [
        (.008,.135,(502,782,294)),(.201,.237,(535,777,274))]
    for i,(dt,length,pitch) in enumerate(notes):
        c.reed(dt,length,pitch, .8 if i==0 else .58,
               [(652,919,324,.98),(1393,1444,421,.58),(1680,2080,340,.48)],
               hiss=.48,attack=.11,soften=.39,rough=.042,pulses=18.)
        c.rustle(dt+.024,.083,.113,1320,3900)
    c.rustle(.028,.456,.089,310,1980,28)
    return c


def duck():
    c = Call(.635, 92)
    for start,length,level in [(.02,.286,.95), (.348,.17,.5)]:
        c.reed(start,length,(282,406,179),level,
               [(495,739,210,.37),(1095,1220,241,1.46),(1820,2040,295,1.3),(2381,2621,491,1.14)],
               attack=.106,soften=.52,hiss=.52,rough=.022,pulses=17.,wobble=.18)
    c.rustle(.153,.317,.13,710,3300,14)
    return c


def cow():
    c = Call(1.175,43)
    c.reed(.063,.977,(133,209,116),.94,
           [(173,274,88,1.58),(359,645,166,.83),(1080,1190,320,.35)],
           attack=.27,soften=.48,rough=.014,pulses=5.21,hiss=.35,wobble=.24)
    c.rustle(.75,.318,.11,350,1150,12)
    # A little brass bell, two inharmonic partials.
    c.tap(.007,1225,.515,.048)
    c.tap(.012,1758,.235,.029)
    c.tap(.033,742,.336,.068)
    return c


def baa(goat):
    c = Call(.92,54 if goat else 99)
    if goat:
        c.reed(.042,.63,(257,417,191),.98,
               [(546,780,270,.84),(903,1431,275,1.3),(1881,2480,440,1.17)],
               attack=.13,soften=.28,rough=.062,pulses=10.83,hiss=.56,wobble=.86)
    else:
        c.reed(.08,.734,(174,276,138),.93,
               [(362,543,196,1.1),(677,922,275,1.26),(1560,2117,502,1.52)],
               attack=.18,soften=.42,rough=.052,pulses=6.39,hiss=.48,wobble=.65)
    c.rustle(.005,.158,.119,251,1460,22)
    c.rustle(.54,.29,.116,321,2200,13)
    return c


def pig():
    c = Call(.74,70)
    for dt,dur,level in [(.011,.158,.54),(.217,.096,.37)]:
        c.rustle(dt,dur,.45,718,2766,27)
        c.rustle(dt+.017,dur,.31,215,872,34)
        c.tap(dt+.017,285,.058,.1,.86)
    c.reed(.318,.271,(142,314,162),.72,
           [(370,617,137,.9),(725,880,281,.81),(1352,1532,350,.58)],
           attack=.18,soften=.44,hiss=.91,rough=.032,pulses=13.,wobble=.24)
    c.rustle(.394,.24,.21,622,1934,9)
    return c


def rabbit():
    # Two close little chews in the straw, then a padded back foot.
    c = Call(.56, 71)
    for dt in [.011, .126, .273]:
        c.rustle(dt, .087,.38,1500,5660,49)
        c.tap(dt+.014,800,.054,.14,.37)
        c.tap(dt+.03,525,.070,.15,.47)
        c.rustle(dt+.028,.085,.28,700,2460,52)
    c.tap(.35,202,.16,.44,.32)
    c.rustle(.342,.15,.34,360,1960,21)
    return c


def void_hen():
    # A darker hen answered by two glassy, rapidly decaying overtones.
    c = Call(.67, 21)
    c.reed(.006,.143,(310,544,221),.49,[(500,699,240,.85),(842,1373,275,1)],hiss=.48)
    c.reed(.172,.309,(315,623,343),.56,[(610,645,280,.7),(1100,1282,280,1)],hiss=.35)
    c.rustle(.028,.398,.07,310,1457,17)
    c.tap(.103,783.99,.34,.085)
    c.tap(.241,1174.66,.376,.082)
    return c


def dinosaur():
    # Small rounded hoots, in the same register as a clay flute.
    c = Call(.88,13)
    c.sing(.011,.255,(266,474,396),[(556,204,.56),(943,170,.10)],.66,
           attack=.18,soften=.25,flutter=.026,breath=.32)
    c.sing(.275,.518,(426,883,309),[(619,301,.62),(1230,263,.13)],.81,
           attack=.22,soften=.48,flutter=.025,breath=.39)
    c.rustle(.035,.462,.113,610,2640,6)
    return c


def gate(opening):
    c = Call(.74,83 if opening else 35)
    catch = .006 if opening else .393
    c.tap(catch,375,.137,.47,.84)
    c.tap(catch+.009,1470,.16,.15,.26)
    c.tap(catch+.102,237,.21,.44,.94)
    at=.137 if opening else .005
    c.rustle(at,.424,.31,276,1640,21)
    for i in range(16):
        stage=i if opening else 15-i
        c.tap(at+.012*i+.00079*i*i,293.+6.*stage,.072,.049+.021*math.sin(stage*.7),.86)
    c.rustle(at,.344,.185,340,2185,34)
    c.tap(.534 if opening else .348,174,.18,.24 if opening else .52,.4)
    return c


def incubator():
    c = Call(.71,9)
    c.tap(.012,264,.16,.59,.47)
    c.rustle(.026,.2,.32,760,4100,32)
    c.tap(.135,403,.17,.41,.42)
    c.tap(.237,1046.5,.38,.22)
    c.tap(.248,1567.98,.25,.12)
    return c


def shutter():
    # Two curtains and a much quieter advancing wheel, no electronic beep.
    c = Call(.44,36)
    c.rustle(.004,.04,.42,1250,6480)
    c.tap(.009,547,.059,.5,1.48)
    c.tap(.013,1702,.059,.12,.79)
    c.rustle(.036,.079,.23,624,3700,53)
    c.tap(.062,382,.066,.44,1.23)
    c.tap(.066,1290,.052,.18,1.16)
    c.tap(.083,271,.095,.20,.33)
    for i in range(5):
        c.tap(.133+.012*i+.0016*i*i,940-49*i,.041,.072-.008*i,1.4)
    c.rustle(.115,.159,.163,313,2791,46)
    c.tap(.231,356,.098,.096,1.06)
    return c


def render(destination):
    destination.mkdir(parents=True, exist_ok=True)
    clips = {"hen":chicken(False),"duck":duck(),"cow":cow(),"goat":baa(True),
             "brown":chicken(True),"void":void_hen(),"rabbit":rabbit(),"sheep":baa(False),
             "pig":pig(),"dino":dinosaur(),"open":gate(True),"close":gate(False),"warm":incubator(),
             "shutter":shutter()}
    for name, clip in clips.items():
        level = -22 if name=="shutter" else -21 if name in ("hen","duck","void","dino") else -19
        pcm = clip.mix(level)
        assert pcm[0]==0 and pcm[-1]==0
        with wave.open(str(destination/f"herd_{name}.wav"),"wb") as stream:
            stream.setnchannels(1)
            stream.setsampwidth(2)
            stream.setframerate(RATE)
            stream.writeframes(pcm.tobytes())
        y = pcm.astype(float)/32768
        db = 20*math.log10(np.sqrt(np.mean(y*y)))
        print(f"{name:8s} {len(y)/RATE:.3f}s RMS {db:5.1f} dBFS  peak {20*math.log10(peak(y)):5.1f} dBFS")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    render(parser.parse_args().output)

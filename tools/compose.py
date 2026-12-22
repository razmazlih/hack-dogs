"""Generate the original Remote score and Foley. Requires NumPy, SciPy and ffmpeg."""
from pathlib import Path
from subprocess import run

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 32000
TAU = 2 * np.pi
OUT = Path(__file__).resolve().parent.parent / "audio"
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(31042)


def save(name, samples, level=.77):
    samples = np.array(samples, dtype=np.float64)
    samples *= level / max(1e-6, np.max(abs(samples)))
    r = np.linspace(0, 1, 128)
    for side in [samples, samples[::-1]]:
        side[:128] *= r if samples.ndim == 1 else r[:, None]
    channels = 1 if samples.ndim == 1 else samples.shape[1]
    run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "f32le",
         "-ac", str(channels), "-ar", str(RATE), "-i", "pipe:0", "-c:a",
         "libvorbis", "-q:a", "5", str(OUT / (name + ".ogg"))],
        input=samples.astype('<f4').tobytes(), check=True)


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def noise(t, low, high):
    signal = sosfilt(butter(3, (low, high), btype="bandpass", fs=RATE, output="sos"),
                     rng.normal(size=t.shape))
    return signal / np.std(signal)


def sine(x):
    return np.sin(TAU * x)


def freq(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def add(track, voice, when, volume, pan=0):
    start = int(when * RATE) % len(track)
    for i, gain in enumerate([1-pan, 1+pan]):
        v = voice * (volume * np.sqrt(gain))
        n = min(len(v), len(track)-start)
        track[start:start+n, i] += v[:n]
        track[:len(v)-n, i] += v[n:]


def note(midi, length, kind):
    t = time(length)
    phase = freq(midi) * t
    if kind == 'pad':
        sound = sine(phase*.997) + .63*sine(phase*1.002) + .17*sine(phase*2)
        env = np.sin(np.pi*t/length)**1.65
    elif kind == 'bass':
        sound = sine(phase) + .23*sine(phase*2) + .095*sine(phase*3)
        env = (1-np.exp(-155*t))*np.exp(-t*1.55)
    elif kind == 'voice':
        f = freq(midi)
        phase += .057*sine(5.8*t)*np.minimum(1, t*4) - .45*(1-np.exp(-40*t))
        sound = sum(sine(phase*h) * (.62/h + .31*np.exp(-((h*f-790)/210)**2)
                       + .128*np.exp(-((h*f-1230)/255)**2)) for h in range(1,10))
        sound += .019*noise(t,600,2200)
        env = np.minimum(1, t*8) * np.sqrt(np.maximum(0, 1-(t/length)**4))
    else:
        sound = sine(phase+.107*sine(2*phase)*np.exp(-9*t))+.19*sine(phase*1.995)
        env = np.exp(-4*t)*(1-np.exp(-180*t))
    return sound*env*np.clip((length-t)*15,0,1)


def compose(name, bpm, bars, intensity=0):
    beat = 60/bpm
    track = np.zeros((round(bars*beat*4*RATE), 2))
    progression = [(45,52,59,60,64),(41,53,57,60,64),
                   (48,55,59,62,64),(43,50,57,59,62),
                   (45,52,59,60,67),(41,53,57,60,64),
                   (38,53,57,60,65),(40,52,56,59,64)]
    if intensity == 1:
        progression = [progression[i] for i in (0,0,1,7,0,0,6,7)]
    for i in range(bars):
        chord = progression[i%8]
        root = i*beat*4
        for n, key in enumerate(chord[1:]):
            add(track, note(key, beat*5.9, 'pad'), root-beat*.9, .066, (.35 if n%2 else -.45))
        seq = [2,4,3,4,1,4,3,2]
        if i%3 == 1:
            seq = [4,3,2,1,3,2,4,3]
        for j in range(8):
            when = root+beat*(j*.5+(j%2)*.025)
            if rng.random() < (.69 if not intensity else .98):
                lead = chord[seq[j]] + (12 if (i%8>3 or intensity) else 0)
                add(track,note(lead,.83,'bell'),when,(.095 if j%2==0 else .045),rng.uniform(-.6,.6))
            if j in ([0,3,5] if not intensity else [0,1,3,4,5,7]):
                add(track,note(chord[0]-12,beat*(.76 if j==0 else .51),'bass'),when,.285)
        if name=='singer':
            for j, interval in enumerate([4,3,2]):
                if i==3 and j>0:
                    continue
                key = chord[interval] + (12 if j==0 and i%2==0 else 0)
                add(track,note(key,beat*(1.38 if j!=1 else .77),'voice'),
                    root+[0,1.52,2.51][j]*beat,.33)
        if name == "score" and i%8==7:
            continue
        for j in range(16):
            when = root+beat*j*.25
            if j in ((0,4,8,12,14) if intensity==1 else ((0,4,8,12) if intensity==2 else (0,6,10))):
                t = time(.369)
                add(track,sine(50*t+2.8*(1.-np.exp(-47*t)))*np.exp(-12*t),when,.445)
            if j in (4,12):
                t = time(.208)
                add(track,(.43*noise(t,960,8100)+sine(184*t))*np.exp(-21*t),when,.087)
            if j%4==2 or (intensity and rng.random()<.51):
                t = time(.107)
                add(track,noise(t,5200,13200)*np.exp(-44*t),when,.042 if j%2==0 else .019,.3)
    wet = .186*np.roll(track[:,::-1],round(beat*.75*RATE),axis=0)
    for i in range(10):
        wet += .018*np.roll(track,round((.065+i*.0127)*RATE),axis=0)
    save(name,np.tanh((track+wet)*1.05))


def sounds():
    t = time(21.)
    surf = (.125+.09*sine(t/7)**2)*noise(t,68,475)
    shore = [surf+(.047+.044*sine(t/7+.06*index))*noise(t,430,4950) for index in (0,1)]
    waves = np.stack(shore,axis=1)
    for j in [1.1,1.73,7.22,12.11,12.74,13.2,18.86]:
        k = time(.41)
        call = np.sin(k*np.pi/.41)**1.8 * sine(k*1070+92*np.sin(k*5.1)+.31*sine(k*24))
        add(waves,call,j,.04,rng.uniform(-.77,.77))
    save("waves",waves)
    t = time(12.)
    bed = noise(t,49,268)*.17+noise(t,252,875)*.045
    for _ in range(51):
        f = rng.integers(129,244)
        bed += .016*(sine(f*t+.8*sine(t*1.1))+sine(2*f*t+1.1*sine(.9*t)))*np.maximum(0,sine(t*rng.uniform(.45,1.8)+rng.random()))
    save("crowd",bed)
    t = time(2)
    save("motor",(sine(t*57)+.33*sine(t*114)+.64*sine(t*28.5)+.31*noise(t,70,610))*(1+.18*sine(t*7)))
    save("rotor",(.28*noise(t,128,1270)+sine(154*t)+.37*sine(t*311))*(.63+.23*sine(23*t)))
    save("siren",sine(705*t+45*sine(t*1.5))+.13*sine(1410*t+90*sine(t*1.5)))
    t = time(.25)
    for n in range(4):
        save('sole'+str(n),(noise(t,54,213)*.77+.285*noise(t,341,2640))*np.exp(-t*(22+n)))
    t = time(.47)
    save("toggle",sine(320*t+117*t*t)*np.exp(-12*t)+.68*sine(t*1374)*np.exp(-23*t))
    save("blip",.31*sine(844*t)*np.exp(-30*t)+sine(1451*t)*np.exp(-56*t))
    save("link",sine(782*t)*np.exp(-12*t)+sine(1173*t)*np.exp(-15*t))
    save("alert",(sine(410*t)+sine(503*t))*.72*np.clip((.39-t)*16,0,1))
    t=time(.79)
    save("scan",(.36*noise(t,440,1450)+sine(210*t+1972*t*t))*np.exp(-7*t))
    save("power",(noise(t,43,790)+sine(t*154-78*t*t))*np.exp(-t*4.82))
    save("ring",np.maximum(0,sine(t*5))*(sine(t*1320)+sine(t*1068))*np.exp(-1.61*t))


def rain():
    # Seed it independently so revising the score never changes the raindrops.
    local = np.random.default_rng(55501)
    t = time(15.)
    shower = np.empty((t.size, 2))
    for c in range(2):
        wet = sosfilt(butter(2, (120, 6150), btype="bandpass", fs=RATE, output="sos"),
                      local.normal(size=t.shape))
        shower[:,c] = wet * (.031 + .004*sine(t/5+c*.1)) + .004*local.normal(size=t.shape)
    for _ in range(1587):
        splash = time(.086)
        pitch = local.uniform(370,1700)
        sound = (sine(splash*pitch + splash**2*pitch*9) * .6 + local.normal(size=splash.shape))
        sound *= np.exp(-splash*local.uniform(94,353))
        add(shower,sound,local.uniform(0,14.88),local.uniform(.012,.094),local.uniform(-.9,.9))
    save('rain',shower)


def terrain():
    # Separate random stream keeps the recorded foley stable across score edits.
    local = np.random.default_rng(4752)
    t = time(.49)
    grit = local.normal(size=t.shape)
    def layer(low, high):
        band = butter(3, (low, high), btype="bandpass", fs=RATE, output="sos")
        wave = sosfilt(band, grit)
        return wave / np.std(wave)

    # Sand compresses under the heel and scrapes a second time on toe-off.
    pressure = np.exp(-t*19.) + .36*np.exp(-((t-.143)/.041)**2)
    grains = np.maximum(.04, 1 + .62*layer(24, 146))
    save("gravel", (layer(200, 963)*.68 + layer(760,6100)*.52)*grains*pressure)
    # A hollow timber impact with a short, more distant echo beneath the boards.
    plank = sum(sine(t*hz) * np.exp(-t*rate)*a for hz,rate,a in
                [(99., 16., .42), (157., 24., .54), (343., 34., .35), (563., 42., .19)])
    plank += layer(140,3940)*np.exp(-t*66.)*.59
    save("plank", plank + .13*np.roll(plank, int(RATE*.057)))
    # Small upward glissandi catch the individual drops as the shoe breaks the film.
    spray = (layer(134,563)*.73 + layer(450,4900)*.48)*np.exp(-t*16.)
    for _ in range(52):
        bubble = np.maximum(0.,t-local.exponential(.043))
        hz = local.uniform(390,2640)
        spray += sine(hz*(bubble+6*bubble**2))*np.exp(-bubble*local.uniform(55,157))*.104
    save("splash", spray)


def harbour_show():
    """Synthesize a low impact with a diffuse, decaying tail over the bay."""
    local = np.random.default_rng(710553)
    t = time(2.67)
    def band(low, high):
        raw = local.normal(0., 1., t.shape)
        filtered=sosfilt(butter(3, (low, high), btype="bandpass", fs=RATE, output="sos"), raw)
        return filtered / (np.std(filtered)+1e-7)
    thud = (.34*band(39, 128)+.25*sine(51*t + .08*(1.-np.exp(-31*t)))) * np.exp(-t*5.1)
    snap = (.32*band(510, 3400) + .36*band(147, 688)) * np.exp(-t*19)
    tail = band(170, 1800)*.065*np.exp(-t*2.19)
    sound = thud + snap + tail
    for delay, weight in [(.149,.16),(.235,.134),(.426,.095),(.818,.063)]:
        sound += np.roll(thud+snap, round(delay*RATE))*weight
    save("harbour_show", sound, .91)


def cab_doors():
    """Layer a sprung latch click over a damping door panel and body cavity."""
    local = np.random.default_rng(71521)
    t = time(.91)
    def hit(start, tone, decay, band):
        x = np.maximum(0., t - start)
        metal = local.normal(0., 1., t.shape)
        metal = sosfilt(butter(3, band, btype="bandpass", fs=RATE, output="sos"), metal)
        panel = sine(x*tone+.09*(1.-np.exp(-x*96))) + .31*sine(x*1.916*tone)
        return (x>0.) * np.exp(-x*decay) * (metal*1.18+panel*.44)
    spring = hit(.012, 889, 66, [2600, 7700])*.64 + hit(.043, 297, 46, [530, 4850])
    release = spring + hit(.084, 123, 21, [95, 940])*.82
    slam = hit(.012, 63, 17, [58, 438])*1.5 + hit(.031, 138, 31, [75, 2460])*.93
    slam += hit(.073, 326, 42, [290, 4400])*.53 + hit(.152, 74, 26, [55, 630])*.31
    for name, source in (("unlatch", release), ("latch", slam)):
        room = np.zeros_like(source)
        for delay, volume in [(.053, .16), (.097, .093), (.167, .044)]:
            room += np.roll(source, int(delay*RATE))*volume
        save(name, source+room, .86)


if __name__ == "__main__":
    cab_doors()
    harbour_show()
    terrain()
    rain()
    sounds()
    compose('score',96,16)
    compose('singer',96,8)
    compose('escape',139,8,1)
    compose('party',120,8,2)

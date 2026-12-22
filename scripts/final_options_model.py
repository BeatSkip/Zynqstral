"""Coverage and Zynq load for the final options in docs/research-large-room-voice-capture.md. Needs numpy."""
import numpy as np
L, W, H, V = 12.5, 7.2, 2.6, 12.5*7.2*2.6
X, Y = np.meshgrid(np.linspace(.4, L-.4, 120), np.linspace(.4, W-.4, 70))
SAT = {2: [(.17, .5), (.83, .5)], 3: [(.12, .3), (.12, .8), (.88, .5)],
       4: [(.14, .25), (.14, .75), (.86, .25), (.86, .75)]}
def drr(T, x, y, z, di):          # 3 dB flush-boundary gain, talker mouth at 1.3 m
    return 20*np.log10(.057*np.sqrt(V/T)/np.sqrt((X-x)**2+(Y-y)**2+(z-1.3)**2)) + 3 + di
def cover(T, main, sats):         # main = (x, y, z, directivity dB); satellites: 3 dB, 0.7 m high
    q = [drr(T, *main)] if main else []
    q += [drr(T, a*L, b*W, .7, 3.) for a, b in SAT.get(sats, [])]
    return 100*np.mean(np.max(q, 0) > 0)
C = lambda di: (L/2, W/2, H, di)
opts = {'A  10 ceiling + 2 sat': (C(8.7), 2), 'A+ 10 ceiling + 4 sat': (C(8.7), 4), 'A3 10 ceiling + 3 sat': (C(8.7), 3),
        'A- 8 ceiling + 2 sat': (C(7.9), 2), 'B  10 at TV wall + 4 sat': ((.1, W/2, 1.0, 8.7), 4),
        'B- 10 at TV wall + 3 sat': ((.1, W/2, 1.0, 8.7), 3),
        'C  16 ceiling alone': (C(10.0), 0), 'C- 10 ceiling alone': (C(8.7), 0), 'D  4 sat only': (None, 4)}
for n, (m, s) in opts.items(): print(f"{n:28s}", *[f"RT60 {T}: {cover(T, m, s):3.0f}%" for T in (.4, .6, .8)])
F, B = 125, 257
fft = lambda ch: (ch+1)*F*4608
aec = lambda m, r=2: m*r*32*B*F*8
mvdr = lambda m, every: B*F*(4*m*m + 8*m**3/every)
wpe = lambda m, t: B*F*(12*(m*t)**2 + 8*m*m*t)
srp = lambda m: m*(m-1)/2*B*400*4*10
for name, m, sat in (('10 + 2 satellites', 10, 2), ('16 + 2 satellites', 16, 2)):
    parts = {'FFT': fft(m+2*sat+2), 'echo cancel': aec(m+2*sat), 'beamforming (weights every 8 frames)': mvdr(m, 8)+sat*mvdr(2, 8),
             'localisation': srp(m), 'resampling 6 ch': 6*48000*32}
    s = sum(parts.values()); w = 2*wpe(m//2, 8)
    print(name, {k: round(v/1e6) for k, v in parts.items()}, 'sum', round(s/1e6), '+WPE', round(w/1e6), 'total', round((s+w)/1e6),
          f"| fixed {100*s/33e9:.1f}% / {100*(s+w)/33e9:.1f}%, float {100*s/6.6e9:.0f}% / {100*(s+w)/6.6e9:.0f}%",
          'AEC state MB', round((m+2*sat)*2*32*B*8/1e6, 2), 'WPE state MB', round(2*(m//2*8)**2*8*B/1e6, 1))

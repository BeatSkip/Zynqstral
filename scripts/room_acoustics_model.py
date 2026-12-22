"""Room, array, horn, Zynq-budget and speech-level estimates used in
docs/research-large-room-voice-capture.md. Needs numpy. Statistical model, not a room simulation."""
import numpy as np
c=343.
# hemisphere quadrature (array flush in ceiling => half-space, z>0 is into room)
nt,np_=60,120
u=(np.arange(nt)+.5)/nt; ph=2*np.pi*np.arange(np_)/np_
U,P=np.meshgrid(u,ph,indexing='ij'); s=np.sqrt(1-U**2)
D=np.stack([s*np.cos(P),s*np.sin(P),U],-1).reshape(-1,3)   # uniform solid angle
def ring(n,d,off=0): a=2*np.pi*np.arange(n)/n+off; return np.stack([d/2*np.cos(a),d/2*np.sin(a),0*a],-1)
arr={'1 mic':np.zeros((1,3)),
 '4 ring 6.5cm':ring(4,.065),'4 ring 10cm':ring(4,.10),
 '5 ring 9cm':ring(5,.09),
 '8: 7 ring 10cm + c':np.vstack([ring(7,.10),np.zeros((1,3))]),
 '8: 3@4cm + 5@16cm':np.vstack([ring(3,.04),ring(5,.16)]),
 '8: 1c+3@6 +4@20cm':np.vstack([np.zeros((1,3)),ring(3,.06),ring(4,.20,.3)]),
 '16: 1+5@5+10@24cm':np.vstack([np.zeros((1,3)),ring(5,.05),ring(10,.24)])}
bands=np.array([250,500,1000,2000,4000]); w=np.array([.07,.14,.22,.32,.25])
def DI(p,f,th,load,das=False,n=24):
    k=2*np.pi*f/c; M=len(p); A=np.exp(1j*k*D@p.T); R=(A.conj().T@A/len(D)).T
    out=[]
    for az in np.linspace(0,2*np.pi,n,endpoint=False):
        d=np.exp(1j*k*p@np.array([np.sin(th)*np.cos(az),np.sin(th)*np.sin(az),np.cos(th)]))
        h=d/M if das else np.linalg.solve(R+load*np.eye(M),d); h=h/(h.conj()@d)
        out.append(1/np.real(h.conj()@R@h))
    return 10*np.log10(np.mean(out))
th=np.radians(65)
print("Array DI (dB re one flush mic), look 65deg off nadir; superdirective load .01 | DAS")
res={}
for n,p in arr.items():
    a=[DI(p,f,th,.01) for f in bands]; b=[DI(p,f,th,0,True) for f in bands]; res[n]=np.dot(w,a)
    print(f"{n:22s}",*[f"{x:5.1f}" for x in a],f"| SII-wt {np.dot(w,a):4.1f} | DAS",*[f"{x:5.1f}" for x in b],f"{np.dot(w,b):4.1f}")
L,W,H=12.5,7.2,2.6; V=L*W*H; zt=1.3
X,Y=np.meshgrid(np.linspace(.4,L-.4,120),np.linspace(.4,W-.4,70)); 
lay={'A 1 unit x5 centre':([(L/2,W/2)],'5 ring 9cm'),
 'B 1 unit x8 centre':([(L/2,W/2)],'8: 3@4cm + 5@16cm'),
 'C 2 units x4':([(L/4,W/2),(3*L/4,W/2)],'4 ring 6.5cm'),
 'D 3 units x4':([(L/6,W/2),(L/2,W/2),(5*L/6,W/2)],'4 ring 6.5cm'),
 'E 8 single mics':([(L*(2*i+1)/8,W*(2*j+1)/4) for i in range(4) for j in range(2)],'1 mic')}
print("\nvolume",V,"area",L*W)
for T in (.4,.6,.8):
    rc=.057*np.sqrt(V/T); print(f"RT60 {T}: critical distance {rc:.2f} m")
    for n,(u_,a) in lay.items():
        r=np.min([np.sqrt((X-x)**2+(Y-y)**2+(H-zt)**2) for x,y in u_],0)
        drr=20*np.log10(rc/r)+3+res[a]   # +3 dB flush boundary
        print(f"  {n:20s} dist med {np.median(r):.1f} p95 {np.percentile(r,95):.1f} max {r.max():.1f} | DRR med {np.median(drr):5.1f} worst5% {np.percentile(drr,5):5.1f} | area DRR>0: {np.mean(drr>0)*100:3.0f}%")
print("\nhorn: throat r .5mm")
for m,l in ((.03,.02),(.03,.04),(.04,.06),(.05,.06),(.08,.12)):
    mr=np.log((m/2)/.0005)/l; print(f" mouth {m*100:.0f}cm len {l*100:.0f}cm cutoff {mr*c/(2*np.pi):.0f} Hz; ka=1 at {c/(np.pi*m):.0f} Hz")
print("tube quarter-wave Hz:",{f"{int(l*1000)}mm":round(c/4/l) for l in (.005,.01,.02,.03,.05)})
print("dish ideal gain dB @1k",{d:round(20*np.log10(np.pi*d/.343),1) for d in(.15,.3,.45,.6)})
print("ring5 chord & lambda/2 freq",{d:(round(d*np.sin(np.pi/5)*100,1),round(c/(2*d*np.sin(np.pi/5)))) for d in(.08,.09,.10)})
print("suspension notch Hz (nadir)",{h:round(c/4/h) for h in(.02,.05,.1,.2)})
print("baffle Crown 750/D ft, 188/D",{b:(round(750/(b/.3048)),round(188/(b/.3048))) for b in(.15,.25,.6,1.)})
print("\nZynq MMAC/s, 16k, 512 FFT hop128, 257 bins")
F=125;B=257;M=8;R=2
fft=(M+R+1)*F*4608;aec=M*R*32*B*F*8;mv=B*F*(4*M*M+2*4*M**3)
def wpe(m,t): K=m*t; return B*F*(3*4*K*K+m*8*K)
srp=28*B*400*4*10
for n,v in dict(fft=fft,aec_8x2x256ms=aec,mvdr_every_frame=mv,wpe4x8=wpe(4,8),wpe8x10=wpe(8,10),srp400dir10Hz=srp,gsc4x64=2*4*64*16000).items(): print(f" {n:20s}{v/1e6:8.1f}")
print(" PL fixed 220*150MHz GMAC/s",.22*150," float32 @5DSP",.22*150/5)
print(" drift 50ppm @16k: s per sample",1/(16000*50e-6))

# --- speech level budget ---
db=lambda x:10*np.log10(x); p=lambda l:10**(l/10)
rc=1.13 # RT60 .6, 234 m3
print("dBA at flush mic; EIN 33 (INMP441), room noise 35 diffuse(+3), TV 65dBA@1m diffuse")
tv=65-20*np.log10(rc)+3
print("TV diffuse at mic",round(tv,1))
for v,n in((50,'soft'),(55,'relaxed'),(60,'normal'),(66,'raised')):
  for r in (1.5,2.5,4,6):
    d=v-20*np.log10(r)+6
    room=db(p(38)+p(33)); room22=db(p(38)+p(22))
    print(f"{n:8s}{v} r={r}: direct {d:4.1f} | SNR vs mic {d-33:5.1f} | vs room+mic {d-room:5.1f} (72dB mic {d-room22:5.1f}) | vs TV {d-tv:6.1f}")

# --- cable-free layouts: one central ceiling unit + wireless table-height satellites ---
print("\ncable-free layouts (satellites: 2 mics, on furniture at 0.7 m, 3 dB DI + 3 dB boundary)")
def cover(T, centre_di, sats):
    rc_ = .057*np.sqrt(V/T)
    q = lambda x, y, z, di: 20*np.log10(rc_/np.sqrt((X-x)**2+(Y-y)**2+(z-zt)**2)) + 3 + di
    best = q(L/2, W/2, H, centre_di)
    for x, y in sats: best = np.maximum(best, q(x, y, .7, 3.0))
    return np.median(best), np.percentile(best, 5), 100*np.mean(best > 0)
S2 = [(L*.17, W/2), (L*.83, W/2)]
S3 = [(L*.12, W*.3), (L*.12, W*.8), (L*.88, W/2)]
S4 = [(L*.14, W*.25), (L*.14, W*.75), (L*.86, W*.25), (L*.86, W*.75)]
for T in (.4, .6, .8):
    for n, di in (('5', 6.9), ('8', 8.1), ('16', 10.4)):
        print(T, f"centre x{n:2s}", *[f"| {k} sat: med {a:4.1f} w5 {b:4.1f} area {c_:3.0f}%" for k, a, b, c_ in
              ((len(s), *cover(T, di, s)) for s in ([], S2, S3, S4))])

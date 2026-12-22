"""Compare 5-16 mic ceiling arrays and horn-loaded mics. Needs numpy, scipy. Ideal half-space model."""
import numpy as np
from scipy.special import j1
c=343.; rng=np.random.default_rng(1)
nt,na=40,80; u=(np.arange(nt)+.5)/nt; ph=2*np.pi*np.arange(na)/na
U,P=np.meshgrid(u,ph,indexing='ij'); s=np.sqrt(1-U**2)
D=np.stack([s*np.cos(P),s*np.sin(P)],-1).reshape(-1,2)
bands=[250,500,1000,2000,4000]; w=np.array([.07,.14,.22,.32,.25])
def ring(n,d,o=0): a=2*np.pi*np.arange(n)/n+o; return np.stack([d/2*np.cos(a),d/2*np.sin(a)],-1)
C=np.zeros((1,2))
def lay(n,d):
    return {5:lambda:ring(5,d),8:lambda:np.vstack([C,ring(3,.4*d),ring(4,d,.3)]),
     10:lambda:np.vstack([C,ring(3,.4*d),ring(6,d,.3)]),12:lambda:np.vstack([C,ring(4,.4*d),ring(7,d,.2)]),
     16:lambda:np.vstack([C,ring(5,.4*d),ring(10,d,.2)])}[n]()
def di(p,f,load,err=0,naz=12):
    k=2*np.pi*f/c; M=len(p); A=np.exp(1j*k*D@p.T); th=np.radians(65); out=[]
    R=(A.conj().T@A/len(D)).T
    for az in np.linspace(0,2*np.pi,naz,endpoint=False):
        d=np.exp(1j*k*np.sin(th)*p@np.array([np.cos(az),np.sin(az)]))
        h=np.linalg.solve(R+load*np.eye(M),d); h/=h.conj()@d
        for _ in range(8 if err else 1):
            g=10**(err*rng.normal(size=M)/20)*np.exp(1j*np.radians(5*err)*rng.normal(size=M))
            hh=h*g; out.append(abs(hh.conj()@d)**2/np.real(hh.conj()@R@hh))
    return 10*np.log10(np.mean(out))
def cover(x,T=.6,L=12.5,W=7.2,H=2.6):
    X,Y=np.meshgrid(np.linspace(.4,L-.4,120),np.linspace(.4,W-.4,70)); rc=.057*np.sqrt(L*W*H/T)
    q=lambda a,b,z,g:20*np.log10(rc/np.sqrt((X-a)**2+(Y-b)**2+(z-1.3)**2))+3+g
    b=q(L/2,W/2,H,x); s2=np.maximum(b,np.maximum(q(L*.17,W/2,.7,3),q(L*.83,W/2,.7,3)))
    return 100*np.mean(b>0),100*np.mean(s2>0)
if __name__=='__main__':
    print("n  dia | DI 250 500 1k 2k 4k | weighted | alone% +2sat%   (load .03, 1 dB / 5 deg rms mismatch)")
    for n in (5,8,10,12,16):
        for d in (.10,.16,.24,.32):
            v=[di(lay(n,d),f,.03,1) for f in bands]; m=w@v; a,b=cover(m)
            print(f"{n:2d} {d*100:3.0f}cm |",*[f"{x:5.1f}" for x in v],f"| {m:4.1f} | {a:3.0f} {b:3.0f}")
    print("horn/piston mouth on-axis gain over flush omni")
    for d in (.02,.04,.08,.12):
        ka=[2*np.pi*f/c*d/2 for f in bands]; v=[10*np.log10(x*x/(1-j1(2*x)/x))-3.01 for x in ka]
        print(f"{d*100:3.0f}cm",*[f"{x:5.1f}" for x in v],f"| {w@v:4.1f}")
    r={n:min(np.linalg.norm(a-b) for i,a in enumerate(lay(n,.24)) for b in lay(n,.24)[:i])*100 for n in(8,10,16)}; print("min spacing cm @24cm",r)

from dress import *; import chars
from chars import mac,GAUNT,FAT,shirt_tear,pants_tear
from skimage.measure import marching_cubes
import bmesh
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
G=lambda r,g,b:np.array([r,g,b],float)**2.2           # the game's palette -> linear
BLACK=G(.05,.05,.06); STEEL=G(.45,.47,.52); DARK=G(.14,.14,.17); BONE=G(.84,.76,.58); BLOOD=G(.45,.03,.03); WOOD=G(.36,.22,.12); GOLD=G(.80,.58,.16)
A=[]; TAG=[]; CUR=[None]; GAME={}; rg=np.random.default_rng(7)
class part:                                              # `with part('head'):` what is drawn belongs to that moving part
    def __init__(s,n): s.n=n
    def __enter__(s): s.o=CUR[0]; CUR[0]=s.o if s.o and s.n=='body' else s.n
    def __exit__(s,*a): CUR[0]=s.o
def of(n):                                               # decorator: untagged pieces of this function belong to part n
    def d(f):
        def g(*a,**k):
            if CUR[0]: return f(*a,**k)
            CUR[0]=n
            try: return f(*a,**k)
            finally: CUR[0]=None
        return g
    return d
def norm(v): v=np.asarray(v,float); return v/max(np.linalg.norm(v),1e-9)
def emit(v,f,c,gl=0,two=0,jit=.10):
    f=np.asarray(f,int); c=np.asarray(c,float); c=np.tile(c,(len(f),1)) if c.ndim==1 else c.copy()
    if not gl: c*=(1+rg.uniform(-jit,jit,len(f)))[:,None]
    A.append((np.asarray(v,float),f,np.clip(c,0,1.5),gl,two)); TAG.append(CUR[0])
def outward(v,f):
    v=np.asarray(v); c=v.mean(0); r=[]
    for q in f: n=np.cross(v[q[1]]-v[q[0]],v[q[2]]-v[q[0]]); r.append(q if n@(v[list(q)].mean(0)-c)>=0 else q[::-1])
    return r
def hull(pts,col,gl=0,jit=.1):
    b=bmesh.new(); [b.verts.new(Vector(p)*20) for p in pts]; r=bmesh.ops.convex_hull(b,input=b.verts); [b.verts.remove(x) for x in [q for q in b.verts if not q.link_faces]]; bmesh.ops.triangulate(b,faces=b.faces); b.normal_update(); b.verts.index_update(); v=[tuple(x.co/20) for x in b.verts]; f=[[q.index for q in x.verts] for x in b.faces]; b.free(); v and f and emit(v,outward(v,f),col,gl,0,jit)
I3=np.eye(3)
def rot(x=0,y=0,z=0): return np.array(Matrix.Rotation(math.radians(z),3,'Z')@Matrix.Rotation(math.radians(y),3,'Y')@Matrix.Rotation(math.radians(x),3,'X'))
class Fr:                                               # local frame: x right, y forward(-Y world), z up
    def __init__(s,o=(0,0,0),R=I3): s.o=np.asarray(o,float); s.R=np.asarray(R,float)
    def __call__(s,p): return s.o+np.asarray(p,float)@s.R.T
    def at(s,p,x=0,y=0,z=0): return Fr(s(p),s.R@rot(x,y,z))
W0=Fr()
def look(o,fw,up=(0,0,1)):                              # local -Y goes along fw, Z near up
    y=-norm(fw); x=norm(np.cross(y,up)); z=np.cross(x,y); return Fr(o,np.stack([x,y,z],1))
def box(F,c,s,col,bev=.12,gl=0,taper=1.):
    if GAME and max(s)<.30:
        k=np.asarray(s)/2; hull([F((a*k[0]*(taper if d>0 else 1),b*k[1]*(taper if d>0 else 1),d*k[2])+np.asarray(c)) for a in(-1,1) for b in(-1,1) for d in(-1,1)],col,gl); return
    s=np.asarray(s)/2; b=min(s)*bev*2; P=[]
    for a in(-1,1):
        for q in(-1,1):
            for d in(-1,1):
                k=taper if d>0 else 1.
                for m in range(3): i=np.array([b,b,b]); i[m]=0; P.append(np.array([a*(s[0]*k-i[0]),q*(s[1]*k-i[1]),d*(s[2]-i[2])])+c)
    hull([F(p) for p in P],col,gl)
def tube(F,a,b,ra,rb,col,n=7,gl=0):
    a,b=np.asarray(a,float),np.asarray(b,float); d=norm(b-a); u=norm(np.cross(d,[.3,.2,1] if abs(d[2])<.9 else [1,.1,0])); w=np.cross(d,u); an=np.arange(n)*2*np.pi/n; hull([F(p) for p in np.r_[a+ra*(np.cos(an)[:,None]*u+np.sin(an)[:,None]*w),b+max(rb,.0008)*(np.cos(an)[:,None]*u+np.sin(an)[:,None]*w)]],col,gl)
def ball(F,c,r,col,gl=0,sub=1):
    b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=sub,radius=1); v=np.array([x.co[:] for x in b.verts])*np.asarray(r)+c; b.verts.index_update(); f=[[q.index for q in x.verts] for x in b.faces]; b.free(); emit(F(v),f,col,gl)
def chain(F,pts,rs,col,n=6,gl=0):
    for i in range(len(pts)-1): tube(F,pts[i],pts[i+1],rs[i],rs[i+1],col,n,gl)
def dec(ob,tris):
    t=sum(len(p.vertices)-2 for p in ob.data.polygons)
    def f(x): a=x.modifiers.new('t','TRIANGULATE'); m=x.modifiers.new('d','DECIMATE'); m.ratio=min(1,tris/max(t,1)); m.use_collapse_triangulate=True
    ev(ob,[f])
def C_(a,b,ra,rb,col,sub=0): return ('c',np.asarray(a,float),np.asarray(b,float),ra,rb,np.asarray(col),sub)
def E_(c,r,col,R=I3,sub=0): return ('e',np.asarray(c,float),np.asarray(r,float),R,None,np.asarray(col),sub)
def dist(p,q):
    if q[0]=='c':
        a,b,ra,rb=q[1:5]; ab=b-a; t=np.clip(((p-a)@ab)/max(ab@ab,1e-9),0,1); return np.linalg.norm(p-a-t[...,None]*ab,axis=-1)-(ra+(rb-ra)*t)
    k=((p-q[1])@q[3])/q[2]; r=np.linalg.norm(k,axis=-1); return (r-1)*min(q[2])*np.where(r<1,1,1)*.5+(r-1)*np.mean(q[2])*.5
def sdf(prims,tris,k=.03,res=.016,bump=.004,bs=14,paint=None,F=W0,sharp=.012,jit=.09,seed=0,parts=None):
    lo=np.min([np.minimum(q[1],q[2])-max(q[3],q[4]) if q[0]=='c' else q[1]-max(q[2]) for q in prims if not q[6]],0)-.05; hi=np.max([np.maximum(q[1],q[2])+max(q[3],q[4]) if q[0]=='c' else q[1]+max(q[2]) for q in prims if not q[6]],0)+.05
    n=np.ceil((hi-lo)/res).astype(int); ax=[lo[i]+np.arange(n[i])*res for i in range(3)]; p=np.stack(np.meshgrid(*ax,indexing='ij'),-1).astype(np.float32); d=None
    for q in prims:
        e=dist(p,q)
        if d is None: d=e
        elif q[6]: h=np.maximum(k*.25-np.abs(d+e),0)/(k*.25); d=np.maximum(d,-e)+h*h*k*.25*.25
        else: h=np.maximum(k-np.abs(d-e),0)/k; d=np.minimum(d,e)-h*h*k*.25
    if bump: near=np.abs(d)<res*3; pp=p[near].astype(float); d[near]+=bump*fbm(pp,3,bs,seed)
    v,f,_,_=marching_cubes(d,0,spacing=(res,)*3); v=v+lo; o=mesh('s',v,[tuple(int(i) for i in q[::-1]) for q in f]); dec(o,tris); v=co(o); f=np.array([list(q.vertices) for q in o.data.polygons]); bpy.data.objects.remove(o)
    nn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); ct=v[f].mean(1); vol=(nn*ct).sum()
    if vol<0: f=f[:,::-1]; nn=-nn
    ds=np.stack([np.abs(dist(ct,q)) if q[6] else dist(ct,q) for q in prims],1); w=np.exp(-(ds-ds.min(1,keepdims=True))/sharp); w/=w.sum(1,keepdims=True); c=w@np.stack([q[5] for q in prims])
    if paint: c=paint(ct,nn/np.maximum(np.linalg.norm(nn,axis=1)[:,None],1e-12),c)
    emit(F(v),f,c,0,0,jit)
    if parts:
        w=np.exp(-(ds-ds.min(1,keepdims=True))/.022); w/=w.sum(1,keepdims=True); N_=sorted(set(parts)); TAG[-1]=('w',N_,np.stack([w[:,[i for i,q in enumerate(parts) if q==n]].sum(1) for n in N_],1))
def grime(ct,c,amt=.5,s=5,col=(.012,.009,.007),seed=0): return mix(c,np.array(col),ss(0,.5,fbm(ct,3,s,seed))*amt)
def gore(ct,c,amt=.9,s=5,th=.15,seed=3): return mix(c,mix(np.tile(G(.32,.02,.02),(len(ct),1)),G(.55,.06,.05),ss(-.3,.3,fbm(ct,2,20,1))),ss(th,th+.12,fbm(ct,3,s,seed))*amt)
@of('body')
def robe(rings,col,n=20,folds=7,amp=.10,rag=.10,F=W0,hem=None,open_=None,seed=1):
    """rings: list of (centre, rx, ry)"""
    r=np.random.default_rng(seed); V=[]; m=len(rings); an=np.arange(n)*2*np.pi/n; ph=r.uniform(0,6)
    for i,(c,rx,ry) in enumerate(rings):
        t=i/(m-1); w=1+amp*t*np.cos(an*folds+ph+.6*np.sin(t*3))+r.uniform(-.03,.03,n)*t; z=np.zeros(n)
        if i==m-1: z=-np.where(np.arange(n)%2==0,rag,-.3*rag)*r.uniform(.5,1.25,n)
        V.append(np.stack([c[0]+rx*w*np.cos(an),c[1]+ry*w*np.sin(an),c[2]+z],1))
    V=np.array(V); f=[];cs=[]; col=np.asarray(col)
    for i in range(m-1):
        for j in range(n):
            if open_ and open_(an[j],i/(m-1)): continue
            k=(j+1)%n; a,b,c,d=i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j; f+=[[a,d,b],[b,d,c]]; sh=1+.35*np.cos((j+.5)*2*np.pi/n*folds+ph+.6*np.sin(i/(m-1)*3))*(i/(m-1)); cc=col*sh if hem is None else mix(np.array([col*sh]),hem,[ss(.55,1.,(i+1)/(m-1))*.7])[0]; cs+=[cc,cc*.94]
    emit(F(V.reshape(-1,3)),f,cs,0,1)
@of('head')
def hood(F,s,col,peak=1.,inside=BLACK,tris=170):
    ps=[E_((0,.02*s,0),(.150*s,.165*s,.175*s),col),C_((0,.06*s,.10*s),(0,.15*s*peak,.21*s*peak),.075*s,.012*s,col),C_((-.10*s,.0,-.12*s),(-.17*s,.03*s,-.20*s),.06*s,.05*s,col),C_((.10*s,.0,-.12*s),(.17*s,.03*s,-.20*s),.06*s,.05*s,col),E_((0,-.10*s,-.01*s),(.105*s,.17*s,.135*s),np.asarray(inside)*.6,sub=1)]
    sdf(ps,tris,k=.05*s,res=.013*s,bump=.006*s,bs=12/s,F=F,sharp=.004*s)
@of('head')
def skull(F,s,col=BONE,eye=(1,.6,.05),jaw=.0,tris=330,teeth=1,crackseed=2):
    D=BLACK*.5; ps=[E_((0,.030*s,.055*s),(.078*s,.098*s,.082*s),col),E_((0,-.045*s,.015*s),(.055*s,.045*s,.050*s),col),C_((-.050*s,-.035*s,.0),(.050*s,-.035*s,.0),.020*s,.020*s,col),C_((-.030*s,-.070*s,.042*s),(.030*s,-.070*s,.042*s),.014*s,.014*s,col),E_((0,-.060*s,-.030*s),(.038*s,.030*s,.022*s),col)]
    ps+=[C_((sx*.052*s,-.005*s,-.030*s-jaw*.3*s),(sx*.026*s,-.068*s,-.078*s-jaw*s),.013*s,.014*s,col) for sx in(-1,1)]+[C_((-.026*s,-.070*s,-.078*s-jaw*s),(.026*s,-.070*s,-.078*s-jaw*s),.014*s,.014*s,col)]
    ps+=[E_((sx*.030*s,-.088*s,.018*s),(.021*s,.034*s,.019*s),D,sub=1) for sx in(-1,1)]+[E_((0,-.098*s,-.012*s),(.010*s,.022*s,.014*s),D,sub=1)]
    sdf(ps,tris,k=.018*s,res=.0068*s,bump=.0014*s,bs=40/s,F=F,sharp=.003*s,paint=lambda c,n,q:mix(q,q*.45,ss(.1,.5,fbm(c,3,18/s,crackseed))*.7))
    if eye is not None:
        for sx in(-1,1): ball(F,(sx*.030*s,-.080*s,.018*s),.0105*s,eye,1)
    if teeth:
        for x in np.linspace(-.026,.026,6): box(F,(x*s,-.088*s+abs(x)*.25*s,-.050*s),(.0085*s,.008*s,.017*s),col*.95); box(F,(x*s,-.083*s+abs(x)*.25*s,-.062*s-jaw*s),(.008*s,.008*s,.013*s),col*.9)
# ------------------------------------------------------------------ people
class Person: pass
def person(C,seed=1):
    C=dict(C); C.setdefault('lp',1)
    if GAME.get('walk'): C['pose']=[q for q in C['pose'] if not q[0].startswith(('ikleg','upperleg','lowerleg','foot'))]+[('ikleg.L',((GAME['walk'],.02,.085),(GAME['walk']*1.25,-1.4,.5))),('ikleg.R',((-GAME['walk'],.02,.085),(-GAME['walk']*1.25,-1.4,.5)))]
    if GAME.get('pose'): C['pose']=GAME['pose'](C['pose'])
    C.setdefault('clothes',[]); C.setdefault('skin',[.255,.255,.205]); C.setdefault('bighead',1.5); C.setdefault('bighand',.35)
    k=C.get('bonehand',1+C['bighand'])                                                  # hands are drawn bigger than life: the handle they close on is thinner before that
    C['pose']=[(n,(q[0],q[1]/k,*q[2:])) if n.startswith('grip') else (n,(*q[:3],q[3]/k,q[4],k)) if n.startswith('meet') else (n,q) for n,q in C['pose']]
    H,o=build(C,seed); p=Person(); p.C=C; p.H=H; g=H['g']; V=H['v']; p.o=o; p.J=H['j']; p.jr=H['jr']; p.hold={s:(p.J['wrist.'+s]+(h[0]-p.J['wrist.'+s])*k,h[1],h[2]) for s,h in H['hold'].items()}
    if 'bonehand' in C: [p.J.__setitem__(n,p.J['wrist'+n[-2:]]+(q-p.J['wrist'+n[-2:]])*k) for n,q in list(p.J.items()) if n.startswith(('finger','metacarpal'))]
    p.V=V; p.g=g; sk=o['skin']; p.v=co(sk); p.n=nor(sk); p.r=get(sk,'rest'); p.sk=sk
    p.dense=sk.copy(); p.dense.data=sk.data.copy(); bpy.context.collection.objects.link(p.dense); put(p.dense,'pos',p.v); put(p.dense,'pn',p.n)
    lp=V[g['lips']>.5].mean(0); L=V[g['helper-l-eye']>0].mean(0); R=V[g['helper-r-eye']>0].mean(0); up=norm((L+R)/2-lp); lat=norm(L-R); fw=np.cross(lat,up); fw=norm(fw*np.sign(fw@(lp-V[g['scalp']>.5].mean(0)))); up=norm(np.cross(fw,lat)); up*=np.sign(up[2]); p.up,p.lat,p.fw=up,lat,fw
    p.eyes=(L,R); p.lips=lp; p.bh=C['bighead']; hc=(L+R)/2-fw*.075*p.bh; p.head=Fr(hc,np.stack([lat,-fw,up],1)); print('HEAD',hc.round(2),up.round(2),fw.round(2),len(A)); p.z0=min(V[:,2][g['body']>0]) ; GAME['p']=p; return p
def held(p,sd):
    """the frame of what this hand holds: Z leaves the fist on the thumb's side, -Y is where the knuckles point (a blade's edge)"""
    H,D,a=p.hold[sd]; return Fr(H,np.stack([np.cross(-a,D),-a,D],1))
def bow(p,wood,string,tip,half=.55,bend=.17,glow=0,loose=True):
    """in the left hand, the string drawn by the right one. `loose`: the string once the arrow is gone"""
    K=held(p,'L'); S=p.hold['R'][0]; o0=CUR[0]; pts=[K((0,bend*t*t-.004,t*half)) for t in np.linspace(-1,1,11)]; w=[.009,.015,.020,.024,.026,.024,.026,.024,.020,.015,.009]
    CUR[0]='arm_l'; chain(W0,pts,w,wood,6); tube(K,(0,0,-.055),(0,0,.055),.027,.027,wood*.45,7)
    CUR[0]='drawn'; [tube(W0,e,S,.004,.004,string,4) for e in(pts[0],pts[-1])]; T=K((0,0,.050)); d=norm(T-S); tube(W0,S,T+d*.12,.0075,.0075,wood*.8 if not glow else WOOD,5); tube(W0,T+d*.12,T+d*.22,.026,.001,tip,4,glow)
    for a in(0,2.1,4.2): u=norm(np.cross(d,[0,0,1])); q=math.cos(a)*u+math.sin(a)*np.cross(d,u); emit([S+d*.02,S+d*.10,S+d*.01+q*.030,S+d*.07+q*.030],[[0,1,2],[1,3,2]],string,0,1)
    if loose: CUR[0]='loose'; tube(W0,pts[0],pts[-1],.004,.004,string,4); CUR[0]=o0
def nocked(p_hold=None):
    """where the right hand draws the string, given what the left one holds"""
    return lambda H,D,a: np.array(H)+[-.0,.40,0]+np.array(D)*.02
def smp(ob,tris,gain=1.,sat=1.,flat=None,two=0,jit=.05):
    if not len(ob.data.polygons): return
    v0=co(ob); c0=get(ob,'col') if flat is None else None; kd=None
    if c0 is not None: kd=KDTree(len(v0)); [kd.insert(Vector(q),i) for i,q in enumerate(v0)]; kd.balance()
    dec(ob,tris); v=co(ob); f=[tuple(q.vertices) for q in ob.data.polygons]; cs=[]
    if kd is None: cs=np.tile(flat,(len(f),1))
    else:
        for i in f:
            ct=v[list(i)].mean(0); rad=np.linalg.norm(v[list(i)]-ct,axis=1).max()*.6; q=[k for _,k,_ in kd.find_range(Vector(ct),max(rad,.004))] or [kd.find(Vector(ct))[1]]; c=c0[q[:400]].mean(0); m=c.mean(); cs.append(np.clip((m+(c-m)*sat)*gain,0,1))
    rst=get(ob,'rest') if CUR[0] is None and 'rest' in ob.data.attributes else None
    emit(v,f,cs,0,two,jit)
    if rst is not None: TAG[-1]=('rest',rst[np.array(f)].mean(1))
def clothes(p,tris,gain=1.5,sat=1.25):
    for k,t in tris.items():
        if k in p.o: smp(p.o[k],t,gain,sat,None,1)
def skin(p,head=430,hands=240,body=150,gain=1.7,sock=True,face=True,hide=True,sat=1.1,flat=None):
    sk=p.sk; bh=p.bh; jr=p.jr; wear=[p.o[k] for k in p.o if k in('boots',) or k in [q['name'] for q in p.C['clothes']]]; r=p.r; show=np.ones(len(p.v),bool)
    if wear and hide:
        vs=[];ps=[]
        for x in wear: k=len(vs); vs+=[q.co.copy() for q in x.data.vertices]; ps+=[tuple(i+k for i in q.vertices) for q in x.data.polygons]
        T=BVHTree.FromPolygons(vs,ps); show=np.array([T.ray_cast(Vector(a)-Vector(b)*.004,Vector(b),.075)[0] is None for a,b in zip(p.v,p.n)]); e=np.empty(len(sk.data.edges)*2,int); sk.data.edges.foreach_get('vertices',e); e=e.reshape(-1,2)
        for _ in range(4): s2=show.copy(); s2[e[:,0]]|=show[e[:,1]]; s2[e[:,1]]|=show[e[:,0]]; show=s2
    if 'boots' in p.o: show&=r[:,2]>jr['foot.L'][2]+.02
    cut(sk,~show); r=get(sk,'rest'); hz=jr['head'][2]-.03
    def split(m): b=sk.copy(); b.data=sk.data.copy(); bpy.context.collection.objects.link(b); cut(b,~m); cut(sk,m); return b
    hd=split(r[:,2]>hz); rs=get(sk,'rest'); hn=split(np.abs(rs[:,0])>abs(jr['wrist.L'][0])-.05)
    if head:
        vv=co(hd); c0=get(hd,'col')
        if sock:
            for E in p.eyes: d=np.linalg.norm((vv-E)/[1.15,1.6,1.0],axis=1); c0=mix(c0,[.006,.005,.006],1-ss(.021*bh,.030*bh,d))
        q=vv-p.lips; dp=q@p.fw; ins=(np.abs(q@p.lat)<.034*bh)&(np.abs(q@p.up)<.045*bh)&(dp<-.012*bh)&(dp>-.12*bh)&((nor(hd)@p.fw)<.75)&(np.linalg.norm(q-p.fw*dp[:,None],axis=1)<.040*bh); put(hd,'col',mix(c0,[.030,.003,.004],ins*1.)); smp(hd,head,gain,sat)
    if hands: smp(hn,hands,gain if flat is None else 1,sat,flat)
    if body: smp(sk,body,gain if flat is None else 1,1.,flat)
@of('head')
def eyes(p,col=(1,.50,.04),r=1.,gl=1):
    E=p.V[p.g['helper-l-eye']>0]; er=np.ptp(E,axis=0).max()/2
    for c in p.eyes: ball(W0,c+p.fw*er*.40,er*.75*r,col,gl)
@of('head')
def teeth(p,l=1.,n=7,col=BONE):
    for k,sg,num in(('helper-upper-teeth',-1,n),('helper-lower-teeth',1,n-1)):
        P=p.V[p.g[k]>0]; x=(P-P.mean(0))@p.lat; hw=np.abs(x).max()*.86
        for t in np.linspace(-1,1,num):
            q=P[np.abs(x-t*hw)<.007*p.bh]
            if len(q)==0: continue
            f=q@p.fw; q=q[f>f.max()-.004*p.bh].mean(0)-p.up*sg*.004*p.bh; tube(W0,q,q+p.up*sg*.0145*p.bh*l*rg.uniform(.75,1.3),.0055*p.bh,.001,col*rg.uniform(.7,1.),4)
@of('head')
def cap(p,col,off=.012,lim=-.3,tris=110,seed=51,low=.012):
    m=p.g['scalp']>.5; c=sub(p.H,m,'cap'); ev(c,[subs(2)]); r=get(c,'rest'); v=co(c); n=nor(c); f=fbm(r,3,16,seed); f2=fbm(r,3,34,8); setco(c,v+n*((off+low*np.abs(f2))[:,None])*p.bh); col=np.asarray(col); put(c,'col',mix(np.tile(col*.7,(len(r),1)),col*1.5,ss(-.2,.4,f2))); cut(c,f<lim); smp(c,tris,1,1,None,1)
@of('head')
def locks(p,n,L,col,w=.013,droop=1.,face=.06,seed=3,back=True,out=.35):
    r=np.random.default_rng(seed); ids=np.nonzero(p.g['scalp']>.5)[0]; hcn=p.V[ids].mean(0); k=0; col=np.asarray(col)
    for i in r.permutation(ids):
        d=p.V[i]-hcn; o=norm(d)
        if d@p.fw>.02*p.bh and abs(d@p.lat)<face*p.bh: continue
        k+=1
        if k>n: break
        l=L*r.uniform(.65,1.15); q=p.V[i]+o*.012*p.bh; dr=norm(o*out+np.array([0,0,-droop])+r.normal(size=3)*.10); s=norm(np.cross(dr,o)); m=q+dr*l*.5+o*.014; e=q+dr*l+r.normal(size=3)*.02; ww=w*p.bh; c=col*r.uniform(.7,1.6)
        emit([q+s*ww,q-s*ww,m+s*ww*.9,m-s*ww*.9,e,m+o*ww*.8,q+o*ww*.7],[[0,6,5],[0,5,2],[6,1,3],[6,3,5],[2,5,4],[5,3,4],[0,2,4],[1,4,3],[0,4,1]],np.tile(c,(9,1)),0,1)
def plate(p,planes,off,col,tris,grp=None,thick=.014,paint=None,smooth=2):
    """armour cut out of the body itself: planes in the rest pose keep the side of their normal"""
    o=p.dense.copy(); o.data=p.dense.data.copy(); bpy.context.collection.objects.link(o)
    if grp is not None: cut(o,~grp(p.r))
    b=bmesh.new(); b.from_mesh(o.data); lay=b.verts.layers.float_vector['rest']; lp=b.verts.layers.float_vector['pos']; ln=b.verts.layers.float_vector['pn']
    for v in b.verts: v.co=v[lay]
    for c,n in planes: bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=Vector(c),plane_no=-Vector(n),clear_outer=True)
    for v in b.verts: v.co=v[lp]+v[ln].normalized()*off
    for _ in range(smooth): bmesh.ops.smooth_vert(b,verts=[v for v in b.verts if not v.is_boundary],factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
    b.to_mesh(o.data); b.free(); o.data.update()
    if not len(o.data.polygons): bpy.data.objects.remove(o); return
    if GAME: tris=max(24,int(tris*.55))
    dec(o,tris); ev(o,[solid(thick)]); v=co(o); f=[]
    for q in o.data.polygons:
        i=list(q.vertices); f+=[[i[0],i[k],i[k+1]] for k in range(1,len(i)-1)]
    cs=np.tile(np.asarray(col),(len(f),1)); 
    if paint: cs=paint(v[np.array(f)].mean(1),cs)
    emit(v,f,cs); bpy.data.objects.remove(o)
def seg(p,a,b,t0,t1):
    """two planes across the bone a->b, in the rest pose"""
    a,b=p.jr[a],p.jr[b]; d=b-a; return [(a+d*t0,norm(d)),(a+d*t1,-norm(d))]
def save(name,z=None,sc=1.):
    if GAME: GAME['save'](name); return
    z0=min(a[0][:,2].min() for a in A) if z is None else z; D=[dict(v=((v-[0,0,z0])*sc).round(5).tolist(),f=f.tolist(),c=c.round(4).tolist(),g=int(gl),two=int(two)) for v,f,c,gl,two in A]; TAG.clear(); al=np.concatenate([(a[0]-[0,0,z0])*sc for a in A]); n=sum(len(a[1]) for a in A)
    json.dump(dict(tris=n,lo=al.min(0).tolist(),hi=al.max(0).tolist(),parts=D),open(f'/tmp/art/cast/{name}.json','w')); print('TRIS',name,n,(al.max(0)-al.min(0)).round(2)); A.clear()

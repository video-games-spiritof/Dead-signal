"""The Banshee, finer than the rest of the cast: a boss, and there is only ever one of her on screen"""
from cast import *
import cast,real
from chars import mac,GAUNT
MEAT=G(.42,.06,.06); IV=G(.88,.82,.68); GREEN=(.25,1,.45); INK=[.012,.011,.015]
GRN=G(.34,.52,.17); GRN2=G(.16,.27,.10); RAW=G(.62,.07,.06)
FACE={'cheek/*cheek-bones-incr':.35,'cheek/*cheek-volume-incr':.15,'chin/chin-width-decr':.55,'chin/chin-height-decr':.15,'nose/nose-scale-horiz-decr':.45,'nose/nose-width2-decr':.3,'mouth/mouth-scale-horiz-decr':.45,'mouth/mouth-scale-vert-decr':.25,'mouth/mouth-upperlip-volume-incr':.25,'mouth/mouth-lowerlip-volume-incr':.30,'head/head-oval':.45,'eyes/*eye-scale-incr':.75,'eyes/*eye-corner2-up':.35,'hands/*hand-fingers-length-incr':.5,'hands/*hand-fingers-diameter-decr':.4}
# how fine each thing is, her pose and proportions
LOOKS={'vein': [0.22, 0.33, 0.44], 'veins': 0.85, 'tone': [0.7, 0.72, 0.76], 
 'grid': (168, 240), 'robe': 11000, 'slv': (72, 30), 'head': 2300, 'hands': 900, 'body': 3600, 'threads': 80, 'crease': 1.5, 'hs': 7, 'locks': 330, 'part': 0.018, 'len': 0.86, 'front': 11, 'grav': 0.85, 'mess': 0.012, 'lw': 0.0105, 'tears': 0.6, 
 'bh': 1.1, 'bhand': 0.1, 'hx': -3, 'hy': 5, 'arms': [('ik.R', ((-0.31, -0.07, 1.02), (-0.75, 0.9, 1.2))), ('ik.L', ((0.31, -0.03, 1.02), (0.75, 0.9, 1.2)))], 
 'body_t': {'breast/breast-dist-decr': 0.85, 'breast/breast-trans-up': 0.15}, 'blur': 2, 'fill': 1, 
 'sadako': 1, 'teeth': 1, 'fringe': 0.42, 'gap': (-0.01, 0.082), 'stiff': 0.8, 'seg': 13, 'brow': 60}
def clip(v,f,S):
    """keeps what's under S=0, cutting the faces along the line so that the tears have clean, curved edges"""
    v=list(map(np.asarray,v)); S=list(S); out=[]; mid={}
    def m(a,b):
        k=(min(a,b),max(a,b))
        if k not in mid: t=S[a]/(S[a]-S[b]); mid[k]=len(v); v.append(v[a]+(v[b]-v[a])*t); S.append(0.)
        return mid[k]
    for t in f:
        i=[k for k in range(3) if S[t[k]]<=0]
        if len(i)==3: out.append(list(t))
        elif len(i)==1: a,b,c=[t[(i[0]+k)%3] for k in range(3)]; out.append([a,m(a,b),m(a,c)])
        elif len(i)==2: o=[k for k in range(3) if k not in i][0]; a,b,c=[t[(o+k)%3] for k in range(3)]; x,y=m(a,b),m(a,c); out+=[[x,b,c],[x,c,y]]
    return np.array(v),out,np.array(S)
def lens(u,z,L):
    """the tears: (centre u, z, half width, half height, sag). > 0 inside one"""
    S=np.full(len(u),-1.)
    for c,z0,w,h,sag in L: x=(u-c)/w; k=np.clip(1-x*x,0,1); S=np.maximum(S,np.where(np.abs(x)<1.12,h*k**.8-np.abs(z-(z0-sag*k))-.004*(np.abs(x)>1),-1))
    return S
def sheet(P,U,Z,S,pt,tris,wrap,col,seed=0,dark=1.):
    n,m=P.shape[:2]; f=[]
    for i in range(n-1):
        for j in range(m if wrap else m-1): k=(j+1)%m; a,b,c,d=i*m+j,i*m+k,(i+1)*m+k,(i+1)*m+j; f+=[[a,d,b],[b,d,c]] if (i+j)%2 else [[a,d,c],[a,c,b]]
    v,f,S=clip(P.reshape(-1,3),f,S.ravel()); use=np.unique(np.array(f)); idx=np.full(len(v),-1); idx[use]=np.arange(len(use)); v=v[use]; S=S[use]; f=[tuple(int(idx[q]) for q in t) for t in f]
    o=mesh('robe',v,f,{'S':S}); n0=len(o.data.polygons); a=o.modifiers.new('d','DECIMATE'); a.ratio=min(1,tris/n0); a.use_collapse_triangulate=True; ev(o); v=co(o); S=get(o,'S'); f=np.array([list(q.vertices) for q in o.data.polygons]); bpy.data.objects.remove(o)
    ct=v[f].mean(1); e=S[f].max(1); c=np.tile(np.asarray(col),(len(f),1)); c=mix(c,c*.45,ss(-.1,.4,fbm(ct,3,5,seed+2))*.8); c=mix(c,G(.27,.26,.28),ss(-.010,-.001,e)*.55)
    with part(pt): emit(v,f,c,0,1,.12)
    real.MADE[len(A)-1]=real.CLOTH_; print('ROBE',pt,len(f))
def drape(P,S,U,Z,Q,k=1.):
    """creases of a cloth under tension, and the tears' rims rolled outward"""
    du=np.roll(P,-1,1)-np.roll(P,1,1); dz=np.gradient(P,axis=0); n=np.cross(du,dz); n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9); c=P.mean(1,keepdims=True); n*=np.sign((n*(P-c)).sum(2,keepdims=True)+1e-9)
    q=np.stack([U.ravel()*.55,U.ravel()*0,Z.ravel()*1.7+.35*np.abs(U.ravel())],1); w=(np.abs(fbm(q,3,13,41))*-.011+.004+fbm(q*[2.2,1,.35],2,18,17)*.0045).reshape(S.shape); w=np.where((Z>0)&(S<-.9),w*.55,w); roll=.0055*np.exp(-np.abs(S)/.0045)
    return P+n*((w*Q['crease']*k+roll+.002)[...,None])
def threads(P,U,Z,L,n,col,pt,seed):
    r=np.random.default_rng(seed); T=KDTree(U.size); [T.insert(Vector((u,z,0)),i) for i,(u,z) in enumerate(zip(U.ravel(),Z.ravel()))]; T.balance(); F_=P.reshape(-1,3); at=lambda u,z:F_[T.find(Vector((u,z,0)))[1]]
    with part(pt):
        for k in range(n):
            c,z0,w,h,sag=L[r.integers(len(L))]; x=r.uniform(-.8,.8); q=1-x*x; up=(c+x*w,z0-sag*q+abs(h)*q**.8); a=at(*up)
            if k%3==0: b=at(up[0]+r.uniform(-.02,.02),up[1]-2*h*q**.8-.004); m=(a+b)/2+np.array([r.uniform(-.008,.008),0,-.004]); chain(W0,[a,m,b],[.0011,.0008,.0011],col*r.uniform(1.2,2.4),3)
            else: l=r.uniform(.02,.075); o=(a-P.mean((0,1)))*[1,1,0]; o=norm(o)*.006; chain(W0,[a,a+o+[r.uniform(-.006,.006),0,-l*.5],a+o+[r.uniform(-.014,.014),0,-l]],[.0013,.0010,.0003],col*r.uniform(1.,2.2),3)
            real.MADE.update({len(A)-1:0.,len(A)-2:0.})
FIGURE=dict(bust=.20,seat=.20,waist=.10)   # how much fuller than the MakeHuman body she starts from
def figure(p):
    """her proportions: how far the bust and the seat stand out, how wide the waist is"""
    J,jr=p.J,p.jr; wz=jr['spine03'][2]+.01; wc=J['spine03']*[1,1,0]
    r0=p.r; b=(np.abs(r0[:,0])<.16)&(r0[:,2]<jr['neck01'][2]-.08)&(r0[:,2]>jr['spine03'][2]-.02); k=np.nonzero(b)[0]; tip={sg:r0[k[r0[k,0]*sg>0]][np.argmin(r0[k[r0[k,0]*sg>0],1])] for sg in(-1,1)}; nz=(tip[1][2]+tip[-1][2])/2; rib=np.mean([r0[(np.abs(r0[:,0]-sg*.09)<.02)&(np.abs(r0[:,2]-nz+.115)<.015)][:,1].min() for sg in(-1,1)]); print('STANDS OUT',round(rib-tip[1][1],3))   # from the ribs under it
    q=(np.abs(r0[:,0])<.18)&(np.abs(r0[:,2]-jr['spine05'][2]+.06)<.12); sy=r0[q][:,1].max(); sz=r0[q][np.argmax(r0[q][:,1]),2]; hy=jr['upperleg01.L'][1]; p.nip={}
    for o in(p.sk,p.dense):
        v=co(o); r=get(o,'rest'); tr=np.abs(r[:,0])<.24; d=np.zeros_like(v)
        w=np.exp(-((r[:,2]-wz)/.10)**2)*tr*(1-ss(.17,.22,np.abs(r[:,0]))); d+=((v-wc)*[1,1,0])*(w*FIGURE['waist']*1.45)[:,None]
        for sg in(-1,1):
            c=tip[sg]; w=(1-ss(.045,.125,np.linalg.norm((r-c)*[1,.6,1],axis=1)))*(r[:,0]*sg>-.004)*(r[:,1]<rib+.05); out=np.clip(rib+.03-r[:,1],0,1)
            d+=np.stack([(r[:,0]-c[0])*.10,-out*FIGURE['bust']*.70,(r[:,2]-c[2])*.10],1)*w[:,None]
        w=(1-ss(.05,.15,np.abs(r[:,2]-sz)))*(1-ss(.17,.24,np.abs(r[:,0]))); out=np.clip(r[:,1]-hy,0,1); d+=np.stack([r[:,0]*.055,out*FIGURE['seat'],0*out],1)*w[:,None]
        setco(o,v+d)
    p.v=co(p.sk); p.n=nor(p.sk); put(p.dense,'pos',co(p.dense)); put(p.dense,'pn',nor(p.dense)); p.seat=sz
    for sg in(-1,1): v=co(p.dense); p.nip[sg]=v[np.argmin(np.linalg.norm(get(p.dense,'rest')-tip[sg],axis=1))]
def navel(p):
    """her belly button: a small hollow, taller than wide, with a soft fold above it"""
    r=p.r; b=(np.abs(r[:,0])<.012)&(np.abs(r[:,2]-p.jr['spine04'][2]+.026)<.008); c=r[b][np.argmin(r[b][:,1])]; p.navel=None
    for o in(p.sk,p.dense):
        v=co(o); n=nor(o); q=(get(o,'rest')-c)*[1,1,1]; front=np.abs(q[:,1])<.06; d=np.hypot(q[:,0]/.0145,q[:,2]/.0195); hole=(1-ss(.15,1.,d))*front; lip=np.exp(-((d-1.25)/.35)**2)*front*(.6+.4*ss(-.01,.015,q[:,2])); wide=np.exp(-(np.hypot(q[:,0]/.05,q[:,2]/.045))**2)*front
        setco(o,v+n*(lip*.0022-hole*.0175-wide*.0040)[:,None])
        if o is p.sk: k=get(o,'col'); k=mix(k,k*[.62,.42,.44],np.clip(lip*.45,0,1)); put(o,'col',mix(k,np.array([.018,.006,.009]),ss(.0,.45,hole))); p.navel=v[np.argmin(np.linalg.norm(q,axis=1)+9*(~front))]
    p.v=co(p.sk); p.n=nor(p.sk)
def groin(p):
    """the two creases that part the lower belly from the thighs, from the hip bones inward"""
    h=p.jr['upperleg01.L'][2]; a,m,b=np.array([.112,h+.078]),np.array([.070,h+.020]),np.array([.034,h-.036])
    for o in(p.sk,p.dense):
        v=co(o); n=nor(o); r=get(o,'rest'); q=np.stack([np.abs(r[:,0]),r[:,2]],1); D=np.full(len(q),9.); T=np.zeros(len(q)); U=np.zeros(len(q))
        for k,(x,y) in enumerate(((a,m),(m,b))): e=y-x; t=np.clip(((q-x)@e)/(e@e),0,1); d=q-x-t[:,None]*e; l=np.linalg.norm(d,axis=1); w=l<D; D=np.where(w,l,D); T=np.where(w,(k+t)/2,T); U=np.where(w,d@np.array([-e[1],e[0]]),U)
        front=ss(p.jr['spine05'][1]+.02,p.jr['spine05'][1]-.05,r[:,1]) if False else (r[:,1]<p.jr['spine05'][1]+.01)*1.; k=front*ss(-.02,.12,T)*(1-ss(.93,1.02,T)*.5); f=np.exp(-(D/.0105)**2)*k; g=np.exp(-((D-.030)/.020)**2)*k
        setco(o,v+n*(g*.0050-f*.0135)[:,None])
        if o is p.sk: c=get(o,'col'); put(o,'col',mix(c,c*[.44,.38,.44],np.exp(-(D/.0085)**2)*k*.85))
    p.v=co(p.sk); p.n=nor(p.sk); put(p.dense,'pos',co(p.dense)); put(p.dense,'pn',nor(p.dense))
def navel_skin(p):
    """a patch of skin of its own round the navel, fine enough to show it"""
    sk=p.sk; far=lambda k:np.linalg.norm(co(sk)-p.navel,axis=1)>k; b=sk.copy(); b.data=sk.data.copy(); bpy.context.collection.objects.link(b); cut(b,far(.050)); n=len(A)
    with part('body'): smp(b,330,1.30,1.05)
    real.MADE[n]=real.FLESH; cut(sk,~far(.049)); p.v=co(sk); p.n=nor(sk); p.r=get(sk,'rest')
def soften(p):
    """an even, featureless surface where the bust is fullest: she's dressed, and the cloth follows it"""
    for o in(p.sk,p.dense):
        r=get(o,'rest'); m=(np.abs(r[:,0])<.2)&(r[:,2]<p.jr['neck01'][2]-.12)&(r[:,2]>p.jr['spine03'][2]); k=np.nonzero(m)[0]
        for sg in(-1,1):
            q=k[r[k,0]*sg>0]; c=r[q[np.argmin(r[q,1])]]; w=1-ss(.022,.040,np.linalg.norm(r-c,axis=1)); b=bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table(); V=[b.verts[i] for i in np.nonzero(w>.02)[0]]
            for _ in range(60): bmesh.ops.smooth_vert(b,verts=V,factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
            b.to_mesh(o.data); b.free(); o.data.update()
    p.v=co(p.sk); p.n=nor(p.sk); put(p.dense,'pos',co(p.dense)); put(p.dense,'pn',nor(p.dense))
def nails(p):
    for sd in'LR':
        w=p.J['wrist.'+sd]; k=1+p.C['bighand']
        with part('arm_'+sd.lower()):
            for i in range(1,6): a,b=[w+(p.J[f'finger{i}-{j}.{sd}']-w)*k for j in(3,2)]; d=norm(a-b); l=(.175 if i>1 else .125)*(1+.10*math.sin(i*2.1)); q=[a+d*l*t+np.array([0,-.012,-.034])*t*t for t in(.13,.28,.45,.62,.78,.91,1.)]; chain(W0,q,[.0076,.0078,.0070,.0055,.0038,.0019,.0003],G(.055,.035,.045),8)
def face(p,Q=None):
    """an invented face: white skin, dried-blood lips, shadowed lids"""
    v=co(p.sk); c=get(p.sk,'col'); lip=get(p.sk,'lip'); qq=v-p.lips; X=np.abs(qq@p.lat)/(.0215*p.bh); Zl=(qq@p.up)/p.bh; k_=np.clip(1-X*X,0,1); up_=.0088*k_**.75-.0018*np.exp(-(X/.16)**2); lo_=-.0108*k_**.6; m_=np.minimum(up_-Zl,Zl-lo_); c=mix(c,G(.40,.05,.08),ss(.62,.86,lip) if not Q else ss(-.0004,.0008,m_)*(qq@p.fw>-.03)*(X<1))
    for E in p.eyes: q=v-E; x=q@p.lat; z=q@p.up; d=np.hypot(x/1.45,(z-.006*p.bh)/.9)/p.bh; c=mix(c,G(.30,.17,.24),(1-ss(.012,.027,d))*.85*((q@p.fw)>-.02))
    if Q:
        L_=p.lips; q=v-L_; c=mix(c,c*[.92,.62,.66],(1-ss(.0,.0045*p.bh,np.abs(q@p.up-.0005)))*(lip>.5)*.9)
        if Q.get('blood'): z=q@p.up; x=q@p.lat; f=fbm(np.stack([x*1.,x*0,z*.06],1),2,75,4); c=mix(c,G(.30,.03,.04),ss(.02,.22,f)*(z<-.004)*ss(-.085*p.bh,-.01,z)*(1-ss(.016,.026,np.abs(x)))*(q@p.fw>-.05)*.9)
        for E in p.eyes: q=v-E; x=q@p.lat; z=q@p.up; c=mix(c,G(.20,.10,.15),(1-ss(.0018,.0060,np.abs(x-.004*np.sin(z*160))))*ss(-.050*p.bh,-.030*p.bh,z)*(z<-.006)*(q@p.fw>-.03)*Q.get('tears',0))
    put(p.sk,'col',c)
@of('head')
def features2(p,Q):
    d=p.dense; T=BVHTree.FromPolygons([x.co.copy() for x in d.data.vertices],[tuple(q.vertices) for q in d.data.polygons]); b=p.bh; r=np.random.default_rng(5); E=p.V[p.g['helper-l-eye']>0]; er=np.ptp(E,axis=0).max()/2
    def on(q,o): h=T.ray_cast(Vector(q+p.fw*.10*b),Vector(-p.fw),.3); return (np.array(h[0]) if h[0] is not None else q)+p.fw*o
    crv=lambda P,t:np.array([np.interp(t,np.linspace(0,1,len(P)),[q[k] for q in P]) for k in(0,1)])
    for e in p.eyes:
        s=1 if (e-(p.eyes[0]+p.eyes[1])/2)@p.lat>0 else -1; f=e+p.fw*er*.32; at=lambda x,z,o:on(e+p.lat*s*x*b+p.up*z*b,o*b)
        ball(W0,f,er*.76,G(.74,.70,.72),0,3); fw_=norm(p.fw-p.up*.20); K=Fr(f,np.stack([p.lat,-fw_,np.cross(p.lat,-fw_)],1)); R_=er*.76
        for r0,y,c,gl in((.47,.905,G(.16,.01,.02),0),(.40,.935,(.62,.02,.02),1),(.19,.995,BLACK*.1,0)): tube(K,(0,-R_*(y-.10),0),(0,-R_*y,0),R_*r0*1.08,R_*r0,c,20,gl)
        ball(K,(R_*.16,-R_*1.0,R_*.18),R_*.055,(1,1,1),1,1)
        LP=((-.0175,-.0030),(-.010,.0030),(.0,.0060),(.010,.0055),(.0180,.0022),(.0250,.0052)); chain(W0,[at(*crv(LP,t),.0012) for t in np.linspace(0,1,14)],[.0014*b*math.sin(math.pi*(.12+.80*t))**.6 for t in np.linspace(0,1,14)],BLACK*.4,6)
        for t in np.linspace(.12,.97,17): x,z=crv(LP,t); a=at(x,z,.0014); chain(W0,[a,a+(p.fw*.0030+p.up*.0004+p.lat*s*(t-.35)*.0045)*b,a+(p.fw*.0050+p.up*.0022+p.lat*s*(t-.35)*.0085)*b],[.0004*b,.0003*b,.0001*b],BLACK*.4,3)
        BP=((-.0165,.0160),(-.005,.0190),(.009,.0208),(.0275,.0165))
        for k in range(Q.get('brow',110)):
            t=r.uniform(0,1); x,z=crv(BP,t); z+=r.uniform(-1,1)*.0014*(1-.70*t); l=.0055*r.uniform(.7,1.1); di=np.array([.85+.15*t,.42*(1-t)-.22*t]); a=at(x,z,.0002); m=at(x+di[0]*l,z+di[1]*l,.0007); chain(W0,[a,m],[.00045*b,.0001*b],G(.17,.14,.15),3)
def sadako(p,Q,col):
    """long wet hair that hangs from the crown, over most of the face: one eye looks out between two locks"""
    r=np.random.default_rng(Q['hs']); g=p.H['g']; V=p.V; b=p.bh; Fq=np.array([q[:4] for q in p.H['polys'] if len(q)>3 and all(g['scalp'][i]>.5 for i in q)]); sc=V[g['scalp']>.5]; c=sc.mean(0); crown=c+p.up*((sc-c)@p.up).max()-p.fw*.030*b
    ar=np.linalg.norm(np.cross(V[Fq[:,1]]-V[Fq[:,0]],V[Fq[:,3]]-V[Fq[:,0]]),axis=1); d=p.dense; rx=get(d,'rest'); T=BVHTree.FromPolygons([x.co.copy() for x in d.data.vertices],[tuple(q.vertices) for q in d.data.polygons if all(abs(rx[i,0])<.21 for i in q.vertices)]); E=(p.eyes[0]+p.eyes[1])/2; chin=(p.lips-p.up*.05*b)[2]; g0,g1=Q['gap'][0]*b,Q['gap'][1]*b
    order=r.permutation(Q['locks']); done=0
    with part('head'):
        for k_ in range(Q['locks']*4):
            if done>=Q['locks']: break
            k=done
            f=Fq[r.choice(len(Fq),p=ar/ar.sum())]; u,w=r.random(2); q=(V[f[0]]*(1-u)+V[f[1]]*u)*(1-w)+(V[f[3]]*(1-u)+V[f[2]]*u)*w; h=T.find_nearest(Vector(q)); nn=np.array(h[1]); gx=(q-E)@p.lat; lay=(.0035+.011*order[k]/Q['locks'])*b*1.3; q=np.array(h[0])+nn*lay; n=Q['seg']; fr=((q-E)@p.fw>-.055*b); wild=r.random()<.04; L=Q['len']*r.uniform(.72,1.1)*(Q['fringe'] if fr and not wild else 1); st=L/(n-1); back=not fr
            a=q-crown; di=norm(a-nn*(a@nn)+r.normal(size=3)*.012*b); P=[q]; loose=r.random()<.03
            if fr and g0+.004<gx<g1-.012*b and not loose and r.random()<.45: continue
            side=0; side=1 if (q-E)@p.lat>(g0+g1)/2 else -1; tip=r.uniform(-1,1)*.012*b
            m_=4                                            # short steps round the head
            for i in range((n-1)*m_):
                e=P[-1]+di*st/m_
                for _ in range(2):
                    h=T.find_nearest(Vector(e),.10)
                    if h[0] is not None:
                        nn=np.array(h[1]); dd=(e-np.array(h[0]))@nn; off=lay if e[2]>chin else .024+lay
                        if dd<off: e=e+nn*min(off-dd,.02)
                x=(e-E)@p.lat; y=(e-E)@p.fw
                if not loose and y>-.045*b and e[2]>chin-.06*b and g0<x<g1 and e[2]<(E+p.up*.085*b)[2]: e=e+p.lat*side*min((g1-x) if side>0 else (x-g0),.0085)
                if back and (e-E)@p.fw>-.075*b and e[2]<(E-p.up*.02*b)[2]: e=e-p.fw*.008
                di=norm(norm(e-P[-1])*Q['stiff']+np.array([0,0,-1.])*(1-Q['stiff'])+r.normal(size=3)*Q['mess']); P.append(e)
            P=np.array(P)
            if P[:,2].max()>crown[2]+.012*b or (np.abs(P[:,0])>.185).any() or (not loose and ((np.abs((P-E)@p.lat-(g0+g1)/2)<(g1-g0)*.36)&((P-E)@p.fw>0)&(P[:,2]>chin)&(P[:,2]<(E+p.up*.030*b)[2])).any()): continue
            done+=1
            for _ in range(5): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
            P=P[::m_]; n=len(P); w0=Q['lw']*b*r.uniform(.55,1.25); cc=np.asarray(col)*r.uniform(.35,.95)*np.array([1,1,1.1]); Vv=[]; ff=[]; ax=np.array([c[0],c[1],0])
            for i,q in enumerate(P):
                t=i/(n-1); ta=norm(P[min(i+1,n-1)]-P[max(i-1,0)]); ou=norm((q-ax)*[1,1,0]) if q[2]<c[2] else norm(q-c); s=norm(np.cross(ta,ou)); ou=np.cross(s,ta); ww=w0*(.7+.3*min(t*5,1))*(1-t**3*.95); Vv+=[q-s*ww,q+ou*ww*.25,q+s*ww]
            for i in range(n-1):
                for j in(0,1): x_=i*3+j; ff+=[[x_,x_+1,x_+3],[x_+1,x_+4,x_+3]]
            n_=len(A); emit(Vv,ff,np.tile(cc,(len(ff),1)),0,1,.06); real.MADE[n_]=real.HAIR_
class Body:
    """rest-pose field of the flesh, and the surface the bones follow"""
    def __init__(s,p):
        s.p=p; J=p.J; s.r=p.r.copy(); s.f=fbm(s.r,3,14,5); s.f2=fbm(s.r,3,34,9)
        up=norm(J['neck01']-J['spine04']); lat=norm(J['upperarm01.L']-J['upperarm01.R']); fw=np.cross(lat,up); fw*=np.sign(-fw[1]); s.up,s.lat,s.fw=up,lat,norm(fw)
        d=p.dense; s.tree=BVHTree.FromPolygons([v.co.copy() for v in d.data.vertices],[tuple(q.vertices) for q in d.data.polygons])
        s.bust=max(0,0); b=(np.abs(p.r[:,0])<.16)&(p.r[:,2]<p.jr['neck01'][2]-.08)&(p.r[:,2]>p.jr['spine03'][2]-.02); i=np.nonzero(b)[0]; k=i[np.argmin(p.r[i,1])]; s.nz=p.r[k,2]; s.nx=abs(p.r[k,0]); print('BUST',p.r[k].round(3),'neck',p.jr['neck01'].round(3),'sp',[(n,p.jr[n].round(3).tolist()) for n in('spine05','spine04','spine03','spine02','spine01')])
    def cutout(s,fields):
        """fields: signed, >0 = no flesh left"""
        p=s.p; S=np.max(np.stack(fields),0)+.016*s.f+.010*s.f2; c=get(p.sk,'col'); c=mix(c,MEAT*.55,ss(-.030,-.004,S)); c=mix(c,MEAT*.20,ss(-.010,.0,S)); put(p.sk,'col',c); cut(p.sk,S>0); p.v=co(p.sk); p.n=nor(p.sk); p.r=get(p.sk,'rest')
    def ell(s,c,rad): return (1-np.linalg.norm((s.r-np.asarray(c))/rad,axis=1))*min(rad)
    def ring(s,o,a,rmax=.15,inset=.006,tilt=0.):
        """a point of the surface, seen from inside at angle a (0 = back, 180 = front, + = her left)"""
        t=math.radians(a); d=-s.fw*math.cos(t)+s.lat*math.sin(t); o=np.asarray(o); h=s.tree.ray_cast(Vector(o),Vector(d),.4)
        L=(h[3] if h[0] is not None else rmax); return o+d*(min(L,rmax)-inset)+s.up*(-tilt*(1-math.cos(t))/2)
def ribs(B,sides=(1,-1),n=8,z0=.95,z1=.10,rmax=.135,r=.0095,col=IV,front=158,inset=.004,flare=0.,meat=True,out=0.,pts=8):
    J=B.p.J; a,b=J['spine04'],J['neck01']
    with part('body'):
        for i in range(n):
            t=z0+(z1-z0)*i/(n-1); o=a+(b-a)*t+B.fw*.045; e=front if i<n-3 else front-22*(i-n+4)
            for sx in sides: 
                P=[B.ring(o,sx*q,rmax-(.022 if i==0 else 0),inset-out*math.sin(math.radians(q)),.055) for q in np.linspace(14,e,pts)]; 
                if flare: P[-1]=P[-1]+B.fw*flare; P[-2]=P[-2]+B.fw*flare*.4
                chain(W0,P,list(np.interp(np.linspace(0,7,pts),range(8),[r*.8,r*1.1,r*1.2,r*1.2,r*1.15,r*1.1,r,r*(.8 if not flare else .15)])),col*rg.uniform(.82,1.05),6 if pts<9 else 9)
def spine(B,a='spine05',b='neck02',col=IV,s=1.,back=.02):
    J=B.p.J; q=['spine05','spine04','spine03','spine02','spine01','neck01','neck02','head']; q=q[q.index(a):q.index(b)+1]
    with part('body'):
        for u,v in zip(q,q[1:]):
            for t in(.2,.55,.9): o=J[u]+(J[v]-J[u])*t-B.fw*back; ball(W0,o,np.array([.026,.027,.017])*s,col); tube(W0,o,o-B.fw*.055*s-B.up*.012,.009*s,.003,col,4); [tube(W0,o,o+sx*B.lat*.042*s,.008*s,.004,col,4) for sx in(-1,1)]
def lbone(a,b,r,pt,col=IV):
    a,b=np.asarray(a),np.asarray(b); d=b-a
    with part(pt): sdf([C_(a+d*.06,b-d*.06,r*.62,r*.55,col),E_(a+d*.03,(r*1.3,)*3,col),E_(b-d*.04,(r*1.25,)*3,col)],90,k=.02,res=.008,bump=.002,paint=lambda c,n,q:gore(c,q,.6,16,.22))
def banshee(Q=None):
    """white skin, a black robe slashed across, rot where the flesh is gone, hair over half her face"""
    Q=Q or LOOKS
    HC=[.010,.010,.013]; BL=G(.088,.082,.098)
    m=dict(mac(0,.58,.42,.40,.95,.75),cupsize=.95,firmness=.8,race={'asian':1.,'caucasian':0.,'african':0.})
    p=person(dict(macro=m,targets={**FACE,**Q.get('body_t',{})},bighead=Q.get('bh',1.42),bighand=Q.get('bhand',.45),chin=.3,handblood=-1.,rot=-1.,skin=[.70,.70,.72],pose=[('spine04',[('x',10)]),('spine02',[('x',8)]),('head',[('x',Q.get('hx',-13)),('y',Q.get('hy',7))]),('jaw',[('x',2)]),*Q.get('arms',[('ik.R',((-.70,-.36,1.62),(-.9,.3,.7))),('ik.L',((.72,-.32,1.53),(.9,.3,.7)))]),('curl.R',10),('curl.L',18),('upperleg01.L',[('x',-10)]),('lowerleg01.L',[('x',22)]),('upperleg01.R',[('x',6)]),('lowerleg01.R',[('x',26)]),('foot.L',[('x',30)]),('foot.R',[('x',34)])]))
    figure(p); soften(p); B=Body(p); p.lips_rest=p.H['rest'][p.g['lips']>.5].mean(0); jr=p.jr; r=B.r; J=p.J; kn=jr['lowerleg01.L'][2]; hip=jr['spine05'][2]; zt=B.nz; nk=jr['neck01']
    # skin: white, whatever isn't a wound
    c=get(p.sk,'col'); body=1-ss(jr['head'][2]-.05,jr['head'][2]-.01,r[:,2]); body=body*0+1; W_=np.array([.74,.76,.82])*(1+.10*np.clip(fbm(r,3,8,2),-1,1))[:,None]; ve=np.abs(fbm(r,3,11,31)); vm=(1-ss(.0,.045,ve))*ss(-.25,.25,fbm(r,2,5,8)); W_=mix(W_,np.array(Q['vein']),vm*Q['veins']*(1-.65*(r[:,2]>jr['head'][2]))); W_=mix(W_,[.78,.60,.62],ss(.1,.5,fbm(r,3,6,77))*.22); W_=W_*np.array(Q['tone']); put(p.sk,'col',mix(c,W_,body))
    navel(p); groin(p)
    flank=B.ell((.105,jr['spine03'][1]-.04,zt-.155),(.115,.19,.100)); shin=np.where(r[:,0]<0,np.minimum(kn-.07-r[:,2],r[:,2]-(jr['foot.R'][2]+.05)),-1); thigh=B.ell((.110,jr['upperleg01.L'][1]-.10,kn+.17),(.058,.09,.120))
    fore=np.where(r[:,0]<0,B.ell((-(abs(jr['lowerarm01.R'][0])+.10),jr['lowerarm01.R'][1],jr['lowerarm01.R'][2]-.05),(.095,.12,.12)),-1); colr=B.ell((-.115,nk[1]-.05,nk[2]-.035),(.060,.07,.030)); belly=B.ell((-.125,jr['spine04'][1]-.10,hip+.090),(.045,.08,.042)); up=B.ell((.33,jr['upperarm01.L'][1]-.03,jr['upperarm01.L'][2]-.05),(.070,.07,.045))
    kneeR=B.ell((-.115,jr['upperleg01.R'][1]-.09,kn+.10),(.045,.07,.07)); fields=[flank,shin,thigh,fore,colr,belly,up,kneeR]
    fg=fbm(r,4,75,61); S=np.max(np.stack(fields),0)+.013*B.f+.009*B.f2+.007*fg; c=get(p.sk,'col'); g=mix(np.tile(GRN,(len(r),1)),GRN2,ss(-.2,.4,B.f2)); c=mix(c,g,ss(-.085,-.040,S+.016*B.f)*.97); c=mix(c,RAW,ss(-.026,-.012,S+.006*B.f2)); c=mix(c,RAW*.35,ss(-.009,-.002,S)); w_=ss(-.085,-.05,S)[:,None]; c=c*(1-w_*.55*ss(-.05,.35,fg)[:,None]); c=mix(c,G(.10,.13,.05),ss(.18,.34,fbm(r,3,38,71))*ss(-.09,-.05,S)*.8); setco(p.sk,co(p.sk)-nor(p.sk)*((.006*ss(-.030,-.004,S)+.0035*fg*ss(-.06,-.02,S))[:,None])); put(p.sk,'col',c); cut(p.sk,S>0); p.v=co(p.sk); p.n=nor(p.sk); p.r=get(p.sk,'rest')
    rotten=lambda c,n,q:mix(gore(c,q,.75,14,.05),GRN*.8,ss(.02,.3,fbm(c,3,17,21))*.85)
    with part('body'): sdf([C_(J['spine05']+B.fw*.04,(J['spine04']+J['spine01'])/2+B.fw*.03,.064,.056,MEAT),C_((J['spine04']+J['spine01'])/2+B.fw*.03,J['spine01']+B.fw*.02,.056,.045,MEAT)],170,k=.03,res=.012,bump=.014,bs=24,paint=rotten)
    ribs(B,(1,),8,z0=.55,z1=.0,rmax=.150,r=.0105,front=165,inset=.005,pts=16); spine(B)
    for q in((J['clavicle.R']+B.fw*.03,J['upperarm01.R']+B.up*.005+B.fw*.01,.015),(J['upperleg01.L'],J['lowerleg01.L'],.032),(J['upperleg01.R'],J['lowerleg01.R'],.032),(J['lowerleg01.R'],J['foot.R'],.024),(J['lowerleg01.R']+[-.028,.02,0],J['foot.R']+[-.022,.01,0],.013)): lbone(*q,'body')
    a,b=J['lowerarm01.R'],J['wrist.R']; u=norm(np.cross(b-a,B.up))*.012; lbone(a+u,b+u*.7,.015,'arm_r'); lbone(a-u,b-u*.7,.013,'arm_r'); lbone(J['upperarm01.L'],J['lowerarm01.L'],.022,'arm_l')
    # ---- the robe: one cloth from the collarbones to the floor, on the body without its arms
    d=p.dense; rr=get(d,'rest'); keep=(np.abs(rr[:,0])<(.215 if Q.get('sadako') else .185))|((rr[:,2]<hip+.10)&(np.abs(rr[:,0])<.30)); vs=[x.co.copy() for x in d.data.vertices]; tree=BVHTree.FromPolygons(vs,[tuple(q.vertices) for q in d.data.polygons if all(keep[i] for i in q.vertices)])
    vb=co(d); zz=lambda rz:float(np.interp(rz,ZR,ZP)); mid=(np.abs(rr[:,0])<.10)&(rr[:,1]<0)&(rr[:,2]>kn)&(rr[:,2]<nk[2]+.02); ZR=np.linspace(kn+.06,nk[2]-.02,22); ZP=[vb[mid&(np.abs(rr[:,2]-q)<.03)][:,2].mean() for q in ZR]; nz,hz,top=zz(zt),zz(hip),zz(nk[2]-.030); print('heights',nz,hz,top)
    M,N_=Q['grid']; TH=np.arange(M)*2*np.pi/M; Zs=np.linspace(top,.05,N_); sp=[J[q] for q in('spine05','spine04','spine03','spine02','spine01','neck01')]; sz=[q[2] for q in sp]; R_=np.zeros((N_,M)); C0=np.zeros((N_,3))
    for i,z in enumerate(Zs):
        y=float(np.interp(z,sz,[q[1] for q in sp])); C0[i]=(0,y-.03 if z>hz else y-.03,z); t=ss(hz-.02,.05,z); cone=.0 if z>hz+.02 else .150+.25*t**.95
        for j,a in enumerate(TH):
            dr=np.array([math.cos(a),math.sin(a),0.]); h=tree.ray_cast(Vector(C0[i]+dr*.6),Vector(-dr),.6); q=.6-h[3] if h[0] is not None else .06; R_[i,j]=max(q+.017+.010*ss(hz+.10,hz-.04,z)*0+.010*(1-ss(hz-.05,hz+.12,z)),cone*(1+.10*max(math.sin(a),0)))
    for _ in range(Q.get('fill',3)): R_=np.maximum(R_,(np.roll(R_,1,1)+np.roll(R_,-1,1))/2); R_[1:-1]=np.maximum(R_[1:-1],(R_[:-2]+R_[2:])/2)
    bw=(np.exp(-((Zs-nz)/.075)**4))[:,None]; Rb=R_.copy()
    for _ in range(int(Q.get('blur',14)*(M/140)**2)): Rb=(np.roll(Rb,1,1)+np.roll(Rb,-1,1)+2*Rb)/4; Rb[1:-1]=(Rb[:-2]+Rb[2:]+2*Rb[1:-1])/4
    R_=R_*(1-bw)+np.maximum(Rb+.004-.003*('blur' in Q),R_-.006)*bw
    P=np.zeros((N_,M,3)); UU=np.zeros((N_,M)); ZZ=np.zeros((N_,M))
    for i,z in enumerate(Zs):
        t=ss(hz-.02,.05,z); w=1+.13*t*np.cos(TH*9+1+.6*math.sin(t*3)); rad=R_[i]*w; P[i]=C0[i]+np.stack([rad*np.cos(TH),rad*np.sin(TH)+.10*t*t,0*TH],1); fr=(TH-1.5*np.pi+np.pi)%(2*np.pi)-np.pi; UU[i]=fr*(.150+.19*t); ZZ[i]=z
    o=np.random.default_rng(21); L=[]
    # front, as in the reference: long sagging tears one under the other, thin cords left between them
    z=top-.030
    while z>nz+.085: L.append((o.uniform(-.02,.02),z,o.uniform(.150,.185),.0190,.018)); z-=.047
    z=nz-.070; k=0
    while z>hz+.020:
        h=o.uniform(.014,.018); cx=(.060,.035,.065,.02)[k%4]; L.append((cx,z,o.uniform(.095,.125),h,h*.9)); z-=2*h+o.uniform(.034,.044); k+=1
    z=hz-.185; k=0
    while z>.17:
        h=o.uniform(.012,.019); cx=(.09,-.08,.13,-.12)[k%4]; L.append((cx,z,o.uniform(.075,.115),h,h*.9)); (k%2) and L.append((cx+.27,z-.03,o.uniform(.04,.06),h*.5,.006)); z-=2*h+o.uniform(.050,.078); k+=1
    # her back: the same, from the shoulders to the hem, each tear running across the spine
    z=top-.055; k=0
    while z>.17:
        t=ss(hz-.02,.05,z); e=np.pi*(.150+.19*t); h=o.uniform(.015,.023)*(1+.45*t); x=(.02,-.05,.05,-.02)[k%4]; w=o.uniform(.13,.18)*(1+.45*t)*(1 if z>hz-.16 else .55); h*=1 if z>hz-.16 else .60
        for sg in(-1,1): L.append((sg*e+x,z,w,h,h*.9))            # (it closes round the back: the same tear from both ends)
        if k%2: sg=1 if k%4==1 else -1; L.append((sg*(e-w-.07)+x,z-.008,.045,h*.5,.006))
        z-=2*h+(o.uniform(.010,.020) if z>hz-.16 else o.uniform(.055,.080)); k+=1
    L=[q for q in L if not(abs(q[1]-q[4]*.7-p.navel[2])<.030 and abs(q[0])<.12 and q[1]>hz)]; L.append((.0,p.navel[2]+.014,.140,.0250,.012))          # her navel shows through this one
    # the bust, the hips and the seat are torn too, between wider strips
    un={sg:.150*math.atan2(p.nip[sg][0],-(p.nip[sg][1]-C0[np.argmin(np.abs(Zs-p.nip[sg][2])),1])) for sg in(-1,1)}; zn={sg:p.nip[sg][2] for sg in(-1,1)}
    L+=[(.005,nz+.042,.180,.0225,.010),(0,nz+.004,.030,.0165,.004),(-.01,nz-.032,.175,.0185,.006),(un[1]+.105,nz+.004,.046,.013,.004),(un[-1]-.105,nz-.002,.046,.013,.004)]
    L+=[(-.02,hz+.010,.170,.0190,.012),(.02,hz-.034,.170,.0165,.010),(.155,hz-.080,.095,.0170,.010),(-.155,hz-.076,.095,.0170,.010),(.150,hz-.122,.090,.0165,.010),(-.150,hz-.118,.095,.0165,.010),(0,hz-.158,.150,.0150,.012)]
    for _ in range(46):                                     # moth holes
        zz_=o.uniform(.12,top); 
        q=o.uniform(.006,.014); L.append((o.uniform(-.45,.45),zz_,q*o.uniform(1.2,2.4),q*.7,.002))
    S=lens(UU.ravel(),ZZ.ravel(),L).reshape(N_,M); pr=P.reshape(-1,3); S+=.0022*fbm(pr,2,60,4).reshape(N_,M)
    S=np.maximum(S,(.075+.11*np.abs(fbm(np.stack([UU.ravel()*1.,0*UU.ravel(),0*UU.ravel()],1),2,13,8)).reshape(N_,M)*1.6)-ZZ)
    half=np.pi*(.150+.19*ss(hz-.02,.05,ZZ)); bu=half-np.abs(UU); sz_=float(co(p.dense)[np.argmin(np.abs(get(p.dense,'rest')[:,2]-p.seat)+9*(np.abs(get(p.dense,'rest')[:,0])>.1)),2])
    strip=lens(UU.ravel(),ZZ.ravel(),[(un[1],zn[1],.072,.0150,0),(un[-1],zn[-1],.072,.0150,0),(0,hz-.082,.098,.056,0)]).reshape(N_,M); strip=np.maximum(strip,lens(bu.ravel(),ZZ.ravel(),[(0,sz_-.012,.070,.040,0)]).reshape(N_,M))   # wider strips, that never tear
    S=np.where(strip>-.002,np.minimum(S,-strip-.004),S)
    S0=S; P=drape(P,S,UU,ZZ,Q); sheet(P,UU,ZZ,S,'body',Q['robe'],True,BL,3); threads(P,UU,ZZ,L,Q['threads'],BL,'body',9)
    for sd,sg in(('L',1),('R',-1)):                         # sleeves
        a,b,c=J['upperarm01.'+sd],J['lowerarm01.'+sd],J['wrist.'+sd]; a=a-norm(b-a)*.035 if not Q.get('sadako') else a; n,m_=Q['slv']; l1,l2=np.linalg.norm(b-a),np.linalg.norm(c-b); tot=l1+l2*.62; P=np.zeros((n,m_,3)); U=np.zeros((n,m_)); Zq=np.zeros((n,m_)); an=np.arange(m_)*2*np.pi/m_
        for i,t in enumerate(np.linspace(0,tot,n)):
            pos0=lambda t:a+(b-a)*t/l1 if t<l1 else b+(c-b)*(t-l1)/l2; pos=pos0 if not Q.get('sadako') else (lambda t:pos0(t)-np.array([sg*.050,0,-.020])*max(0,1-t/.085)**1.5+np.array([0,.0,.010])*max(0,1-t/.12))
            q=(pos(max(t-.03,0))+pos(t)+pos(t+.03))/3; dd=norm(pos(t+.03)-pos(max(t-.03,0))); x=norm(np.cross(dd,[0,0,1])); y=np.cross(x,dd); y*=np.sign(y[2]); rad=np.interp(t/tot,[0,.25,.55,1],[.074,.060,.058,.076])
            P[i]=q+rad*(np.cos(an)[:,None]*x+np.sin(an)[:,None]*y)-np.array([0,0,1])*(.035*ss(.5,1,t/tot)*np.maximum(-np.sin(an),0))[:,None]; U[i]=((an-np.pi/2+np.pi)%(2*np.pi)-np.pi)*.060; Zq[i]=t
        LL=[]; t=.075
        while t<tot-.05: h=o.uniform(.010,.017); LL.append((o.uniform(-.03,.03),t,o.uniform(.07,.11),h,-h*.7)); t+=2*h+o.uniform(.009,.020)
        S=lens(U.ravel(),Zq.ravel(),LL).reshape(n,m_); S=np.maximum(S,Zq-(tot-.012-.07*np.abs(fbm(np.stack([U.ravel(),0*U.ravel(),0*U.ravel()],1),2,24,sg+4)).reshape(n,m_)*1.6)); P=drape(P,S,U,Zq,Q,.5); sheet(P,U,Zq,S,'arm_'+sd.lower(),Q['robe']//7,True,BL,5+sg); threads(P,U,Zq,LL,Q['threads']//6,BL,'arm_'+sd.lower(),30+sg)
    navel_skin(p); face(p,Q); skin(p,Q['head'],Q['hands'],Q['body'],1.30,sock=False,hide=False,sat=1.05); features2(p,Q); nails(p); Q.get('teeth') and teeth(p,.62,10)
    cap(p,HC,.005,-.9,Q['head']//3,low=.004); (sadako if Q.get('sadako') else strands)(p,Q,HC); save('banshee')
def joints(J):
    """where the game bends her (scripts/view/banshee_moves.gd), from the pivot of the part it's in"""
    p=GAME['p']; S=.868; g=lambda v:(np.asarray(v,float)[[0,2,1]]*[1,1,-1]*S).round(4).tolist(); k=1+p.C['bighand']; M={}; n=J['neck02']; h=J['head']
    for s,q in(('l','L'),('r','R')): a,w=J['upperarm01.'+q],J['wrist.'+q]; M['elbow_'+s]=g(J['lowerarm01.'+q]-a); M['wrist_'+s]=g(w-a); M['knuckle_'+s]=g(w+(J['finger3-1.'+q]-w)*k-a)
    M['mouth']=g(p.lips-n); M['mouth_w']=float(.0215*p.bh*S); M['jaw']=g(h+(J['jaw']-h)*p.bh-n); GAME['meta']=M; print('JOINTS',M); return {}

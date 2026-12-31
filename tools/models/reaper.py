"""The Death that roams the maps, finer than the crowd: there is only ever one of it. Its cloth is simulated by Blender on the
body it hides (`fall`), then worn out and torn; a real skull, real hand bones, an old farm scythe"""
from cast import *
import cast,real
from chars import mac
from banshee import clip,lens,Body,ribs,spine
OLD=G(.77,.70,.57); DUST=G(.23,.215,.205); CLOTH=G(.125,.118,.122); IRON=G(.20,.19,.19); BLADE=G(.56,.58,.61); RUST=G(.26,.13,.07); ASH=G(.25,.185,.13)
FINE=dict(skull=4600,robe=8200,mantle=2700,hood=3300,sleeve=1700)
def grid(n,m,wrap):
    """rows x columns -> quads"""
    return [(i*m+j,(i+1)*m+j,(i+1)*m+(j+1)%m,i*m+(j+1)%m) for i in range(n-1) for j in range(m if wrap else m-1)]
def finer(P,n2,m2,wrap):
    """the same surface with more points, smooth between them"""
    from scipy.ndimage import map_coordinates
    n,m=P.shape[:2]; pad=6; Q=np.concatenate([P[:,-pad:],P,P[:,:pad]],1) if wrap else P; y=np.linspace(0,n-1,n2); x=np.arange(m2)*m/m2+pad if wrap else np.linspace(0,m-1,m2); g=np.meshgrid(y,x,indexing='ij'); return np.stack([map_coordinates(Q[...,k],g,order=3,mode='nearest') for k in range(3)],-1)
def fall(P,wrap,pin,solid_,frames=70,grow=.06,step=2.4,**k):
    """`settle` on a coarser cloth than the one that's drawn: many times quicker, and it folds the same"""
    import time; t=time.time(); n,m=P.shape[:2]; n1,m1=int(n/step),int(m/step); y=np.linspace(0,n-1,n1); x=np.arange(m1)*m/m1 if wrap else np.linspace(0,m-1,m1); yi,xi=np.round(y).astype(int),np.round(x).astype(int)%m
    pin=np.asarray(pin); near=lambda i,j:pin[max(i-1,0):i+2].max(0)[j]; w=np.array([[near(i,j) for j in xi] for i in yi]); P=P[yi][:,xi]
    import hashlib; memo='/tmp/cloth_%s.npy'%hashlib.md5(P.round(4).tobytes()+w.round(3).tobytes()+repr((frames,grow,sorted(k.items()),[len(q[0]) for q in solid_])).encode()).hexdigest()      # falls once: the next runs reuse it
    if os.path.exists(memo): Q=np.load(memo)
    else: Q=settle(P,wrap,w,solid_,frames,grow,**k); np.save(memo,Q)
    print('  in %.0f s'%(time.time()-t),flush=True); return finer(Q,n,m,wrap)
def settle(P,wrap,pin,solid_,frames=70,grow=.06,wind=(0,0,0),stiff=6.,mass=.25,gap=.008,gravity=1.):
    """lets a cloth fall on what's under it. `pin`: how firmly each point is held; `grow`: how much more cloth there is than
    room for it, which is what makes the folds"""
    n,m=P.shape[:2]; sc=bpy.context.scene; o=mesh('cloth',P.reshape(-1,3),grid(n,m,wrap)); g=o.vertex_groups.new(name='pin')
    for i,w in enumerate(np.asarray(pin,float).ravel()):
        if w>0: g.add([i],float(min(w,1)),'REPLACE')
    hard=[]
    for v,f in solid_:
        b=mesh('under',v,f); dec(b,2200); c=b.modifiers.new('c','COLLISION'); b.collision.thickness_outer=gap; b.collision.cloth_friction=12; b.collision.damping=.8; hard.append(b)
    c=o.modifiers.new('cloth','CLOTH'); s=c.settings; s.quality=6; s.mass=mass; s.tension_stiffness=s.compression_stiffness=25; s.shear_stiffness=8; s.bending_stiffness=stiff; s.air_damping=2.; s.vertex_group_mass='pin'; s.pin_stiffness=1.; s.shrink_min=-grow; s.effector_weights.gravity=gravity
    c.collision_settings.distance_min=gap; c.collision_settings.collision_quality=3; c.collision_settings.use_self_collision=True; c.collision_settings.self_distance_min=.004
    if any(wind): w=bpy.data.objects.new('w',None); w.field.type if w.field else None
    sc.gravity=(wind[0],wind[1],-9.81); sc.frame_start=1; sc.frame_end=frames; c.point_cache.frame_start=1; c.point_cache.frame_end=frames
    for k in range(1,frames+1): sc.frame_set(k)
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q=np.empty(len(e.data.vertices)*3); e.data.vertices.foreach_get('co',q); q=q.reshape(n,m,3).copy()
    for b in [o]+hard: bpy.data.objects.remove(b)
    sc.frame_set(1); print('FALL',q.reshape(-1,3).min(0).round(2),q.reshape(-1,3).max(0).round(2)); assert np.isfinite(q).all() and np.abs(q).max()<4; return q
def cloth(P,S,wrap,tris,pt,col=CLOTH,seed=0,worn=None,thick=0.):
    """the fallen cloth: torn where S>0, lighter where it's rubbed (ridges, rims), darker in its folds"""
    n,m=P.shape[:2]; f=[]
    for a,b,c,d in grid(n,m,wrap): f+=[[a,b,c],[a,c,d]] if (a+a//m)%2 else [[a,b,d],[b,c,d]]
    k=np.roll(P,1,1)+np.roll(P,-1,1)-2*P if wrap else np.concatenate([P[:,:1]*0,P[:,:-2]+P[:,2:]-2*P[:,1:-1],P[:,:1]*0],1)
    du=np.gradient(P,axis=1); 
    if wrap: du=(np.roll(P,-1,1)-np.roll(P,1,1))/2
    N_=np.cross(du,np.gradient(P,axis=0)); N_/=np.maximum(np.linalg.norm(N_,axis=2,keepdims=True),1e-9); c0=P.mean(1,keepdims=True); N_*=np.sign(((P-c0)*N_).sum(2).mean()+1e-9)
    fv=P.reshape(-1,3)[np.array(f)]; fn=np.cross(fv[:,1]-fv[:,0],fv[:,2]-fv[:,0])
    if (fn*N_.reshape(-1,3)[np.array(f)[:,0]]).sum()<0: f=[t[::-1] for t in f]                  # the outside is the side that's lit
    ridge=-(k*N_).sum(2)/np.maximum(np.linalg.norm(du,axis=2),1e-6)
    v,f,S2=clip(P.reshape(-1,3),f,S.ravel()); R_=np.concatenate([ridge.ravel(),np.zeros(len(v)-n*m)]); use=np.unique(np.array(f)); idx=np.full(len(v),-1); idx[use]=np.arange(len(use)); f=[tuple(int(idx[q]) for q in t) for t in f]
    o=mesh('c',v[use],f,{'S':S2[use],'R':R_[use]}); n0=len(o.data.polygons); a=o.modifiers.new('d','DECIMATE'); a.ratio=min(1,tris/n0); a.use_collapse_triangulate=True; ev(o); v=co(o); S=get(o,'S'); R_=get(o,'R'); f=np.array([list(q.vertices) for q in o.data.polygons]); bpy.data.objects.remove(o)
    ct=v[f].mean(1); e=S[f].max(1); r=R_[f].mean(1); c=np.tile(np.asarray(col),(len(f),1)); c=mix(c,c*.40,ss(-.1,.45,fbm(ct,3,4.5,seed+2))*.75); c=mix(c,c*[1.35,1.2,1.0],ss(.0,.5,fbm(ct,3,9,seed+5))*.6)
    c=mix(c,DUST,ss(.03,.30,r)*.42*ss(-.5,.3,fbm(ct,2,26,seed))); c=mix(c,c*.35,ss(.03,.35,-r)*.7); c=mix(c,DUST*1.15,ss(-.012,-.001,e)*.6)
    if worn is not None: c=worn(ct,c)
    with part(pt): emit(v,f,c,0,1,.07)
    real.MADE[len(A)-1]=real.CLOTH_; print('CLOTH',pt,len(f))
def lathe(pts,rs,col,n=10,pt='body',made=real.BONE_,squash=None,jit=.05):
    """a round thing along a line, with a radius for each point"""
    pts=np.asarray(pts,float); V=[]; f=[]; u=None; k=len(pts)
    for i,q in enumerate(pts):
        d=norm(pts[min(i+1,k-1)]-pts[max(i-1,0)]); u=norm(np.cross(d,[.3,.2,1] if abs(d[2])<.9 else [1,.1,0])) if u is None else norm(u-d*(u@d)); w=np.cross(d,u); an=np.arange(n)*2*np.pi/n; V+=list(q+rs[i]*(np.cos(an)[:,None]*u+np.sin(an)[:,None]*w))
    for i in range(k-1):
        for j in range(n): a,b=i*n+j,i*n+(j+1)%n; f+=[[a,b,a+n],[b,b+n,a+n]]
    V+=[pts[0],pts[-1]]
    for j in range(n): f+=[[k*n,(j+1)%n,j],[k*n+1,(k-1)*n+j,(k-1)*n+(j+1)%n]]
    V=np.array(V); f=np.array(f); c=np.asarray(col,float); c=c(V[f].mean(1)) if False else c
    if c.ndim==2: c=np.concatenate([np.repeat((c[:-1]+c[1:])/2,2*n,0),np.stack([c[0],c[-1]]*n)])
    with part(pt): emit(V,f,c,0,0,jit)
    real.MADE[len(A)-1]=made
def boned(a,b,r,pt,n=9,ends=(1.55,1.4),col=OLD):
    """one bone of a hand: narrow in its middle, a knuckle at each end, stained near the joints"""
    a,b=np.asarray(a,float),np.asarray(b,float); t=np.array([0,.025,.075,.15,.28,.5,.72,.86,.94,.98,1.]); w=np.array([.30*ends[0],.82*ends[0],ends[0],ends[0]*.86,1.02,.86,.98,ends[1]*.88,ends[1],.80*ends[1],.28*ends[1]]); sag=np.array([0,0,1.])*np.linalg.norm(b-a)*.045
    lathe([a+(b-a)*q+sag*math.sin(math.pi*q) for q in t],r*w,np.stack([np.asarray(col)*k*rg.uniform(.94,1.05) for k in(.42,.50,.66,.85,1.,1.08,1.,.85,.66,.50,.42)]),n,pt)
def hand(p,sd):
    J=p.J; w=J['wrist.'+sd]; pt='arm_'+sd.lower(); K=[[J[f'finger{i}-{j}.{sd}'] for j in(1,2,3)] for i in range(1,6)]; cen=np.mean([k[0] for k in K[1:]],0); fw=norm(cen-w); side=norm(K[1][0]-K[4][0]); nn=np.cross(fw,side)
    for i,k in enumerate(K):
        e=k[2]+norm(k[2]-k[1])*np.linalg.norm(k[2]-k[1])*(.95 if i else .85); base=w+fw*.030+side*(.018,.016,.005,-.006,-.017)[i]; r=(.0088,.0080,.0082,.0077,.0068)[i]*1.08
        boned(base,k[0],r,pt,10,(1.35,1.5)) if i else boned(base-side*.0+side*.008,k[0],r,pt,10,(1.3,1.45))
        boned(k[0],k[1],r*.98,pt,9); boned(k[1],k[2],r*.86,pt,9); q=k[2]; d=e-q
        lathe([q,q+d*.10,q+d*.4,q+d*.72,q+d*.9,q+d*1.08],[r*.7,r*1.15,r*.68,r*.60,r*.66,r*.06],np.stack([OLD*z for z in(.45,.65,.95,.8,.55,.35)]),8,pt)
    with part(pt):                                              # the wrist: eight small stones
        r=np.random.default_rng(4)
        for a in range(4):
            for b in range(2): q=w+fw*(.006+.019*b)+side*(-.018+.012*a)+nn*r.uniform(-.003,.003); ball(Fr(q,np.stack([side,fw,nn],1)@rot(*r.uniform(-25,25,3))),(0,0,0),(.0088,.0112,.0098),OLD*r.uniform(.55,.8),0,2); real.MADE[len(A)-1]=real.BONE_
    el=J['lowerarm01.'+sd]; boned(el+side*.012,w+side*.014-fw*.006,.0118,pt,10,(1.5,1.7)); boned(el-side*.012,w-side*.014-fw*.006,.0105,pt,10,(1.7,1.4)); boned(J['upperarm01.'+sd],el,.016,pt,10,(1.6,1.6))
def cranium(F,s):
    """a human skull, front along -Y, eyes at z=.02: s=1 is life size"""
    D=BLACK*.22; b=OLD*[1.0,.95,.87]; e=lambda c,r,sub=0,R=I3,q=b:E_(np.array(c)*s,np.array(r)*s,D if sub else q,R,sub); c=lambda p,q,r1,r2,sub=0,k=b:C_(np.array(p)*s,np.array(q)*s,r1*s,r2*s,D if sub else k,sub)
    P=[e((0,.045,.066),(.071,.088,.070)),e((0,-.004,.070),(.059,.060,.056)),e((0,.098,.042),(.052,.045,.048)),e((0,.045,.004),(.050,.066,.030))]      # the vault, the brow, the back of the head, its base
    for x in(-1,1):
        P+=[c((x*.010,-.066,.040),(x*.040,-.057,.043),.0085,.0085),c((x*.040,-.057,.043),(x*.052,-.040,.030),.0085,.0060),               # the brow ridge and its outer end
            c((x*.052,-.040,.030),(x*.050,-.043,.004),.0058,.0085),c((x*.050,-.043,.004),(x*.028,-.062,-.009),.0100,.0090),c((x*.028,-.062,-.009),(x*.0125,-.066,.006),.0072,.0058),c((x*.0125,-.066,.006),(x*.010,-.066,.038),.0055,.0072),   # round the eye, the cheekbone
            c((x*.051,-.040,.000),(x*.0665,-.006,-.002),.0068,.0046),c((x*.0665,-.006,-.002),(x*.0635,.028,.004),.0046,.0060),              # the arch of the cheek
            c((x*.022,-.058,-.012),(x*.021,-.054,-.034),.0125,.0110),c((x*.056,.034,-.004),(x*.050,.040,-.030),.0120,.0065)]                # the upper jaw, behind the ear
    P+=[c((0,-.076,.028),(0,-.069,.040),.0062,.0075),c((-.020,-.058,-.030),(.020,-.058,-.030),.0120,.0120),c((0,-.066,-.030),(0,-.070,-.022),.0075,.0045)]
    P+=[e((x*.0300,-.066,.0180),(.0195,.034,.0170),1,rot(0,x*10,x*-10)) for x in(-1,1)]+[c((x*.027,-.045,.018),(x*.017,-.012,.016),.013,.004,1) for x in(-1,1)]
    P+=[c((x*.0058,-.080,-.013),(x*.0022,-.075,.014),.0070,.0036,1) for x in(-1,1)]+[c((x*.0055,-.062,-.012),(x*.004,-.040,-.006),.008,.007,1) for x in(-1,1)]
    P+=[e((x*.080,-.012,.030),(.0170,.030,.034),1) for x in(-1,1)]+[e((x*.040,-.046,-.026),(.0085,.012,.009),1) for x in(-1,1)]                                                 # the temples, the hollow cheeks
    stain=lambda k:(lambda c_,n,q:mix(mix(q,q*[.52,.42,.32],ss(-.05,.55,fbm(c_,4,16/s,k))*.80),q*.25,(1-ss(.0,.030,np.abs(fbm(c_,3,11/s,k+9))))*ss(.0,.3,fbm(c_,2,6/s,k+3))*.55))
    kw=dict(k=.0095*s,res=.0031*s,bump=.0011*s,bs=55/s,F=F,sharp=.0016*s,jit=.04)
    with part('head'):
        n=len(A); sdf(P,int(FINE['skull']*.70),paint=stain(2),**kw)
        # the jaw hangs a little open
        a=math.radians(3.5); hinge=np.array([0,.012,-.012]); T=lambda q:hinge+np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]])@(np.array(q)-hinge); M=[]
        for x in(-1,1): M+=[c(T((x*.0540,.010,-.012)),T((x*.0510,.012,-.050)),.0058,.0085),c(T((x*.0500,-.010,-.020)),T((x*.0490,.000,-.052)),.0042,.0080),c(T((x*.0515,.002,-.022)),T((x*.0495,.006,-.054)),.0065,.0105),c(T((x*.0505,.008,-.056)),T((x*.0300,-.044,-.072)),.0085,.0088),c(T((x*.0300,-.044,-.072)),T((x*.0110,-.066,-.076)),.0092,.0098),c(T((x*.0300,-.040,-.062)),T((x*.0120,-.061,-.062)),.0070,.0070)]
        M+=[c(T((-.011,-.066,-.076)),T((.011,-.066,-.076)),.0088,.0088),c(T((-.012,-.061,-.062)),T((.012,-.061,-.062)),.0068,.0068),e(T((0,-.071,-.081)),(.0115,.0062,.0066))]
        sdf(M,int(FINE['skull']*.30),paint=stain(5),**kw)
        r=np.random.default_rng(8)                              # the teeth: one by one, worn, some missing
        for up in(1,0):
            for i in range(14):
                t=(i-6.5)/6.5; th=t*1.36; q=np.array([math.sin(th)*.0275,-.028-.0405*math.cos(th)**.9 if up else -.028-.0385*math.cos(th)**.9,-.0415 if up else -.0555]); w=(.0040 if abs(t)<.12 else .0033 if abs(t)<.3 else .0036 if abs(t)<.5 else .0044)
                if (up,i) in((1,3),(0,9),(0,2)): continue
                o=np.array([math.sin(th),-math.cos(th),0]); l=r.uniform(.0078,.0102); dz=np.array([0,0,1 if up else -1]); q=q if up else T(q); q=q+o*r.uniform(-.0008,.0008); lean=o*.10+r.normal(size=3)*[.08,.05,0]
                pts=[q+dz*l*.75,q+dz*l*.25,q-dz*l*.35+lean*.002,q-dz*l*.62+lean*.003]; col=mix(np.tile(OLD*.92,(4,1)),RUST*.8,np.array([.75,.35,.12,.30])*r.uniform(.7,1.2)); lathe([F(k*s) for k in pts],[w*s*.62,w*s*.95,w*s*1.0,w*s*.55],col,7,'head')
        for i in range(n,len(A)): real.MADE[i]=real.BONE_
        ball(F,(0,-.0520*s,-.001*s),np.array([.0085,.0120,.0120])*s,BLACK*.05,0,2); real.MADE[len(A)-1]=real.CLOTH_
        for x in(-1,1):
            ball(F,(x*.0288*s,-.0415*s,.0180*s),np.array([.0170,.0150,.0150])*s,BLACK*.05,0,2); real.MADE[len(A)-1]=real.CLOTH_                       # nothing but dark in there, and an ember
            ball(F,(x*.0282*s,-.0490*s,.0177*s),.0104*s,(.24,.006,.003),1,2); ball(F,(x*.0280*s,-.0545*s,.0175*s),.0068*s,(1,.035,.012),1,2)      # embers, deep in the sockets
def scythe(K,lo):
    """an old farm scythe: a crooked ash shaft, a blade forged by hand, eaten by rust but honed"""
    K=Fr(K.o,K.R@rot(0,0,-90)); r=np.random.default_rng(12); Z=np.linspace(-lo,.77,64); bend=lambda z:np.array([.020*math.sin((z+lo)*2.2)+.012*z,.010*math.sin(z*3.1+1),z]); k0=bend(0)*[1,1,0]; at=lambda z:K(bend(z)-k0*(1-min(abs(z)/.25,1)))
    rad=[(.0178+.0022*math.sin(z*17)+.0016*r.normal()+(.0045*math.exp(-((z+.62)/.03)**2)+.004*math.exp(-((z-.40)/.025)**2)))*(1 if abs(z)>.07 and abs(z+.42)>.07 else .95) for z in Z]
    lathe([at(z) for z in Z],rad,np.stack([mix(ASH[None]*r.uniform(.72,1.12),ASH*.3,np.array([.5 if z<-lo+.10 or r.random()<.16 else .12]))[0] for z in Z]),12,'arm_r',.3,jit=.13)
    wrap=lambda z0,z1,c,w:lathe([at(z)+(at(z+.01)-at(z))*0 for z in np.linspace(z0,z1,int((z1-z0)/.0065))],[.0215+(.0024 if i%2 else -.0008)+r.normal()*.0006 for i in range(int((z1-z0)/.0065))],np.stack([np.asarray(c)*(1.15 if i%2 else .45)*r.uniform(.85,1.1) for i in range(int((z1-z0)/.0065))]),12,'arm_r',w,jit=.06)
    wrap(.10,.215,G(.27,.19,.12),real.CLOTH_); wrap(-.335,-.235,G(.27,.19,.12),real.CLOTH_); wrap(.555,.632,G(.33,.28,.21),real.CLOTH_)
    lathe([at(z) for z in(-lo-.055,-lo-.02,-lo+.005,-lo+.04,-lo+.042)],[.002,.012,.0205,.0215,.018],IRON*.9,10,'arm_r',real.METAL)          # the spike at its foot
    lathe([at(z) for z in(.628,.632,.70,.704,.776,.782,.790)],[.019,.0265,.0265,.0240,.0240,.0265,.004],IRON,12,'arm_r',real.METAL)           # the collar the blade is wedged in
    with part('arm_r'):
        for z in(.655,.685,.74): [ball(K,bend(z)-k0*0+[sx*.0,sy*.026,0],(.006,.005,.006),IRON*1.5,0,1) for sx in(0,) for sy in(-1,1)]; real.MADE.update({len(A)-1:1.,len(A)-2:1.})
        # the blade: its back is thick, its edge thin and chipped
        ctrl=np.array([(-.005,.735,.050,.0090),(.10,.788,.072,.0082),(.24,.815,.086,.0075),(.40,.800,.083,.0066),(.56,.735,.071,.0056),(.69,.625,.053,.0045),(.775,.490,.030,.0032),(.812,.365,.004,.0012)]); n=46; T=np.linspace(0,len(ctrl)-1,n); cr=np.stack([np.interp(T,range(len(ctrl)),ctrl[:,q]) for q in range(4)],1)
        for _ in range(5): cr[1:-1]=(cr[:-2]+2*cr[1:-1]+cr[2:])/4
        nick=np.zeros(n); [nick.__setitem__(i,r.uniform(.004,.014)) for i in r.choice(np.arange(6,n-4),9,False)]; V=[]; f=[]; C=[]; prof=((0,.55),(.05,1.),(.16,.95),(.20,.42),(.55,.30),(.86,.17),(1.,.0)); m=len(prof)
        for i,(x,z,w,th) in enumerate(cr):
            d=norm(np.r_[cr[min(i+1,n-1)][:2]-cr[max(i-1,0)][:2],0]); inn=np.array([d[1],-d[0]]); inn=inn*np.sign(inn@np.array([.15-x,.0-z])+1e-9)
            for sy in(-1,1):
                for q,(a,t) in enumerate(prof): l=w*a-(nick[i] if a==1. else nick[i]*.4 if a>.8 else 0); V.append(K((x+inn[0]*l,sy*th*t+.0,z+inn[1]*l)))
        for i in range(n-1):
            for h in(0,1):
                for q in range(m-1): a=(i*2+h)*m+q; b=a+2*m; t=[[a,b,a+1],[a+1,b,b+1]]; f+=t if h else [x[::-1] for x in t]; C+=[prof[q][0]]*2
            a=i*2*m; f+=[[a,a+m,a+2*m],[a+m,a+3*m,a+2*m]]; C+=[0,0]
        V=np.array(V); f=np.array(f); C=np.array(C); ct=V[f].mean(1); c=np.tile(BLADE*.80,(len(f),1)); c=mix(c,RUST,ss(-.05,.35,fbm(ct,4,13,4))*.85*(C<.8)); c=mix(c,IRON*.55,ss(.05,.4,fbm(ct,3,24,9))*.7*(C<.8)); c=mix(c,BLADE*1.9,(C>.8)*.95); c=mix(c,BLOOD*.38,ss(.10,.25,fbm(ct*[1,1,.6],3,9,31))*(C>.3)*.85)
        nn=np.cross(V[f[:,1]]-V[f[:,0]],V[f[:,2]]-V[f[:,0]]); mid=np.array([K((x,0,z)) for x,z,_,_ in cr]); near=mid[np.argmin(((ct[:,None]-mid[None])**2).sum(-1),1)]; ax=K.R[:,1]; s_=((ct-near)@ax)*(nn@ax); fl=(s_<0)&(np.abs(nn@ax)>.3*np.linalg.norm(nn,axis=1)); f[fl]=f[fl][:,::-1]
        emit(V,f,c,0,0,.05); real.MADE[len(A)-1]=real.METAL
def tears(U,H,k,deep,seed):
    """how far up the hem is torn at each point round it (U: metres along the hem): long rags between narrow slits"""
    q=np.stack([U,U*0,U*0+seed],1); a=.5+.5*np.clip(fbm(q,2,k*.45,seed)*1.6,-1,1); s=1-ss(.0,.13,np.abs(fbm(q,1,k*.8,seed+7))); return deep*(.10+.42*a+.50*s*(.35+.65*a)+.05*fbm(q,2,k*7,seed+3))
def death():
    p=person(dict(macro=mac(1,.55,.22,.10,.72),targets={'hands/*hand-fingers-length-incr':.5},bighead=1.02,bighand=0,bonehand=1.14,pose=[('spine04',[('x',10)]),('spine02',[('x',9)]),('neck01',[('x',3)]),('head',[('x',-27),('z',7),('y',5)]),('ik.R',((-.30,-.36,1.26),(-1.,.4,.9))),('grip.R',((-.46,-.10,.88),.021)),('meet.L',(lambda H,D,a:np.array(H)-np.array(D)*.33,(1.,.3,.6),None,.021,(-.9,-.5,-.3)))])); J=p.J; B=Body(p)
    d=p.dense; rr=get(d,'rest'); vb=co(d); Fd=[tuple(q.vertices) for q in d.data.polygons]; hx=p.jr['neck01'][2]
    def cutout(keep):
        f=[q for q in Fd if all(keep[i] for i in q)]; use=sorted({i for q in f for i in q}); ix={q:i for i,q in enumerate(use)}; return vb[use],[tuple(ix[i] for i in q) for q in f]
    trunk=cutout((np.abs(rr[:,0])<.225)|(rr[:,2]<p.jr['spine05'][2]+.02)&(np.abs(rr[:,0])<.32)); r=np.random.default_rng(3)
    # the bones that show
    spine(B,'spine04','neck02',OLD*.75,.62,-.012)
    for i in range(8):
        o=J['spine04']+(J['neck01']-J['spine04'])*(.80-.74*i/7)+B.fw*.045; e_=166 if i<5 else 166-20*(i-4)
        for sx in(1,-1): Q=np.array([B.ring(o,sx*q,.135-(.022 if i==0 else 0),.013,.075) for q in np.linspace(12,e_,16)]); Q[1:-1]=(Q[:-2]+2*Q[1:-1]+Q[2:])/4; lathe(Q,.0074*np.interp(np.linspace(0,1,16),[0,.08,.5,.9,1],[.7,1.1,1.05,.95,.6 if i<5 else .15]),np.stack([OLD*k*rg.uniform(.95,1.03) for k in np.interp(np.linspace(0,1,16),[0,.5,.85,1],[.35,.80,.75,.45])]),7)
    with part('body'):
        bs=[B.ring(J['spine04']+(J['neck01']-J['spine04'])*t+B.fw*.045,180,.14,.010) for t in(.45,.62,.8,.95)]; sdf([C_(a,b,w,w2,OLD*.8) for a,b,w,w2 in zip(bs,bs[1:],(.010,.014,.017),(.014,.017,.021))],300,k=.01,res=.006,bump=.002); real.MADE[len(A)-1]=real.BONE_
    for sd in'LR': boned(bs[-1]+B.up*.012,J['upperarm01.'+sd]+B.up*.018,.0095,'body',9); hand(p,sd)
    print('BONES',flush=True); s=1.27; H_=Fr(p.head((0,.010,-.004)),p.head.R); cranium(H_,s); print('SKULL',flush=True)
    # ---- the robe, from the neck to below the feet, tied at the waist
    M,N=260,150; an=np.arange(M)*2*np.pi/M; nk=J['neck01']; wa=J['spine04']; sh=(J['upperarm01.L']+J['upperarm01.R'])/2; key=[(nk+[0,.005,.035],.075,.080),(sh+[0,.005,.060],.165,.115),(sh+[0,.015,-.03],.235,.150),(J['spine02']+[0,.01,-.02],.225,.175),(wa+[0,.01,.05],.185,.155),(wa+[0,.01,-.02],.165,.138),(wa+[0,.02,-.13],.235,.200),(np.array([0,wa[1]+.06,.62]),.36,.34),(np.array([0,wa[1]+.12,.18]),.50,.50),(np.array([0,wa[1]+.18,-.22]),.62,.66)]
    L=np.r_[0,np.cumsum([np.linalg.norm(b[0]-a[0])+abs(b[1]-a[1])*.6 for a,b in zip(key,key[1:])])]; l=np.linspace(0,L[-1],N); cc=np.stack([np.interp(l,L,[q[0][k] for q in key]) for k in range(3)],1); rx=np.interp(l,L,[q[1] for q in key]); ry=np.interp(l,L,[q[2] for q in key]); belt=int(np.argmin(np.abs(l-L[5])))
    for _ in range(6):
        for q in(cc,rx,ry): q[1:-1]=(q[:-2]+2*q[1:-1]+q[2:])/4
    fold=np.exp(-((np.arange(N)-belt)/7.)**2); wob=1+(.035*fold[:,None]*np.cos(an*26)+.085*ss(L[5],L[8],l)[:,None]*np.cos(an*12+1.6*np.sin(an*2)+.7*np.sin(an*5)))
    P=np.stack([cc[:,:1]+rx[:,None]*wob*np.cos(an),cc[:,1:2]+ry[:,None]*wob*np.sin(an),np.repeat(cc[:,2:],M,1)],-1); pin=np.zeros((N,M)); pin[:3]=1; pin[belt-1:belt+2]=1
    P=fall(P,True,pin,[trunk],80,.07,wind=(.8,2.6,0)); g=np.array([math.atan2(math.sin(q),math.cos(q)) for q in an+np.pi/2]); U=np.tile(g*.42,(N,1)); Z=P[...,2]; zl=np.repeat((L[-1]-l)[:,None],M,1)
    S=np.repeat(tears(g*.42,0,10,.62,3)[None]+.20,N,0)-zl; S=np.maximum(S,lens(U.ravel(),zl.ravel(),[(r.uniform(-1.3,1.3),r.uniform(.25,1.0),r.uniform(.010,.045),r.uniform(.004,.012),.004) for _ in range(34)]).reshape(N,M))
    lt=np.repeat(l[:,None],M,1); open_=.050*np.sqrt(np.clip(1-((lt-L[2]*.92)/(L[5]*.44))**2,0,1))*2.0-np.abs(U+.010*np.sin(lt*31))+.012*fbm(np.stack([U.ravel()*0,U.ravel()*0,lt.ravel()],1),2,26,8).reshape(N,M); S=np.maximum(S,np.where((lt>L[1]*.3)&(lt<L[5]*.90),open_,-1))     # open on the ribs
    dirt=lambda ct,c:mix(c,G(.21,.18,.15),(1-ss(.0,.55,ct[:,2]))*ss(-.35,.35,fbm(ct,3,8,14))*.55); cloth(P,S,True,FINE['robe'],'body',seed=3,worn=dirt)
    rope=[P[belt,j]+norm((P[belt,j]-cc[belt])*[1,1,0])*.010 for j in range(0,M,4)]; rope+=rope[:1]
    def cord(q,w,pt='body',c=G(.30,.25,.18)): q=np.array(q); k=len(q); lathe(q,[w*(1.12 if i%2 else .84) for i in range(k)],np.stack([c*(1.05 if i%2 else .45) for i in range(k)]),7,pt,real.CLOTH_)
    fine=lambda q,n:np.stack([np.interp(np.linspace(0,1,n),np.linspace(0,1,len(q)),np.array(q)[:,k]) for k in range(3)],1)
    cord(fine(rope,150),.0100); cord(fine([q-[0,0,.019] for q in rope],150),.0095); fr=P[belt:,int(M*.71)]; hang=[fr[min(i,len(fr)-1)]+[0,-.022,0] for i in range(0,34,3)]; cord(fine(hang,60),.0085); cord(fine([q+[-.03-.02*i/9,-.004,.0] for i,q in enumerate(hang[:9])],46),.0080)
    # ---- the sleeves
    for sd,sg in(('L',1),('R',-1)):
        a,b,c=J['upperarm01.'+sd],J['lowerarm01.'+sd],J['wrist.'+sd]; arm=cutout((np.sign(rr[:,0])==sg)&(np.abs(rr[:,0])>.225)&(np.abs(rr[:,0])<abs(p.jr['wrist.'+sd][0])+.02)&(rr[:,2]>.7)); n,m=70,96; l1,l2=np.linalg.norm(b-a),np.linalg.norm(c-b); tot=l1+l2*.97; q0=np.arange(m)*2*np.pi/m; P=np.zeros((n,m,3)); ps=lambda t:a+(b-a)*t/l1 if t<l1 else b+(c-b)*(t-l1)/l2
        for i,t in enumerate(np.linspace(-.03,tot,n)):
            q=(ps(max(t-.05,-.03))+ps(t)+ps(min(t+.05,tot)))/3; dd=norm(ps(min(t+.04,tot))-ps(max(t-.05,-.03))); x=norm(np.cross(dd,[0,0,1])); y=np.cross(x,dd); y*=np.sign(y[2]); w=np.interp(t/tot,[0,.2,.55,.8,1],[.078,.078,.092,.120,.155]); drop=np.interp(t/tot,[0,.5,1],[0,.02,.10]); P[i]=q+w*(np.cos(q0)[:,None]*x+np.sin(q0)[:,None]*y)-np.array([0,0,1])*(drop*.55+drop*(np.sin(q0)<0)*-np.sin(q0)*.9)[:,None]
        pin=np.zeros((n,m)); pin[:4]=1; P=fall(P,True,pin,[arm],60,.035,wind=(.3,1.2,0),stiff=16.); zl=np.repeat((np.linspace(tot+.03,0,n))[:,None],m,1); u=np.where(q0>np.pi,q0-2*np.pi,q0)*.13; S=np.repeat(tears(u,0,14,.13,5+sg)[None],n,0)-zl; S=np.maximum(S,lens(np.tile(u,n),zl.ravel(),[(r.uniform(-.4,.4),r.uniform(.08,.35),r.uniform(.008,.022),r.uniform(.003,.007),.002) for _ in range(9)]).reshape(n,m)); cloth(P,S,True,FINE['sleeve'],'arm_'+sd.lower(),CLOTH*.97,seed=8+sg)
    # ---- a short cape on its shoulders, then the hood
    m,n=240,70; an=np.arange(m)*2*np.pi/m; key=[(nk+[0,.005,.075],.115,.120),(nk+[0,.005,.050],.150,.145),(sh+[0,.005,.095],.220,.180),(sh+[0,.012,.02],.292,.212),(sh+[0,.025,-.20],.345,.265)]; L=np.r_[0,np.cumsum([np.linalg.norm(b[0]-a[0])+abs(b[1]-a[1])*.7 for a,b in zip(key,key[1:])])]; l=np.linspace(0,L[-1],n); cc=np.stack([np.interp(l,L,[q[0][k] for q in key]) for k in range(3)],1); rx=np.interp(l,L,[q[1] for q in key]); ry=np.interp(l,L,[q[2] for q in key]); w=1+.045*np.cos(an*9+np.sin(an*3))*np.linspace(0,1,n)[:,None]**1.5
    P=np.stack([cc[:,:1]+rx[:,None]*w*np.cos(an),cc[:,1:2]+ry[:,None]*w*np.sin(an),np.repeat(cc[:,2:],m,1)-(.17*np.clip(-np.sin(an),0,1)**1.3)*np.linspace(1,.45,n)[:,None]],-1); pin=np.zeros((n,m)); pin[:2]=1; P=fall(P,True,pin,[trunk],60,.02,gap=.020,stiff=30.); g=np.array([math.atan2(math.sin(q),math.cos(q)) for q in an+np.pi/2])
    zl=np.repeat((L[-1]-l)[:,None],m,1); U=np.tile(g*.30,(n,1)); S=np.repeat(tears(g*.30,0,13,.17,11)[None],n,0)-zl; S=np.maximum(S,lens(U.ravel(),zl.ravel(),[(r.uniform(-.9,.9),r.uniform(.08,.25),r.uniform(.008,.025),r.uniform(.003,.007),.002) for _ in range(14)]).reshape(n,m)); S=np.maximum(S,ss(.02,.35,1-zl/L[-1]).reshape(n,m)*.075-np.abs(U+.012)); cloth(P,S,True,FINE['mantle'],'body',CLOTH*1.04,seed=21)
    hood(p,H_,s)
    CUR[0]='arm_r'; scythe(held(p,'R'),.95); CUR[0]=None
    print('ALL',flush=True); cast.save('death')
def hood(p,H_,s):
    """a deep hood: an arch of cloth from the brow, over the head, down to the nape; its foot goes round the neck"""
    n,m=78,150; nk=p.J['neck01']; back=nk+[0,.115,.035]; W=lambda q:H_(np.array(q)*s); at=lambda t,x,y:np.array([np.interp(t,x,[q[k] for q in y]) for k in range(3)])
    T0=[W((0,-.128,.128)),W((0,-.085,.147)),W((0,-.020,.158)),W((0,.070,.158)),W((0,.150,.120)),(W((0,.185,.045))+back)/2+[0,.030,.012],back]; tx=[0,.13,.30,.50,.68,.86,1]
    M0=[(.092,-.112,-.012),(.102,-.080,-.005),(.108,-.010,.0),(.110,.060,-.010),(.095,.120,-.025),nk+[.060,.105,.055],back+[.006,0,-.01]]
    P=np.zeros((n,m,3)); V=np.linspace(-1,1,m)
    for i,t in enumerate(np.linspace(0,1,n)):
        T_=at(t,tx,T0); M2=[at(t,tx,[W((g*q[0],q[1],q[2])) if len(q)==3 and i_<5 else np.array(q)*[g,1,1] for i_,q in enumerate(M0)]) for g in(1,-1)]; a=math.radians(np.interp(t,[0,.5,1],[28,100,180])); E1=nk+np.array([.150*math.sin(a),-.150*math.cos(a)*(1 if a>1.57 else 1.0),.045-.150*max(math.cos(a),0)]); e=1.
        for j,u in enumerate(V):
            v=abs(u); sg=1 if u>0 else -1; M_=M2[0 if sg>0 else 1]; E2=E1*[sg,1,1]
            if v<.55: b=v/.55*math.pi/2; q=np.array([T_[0]+(M_[0]-T_[0])*math.sin(b),0,0])+np.array([0,1,1])*(T_*math.cos(b)**.9+M_*(1-math.cos(b)**.9))
            else: k=(v-.55)/.45; k2=k*k*(3-2*k); q=M_*(1-k2)+E2*k2
            P[i,j]=q
    for _ in range(4): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4; P[:,1:-1]=(P[:,:-2]+2*P[:,1:-1]+P[:,2:])/4
    v=np.abs(V); pin=np.zeros((n,m)); pin[0]=np.where(v<.55,.9,.6); pin[1:3]=np.where(v<.4,.5,0); pin[:,:3]=1; pin[:,-3:]=1; pin[-2:]=1
    b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=4,radius=1); q=np.array([k.co[:] for k in b.verts]); f=[tuple(k.index for k in t.verts) for t in b.faces]; b.free(); head=H_((q*np.array([.074,.100,.082])+np.array([0,.030,.055]))*s)
    P=fall(P,False,pin,[(head,f)],45,.075,gap=.008,stiff=1.5,gravity=.8); d0=np.repeat(np.linspace(0,.34,n)[:,None],m,1); U=np.tile(V*.40,(n,1)); q=np.stack([U.ravel(),U.ravel()*0,U.ravel()*0],1); S=(.005+.010*fbm(q,3,22,6)).reshape(n,m)-d0; S=np.maximum(S,lens(U.ravel(),d0.ravel(),[(.17,.07,.018,.005,.002),(-.24,.14,.022,.006,.003),(.05,.21,.012,.004,.001),(-.09,.045,.010,.003,.001)]).reshape(n,m))
    nr=np.cross(np.gradient(P,axis=1),np.gradient(P,axis=0)); nr/=np.maximum(np.linalg.norm(nr,axis=2,keepdims=True),1e-9); nr*=np.sign((nr*(P-P.mean((0,1)))).sum(2).mean()); hem=np.exp(-((d0-.020)/.007)**2)*.0050-np.exp(-((d0-.031)/.004)**2)*.0030; P=P+nr*hem[...,None]   # a sewn hem round the face
    cloth(P,S,False,FINE['hood'],'head',CLOTH*1.06,seed=33)

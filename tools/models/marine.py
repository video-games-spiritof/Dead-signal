from cast import *
from heroes_pal import PAL
def limbF(a,b,front=(0,-1,0)): z=norm(np.asarray(a)-b); y=-np.asarray(front,float); y=norm(y-z*(y@z)); return Fr(b,np.stack([np.cross(y,z),y,z],1))
def ik(a,t,l1,l2,pole):
    a,t=np.asarray(a,float),np.asarray(t,float); d=t-a; L=min(np.linalg.norm(d),(l1+l2)*.995); d=norm(d); x=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(l1*l1-x*x,0)); q=np.asarray(pole)-a; q=norm(q-d*(q@d)); return a+d*x+q*h,a+d*L
def loft(F,secs,col,n=12,p=2.8,jit=.07,twist=0.,gl=0):
    an=np.arange(n)*2*np.pi/n+twist; V=[]; cs=[]; f=[]
    for s in secs: z,rx,ry=s[:3]; cx,cy=(s[3],s[4]) if len(s)>4 else (0,0); c,q=np.cos(an),np.sin(an); V+=list(np.stack([cx+rx*np.sign(c)*np.abs(c)**(2/p),cy+ry*np.sign(q)*np.abs(q)**(2/p),np.full(n,z)],1))
    m=len(secs); C=col if isinstance(col,list) else [col]*(m-1)
    for i in range(m-1):
        for j in range(n): k=(j+1)%n; f+=[[i*n+j,i*n+k,(i+1)*n+k],[i*n+j,(i+1)*n+k,(i+1)*n+j]]; cs+=[C[i]]*2
    for i,b in((0,1),(m-1,0)):
        V.append(np.mean(V[i*n:i*n+n],0)); o=len(V)-1
        for j in range(n): k=(j+1)%n; f.append([o,i*n+k,i*n+j] if b else [o,i*n+j,i*n+k]); cs.append(C[0] if b else C[-1])
    V=np.array(V); f=np.array(f); t=V[f]
    if (np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])*t.mean(1)).sum()<0: f=f[:,::-1]
    emit(F(V),f,np.array(cs),gl,0,jit)
def slab(F,poly,d0,d1,col,inset=.0,gl=0):
    """a plate: polygon in x,z, from depth y=d0 (back) to d1 (front, smaller by inset)"""
    P=np.array(poly,float); c=P.mean(0); Q=c+(P-c)*(1-inset); hull([F((x,d0,z)) for x,z in P]+[F((x,d1,z)) for x,z in Q],col,gl)
def dome(F,r,col,trim,n=10,cut=0.,band=.17):
    """shoulder guard: a rounded shell, open side down, thick rim"""
    V=[];f=[];cs=[]; R=[(1.0,0.),(.985,.30),(.88,.60),(.62,.86),(.0,1.0)]
    for k,(q,z) in enumerate(R[:-1]):
        for j in range(n): a=j*2*np.pi/n; c,s=np.cos(a),np.sin(a); e=2/2.5; V.append([r[0]*q*np.sign(c)*abs(c)**e,r[1]*q*np.sign(s)*abs(s)**e,r[2]*z])
    V.append([0,0,r[2]*1.0])
    for k in range(3):
        for j in range(n): i=(j+1)%n; f+=[[k*n+j,k*n+i,(k+1)*n+i],[k*n+j,(k+1)*n+i,(k+1)*n+j]]; cs+=[trim if k==0 else col]*2
    for j in range(n): f.append([3*n+j,3*n+(j+1)%n,4*n]); cs.append(col)
    o=len(V); V.append([0,0,.02])
    for j in range(n): f.append([o,(j+1)%n,j]); cs.append(BLACK)
    emit(F(np.array(V)),f,np.array(cs))
    P=[F((r[0]*1.03*np.sign(np.cos(a))*abs(np.cos(a))**.8,r[1]*1.03*np.sign(np.sin(a))*abs(np.sin(a))**.8,.0)) for a in np.arange(n+1)*2*np.pi/n]; chain(W0,P,[.024]*(n+1),trim,5)
def hand(w,d,palm,col,dk,s=1.):
    F=look(w,d,-np.asarray(palm)); box(F,(0,-.055*s,0),(.125*s,.12*s,.085*s),col,.2); box(F,(0,-.05*s,.045*s),(.11*s,.09*s,.03*s),dk,.2)
    for i in range(4): x=(-.045+i*.030)*s; chain(F,[(x,-.11*s,.02*s),(x,-.155*s,-.01*s),(x,-.135*s,-.065*s)],[.019*s,.018*s,.015*s],dk,5)
    return F
def marine(who):
    q=PAL[who]; m,d,tr=q['main'],q['dark'],q['trim']; eye=q['eye']; un=G(.13,.13,.15); ST=G(.38,.39,.43); W=q['bulk']; H=q['h']
    lean=q.get('lean',.07); hipz=.98*H
    if GAME: q=dict(q,yaw=0.,look=2,toe=9,feet=((.215*W,-.02,0),(-.215*W,-.02,0)),hands=((-.42*W,-.40,1.30*H),(.42*W,-.40,1.30*H))); JT=GAME['jt']={}
    # ---- joints
    hip=lambda s:np.array([s*.165*W,.02,hipz]); foot={1:np.array(q['feet'][0]),-1:np.array(q['feet'][1])}; T=Fr((0,.02,hipz),rot(math.degrees(lean),0,q['yaw'])); C_h=.50*H
    sh=lambda s:T((s*.415*W,.02,C_h+.07)); rw,lw=[np.array(k,float) for k in q['hands']]
    # ---- legs
    for s in(1,-1):
        L_='l' if s>0 else 'r'; CUR[0]='leg_'+L_ if GAME else None; a=hip(s); an=foot[s]+[0,.03,.17]; kn,an=ik(a,an,.43*H,.43*H,a+[s*.35,-1.4,-.3]); tf=limbF(a,kn); L=np.linalg.norm(a-kn); loft(tf,[(-.02,.085*W,.09*W),(L*.5,.115*W,.12*W),(L*.95,.13*W,.13*W)],un,10)
        loft(tf,[(L*.16,.118*W,.120*W),(L*.42,.150*W,.150*W),(L*.80,.158*W,.155*W),(L*.88,.140*W,.14*W)],[m*.85,m*.85,m*.7],10); slab(tf,[(-.06*W,L*.30),(.06*W,L*.30),(.075*W,L*.72),(-.075*W,L*.72)],-.13*W,-.178*W,m,.18)
        CUR[0]='shin_'+L_ if GAME else None
        if GAME: JT['leg_'+L_]=a; JT['shin_'+L_]=kn
        sf=limbF(kn,an); L=np.linalg.norm(kn-an); loft(sf,[(-.02,.170*W,.185*W,0,.02),(L*.22,.185*W,.195*W,0,.02),(L*.62,.155*W,.165*W,0,.015),(L*.90,.120*W,.125*W)],[m*.8,m*.9,m*.8],10); slab(sf,[(-.055*W,L*.10),(.055*W,L*.10),(.085*W,L*.66),(0,L*.80),(-.085*W,L*.66)],-.15*W,-.215*W,m,.22); slab(sf,[(-.028*W,L*.18),(.028*W,L*.18),(.028*W,L*.30),(-.028*W,L*.30)],-.20*W,-.225*W,tr,.1)
        box(sf,(s*.165*W,.02,L*.36),(.05,.13,.16),d,.2); 
        for i in range(2): box(sf,(s*.195*W,.02,L*.32+i*.05),(.012,.09,.018),BLACK)
        kf=Fr(kn,sf.R); slab(kf.at((0,0,.01),x=-14),[(-.085*W,-.09),(.085*W,-.09),(.105*W,.02),(.06*W,.12),(-.06*W,.12),(-.105*W,.02)],-.08*W,-.195*W,tr,.35); ball(kf,(0,0,0),(.12*W,.12*W,.11*W),un)
        B=Fr(foot[s],rot(0,0,s*q.get('toe',13))); hull([B(k) for k in[(x*.135*W,y,0) for x in(-1,1) for y in(.17,-.24)]+[(x*.10*W,-.33,0) for x in(-1,1)]+[(x*.115*W,.15,.17) for x in(-1,1)]+[(x*.11*W,-.10,.17) for x in(-1,1)]+[(x*.10*W,-.30,.085) for x in(-1,1)]],d); hull([B(k) for k in[(x*.142*W,y,z) for x in(-1,1) for y,z in((-.13,.0),(-.255,.0),(-.15,.13),(-.25,.105))]+[(x*.105*W,-.345,z) for x in(-1,1) for z in(0,.075)]],m*.8); box(B,(0,-.07,.012),(.30*W,.50,.03),un)
    CUR[0]='body' if GAME else None
    loft(T,[(-.10,.16*W,.14*W),(.03,.215*W,.175*W),(.12,.19*W,.155*W),(.24,.225*W,.17*W)],[d,un,un],12); 
    for i in range(3): box(T,(0,-.158*W,.10+i*.045),(.20*W,.05,.032),ST*.7,.25)
    CUR[0]='pelvis' if GAME else None; loft(T,[(-.015,.235*W,.195*W),(.055,.235*W,.195*W)],d*1.2,12); box(T,(0,-.20*W,.02),(.13,.05,.095),tr,.2); hull([T(k) for k in((-.075,-.15,-.01),(.075,-.15,-.01),(-.075,-.21,-.02),(.075,-.21,-.02),(-.035,-.17,-.20),(.035,-.17,-.20),(-.035,-.12,-.19),(.035,-.12,-.19))],m*.85)
    for s in(1,-1): slab(Fr(T((s*.235*W,0,.0)),T.R@rot(0,s*-14,s*90)),[(-.115,.03),(.115,.03),(.095,-.19),(-.095,-.19)],.02,-.035,m*.9,.12); box(T,(s*.155*W,-.17*W,-.015),(.085,.07,.10),d*1.1,.2)
    CUR[0]='body' if GAME else None
    loft(T,[(.17,.235*W,.195*W,0,-.01),(.27,.315*W,.255*W,0,-.02),(.42,.375*W,.285*W,0,-.015),(.55,.365*W,.255*W,0,.01),(.63,.24*W,.19*W,0,.02)],[d,m*.85,m*.85,m*.8],14,3.2)
    for s in(1,-1):
        P=[(s*.022,.245),(s*.20*W,.265),(s*.315*W,.36),(s*.30*W,.505),(s*.12*W,.565),(s*.045,.52)]; slab(T,P,-.20*W,-.352*W,m,.20); slab(T,[(s*.09*W,.30),(s*.20*W,.315),(s*.235*W,.36),(s*.09*W,.345)],-.30*W,-.362*W,d,.08)
        for i in range(3): box(T,(s*(.115+i*.036)*W,-.366*W,.327+i*.006),(.016,.012,.036),BLACK)
        slab(T,[(s*.07*W,.19),(s*.21*W,.205),(s*.25*W,.27),(s*.05*W,.25)],-.18*W,-.27*W,m*.75,.15)
    slab(T,[(-.040,.27),(.040,.27),(.052,.44),(.0,.485),(-.052,.44)],-.24*W,-.352*W,tr,.15); slab(T,[(-.022,.315),(.022,.315),(.026,.41),(0,.435),(-.026,.41)],-.33*W,-.366*W,eye,.05,1)
    # collar
    nk=T((0,-.01,.62)); N=Fr(nk,T.R); K=[]; n=11
    for i in range(n):
        a=math.radians(-232+i*(284/(n-1))); a=-math.pi/2+math.radians(-165+i*330/(n-1)); back=(1+math.sin(a))/2; r0=.205*W**.5; hgt=.055+.165*back; K.append((np.array([r0*math.cos(a),r0*.98*math.sin(a),-.05]),np.array([(r0+.035)*math.cos(a),(r0+.035)*math.sin(a),hgt])))
    for (a0,a1),(b0,b1) in zip(K,K[1:]): u=.80; hull([N(k) for k in(a0,b0,a1,b1,a0*[u,u,1],b0*[u,u,1],a1*[.86,.86,1],b1*[.86,.86,1])],m*.9)
    chain(N,[k[1] for k in K],[.020]*n,tr,5)
    # ---- helmet
    CUR[0]='head' if GAME else None
    if GAME: JT['head']=N((0,0,0)); JT['top']=T((0,0,0))
    hd=Fr(N((0,-.035,.125)),rot(math.degrees(lean)*.3+q.get('look',4),0,q['yaw']*.2)); helm(who,hd,q)
    CUR[0]='body' if GAME else None
    if who=='gold': king(T,q,W)
    else: box(T,(0,.33*W,.36),(.46*W,.20,.46),d,.18); box(T,(0,.42*W,.35),(.17,.09,.40),un,.2); CUR.__setitem__(0,'rig' if GAME else None); [box(T,(0,.475*W,.21+i*.068),(.12 if GAME else .095,.018,.048),(1,1,1) if GAME else (.08,1,.40),.15,1) for i in range(5)]; CUR.__setitem__(0,'body' if GAME else None)
    for s in(1,-1) if who!='gold' else ():
        c=np.array([s*.215*W,.36*W,.50]); tube(T,c+[0,0,-.32],c+[0,0,.10],.085,.105,m*.8,9); tube(T,c+[0,0,.10],c+[s*.02,.03,.19],.105,.085,tr,9); tube(T,c+[s*.02,.03,.19],c+[s*.021,.032,.196],.062,.062,(.10,.012,.002),9,1); tube(T,c+[0,0,-.32],c+[0,0,-.36],.06,.05,ST,8)
    # ---- arms
    HF={}
    for s,w in((-1,rw),(1,lw)):
        a=sh(s); S_='l' if s>0 else 'r'; CUR[0]='upper_'+S_ if GAME else None; e,w=ik(a,w,.345*H,.335*H,a+q['pole'][0 if s<0 else 1]); u=limbF(a,e,(0,-1,.2)); L=np.linalg.norm(a-e); loft(u,[(-.02,.080*W,.080*W),(L*.6,.10*W,.10*W),(L,.10*W,.10*W)],un,9); loft(u,[(L*.10,.112*W,.112*W),(L*.52,.122*W,.122*W)],m*.8,10)
        CUR[0]='fore_'+S_ if GAME else None; ball(W0,e,(.098*W,)*3,ST*.6); f=limbF(e,w,norm(np.cross(w-e,[0,0,1]))*s*-1); L=np.linalg.norm(e-w); loft(f,[(.01,.118*W,.112*W),(L*.16,.142*W,.135*W),(L*.62,.150*W,.142*W),(L*.90,.112*W,.11*W)],[tr,m,m*.85],10); slab(f,[(-.05*W,L*.2),(.05*W,L*.2),(.06*W,L*.75),(-.06*W,L*.75)],-.11*W,-.175*W,d,.15); box(f,(0,-.178*W,L*.46),(.022,.012,.10),eye,.1,1)
        HF[s]=(w,norm(w-e)); FI={'l':0,'r':1}
        if GAME: JT['upper_'+S_]=(a,e); JT['fore_'+S_]=(e,w); hand(w,norm(w-e),norm(np.cross(norm(w-e),[0,0,1]))*(s),d*1.5+.01,d); CUR[0]='body'
        o=norm(T.R@np.array([s,-.05,.80])); y=T.R@np.array([0,1,0]); x=norm(np.cross(y,o)); P=Fr(a+o*.005+[0,0,-.005],np.stack([x,np.cross(o,x),o],1)); dome(P,(.215*W,.235*W,.215*W),m if who!='gold' else (tr if s>0 else DULL),tr if who!='gold' else (tr*.6 if s>0 else DULL*.6)); 
        P2=Fr(a+norm(T.R@np.array([s,-.02,.05]))*.075*W+[0,0,-.075],np.stack([np.cross(y,norm(T.R@np.array([s,0,.25]))),y*1.,norm(T.R@np.array([s,0,.25]))],1)); loft(P2,[(-.02,.155*W,.185*W),(.06,.150*W,.18*W),(.10,.11*W,.14*W)],m*.7,10)
        for i,wd in enumerate((.050,.018)): y0=-.035+i*.075; V=[]; # painted stripes over the shoulder
        if who!='gold': stripes(P,(.215*W,.235*W,.215*W),q['badge'])
    n0=len(A)
    if not GAME: tools(who,q,HF,T)
    elif who=='purple': robe([(T((0,.40,.17)),.27,.05),(T((0,.44,-.12)),.32,.07),(T((0,.50,-.40)),.35,.08),(T((0,.56,-.70)),.38,.09)],q['main']*.45,12,4,.16,.13,seed=4)
    CUR[0]=None
    for i,(v,f,c,g_,t_) in enumerate(A):
        if g_: continue
        ct=v[f].mean(1); k=c.mean(1,keepdims=True); c=k+(c-k)*.86; c=c*(.80+.10*(who=='white'))
        c=grime(ct,c,.62,4.2,seed=2); c=mix(c,np.array([.05,.035,.02]),(1-ss(.05,.55,ct[:,2]+.12*fbm(ct,2,6,5)))*.55)          # soot, mud
        chip=rg.random(len(f))<.010; c[chip]=c[chip]*.65+np.array([.10,.10,.105])*.35
        if i>=n0 or ct[:,2].mean()<.25: c=mix(c,G(.27,.03,.03),ss(.22,.32,fbm(ct,3,6,dict(red=11,green=13,white=15,purple=17,gold=19)[who])-(.12 if who in('red','white') else 0))*.8)
        A[i]=(v,f,c,g_,t_)
    save(who)
def stripes(P,r,col):
    for y0,y1 in((-.30,-.02),(.10,.22)):
        pts=[]
        for t in np.linspace(.35,2.45,7):
            for y in(y0,y1): z=math.sin(t); x=math.cos(t); k=math.sqrt(1-y*y); pts.append(P(np.array([x*r[0]*k*1.0,y*r[1],z*r[2]*k])*1.022+[0,0,.004]))
        pts=np.array(pts); f=[]
        for i in range(6): a=i*2; f+=[[a,a+1,a+3],[a,a+3,a+2]]
        emit(pts,f,col,0,1)
DULL=G(.40,.35,.41)
def king(T,q,W):
    """Gold's own: a fallen king. The scarf of his cape (the cape itself is cloth: scripts/view/cape.gd), a split sun on
    the chest, a tabard of plates, and behind his head a halo whose rays are broken (their stumps show his health)"""
    tr,cr,d=q['trim'],q['badge'],q['dark']
    box(T,(0,.23*W,.38),(.40*W,.12,.40),d,.18); box(T,(0,.31*W,.64),(.12,.08,.26),tr*.6,.2)
    N=11; chain(T,[(.225*math.cos(a),.02+.215*math.sin(a),.575+.05*math.sin(a)) for a in np.arange(N+1)*2*math.pi/N],[.075+.012*math.sin(i*2.6) for i in range(N)]+[.075],cr,7); ball(T,(0,-.225,.50),(.055,.035,.055),tr)
    c=T((0,-.350*W,.36)); F=Fr(c,T.R); ball(F,(0,-.005,0),(.060,.030,.060),tr)                       # the sun, cracked in two
    for i in range(7):
        a=math.pi/2+(i-3)*.62; o=np.array([math.cos(a),0,math.sin(a)]); t=np.array([-math.sin(a),0,math.cos(a)]); hull([F(o*.075+t*.020),F(o*.075-t*.020),F(o*.075+[0,-.022,0]),F(o*(.155 if i!=4 else .10))],tr)
    slab(F,[(-.010,-.07),(.004,-.07),(.022,.0),(.006,.07),(-.008,.07),(.006,.0)],-.0,-.040,BLACK)
    CUR[0]='pelvis' if GAME else None
    for i,(z0,z1,w) in enumerate(((.06,-.20,.125),(-.17,-.44,.115),(-.41,-.66,.100))): slab(T,[(-w,z1),(w,z1),(w*1.04,z0),(-w*1.04,z0)] if i<2 else [(-w,z1+.06),(0,z1-.05),(w,z1+.02),(w*1.04,z0),(-w*1.04,z0)],-.235-.012*i,-.285-.012*i,tr*(1-.14*i),.10); slab(T,[(-w*.5,z1+.05),(w*.5,z1+.05),(w*.5,z0-.05),(-w*.5,z0-.05)],-.27-.012*i,-.297-.012*i,cr,.05)
    for s in(-1,1): slab(T,[(s*.17,-.34),(s*.33,-.30),(s*.30,.05),(s*.15,.05)],.13,.20,d,.0); slab(Fr(T((s*.29*W,.02,0)),T.R@rot(0,0,s*90)),[(-.13,-.28),(.13,-.30),(.11,.06),(-.11,.06)],-.03,-.08,q['main']*.8,.12)
    CUR[0]='body' if GAME else None
    H=Fr(T((0,.25*W,.99)),T.R); M=22; chain(H,[(.30*math.cos(a),0,.30*math.sin(a)) for a in np.arange(M+1)*2*math.pi/M],[.024]*(M+1),tr*.85,5); tube(H,(0,.0,-.30),(0,.05,-.42),.030,.045,tr*.6,6)
    for i in range(7):
        a=math.pi/2+(i-3)*.60; o=np.array([math.cos(a),0,math.sin(a)]); t=np.array([-math.sin(a),0,math.cos(a)]); L=(.10,.06,.13,.30,.05,.17,.08)[i]
        hull([H(o*.29+t*.050+[0,y,0]) for y in(-.022,.022)]+[H(o*.29-t*.050+[0,y,0]) for y in(-.022,.022)]+([H(o*(.30+L))] if i==3 else [H(o*(.30+L*k)+t*x+[0,y,0]) for k,x in((1.,.030),(.6,-.026)) for y in(-.014,.014)]),tr if i==3 else DULL)
        CUR[0]='rig' if GAME else None; ball(H,o*.285+[0,.0,0],(.034,.036,.034),(1,1,1) if GAME else (1,.7,.2),1); CUR[0]='body' if GAME else None
def helm(who,F,q):
    m,d,tr,eye=q['main'],q['dark'],q['trim'],q['eye']; V=BLACK*.35
    loft(F,[(-.13,.092,.105,0,.0),(-.06,.128,.140,0,-.005),(.03,.138,.155,0,.0),(.10,.118,.138,0,.008),(.150,.066,.085,0,.015)],[d,m,m,m],12,2.5)
    if who=='red':   # wide wrap-round visor, respirator, lamp
        loft(F,[(-.022,.139,.150,0,-.018),(.052,.139,.150,0,-.018)],V,12,2.6); [box(F.at((sx*.052,-.160,.016),z=sx*17),(0,0,0),(.078,.018,.036),eye,.2,1) for sx in(-1,1)]; slab(F,[(-.105,.050),(.105,.050),(.085,.095),(-.085,.095)],-.09,-.178,m*1.05,.12)
        slab(F,[(-.062,-.125),(.062,-.125),(.080,-.03),(-.080,-.03)],-.08,-.185,tr*.8,.25); [box(F,(x,-.178,-.075),(.013,.02,.060),BLACK) for x in(-.027,0,.027)]; [tube(F,(sx*.07,-.115,-.085),(sx*.105,-.165,-.105),.034,.030,d,8) for sx in(-1,1)]; tube(F,(.135,-.02,.07),(.135,-.115,.075),.030,.036,d,8); tube(F,(.135,-.115,.075),(.135,-.119,.075),.029,.029,(1,.95,.8),8,1); slab(F,[(-.020,.13),(.020,.13),(.020,.172),(-.020,.172)],.10,-.12,q['badge'],.0)
    if who=='green': # welded bucket: four eyes, jaw like a digger
        slab(F,[(-.135,-.04),(.135,-.04),(.12,.12),(-.12,.12)],-.05,-.172,m*.95,.10); [box(F,(sx*.058,-.172,z),(w,.02,h),eye,.2,1) for sx in(-1,1) for z,w,h in((.016,.064,.032),(.073,.040,.022))]; [slab(F,[(sx*.02,.0-.008),(sx*.10,-.008),(sx*.10,.096),(sx*.02,.096)],-.12,-.170,V,.0) for sx in(-1,1)]
        slab(F,[(-.115,-.135),(.115,-.135),(.140,-.035),(-.140,-.035)],-.04,-.200,d*1.2,.12); [hull([F((x-.016,-.195,-.045)),F((x+.016,-.195,-.045)),F((x,-.18,-.045)),F((x,-.212,-.010))],ST_) for x in(-.09,-.045,0,.045,.09)]; [tube(F,(sx*.13,.0,.03),(sx*.185,.0,.03),.052,.042,tr,8) for sx in(-1,1)]
    if who=='white': # smooth mask, one vertical slit, a halo of antennae
        slab(F,[(-.072,-.13),(.072,-.13),(.122,.03),(.085,.135),(-.085,.135),(-.122,.03)],-.06,-.176,m*1.1,.28); slab(F,[(-.013,-.075),(.013,-.075),(.013,.105),(-.013,.105)],-.15,-.186,eye,.0,1); [slab(F,[(sx*.030,.012),(sx*.092,.030),(sx*.092,.050),(sx*.030,.036)],-.14,-.180,eye,.0,1) for sx in(-1,1)]
        for i in range(7): a=math.radians(-75+i*25); o=np.array([math.sin(a),0,math.cos(a)]); hull([F(k) for k in(o*.125+[.012*math.cos(a),.07,-.012*math.sin(a)],o*.125+[-.012*math.cos(a),.07,.012*math.sin(a)],o*.125+[0,.10,0],o*(.26 if i%2 else .215)+[0,.11,0])],tr)
    if who=='purple': # blade-shaped: keel, V visor, swept fins
        hull([F(k) for k in((0,-.215,-.055),(-.09,-.10,-.125),(.09,-.10,-.125),(-.125,-.06,.02),(.125,-.06,.02),(0,-.185,.035),(0,-.10,-.13))],m*.9); [slab(F,[(sx*.008,-.004),(sx*.120,.058),(sx*.120,.022),(sx*.008,-.034)],-.08,-.193,V,.0) for sx in(-1,1)]; [hull([F(k) for k in((sx*.012,-.208,.004),(sx*.012,-.208,-.030),(sx*.112,-.196,.064),(sx*.112,-.196,.034),(sx*.05,-.16,.01))],eye,1) for sx in(-1,1)]
        hull([F(k) for k in((0,-.19,.045),(-.018,-.10,.12),(.018,-.10,.12),(0,.06,.265),(0,.16,.24),(-.015,.10,.12),(.015,.10,.12))],tr); [hull([F(k) for k in((sx*.125,-.05,.05),(sx*.125,.04,.05),(sx*.125,-.01,-.02),(sx*.175,.16,.17),(sx*.15,.04,.07))],d*1.3) for sx in(-1,1)]
    if who=='gold': # a king's mask, cracked down one side
        slab(F,[(-.062,-.155),(.062,-.155),(.128,-.045),(.132,.075),(.080,.165),(-.080,.165),(-.132,.075),(-.128,-.045)],-.05,-.190,tr*1.08,.30)
        hull([F(k) for k in((-.018,-.185,.10),(.018,-.185,.10),(0,-.222,.045),(-.026,-.185,-.045),(.026,-.185,-.045),(0,-.226,-.035))],tr*.80)
        for sx in(-1,1): slab(F,[(sx*.026,.012),(sx*.100,.036),(sx*.100,.058),(sx*.026,.040)],-.15,-.187,V,.0); slab(F,[(sx*.036,.019),(sx*.090,.037),(sx*.090,.047),(sx*.036,.032)],-.15,-.192,eye,.0,1); slab(F,[(sx*.016,.050),(sx*.112,.072),(sx*.108,.092),(sx*.016,.070)],-.14,-.200,tr*.92,.1)
        slab(F,[(-.040,-.100),(.040,-.100),(.034,-.090),(-.034,-.090)],-.15,-.190,V,.0)
        [slab(F,[a,b,(b[0]+.012,b[1]+.002),(a[0]+.014,a[1])],-.12,-.196+.02*k,BLACK*.6,.0) for k,(a,b) in enumerate((((.070,.150),(.046,.098)),((.052,-.004),(.082,-.060)),((.082,-.060),(.058,-.110))))]
        hull([F(k) for k in((-.125,-.03,.10),(.125,-.03,.10),(-.10,.12,.08),(.10,.12,.08),(0,-.08,.185),(0,.09,.175))],d*1.2); chain(F,[(-.135,-.03,.06),(-.09,-.105,.155),(0,-.135,.185),(.09,-.105,.155),(.135,-.03,.06)],[.018]*5,tr*.8,5)
ST_=G(.55,.56,.60)
def katana(K):                                                # a katana: long wrapped handle, round guard, one curved edge (down)
    WR=G(.13,.10,.18); BL=G(.78,.80,.88)
    box(K,(0,.09,0),(.036,.36,.050),G(.62,.58,.50),.35)     # ray skin, under the wrap
    for i in range(8):
        y=.245-i*.043
        for sx in(-1,1): hull([K((sx*e,y+d+q,z)) for e in(.012,.0235) for d,z in((-.021,-.030),(.021,.030)) for q in(-.0125,.0125)],WR); hull([K((sx*e,y-d+q,z)) for e in(.012,.0225) for d,z in((-.021,-.030),(.021,.030)) for q in(-.0125,.0125)],WR*1.25)
    tube(K,(0,.262,0),(0,.30,0),.034,.030,GOLD*.8,8); tube(K,(0,-.082,0),(0,-.104,0),.088,.088,G(.16,.15,.17),12); tube(K,(0,-.088,0),(0,-.098,0),.096,.096,GOLD*.8,12); box(K,(0,-.125,.002),(.022,.05,.058),GOLD,.2)
    N=9; pts=[(-.14-1.12*t,.115*t*t) for t in np.linspace(0,1,N)]; h=lambda i:.031-.007*i/(N-1)
    for i,(a,b) in enumerate(zip(pts,pts[1:])):
        c=[(a[0],a[1],h(i)),(b[0],b[1],h(i+1))]
        hull([K((sx,y,z+w)) for sx in(-.0085,.0085) for y,z,w in c]+[K((sx,y,z-w*.15)) for sx in(-.0105,.0105) for y,z,w in c]+[K((sx,y,z-w*.62)) for sx in(-.006,.006) for y,z,w in c],BL)
        hull([K((sx,y,z-w*.60)) for sx in(-.0062,.0062) for y,z,w in c]+[K((0,y,z-w)) for y,z,w in c],(.62,.16,1),1)
    y,z=pts[-1]; w=h(N-1); hull([K((sx,y,z+w)) for sx in(-.0085,.0085)]+[K((sx,y,z-w*.62)) for sx in(-.006,.006)]+[K((0,y,z-w)),K((0,y-.075,z+w*1.45)),K((0,y-.045,z+w*.1))],BL*1.1)
def tools(who,q,HF,T):
    (R,rd),(L,ld)=HF[-1],HF[1]; d,m,eye=q['dark'],q['main'],q['eye']; ST=G(.40,.41,.45); g=d*1.5+.01
    if who in('red','green'):
        ax=norm(L-R); hand(R,rd,np.cross(ax,rd),g,d); hand(L,ld,-np.cross(ax,ld),g,d)
    if who=='red':
        K=look(R+rd*.09,(L+ld*.09)-(R+rd*.09)); box(K,(0,-.10,.05),(.10,.46,.13),ST*.6,.15); box(K,(0,-.08,.125),(.06,.34,.03),d,.2); [tube(K,(sx*.028,-.32,.065),(sx*.028,-.86,.065),.027,.025,ST,8) for sx in(-1,1)]; box(K,(0,-.50,.030),(.115,.22,.085),WOOD*1.1,.2); box(K,(0,-.84,.065),(.13,.06,.075),ST*.5,.2); box(K,(0,.22,.02),(.075,.24,.125),WOOD,.2); box(K,(0,.36,.01),(.08,.05,.15),BLACK*2,.2); box(K,(0,.02,-.05),(.05,.07,.13),un_); [tube(K,(.062,-.02-i*.045,.04),(.062,-.02-i*.045,.105),.016,.016,(.65,.06,.03),6) for i in range(5)]; box(K,(-.054,-.12,.06),(.008,.16,.025),eye,.1,1)
        B=Fr(T((.0,0,0)),T.R); tube(B,(-.25,.02,-.02),(-.25,.02,-.27),.030,.030,ST,6); box(B,(-.25,.02,-.30),(.05,.11,.08),ST*.8)
    if who=='green':
        K=look(R+rd*.09,(L+ld*.09)-(R+rd*.09)); OR=G(.78,.24,.08); box(K,(0,-.26,.0),(.24,.40,.25),OR,.2); box(K,(0,-.26,.14),(.16,.26,.05),OR*.6,.2); box(K,(.13,-.26,.0),(.04,.22,.16),ST*.6,.2); box(K,(0,-.03,.0),(.08,.14,.10),un_); [tube(K,(-.13,-.18-i*.06,.05),(-.17,-.18-i*.06,.09),.020,.022,ST,6) for i in range(3)]
        P=[(sx,y,z) for sx in(-.018,.018) for y,z in((-.44,-.085),(-.44,.085),(-1.22,.085),(-1.31,.035),(-1.31,-.035),(-1.22,-.085))]; hull([K(a) for a in P],ST_*1.1); slab(Fr(K.o,K.R@rot(0,90,0)),[(-.012,0),(.012,0),(.012,.01),(-.012,.01)],-.5,-1.1,BLACK)
        for i in range(12):
            for sz in(-1,1): y=-.48-i*.064; hull([K((0,y,sz*.08)),K((.018,y-.035,sz*.08)),K((-.018,y-.035,sz*.08)),K((0,y-.008,sz*.125))],BLOOD if i>5 else ST*.6)
    if who=='white':
        hand(R,rd,(0,0,1),g,d); K=look(R+rd*.10,(-.10,-1,.12)); box(K,(0,-.10,.07),(.13,.36,.13),m*.8,.2); tube(K,(0,-.28,.07),(0,-.46,.07),.055,.075,d*1.3,9); tube(K,(0,-.46,.07),(0,-.468,.07),.055,.055,eye,9,1); [box(K,(0,-.02-i*.075,.142),(.085,.040,.016),eye,.1,1) for i in range(3)]
        hand(L,ld,(0,0,-1),g,d); M=Fr(L+ld*.05+[0,0,.10]); loft(M,[(0,.14,.14),(.035,.165,.165),(.065,.10,.10)],[d*1.3,m*.8],10,2); ball(M,(0,0,.075),(.055,.055,.035),eye,1); [hull([M((.13*math.cos(a+k),.13*math.sin(a+k),z)) for k in(-.14,.14) for z in(.02,.045)]+[M((.215*math.cos(a),.215*math.sin(a),.01))],ST) for a in(.5,2.07,3.64,5.21)]
    if who=='purple':
        K=look(R+rd*.09,q['blade']); hand(R,rd,np.cross(K.R@np.array([0,-1,0]),rd),g,d); hand(L,ld,(1,0,0),g,d); katana(K)
        robe([(T((.05,.24,.60)),.24,.05),(T((.10,.36,.30)),.27,.06),(T((.14,.46,-.10)),.31,.07),(T((.17,.60,-.52)),.34,.08)],q['main']*.45,14,4,.18,.14,seed=4)
un_=G(.13,.13,.15)

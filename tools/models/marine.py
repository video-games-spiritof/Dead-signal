from cast import *
from heroes_pal import PAL
UN=G(.115,.115,.135); STL=G(.40,.41,.45); VOID=BLACK*.35; DULL=G(.40,.35,.41)
def limbF(a,b,front=(0,-1,0)): z=norm(np.asarray(a)-b); y=-np.asarray(front,float); y=norm(y-z*(y@z)); return Fr(b,np.stack([np.cross(y,z),y,z],1))
def ik(a,t,l1,l2,pole):
    a,t=np.asarray(a,float),np.asarray(t,float); d=t-a; L=min(np.linalg.norm(d),(l1+l2)*.995); d=norm(d); x=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(l1*l1-x*x,0)); q=np.asarray(pole)-a; q=norm(q-d*(q@d)); return a+d*x+q*h,a+d*L
def loft(F,secs,col,n=10,p=2.4,jit=.05):
    """a closed tube through sections (z, rx, ry[, cx, cy]); one colour, or one per interval"""
    if not isinstance(col,list) and np.max(col)<.022: CLOTH.append(len(A))
    an=np.arange(n)*2*np.pi/n+np.pi/n; V=[]; cs=[]; f=[]
    for s in secs: z,rx,ry=s[:3]; cx,cy=(s[3],s[4]) if len(s)>4 else (0,0); c,q=np.cos(an),np.sin(an); V+=list(np.stack([cx+rx*np.sign(c)*np.abs(c)**(2/p),cy+ry*np.sign(q)*np.abs(q)**(2/p),np.full(n,z)],1))
    m=len(secs); C=col if isinstance(col,list) else [col]*(m-1)
    for i in range(m-1):
        for j in range(n): k=(j+1)%n; f+=[[i*n+j,i*n+k,(i+1)*n+k],[i*n+j,(i+1)*n+k,(i+1)*n+j]]; cs+=[C[i]]*2
    for i,b in((0,1),(m-1,0)):
        V.append(np.mean(V[i*n:i*n+n],0)); o=len(V)-1
        for j in range(n): k=(j+1)%n; f.append([o,i*n+k,i*n+j] if b else [o,i*n+j,i*n+k]); cs.append(C[0] if b else C[-1])
    V=np.array(V); f=np.array(f); t=V[f]
    if (np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])*t.mean(1)).sum()<0: f=f[:,::-1]
    emit(F(V),f,np.array(cs),0,0,jit)
CLOTH=[]                                                                # pieces of the suit: the rest is steel
BARE=G(.52,.52,.53)
def rubbed(c): c=np.asarray(c,float); return c*.70+BARE*.24               # the paint is gone along the edges
def cut(pts,col,b=.007,edge=None,gl=0):
    """a solid plate with its corners cut off; the cuts are brighter, like paint worn off along the edges"""
    pts=np.asarray(pts,float); col=np.asarray(col,float); m=bmesh.new(); [m.verts.new(Vector(p)*20) for p in pts]; bmesh.ops.remove_doubles(m,verts=m.verts,dist=1e-3); bmesh.ops.convex_hull(m,input=m.verts); [m.verts.remove(x) for x in [q for q in m.verts if not q.link_faces]]
    bmesh.ops.dissolve_limit(m,angle_limit=math.radians(6),verts=m.verts,edges=m.edges); ed=[e for e in m.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(35)]
    r=bmesh.ops.bevel(m,geom=ed,offset=b*20,segments=1,profile=.5,affect='EDGES',clamp_overlap=True); worn=set(r['faces']); lay=m.faces.layers.int.new('w')
    for f in m.faces: f[lay]=int(f in worn)
    bmesh.ops.triangulate(m,faces=m.faces); m.verts.index_update(); V=np.array([x.co[:] for x in m.verts])/20; f=[[q.index for q in x.verts] for x in m.faces]; w=np.array([x[lay] for x in m.faces]); m.free()
    e=rubbed(col) if edge is None else np.asarray(edge,float); emit(V,outward(V,f),np.where(w[:,None]>0,e,col),gl,0,.05)
def plate(F,poly,d0,d1,col,inset=.0,b=.006,edge=None):
    """a plate: polygon in x,z, from depth y=d0 (back) to d1 (front, smaller by inset)"""
    P=np.array(poly,float); c=P.mean(0); Q=c+(P-c)*(1-inset); cut([F((x,d0,z)) for x,z in P]+[F((x,d1,z)) for x,z in Q],col,b,edge)
def lum(F,poly,d0,d1,col): P=np.array(poly,float); hull([F((x,d,z)) for d in(d0,d1) for x,z in P],col,1)
def shell(F,secs,th,col,n=7,rim=None,gl=0,p=2.3):
    """a bent plate around a limb: sections (z, rx, ry, from angle, to angle[, cx, cy]) in degrees, -90 = front. Its rims are brighter"""
    m=len(secs); V=[]
    for s in secs:
        z,rx,ry,a0,a1=s[:5]; cx,cy=(s[5],s[6]) if len(s)>6 else (0,0)
        for t in(0,th):
            for a in np.radians(np.linspace(a0,a1,n)): c,q=math.cos(a),math.sin(a); V.append([cx+(rx-t)*np.sign(c)*abs(c)**(2/p),cy+(ry-t)*np.sign(q)*abs(q)**(2/p),z])
    f=[];cs=[]; I=lambda i,j,k:i*2*n+k*n+j; C=col if isinstance(col,list) else [np.asarray(col,float)]*(m-1); up=1 if secs[-1][0]>secs[0][0] else -1
    def quad(a,b,c,d,q): f.extend([[a,b,c],[a,c,d]][::1] if up>0 else [[a,c,b],[a,d,c]]); cs.extend([q,q])
    for i in range(m-1):
        r=rubbed(C[i]) if rim is None else np.asarray(rim,float); r=C[i] if gl else r
        for j in range(n-1): quad(I(i,j,0),I(i,j+1,0),I(i+1,j+1,0),I(i+1,j,0),C[i]); quad(I(i,j+1,1),I(i,j,1),I(i+1,j,1),I(i+1,j+1,1),C[i]*.35 if not gl else C[i])
        quad(I(i,0,1),I(i,0,0),I(i+1,0,0),I(i+1,0,1),r); quad(I(i,n-1,0),I(i,n-1,1),I(i+1,n-1,1),I(i+1,n-1,0),r)
    for i,b in((0,1),(m-1,0)):
        r=(C[0] if b else C[-1]); r=r if gl else (rubbed(r) if rim is None else np.asarray(rim,float))
        for j in range(n-1): (quad(I(i,j,1),I(i,j+1,1),I(i,j+1,0),I(i,j,0),r) if b else quad(I(i,j,0),I(i,j+1,0),I(i,j+1,1),I(i,j,1),r))
    emit(F(np.array(V)),f,np.array(cs),gl,0,.05 if not gl else 0)
def visor(F,secs,th,eye,n=9,lo=.015,hi=.30):
    """glass: almost black at the bottom, lit from inside towards the top"""
    P=np.array(secs,float); t=np.linspace(0,len(P)-1,3*(len(P)-1)+1); R=np.stack([np.interp(t,np.arange(len(P)),P[:,k]) for k in range(P.shape[1])],1); m=len(R); eye=np.asarray(eye,float)
    shell(F,[tuple(q) for q in R],th,[eye*(lo+(hi-lo)*(i/(m-2))**1.7) for i in range(m-1)],n,gl=1)
def groove(F,a,b,w=.004,d=.004):
    """a dark line between two plates"""
    a,b=np.asarray(a,float),np.asarray(b,float); t=norm(b-a); u=norm(np.cross(t,[0,1,0])); hull([F(p+k*u*w+[0,y,0]) for p in(a,b) for k in(-1,1) for y in(-d,d)],VOID,0,0)
WEB=G(.20,.185,.155)
def slot_(F,x,y,z,sx,sy,sz): hull([F((x+i*sx/2,y+j*sy/2,z+k*sz/2)) for i in(-1,1) for j in(-1,1) for k in(-1,1)],VOID,0,0)
def pouch(F,s): x,y,z=np.asarray(s)/2; cut([F((i*x,j*y,k*z)) for i in(-1,1) for j in(-1,1) for k in(-1,1)],WEB,.006,WEB*1.3); cut([F((i*x*1.06,-y+j,z*k)) for i in(-1,1) for j in(-.008,.010) for k in(.15,1.08)],WEB*.8,.003,WEB*1.2); box(F,(0,-y-.009,z*.32),(x*.35,.006,z*.22),STL)
RAYS=[(math.sin(a)*math.cos(b),math.sin(a)*math.sin(b),math.cos(a)) for a,n in((.35,4),(.80,7),(1.22,9)) for b in(np.arange(n)*2*math.pi/n+a*3)]
def finish(v,f,c,tree,gl,reach=.13,split=True):
    """big faces cut in four, then a colour a corner: darker where little light gets in between the plates"""
    if gl==1: return v,f,np.repeat(c[:,None],3,1).reshape(-1,9)
    for _ in range(2 if split else 0):
        t=v[f]; big=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)>.0042
        if not big.any(): break
        q=t[big]; k=len(v); v=np.concatenate([v,q.reshape(-1,3),((q+np.roll(q,-1,1))/2).reshape(-1,3)]); n=len(q); a=k+np.arange(n)[:,None]*3+np.arange(3); m=a+n*3
        f=np.concatenate([f[~big],np.stack([a[:,0],m[:,0],m[:,2]],1),np.stack([m[:,0],a[:,1],m[:,1]],1),np.stack([m[:,2],m[:,1],a[:,2]],1),m]); c=np.concatenate([c[~big]]+[c[big]]*4)
    t=v[f]; nn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-12); mid=t.mean(1); seen={}; O=np.ones((len(f),3))
    for i in range(len(f)):
        n_=nn[i]; u=norm(np.cross(n_,[.3,.5,.81])); w=np.cross(n_,u); kn=tuple((n_*4).round().astype(int))
        for j in range(3):
            key=(tuple((t[i,j]*500).round().astype(int)),kn)
            if key not in seen:
                p=t[i,j]*.94+mid[i]*.06+n_*.0015; hit=0.
                for d in RAYS:
                    h=tree.ray_cast(Vector(p),Vector(d[0]*u+d[1]*w+d[2]*n_),reach)
                    if h[0] is not None: hit+=1-h[3]/reach*.7
                seen[key]=1-min(1,hit/len(RAYS)*1.35)
            O[i,j]=seen[key]
    return v,f,(c[:,None]*(.16+.90*O[:,:,None]**1.25)).reshape(-1,9)
def hand(w,d,palm,col,dk,s=1.):
    F=look(w,d,-np.asarray(palm)); cut([F((x*s,y*s,z*s)) for x in(-.056,.056) for y,z in((.0,-.036),(.0,.036),(-.10,-.040),(-.11,.032))],dk,.006); cut([F((x*s,y*s,z*s)) for x in(-.045,.045) for y,z in((-.01,.034),(-.095,.034),(-.02,.052),(-.085,.050))],col,.006)
    for i in range(4): x=(-.042+i*.028)*s; chain(F,[(x,-.10*s,.018*s),(x,-.143*s,-.008*s),(x,-.126*s,-.060*s)],[.016*s,.015*s,.012*s],dk,5)
def boot(F,w,m,d,tr):
    """round at the toe and at the heel: a thick sole, the leather, a steel cap over the toes, a guard on the instep"""
    k=.45+.55*w; n=22; an=np.arange(n)*2*np.pi/n
    def ring(z,wt,wh,toe,heel,cy=-.085):                                       # half widths at the toes and at the heel, how far each end goes
        o=[]
        for a in an: c,q=math.cos(a),math.sin(a); o.append(((wt if q<0 else wh+(wt-wh)*max(0,1-q*2.2))*math.copysign(abs(c)**.86,c)*w*.94,(cy+(q*(toe+cy) if q<0 else q*(heel-cy)))*k,z))
        return o
    def stack(R,col):
        V=[p for r in R for p in r]; f=[];c=[]; h=len(R)
        for i in range(h-1):
            for j in range(n): q=(j+1)%n; f+=[[i*n+j,i*n+q,(i+1)*n+q],[i*n+j,(i+1)*n+q,(i+1)*n+j]]; c+=[col[i]]*2
        for i,b in((0,1),(h-1,0)):
            V.append(tuple(np.mean(R[i],0))); o=len(V)-1
            for j in range(n): q=(j+1)%n; f.append([o,i*n+q,i*n+j] if b else [o,i*n+j,i*n+q]); c.append(col[0] if b else col[-1])
        emit(F(np.array(V)),f,np.array(c),0,0,.04)
    S=UN*1.5; stack([ring(.0,.056,.046,.206,.098),ring(.006,.061,.050,.213,.104),ring(.030,.061,.050,.214,.104),ring(.034,.057,.047,.209,.100)],[S*.7,S,S*1.3])
    for y in np.linspace(-.150,.070,8): box(F,(0,y*k,.003),(.088*w,.010,.010),VOID,.0)                      # its tread
    stack([ring(.030,.056,.046,.206,.099),ring(.058,.056,.047,.200,.099),ring(.086,.052,.047,.172,.099),ring(.108,.050,.047,.128,.098,-.05),ring(.150,.048,.048,.066,.094,-.01),ring(.185,.050,.050,.058,.092,.015)],[d*1.35]*5)
    C=[(1.05,.032),(1.05,.056),(.985,.083),(.84,.101),(.60,.112)]; V=[];f=[];c=[]; q=13                       # the cap
    for r,z in C:
        for a in np.linspace(math.pi*1.03,math.pi*1.97,q): V.append((math.copysign(abs(math.cos(a))**.86,math.cos(a))*.0555*r*w*.94*(1 if z<.09 else .97),(-.112+math.sin(a)*.099*r)*k,z))
    for i in range(len(C)-1):
        for j in range(q-1): f+=[[i*q+j,i*q+j+1,(i+1)*q+j+1],[i*q+j,(i+1)*q+j+1,(i+1)*q+j]]; c+=[rubbed(m) if i==0 else m]*2
    o=len(V); V+=[(V[(len(C)-1)*q+j][0]*.5,-.100*k,.114) for j in range(q)]
    for j in range(q-1): f+=[[(len(C)-1)*q+j,(len(C)-1)*q+j+1,o+j+1],[(len(C)-1)*q+j,o+j+1,o+j]]; c+=[rubbed(m)]*2
    emit(F(np.array(V)),f,np.array(c),0,0,.03)
    cut([F((x*w,y*k,z)) for x,y,z in((-.034,-.108,.112),(.034,-.108,.112),(-.040,-.062,.150),(.040,-.062,.150),(-.026,-.112,.122),(.026,-.112,.122),(-.030,-.070,.168),(.030,-.070,.168),(-.036,-.050,.140),(.036,-.050,.140))],m*.85,.004)
    for y,z in((-.030,.120),(.030,.140)): shell(Fr(F((0,.018*k,z)),F.R@rot(-14,0,0)),[(-.008,.0535*w,.082*k,-200,20),(.008,.0535*w,.080*k,-200,20)],.007,WEB,12,WEB*1.2)
    shell(F,[(.034,.052*w,.052*k,25,155,0,.054*k),(.110,.051*w,.050*k,30,150,0,.052*k)],.008,m*.85,8)       # heel
    shell(F,[(.150,.056*w,.078*k,-180,180,0,.012*k),(.196,.058*w,.080*k,-180,180,0,.014*k)],.012,d*1.5,14)      # collar
def marine(who):
    q=PAL[who]; m,d,tr,bd,eye=q['main'],q['dark'],q['trim'],q['badge'],np.asarray(q['eye'],float); W=q['bulk']; H=q['h']; lean=q.get('lean',.07); hipz=.98*H; JT=GAME['jt']={}
    hv=q.get('heavy',1.)                                                  # how thick his plates are
    hip=lambda s:np.array([s*.105*W,.02,hipz]); T=Fr((0,.02,hipz),rot(math.degrees(lean),0,0)); C_h=.50*H; sh=lambda s:T((s*.250*W,.015,C_h+.030)); on=lambda n:CUR.__setitem__(0,n)
    # ---- legs
    for s,L_ in((1,'l'),(-1,'r')):
        on('leg_'+L_); a=hip(s); ft=np.array([s*.165*W,-.02,0]); kn,an=ik(a,ft+[0,.03,.15],.44*H,.43*H,a+[s*.25,-1.4,-.3]); JT['leg_'+L_]=a; JT['shin_'+L_]=kn; F=limbF(a,kn); L=np.linalg.norm(a-kn); w=W
        loft(F,[(-.02,.056*w,.062*w),(L*.35,.070*w,.076*w,0,.004),(L*.72,.088*w,.094*w),(L*1.02,.084*w,.092*w)],UN)
        for z in(.12,.20): loft(F,[(L*z-.008,.064*w,.070*w),(L*z+.008,.066*w,.072*w)],UN*1.8,10)          # the ribs of the suit, over the knee
        shell(F,[(L*.24,.080*w*hv,.092*w*hv,-150,-30),(L*.34,.092*w*hv,.104*w*hv,-172,-8),(L*.70,.106*w*hv,.112*w*hv,-176,-4),(L*.90,.100*w*hv,.106*w*hv,-160,-20)],.016,m)
        plate(F,[(-.034*w,L*.40),(.034*w,L*.40),(.046*w,L*.76),(-.046*w,L*.76)],-.095*w*hv,-.126*w*hv,m*.80,.16)
        Q=Fr(F((s*.092*w*hv,.012,L*.56)),F.R@rot(0,0,s*90)); plate(Q,[(-.05,-.10),(.045,-.085),(.055,.09),(-.045,.11)],.012,-.022,d*1.5,.15); lum(Q,[(-.006,-.03),(.006,-.03),(.006,.045),(-.006,.045)],-.018,-.026,eye*.5)
        for z in(.36,.80): shell(F,[(L*z-.010,.110*w*hv,.118*w*hv,-190,170),(L*z+.010,.110*w*hv,.118*w*hv,-190,170)],.010,WEB,12,WEB*1.2)
        if s>0: [pouch(Fr(F((x*w,-.128*w*hv+abs(x)*.25*w,L*.36)),F.R@rot(0,0,x*420)),(.050*w,.030*w,.085)) for x in(-.030,.030)]
        shell(F,[(L*.42,.086*w,.096*w,20,160),(L*.74,.100*w,.108*w,15,165)],.012,d*1.2,6)
        on('shin_'+L_); F=limbF(kn,an); L=np.linalg.norm(kn-an)
        loft(F,[(-.03,.050*w,.056*w),(L*.30,.056*w,.062*w,0,.010),(L*.70,.074*w,.086*w,0,.022),(L*1.0,.060*w,.066*w)],UN)
        shell(F,[(L*.04,.066*w*hv,.074*w*hv,-178,-2),(L*.30,.070*w*hv,.078*w*hv,-188,8),(L*.72,.092*w*hv,.094*w*hv,-190,10,0,.006),(L*.88,.084*w*hv,.090*w*hv,-160,-20)],.014,m)
        cut([F((x*w*hv,y*w*hv,L*z)) for x,y,z in((-.022,-.070,.10),(.022,-.070,.10),(0,-.096,.12),(-.040,-.086,.80),(.040,-.086,.80),(0,-.126,.74))],m*.92,.006)
        shell(F,[(L*.22,.066*w*hv,.082*w*hv,25,155,0,.008),(L*.56,.086*w*hv,.106*w*hv,20,160,0,.014),(L*.78,.084*w*hv,.100*w*hv,30,150,0,.010)],.014,d*1.25,6)
        [shell(F,[(L*z-.009,.094*w*hv,.104*w*hv,-10,190,0,.012),(L*z+.009,.095*w*hv,.106*w*hv,-10,190,0,.012)],.008,WEB,9,WEB*1.2) for z in(.40,.66)]
        lum(F,[(-.010,L*.86),(.010,L*.86),(.010,L*.885),(-.010,L*.885)],-.085*w*hv,-.094*w*hv,eye*.4)
        K=Fr(kn,F.R)                                                        # the knee: a cap, and a guard above it
        cut([K((x*w*hv,y*w*hv,z)) for x,y,z in((-.052,-.050,-.075),(.052,-.050,-.075),(-.066,-.052,.010),(.066,-.052,.010),(-.044,-.056,.075),(.044,-.056,.075),(-.026,-.112,-.050),(.026,-.112,-.050),(-.036,-.118,.012),(.036,-.118,.012),(0,-.100,.062))],tr*.75,.007); groove(K,(-.034*w,-.114*w,-.018),(.034*w,-.114*w,-.018),.004,.006)
        for x in(-1,1): tube(K,(x*.052*w,.0,0),(x*.076*w,.0,0),.034,.030,d*1.4,8)
        boot(Fr(ft,rot(0,0,s*9)),w,m,d,tr)
    # ---- hips
    on('pelvis'); loft(T,[(-.075,.112*W,.094*W),(-.02,.150*W,.112*W),(.05,.142*W,.106*W)],UN,12)
    loft(T,[(.004,.158*W,.120*W),(.050,.154*W,.117*W)],d*1.6,12); plate(T,[(-.040,-.012),(.040,-.012),(.050,.030),(.034,.062),(-.034,.062),(-.050,.030)],-.10*W,-.140*W,tr*.8,.18); [pouch(Fr(T((math.cos(a)*.150*W,math.sin(a)*.116*W,.012)),T.R@rot(0,0,math.degrees(a)+90)),(.060*W,.034*W,.070)) for a in np.radians((-28,-152,38,62,118,142))]
    if who!='gold': cut([T(k) for k in((-.050,-.105,-.01),(.050,-.105,-.01),(-.044,-.130,-.02),(.044,-.130,-.02),(-.022,-.095,-.135),(.022,-.095,-.135),(-.018,-.075,-.14),(.018,-.075,-.14))],m*.95)
    for s in(1,-1):
        Q=Fr(T((s*.150*W,.005,.02)),T.R@rot(0,s*-10,s*90)); plate(Q,[(-.070,.030),(.070,.030),(.058,-.095),(.0,-.125),(-.058,-.095)],.012,-.024*hv,m,.12)
        plate(T,[(s*.052,.040),(s*.118*W,.036),(s*.112*W,-.045),(s*.064,-.052)],-.085*W,-.132*W,d*1.5,.10); cut([T((s*x*W,y*W,z)) for x in(.045,.105) for y in(.085,.145) for z in(-.030,.045)],d*1.3)
    # ---- the suit under the armour, its belly plates
    on('body'); loft(T,[(-.05,.132*W,.098*W),(.05,.124*W,.094*W),(.14,.108*W,.088*W),(.24,.140*W,.104*W),(.40,.190*W,.120*W),(.50,.200*W,.106*W),(.565,.120*W,.085*W),(.62,.070*W,.070*W)],UN,12)
    for s in(1,-1): ball(T,(s*.232*W,.012,C_h+.020),(.066*W,.070*W,.068*W),UN*1.3); cut([T((s*x*W,y*W,z)) for x,y,z in((.060,-.050,.600),(.060,.065,.605),(.215,-.050,.545),(.215,.065,.545),(.050,-.075,.520),(.215,-.070,.500),(.050,.095,.520),(.215,.085,.500))],m*.8,.008)
    for i in range(3): z=.062+i*.050; k=.114+.006*i; shell(T,[(z,(k+.012)*W,(k-.008)*W,-138,-42),(z+.036,(k+.016)*W,(k-.004)*W,-146,-34)],.014,[d*1.7,m*.8,d*1.7][i],6)
    for s in(1,-1): shell(T,[(.09,.126*W,.106*W,-28 if s>0 else 152,28 if s>0 else 208),(.20,.140*W,.112*W,-30 if s>0 else 150,30 if s>0 else 210)],.012,d*1.3,5)
    # ---- chest: a base shell, two breastplates over it, the lit piece between them
    shell(T,[(.225,.142*W,.116*W,-172,-8),(.285,.176*W,.138*W,-184,4),(.42,.212*W,.150*W,-186,6),(.525,.204*W,.122*W,-176,-4)],.018,[d*1.6,d*1.6,d*1.6],10)
    for s in(1,-1):
        cut([T((s*x*W,y*W*(1+(hv-1)*.6),z)) for x,y,z in((.024,-.130,.300),(.120,-.120,.278),(.196,-.080,.352),(.214,-.066,.470),(.150,-.080,.545),(.036,-.100,.520),(.030,-.196,.335),(.100,-.192,.318),(.160,-.156,.372),(.172,-.138,.450),(.122,-.142,.512),(.042,-.168,.492))],m,.009)
        plate(T,[(s*.058*W,.352),(s*.122*W,.360),(s*.138*W,.405),(s*.058*W,.396)],-.150*W*(1+(hv-1)*.6),-.198*W*(1+(hv-1)*.6),d*1.3,.10); s>0 and lum(T,[(s*.072*W,.370),(s*.108*W,.375),(s*.110*W,.386),(s*.072*W,.381)],-.180*W*(1+(hv-1)*.6),-.204*W*(1+(hv-1)*.6),eye*.45)
        groove(T,(s*.050*W,-.182*W*(1+(hv-1)*.6),.425),(s*.150*W,-.160*W*(1+(hv-1)*.6),.440),.003,.010); [ball(T,(s*x*W,y*W*(1+(hv-1)*.6),z),.007,STL) for x,y,z in((.050,-.182,.472),(.150,-.146,.452),(.100,-.190,.330))]
        if s<0: [cut([T((x*W,y*W*(1+(hv-1)*.6),z)) for x in(-.080-i*.018,-.071-i*.018) for y in(-.17,-.203) for z in(.366,.390)],VOID,.001,VOID) for i in range(3)]
        cut([T((s*x*W,y*W,z)) for x,y,z in((.060,-.095,.500),(.120,-.085,.505),(.066,.060,.590),(.128,.060,.560),(.064,-.070,.572),(.124,-.060,.552))],tr*.9,.006)      # straps over the shoulders
        cut([T((s*x*W,y*W,z)) for x,y,z in((.060,-.105,.205),(.118,-.092,.215),(.150,-.080,.265),(.050,-.112,.262),(.058,-.132,.215),(.110,-.120,.222),(.050,-.140,.255))],m*.72)
    plate(T,[(-.020,.262),(.020,.262),(.030,.40),(.016,.500),(-.016,.500),(-.030,.40)],-.120*W,-.186*W,tr*.75,.12); lum(T,[(-.009,.305),(.009,.305),(.012,.385),(0,.402),(-.012,.385)],-.176*W,-.198*W,eye*.7)
    [pouch(Fr(T((x*W,-.150*W,.225)),T.R@rot(0,0,x*230)),(.062*W,.036*W,.088)) for x in(-.070,.0,.070)]; cut([T((x*W,y*W,z)) for x in(.150,.196) for y in(-.120,-.080) for z in(.470,.560)],d*1.1,.006); tube(T,(.176*W,-.100*W,.555),(.186*W,-.080*W,.690),.004,.003,VOID,5)       # magazines, a radio and its aerial
    # ---- back: plates, and the pack with his health
    shell(T,[(.20,.146*W,.118*W,12,168),(.30,.190*W,.142*W,6,174),(.44,.204*W,.150*W,4,176),(.535,.172*W,.124*W,12,168)],.018,m*.9,10)
    if who=='gold': king(T,q,W)
    else:
        cut([T((x*W,y*W,z)) for x,y,z in[(k*u,v,z) for k in(-1,1) for u,v,z in((.095,.125,.225),(.115,.125,.420),(.075,.120,.520),(.080,.205,.250),(.095,.215,.400),(.060,.180,.500))]],d*1.5,.010); plate(Fr(T.o,T.R@rot(0,0,180)),[(-.040,.245),(.040,.245),(.040,.485),(-.040,.485)],-.18*W,-.224*W,UN*1.3,.05)
        on('rig'); [box(T,(0,.230*W,.268+i*.046),(.054,.014,.030),(1,1,1),.15,1) for i in range(5)]; on('body')
        for s in(1,-1): c=np.array([s*.125*W,.150*W,.36]); tube(T,c+[0,0,-.13],c+[0,0,.08],.036*W,.044*W,m*.85,8); tube(T,c+[0,0,.08],c+[s*.006,.010,.125],.044*W,.034*W,tr,8); tube(T,c+[0,0,-.13],c+[0,0,-.165],.030*W,.036*W,STL,8); tube(T,c+[0,0,-.165],c+[0,0,-.170],.026*W,.026*W,(.10,.012,.002),8,1)
    # ---- neck and collar
    N=Fr(T((0,-.005,.565)),T.R); loft(N,[(-.05,.075*W,.072*W),(.10,.062,.064)],UN*1.2,10); shell(N,[(-.040,.126*W,.112*W,-90,270),(.004,.112*W,.104*W,-90,270)],.022,m*.85,15); [chain(N,[(k*.052,-.070,.115),(k*.090*W,-.082*W,.055),(k*.100*W,-.02,.020),(k*.080*W,.090*W,-.020)],[.011]*4,VOID*3,6) for k in(-1,1)]; shell(N,[(-.010,.110*W,.104*W,20,160),(.060,.100*W,.106*W,35,145)],.018,m*.7,7)
    on('head'); JT['head']=N((0,0,0)); JT['top']=T((0,0,0)); helm(who,Fr(N((0,-.018,.172)),rot(math.degrees(lean)*.3+2)*1.10),q); on('body')
    # ---- arms
    for s,S_ in((-1,'r'),(1,'l')):
        a=sh(s); w=np.array([s*.36*W,-.40,1.30*H]); on('upper_'+S_); e,w=ik(a,w,.345*H,.335*H,a+q['pole'][0 if s<0 else 1]); JT['upper_'+S_]=(a,e); JT['fore_'+S_]=(e,w); out=norm(np.array([s,.0,.12])); F=limbF(a,e,out); L=np.linalg.norm(a-e); k=W
        loft(F,[(-.02,.044*k,.044*k),(L*.35,.054*k,.056*k),(L*.75,.060*k,.062*k),(L*1.05,.056*k,.056*k)],UN,9); shell(F,[(L*.16,.062*k*hv,.066*k*hv,-175,-5),(L*.30,.070*k*hv,.074*k*hv,-190,10),(L*.60,.072*k*hv,.076*k*hv,-180,0)],.014,m*.85,7); plate(F,[(-.022*k,L*.20),(.022*k,L*.20),(.026*k,L*.46),(-.026*k,L*.46)],-.062*k*hv,-.092*k*hv,bd*.75 if who!='gold' else d*1.5,.15)
        on('fore_'+S_); ball(W0,e,(.054*k,)*3,UN*1.6); F=limbF(e,w,norm(np.cross(w-e,[0,0,1]))*s*-1); L=np.linalg.norm(e-w)
        cut([F((x*k,y*k,L+z)) for x,y,z in((-.036,-.040,-.055),(.036,-.040,-.055),(-.042,-.044,.020),(.042,-.044,.020),(-.022,-.078,-.030),(.022,-.078,-.030),(0,-.074,.030))],tr)
        loft(F,[(.0,.040*k,.038*k),(L*.4,.052*k,.050*k),(L*.95,.054*k,.052*k)],UN,9); shell(F,[(L*.06,.056*k*hv,.052*k*hv,-235,55),(L*.22,.066*k*hv,.062*k*hv,-240,60),(L*.68,.078*k*hv,.072*k*hv,-235,55),(L*.84,.068*k*hv,.066*k*hv,-200,20)],.014,[tr*.7,m,m*.9],10); shell(F,[(L*.50,.082*k*hv,.076*k*hv,-240,60),(L*.545,.083*k*hv,.077*k*hv,-240,60)],.010,d*1.1,10)
        plate(F,[(-.026*k,L*.14),(.026*k,L*.14),(.038*k,L*.60),(.020*k,L*.76),(-.020*k,L*.76),(-.038*k,L*.60)],-.056*k*hv,-.102*k*hv,m*.88,.18); plate(F,[(-.015*k,L*.24),(.015*k,L*.24),(.018*k,L*.54),(-.018*k,L*.54)],-.09*k*hv,-.110*k*hv,d*1.4,.1); lum(F,[(-.006,L*.30),(.006,L*.30),(.006,L*.48),(-.006,L*.48)],-.10*k*hv,-.115*k*hv,eye*.55)
        hand(w,norm(w-e),norm(np.cross(norm(w-e),[0,0,1]))*s,d*1.1,UN*1.5,.90*W**.5)
        on('body'); pauldron(who,Fr(a+[0,0,-.012],T.R),s,W*hv,q)
    if who=='purple': robe([(T((0,.215,.20)),.17,.035),(T((0,.245,-.08)),.21,.05),(T((0,.30,-.36)),.25,.06),(T((0,.36,-.66)),.28,.07)],q['main']*.45,12,4,.16,.13,seed=4)
    on(None)
    V=[];Q=[];o=0
    for v,f,c,g_,t_ in A: V+=[tuple(p) for p in v]; Q+=[tuple(int(k)+o for k in q_) for q_ in f]; o+=len(v)
    tree=BVHTree.FromPolygons(V,Q); soft=set(CLOTH); CLOTH.clear()
    for i,(v,f,c,g_,t_) in enumerate(A):                                    # wear: soot, mud on the boots, dried blood, then the shadows
        if not g_:
            ct=v[f].mean(1); k=c.mean(1,keepdims=True); c=k+(c-k)*.92; c=grime(ct,c,.55,4.2,seed=2); c=mix(c,np.array([.05,.035,.02]),(1-ss(.0,.50,ct[:,2]+.12*fbm(ct,2,6,5)))*.55)
            if ct[:,2].mean()<.25: c=mix(c,G(.20,.03,.03),ss(.22,.32,fbm(ct,3,6,dict(red=11,green=13,white=15,purple=17,gold=19)[who]))*.6)
        v,f,c=finish(v,f,c,tree,g_); A[i]=(v,f,c,g_ if g_ else (0 if t_ or i in soft or c.max()<.030 else 2),t_)
    save(who)
def pauldron(who,F,s,w,q):
    """the shoulder: two or three plates over each other, a different cut for each of them"""
    m,d,tr,bd,eye=q['main'],q['dark'],q['trim'],q['badge'],np.asarray(q['eye'],float); X=lambda P:[F((s*x*w,y*w,z*w)) for x,y,z in P]; ym=lambda P:[(x,k*y,z) for k in(-1,1) for x,y,z in P]
    if who=='gold': m=tr if s>0 else DULL
    if who=='red':      # square, with a raised badge
        cut(X(ym([(-.030,.062,.080),(.062,.084,.088),(.112,.092,.030),(.112,.084,-.070),(.050,.080,-.060),(.0,.070,.040)])),m,.010); cut(X(ym([(.086,.078,-.050),(.120,.080,-.056),(.112,.062,-.135),(.080,.060,-.128)])),m*.8,.007); cut(X(ym([(.050,.034,.090),(.074,.036,.092),(.126,.038,.028),(.124,.036,-.045),(.100,.034,-.045)])),bd,.006)
    if who=='green':    # a slab of a plate, thick rim, riveted
        cut(X(ym([(-.045,.080,.085),(.070,.108,.104),(.140,.112,.030),(.138,.104,-.095),(.050,.098,-.080)])),m,.014); cut(X(ym([(.120,.112,-.068),(.150,.112,-.070),(.146,.098,-.118),(.112,.098,-.116)])),tr,.007); cut(X(ym([(.108,.094,-.105),(.136,.092,-.108),(.118,.070,-.185),(.092,.070,-.18)])),m*.8,.008)
        for y in(-.07,0,.07): ball(F,(s*.142*w,y*w,.005*w),.013*w,bd)
        cut(X([(x,y,z) for y in(-.030,.030) for x,z in((.060,.104),(.080,.108),(.146,.034),(.130,.026))]),bd,.005)
    if who=='white':    # a long smooth leaf that sweeps back
        cut(X(ym([(-.03,.045,.078),(.050,.066,.092),(.098,.066,.045),(.040,.060,-.030)])+[(.120,0,.040),(.112,.030,-.150),(.092,.060,-.115),(.092,-.035,-.090),(.070,0,-.13)]),m,.010); cut(X([(.100,-.045,.052),(.112,.055,.040),(.120,.0,.046),(.122,.022,-.110),(.110,.030,-.128),(.104,.004,-.10)]),bd,.005)
        lum(Fr(F((s*.122*w,.010*w,-.035*w)),F.R@rot(0,0,s*90)),[(-.006,-.03),(.006,-.03),(.006,.03),(-.006,.03)],.01,-.006,eye*.8)
    if who=='purple':   # three blades, each one longer
        for i in range(3): z=-.052*i; o=.010*i; cut(X([(-.02+.03*i,-.060,.072+z),(-.02+.03*i,.060,.072+z),(.070+o,-.070,.070+z),(.070+o,.080,.070+z),(.112+o,-.050,.010+z),(.116+o,.060,.006+z),(.126+o,.112+.012*i,-.050+z),(.050+o,-.055,.005+z),(.050+o,.055,.0+z)]),m*(1-.14*i),.008,bd*.9 if i==0 else None)
    if who=='gold':     # one still golden, the other one dull; rays along the rim
        cut(X(ym([(-.035,.060,.082),(.058,.086,.092),(.112,.088,.030),(.104,.074,-.055),(.045,.072,-.045)])),m,.011); cut(X(ym([(.092,.070,-.035),(.118,.072,-.040),(.108,.050,-.115),(.080,.050,-.108)])),m*.75,.007)
        for y in(-.055,0,.055): cut(X([(.108,y-.016,.024),(.108,y+.016,.024),(.124,y,.020),(.122,y,-.055 if y else -.085),(.104,y,-.05)]),q['badge'] if s>0 else DULL*.6,.004)
def king(T,q,W):
    """Gold's own: a fallen king. The scarf of his cape (the cape itself is cloth: scripts/view/cape.gd), a split sun on
    the chest, a tabard of plates, and behind his head a halo whose rays are broken (their stumps show his health)"""
    tr,cr,d=q['trim'],q['badge'],q['dark']; on=lambda n:CUR.__setitem__(0,n)
    cut([T((x*W,y*W,z)) for x in(-.10,.10) for y,z in((.12,.24),(.12,.50),(.185,.28),(.175,.46))],d*1.5,.010)
    N=11; chain(T,[(.150*math.cos(a),.015+.145*math.sin(a),.545+.035*math.sin(a)) for a in np.arange(N+1)*2*math.pi/N],[.046+.008*math.sin(i*2.6) for i in range(N)]+[.046],cr,7); ball(T,(0,-.150,.500),(.036,.024,.036),tr)
    F=Fr(T((0,-.186*W,.375)),T.R); ball(F,(0,-.003,0),(.036,.018,.036),tr)       # the sun, cracked in two
    for i in range(7):
        a=math.pi/2+(i-3)*.62; o=np.array([math.cos(a),0,math.sin(a)]); t=np.array([-math.sin(a),0,math.cos(a)]); hull([F(o*.046+t*.013),F(o*.046-t*.013),F(o*.046+[0,-.014,0]),F(o*(.100 if i!=4 else .064))],tr)
    plate(F,[(-.007,-.045),(.003,-.045),(.015,.0),(.004,.045),(-.005,.045),(.004,.0)],-.0,-.026,BLACK)
    on('pelvis')
    for i,(z0,z1,w) in enumerate(((.05,-.17,.078),(-.145,-.37,.070),(-.345,-.57,.060))): plate(T,[(-w,z1),(w,z1),(w*1.04,z0),(-w*1.04,z0)] if i<2 else [(-w,z1+.05),(0,z1-.05),(w,z1+.02),(w*1.04,z0),(-w*1.04,z0)],-.128-.010*i,-.158-.010*i,tr*(1-.12*i),.08); plate(T,[(-w*.5,z1+.045),(w*.5,z1+.045),(w*.5,z0-.045),(-w*.5,z0-.045)],-.150-.010*i,-.166-.010*i,cr,.05,.004)
    on('body'); H=Fr(T((0,.16*W,.88)),T.R); M=24; chain(H,[(.225*math.cos(a),0,.225*math.sin(a)) for a in np.arange(M+1)*2*math.pi/M],[.016]*(M+1),tr*.85,5); tube(H,(0,.0,-.225),(0,.0,-.40),.018,.030,tr*.6,6)
    for i in range(7):
        a=math.pi/2+(i-3)*.60; o=np.array([math.cos(a),0,math.sin(a)]); t=np.array([-math.sin(a),0,math.cos(a)]); L=(.08,.05,.11,.24,.04,.14,.07)[i]
        hull([H(o*.220+t*k*.036+[0,y,0]) for k in(-1,1) for y in(-.015,.015)]+([H(o*(.225+L))] if i==3 else [H(o*(.225+L*k)+t*x+[0,y,0]) for k,x in((1.,.022),(.6,-.018)) for y in(-.010,.010)]),tr if i==3 else DULL)
        on('rig'); ball(H,o*.214+[0,-.004,0],(.024,.026,.024),(1,1,1),1); on('body')
def helm(who,F,q):
    """x right, -y forward. All share the skull and the neck guard; the face is each one's own"""
    m,d,tr,bd,eye=q['main'],q['dark'],q['trim'],q['badge'],np.asarray(q['eye'],float); P=lambda L:[F(k) for k in L]; X=lambda L:[F((k*x,y,z)) for k in(-1,1) for x,y,z in L]
    loft(F,[(-.105,.066,.078,0,.012),(-.055,.096,.112,0,.006),(.010,.108,.128),(.070,.102,.124,0,.004),(.112,.076,.098,0,.012),(.134,.036,.052,0,.018)],[UN*1.4,m*.8,m,m,m],14,2.3)
    shell(F,[(-.110,.088,.104,20,160,0,.012),(-.050,.112,.130,5,175,0,.006),(.030,.118,.138,10,170)],.014,m*.85,8)                      # back of the neck
    for s in(1,-1): tube(F,(s*.100,.012,-.005),(s*.126,.012,-.005),.038,.030,d*1.6,8); tube(F,(s*.126,.012,-.005),(s*.130,.012,-.005),.016,.016,eye*.8,6,1)
    ridge=lambda w,c,z=0.:cut(P([(k*w,y,h+z) for k in(-1,1) for y,h in((-.112,.080),(-.060,.128),(.030,.146),(.105,.095),(.100,.070),(-.100,.060))]),c,.006)
    if who=='red':   # a drop trooper's: a smooth shell, the whole face one pane of mirrored glass, a split chin guard
        IR=G(.27,.265,.26); sky=lambda t:eye*(.004+.050*t**2)+.002 if t<.60 else (eye*.55+.04 if t<.68 else eye*(.13-.11*(t-.68)/.32)+.003)     # what it mirrors: dark ground, a bright horizon, night
        R=[(-.098,.070,.120,-116,-64),(-.070,.090,.136,-134,-46),(-.030,.108,.147,-150,-30),(.018,.114,.150,-158,-22),(.052,.112,.143,-158,-22),(.074,.104,.130,-154,-26)]; t=np.linspace(0,5,20); Q=np.stack([np.interp(t,range(6),[r[k] for r in R]) for k in range(5)],1); shell(F,[tuple(q_) for q_ in Q],.010,[sky(k/18) for k in range(19)],13,gl=1)
        shell(F,[(.060,.119,.152,-166,-14),(.076,.123,.156,-172,-8),(.104,.108,.138,-176,-4),(.130,.078,.104,-180,0),(.146,.040,.058,-180,0,0,.004)],.018,m,15)                 # the brow
        cut(P([(k*w_,y,z) for k in(-1,1) for w_,y,z in((.030,-.158,.074),(.024,-.150,.096),(.026,-.112,.132),(.030,-.030,.160),(.030,.050,.152),(.026,.110,.110),(.026,.100,.070),(.026,-.090,.070))]),m*.82,.006); cut(P([(k*.010,y,z) for k in(-1,1) for y,z in((-.140,.112),(-.108,.140),(-.030,.166),(.040,.159),(.030,.12),(-.12,.09))]),bd,.003)
        for s in(1,-1):
            cut([F((s*x,y,z)) for x,y,z in((.012,-.152,-.098),(.012,-.138,-.128),(.056,-.128,-.082),(.066,-.106,-.112),(.094,-.090,-.052),(.100,-.066,-.086),(.012,-.120,-.090),(.080,-.060,-.060),(.056,-.060,-.120))],m*.92,.006)      # chin and cheeks
            [cut([F((s*x,y,z)) for x,y,z in((.024+i*.013,-.1500+i*.007,-.103+i*.004),(.031+i*.013,-.1465+i*.007,-.101+i*.004),(.024+i*.013,-.1440+i*.007,-.121+i*.004),(.031+i*.013,-.1405+i*.007,-.119+i*.004),(.027+i*.013,-.130,-.110))],VOID,.001,VOID) for i in range(3)]
            cut([F((s*x,y,z)) for x,y,z in((.100,-.082,-.056),(.122,-.050,-.050),(.126,-.054,.048),(.112,-.088,.058),(.128,.050,-.052),(.128,.050,.056),(.100,.060,-.088),(.096,-.040,-.100))],m*.86,.007); cut([F((s*x,y,z)) for x in(.118,.140) for y,z in((-.030,-.030),(.030,-.034),(.036,.026),(-.026,.034))],IR,.006); [slot_(F,s*.1405,-.014+i*.014,.0,.004,.006,.040) for i in range(3)]
            [ball(F,(s*.127,y,z),.0055,STL) for y,z in((-.042,.040),(-.040,-.040),(.042,.046),(.042,-.042))]
        shell(F,[(-.122,.080,.098,-20,200,0,.008),(-.092,.102,.124,-10,190,0,.004)],.016,IR,12)
        cut(P([(x,y,z) for x in(.112,.140) for y,z in((-.088,.066),(-.092,.092),(.006,.070),(.010,.100))]),IR,.005); tube(F,(.126,-.088,.080),(.126,-.100,.080),.0125,.0135,tr*.8,10); tube(F,(.126,-.100,.080),(.126,-.1012,.080),.0115,.0115,(1,.95,.8),10,1); tube(F,(-.128,.020,.030),(-.134,.034,.150),.0035,.0022,VOID,5)
    if who=='green': # a bunker: two narrow slits one over the other, a jaw like a digger's
        cut(X([(.112,-.095,.070),(.100,-.142,.066),(.112,-.095,.020),(.104,-.148,.022),(.080,-.12,.112),(.060,-.10,.120)]),m*1.05,.008); shell(F,[(-.030,.116,.140,-160,-20),(.026,.118,.142,-162,-18)],.012,VOID,8,VOID)
        lum(F,[(-.084,.000),(.084,.000),(.090,.022),(-.090,.022)],-.105,-.146,eye*.85); lum(F,[(-.048,-.024),(.048,-.024),(.054,-.010),(-.054,-.010)],-.110,-.146,eye*.75); cut(P([(x,y,z) for x in(-.008,.008) for y,z in((-.13,-.03),(-.154,-.024),(-.154,.028),(-.13,.05))]),m,.004)
        cut(X([(.112,-.080,-.028),(.098,-.158,-.036),(.110,-.050,-.070),(.080,-.166,-.082),(.070,-.140,-.118),(.086,-.04,-.110)]),d*1.7,.010); [cut(P([(x-.012,-.160,-.046),(x+.012,-.160,-.046),(x-.010,-.158,-.080),(x+.010,-.158,-.080),(x,-.182,-.050)]),STL,.003) for x in(-.066,-.022,.022,.066)]
        for s in(1,-1): cut([F((s*x,y,z)) for x,y,z in((.100,-.055,-.060),(.100,.050,-.050),(.100,.050,.060),(.100,-.055,.050),(.142,-.035,-.035),(.142,.034,-.030),(.142,.034,.040),(.142,-.035,.034))],tr,.009)
        ridge(.030,bd)
    if who=='white': # one tall, narrow glass from brow to chin, a cowl swept back, a crown of antennae
        shell(F,[(-.100,.082,.108,-168,-12),(-.030,.112,.142,-176,-4),(.060,.110,.140,-174,-6),(.120,.076,.104,-165,-15)],.012,m*.98,10); visor(F,[(-.088,.086,.122,-112,-68),(-.045,.108,.148,-126,-54),(.030,.114,.152,-130,-50),(.082,.100,.138,-118,-62),(.104,.086,.120,-104,-76)],.012,eye*1.15,7)
        for s in(1,-1): cut([F((s*x,y,z)) for x,y,z in((.066,-.128,-.060),(.100,-.095,-.030),(.104,-.085,.050),(.074,-.130,.050),(.090,-.105,-.010),(.080,-.136,.0),(.060,-.112,-.095))],tr,.005); cut([F((s*x,y,z)) for x,y,z in((.092,.0,.070),(.110,.030,.030),(.070,.02,.120),(.098,.150,.105),(.076,.170,.130),(.090,.10,.050))],m*.95,.006)
        for i in range(5): a=math.radians(-56+i*28); o=np.array([math.sin(a),0,math.cos(a)]); t=np.array([math.cos(a),0,-math.sin(a)]); hull([F(o*.112+t*.009*k+[0,y,0]) for k in(-1,1) for y in(.040,.062)]+[F(o*(.215 if i%2 else .178)+[0,.095,0])],tr)
    if who=='purple': # a blade: keel, a visor folded in a V, fins swept back
        for s in(1,-1):
            for z0,z1,k in((-.036,-.012,.05),(-.012,.018,.42)): hull([F((s*x,y,z)) for x,y,z in((.004,-.168,z0),(.004,-.172,z1-.004),(.106,-.066,z0+.052),(.108,-.066,z1+.050),(.004,-.10,z0),(.09,-.05,z0+.05))],eye*k,1)
            cut([F((s*x,y,z)) for x,y,z in((.0,-.184,.020),(.112,-.072,.072),(.0,-.155,.074),(.104,-.050,.100),(.0,-.10,.10))],m*1.1,.006); cut([F((s*x,y,z)) for x,y,z in((.0,-.178,-.044),(.104,-.066,.008),(.0,-.140,-.115),(.066,-.070,-.108),(.098,-.03,-.055),(.0,-.08,-.10))],m*.8,.006)
            cut([F((s*x,y,z)) for x,y,z in((.100,-.045,.040),(.112,.030,.045),(.100,.0,-.030),(.142,.165,.125),(.128,.150,.100),(.118,.04,.075))],d*2,.004,bd)
        cut(P([(0,-.186,.030),(-.012,-.10,.105),(.012,-.10,.105),(0,.020,.205),(0,.135,.215),(-.010,.090,.100),(.010,.090,.100)]),tr,.004)
    if who=='gold':  # a king's mask, cracked down one side, under a visor band
        plate(F,[(-.048,-.120),(.048,-.120),(.096,-.040),(.100,.050),(.066,.118),(-.066,.118),(-.100,.050),(-.096,-.040)],-.06,-.152,tr*1.08,.26,.008); cut(P([(-.012,-.148,.070),(.012,-.148,.070),(0,-.178,.030),(-.018,-.148,-.040),(.018,-.148,-.040),(0,-.182,-.030)]),tr*.85,.004)
        for s in(1,-1):
            lum(F,[(s*.020,.004),(s*.084,.026),(s*.084,.044),(s*.020,.030)],-.12,-.153,VOID*2); lum(F,[(s*.028,.011),(s*.076,.028),(s*.076,.037),(s*.028,.024)],-.12,-.158,eye); plate(F,[(s*.010,.036),(s*.094,.052),(s*.090,.070),(s*.010,.056)],-.12,-.166,tr*.92,.1,.004); cut([F((s*x,y,z)) for x,y,z in((.070,-.128,-.045),(.108,-.060,-.030),(.100,-.05,.045),(.090,-.105,.030),(.060,-.095,-.105),(.080,-.03,-.095))],d*1.9,.006)
        plate(F,[(-.030,-.080),(.030,-.080),(.026,-.070),(-.026,-.070)],-.12,-.154,VOID,.0,.002)
        for k,(a,b) in enumerate((((.052,.112),(.036,.074)),((.040,-.002),(.064,-.046)),((.064,-.046),(.044,-.086)))): plate(F,[a,b,(b[0]+.009,b[1]+.002),(a[0]+.010,a[1])],-.10,-.156+.010*k,VOID,.0,.001)
        cut(P([(-.096,-.03,.078),(.096,-.03,.078),(-.078,.10,.062),(.078,.10,.062),(0,-.07,.146),(0,.075,.140)]),d*1.7,.008); chain(F,[(-.108,-.02,.046),(-.074,-.085,.118),(0,-.110,.142),(.074,-.085,.118),(.108,-.02,.046)],[.013]*5,tr*.85,5)
        for i in range(5): a=math.radians(-50+i*25); o=np.array([math.sin(a),0,math.cos(a)]); hull([F(o*.128+[0,-.10+.02*abs(i-2),0]+np.array([math.cos(a),0,-math.sin(a)])*.012*k) for k in(-1,1)]+[F(o*.128+[0,-.07,0]),F(o*(.200 if i==2 else .168)+[0,-.085,0])],tr)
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

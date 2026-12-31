"""The riders' horse: real proportions, bones and muscles where they are. It's one mesh on a skeleton, that horse.gd walks:
what is drawn `with part('S:head')` goes with one bone, 'S:skin' bends between them"""
from smith import *
import smith
#       bone: its parent, its joint (the art's space: -Y ahead, Z up)
def bones():
    B={'trunk':(None,(0,.10,1.25)),'neck':('trunk',(0,-.47,1.34)),'neck2':('neck',(0,-.74,1.62)),'head':('neck2',(0,-.985,1.86))}
    for s,x in(('l',1),('r',-1)):
        B['f1'+s]=('trunk',(x*.140,-.47,1.10)); B['f2'+s]=('f1'+s,(x*.145,-.445,.500)); B['f3'+s]=('f2'+s,(x*.146,-.435,.215))
        B['b1'+s]=('trunk',(x*.130,.52,1.22)); B['b2'+s]=('b1'+s,(x*.150,.41,.955)); B['b3'+s]=('b2'+s,(x*.140,.745,.600)); B['b4'+s]=('b3'+s,(x*.140,.715,.225))
    B['tail1']=('trunk',(0,.80,1.36)); B['tail2']=('tail1',(0,.89,1.14)); B['tail3']=('tail2',(0,.91,.86))
    B['cape1']=('trunk',(0,.12,1.86)); B['cape2']=('cape1',(0,.34,1.62)); B['cape3']=('cape2',(0,.62,1.42))
    B['hair']=('trunk',(0,-.02,2.44)); B['hair2']=('hair',(0,.10,2.32)); B['hair3']=('hair2',(0,.30,2.12)); return B
def seg(p,a,b): a,b=np.array(a),np.array(b); d=b-a; t=np.clip(((p-a)@d)/(d@d),0,1); return np.linalg.norm(p-a-t[:,None]*d,axis=1)
def skin_weights(p):
    """how much each bone holds each point"""
    B=bones(); J={k:np.array(v[1]) for k,v in B.items()}; N=list(B); W={k:np.zeros(len(p)) for k in N}; left=np.ones(len(p)); x,y,z=p.T
    for s,sg in(('l',1),('r',-1)):
        for L,top,r0 in((('f1','f2','f3'),(1.17,.93),(.135,.20)),(('b1','b2','b3','b4'),(1.36,1.02),(.185,.27))):
            c=[J[q+s] for q in L]; foot=c[-1]*[1,1,0]+[0,-.05,.0]; D=np.min([seg(p,a,b) for a,b in zip(c,c[1:]+[foot])],0); on=(1-ss(r0[0],r0[1],D))*ss(top[0],top[1],z)*(x*sg>-.01)*ss(-.01,.05,x*sg) ; on=np.where(z<.80,(x*sg>0)*(1.-np.zeros(len(p)))*((y<0) if L[0]=='f1' else (y>0)),on); rest=on*1.; 
            for i in range(1,len(c)):
                a,b,e=c[i-1],c[i],(c[i+1] if i+1<len(c) else foot); n=norm(norm(b-a)+norm(e-b)); w=ss(-.045,.045,(p-b)@n)*rest; W[L[i-1]+s]+=rest-w; rest=w
            W[L[-1]+s]+=rest; left=left-on
    left=np.clip(left,0,1); hd=ss(.055,-.055,y+.985-.10*(z-1.86))*(z>1.35); W['head']+=left*hd; left=left*(1-hd)
    for k,n,r in(('neck2',(0,-.62,.70),.12),('neck',(0,-.80,.55),.17)): w=left*ss(-r,r,(p-J[k])@norm(n))*(y<-.2); W[k]+=w; left=left-w
    W['trunk']+=left; M_=np.stack([W[k] for k in N],1); return M_/np.maximum(M_.sum(1,keepdims=True),1e-6)
def tail_weights(p):
    N=list(bones()); M_=np.zeros((len(p),len(N))); a=ss(1.27,1.02,p[:,2]); b=ss(.98,.74,p[:,2]); M_[:,N.index('tail1')]=1-a; M_[:,N.index('tail2')]=a-b*a; M_[:,N.index('tail3')]=b*a; return M_
SPECIAL={'skin':skin_weights,'tail':tail_weights}
def weights(tag,p):
    """tag: what follows 'S:'"""
    if tag in SPECIAL: return SPECIAL[tag](p)
    N=list(bones()); M_=np.zeros((len(p),len(N))); M_[:,N.index(tag)]=1; return M_
def anatomy(gaunt=0.,heavy=0.):
    c=np.ones(3)*.5; g=gaunt; w=1+heavy*.08; P=[]
    def E(p,r,k=.05,s=0,R=I3): P.append((E_(p,r,c,R,s),k,0))
    def C(a,b,x,y,k=.05,s=0): P.append((C_(a,b,x,y,c,s),k,0))
    def L(pts,rs,k=.03): [C(pts[i],pts[i+1],rs[i],rs[i+1],k) for i in range(len(pts)-1)]
    # the trunk
    E((0,-.22,1.165),(.245*w,.40,.315),.06); E((0,.12,1.155+.03*g),(.268*w-.03*g,.40,.285-.045*g),.10); E((0,.36,1.21+.03*g),(.215*w-.03*g,.26,.225-.04*g),.10); E((0,.58,1.27),(.205*w,.25,.215),.10)
    L([(0,-.44,1.455),(0,-.30,1.470),(0,-.12,1.436),(0,.12,1.415),(0,.34,1.424),(0,.52,1.436),(0,.70,1.400),(0,.80,1.345)],[.045,.052,.062,.070,.072,.066,.056,.040],.09)
    for x in(-1,1):
        E((x*.150*w,-.40,1.24),(.070,.115,.255),.055,0,rot(-24,0,0)); C((x*.120,-.33,1.42),(x*.180*w,-.60,1.14),.024,.034,.055)                          # the shoulder blade
        E((x*.180*w,-.40,1.075),(.062,.135,.125),.035,0,rot(-30,0,0)); E((x*.150*w,-.56,1.13),(.064,.090,.130),.07); E((x*.075,-.600,1.12),(.085*w,.080,.160),.07); E((x*.13,-.46,.96),(.070,.10,.12),.05)
        E((x*.120*w,.52,1.315),(.105,.215,.125),.05,0,rot(12,0,0)); C((x*.190*w,.415,1.355),(x*.172,.44,1.30),.028,.035,.06)                             # the rump
        E((x*.145*w,.65,1.14),(.088,.118,.225),.040,0,rot(14,0,0)); E((x*.165*w,.50,1.10),(.076,.135,.215),.040,0,rot(-16,0,0)); E((x*.135,.41,.985),(.070,.080,.085),.05)
        E((x*.100,.715,1.13),(.058,.052,.150),.06,0,rot(8,0,0)); C((x*.17,.40,1.13),(x*.150,.28,.93),.018,.012,.06)
    # the neck
    L([(0,-.36,1.460),(0,-.52,1.640),(0,-.72,1.830),(0,-.90,1.955),(0,-.985,1.975)],[.055,.048+.01*heavy,.043+.012*heavy,.042,.044],.06)
    L([(0,-.44,1.32),(0,-.64,1.52),(0,-.84,1.73),(0,-.955,1.860)],[.150*w,.112*w,.083*w,.070],.07); L([(0,-.60,1.18),(0,-.735,1.36),(0,-.865,1.56),(0,-.980,1.715)],[.105*w,.076*w,.060,.056],.06)
    for x in(-1,1): L([(x*.080,-.67,1.22),(x*.076,-.765,1.38),(x*.062,-.885,1.575),(x*.052,-.99,1.735)],[.030,.029,.024,.020],.022); L([(x*.115,-.50,1.33),(x*.092,-.66,1.56),(x*.070,-.85,1.77),(x*.055,-.955,1.90)],[.058,.044,.032,.024],.030)
    # the head
    E((0,-1.045,1.915),(.066,.080,.066),.03); L([(0,-1.085,1.925),(0,-1.20,1.830),(0,-1.33,1.695),(0,-1.425,1.590)],[.054,.047,.034,.028],.025); L([(0,-1.10,1.845),(0,-1.24,1.730),(0,-1.36,1.615)],[.062,.050,.036],.03)
    L([(0,-1.14,1.755),(0,-1.28,1.640),(0,-1.400,1.548)],[.046,.040,.032],.02); L([(0,-1.095,1.735),(0,-1.20,1.650),(0,-1.315,1.555),(0,-1.375,1.510)],[.030,.028,.024,.022],.022)
    for x in(-1,1):
        E((x*.040,-1.085,1.775),(.030,.092,.098),.022,0,rot(-10,0,0)); C((x*.063,-1.125,1.812),(x*.050,-1.270,1.690),.0095,.0065,.012)                   # cheek
        E((x*.056,-1.112,1.888),(.026,.042,.032),.018,0,rot(-40,0,0)); C((x*.030,-1.09,1.935),(x*.058,-1.095,1.905),.017,.014,.014)                      # brow
        E((x*.036,-1.420,1.582),(.022,.036,.032),.030,0,rot(-40,0,0)); E((x*.018,-1.443,1.545),(.028,.026,.030),.030); E((x*.014,-1.405,1.509),(.025,.030,.019),.022); C((x*.030,-1.03,1.965),(x*.044,-1.025,2.00),.024,.018,.02)
    for x in(-1,1): E((x*.056,-1.440,1.590),(.017,.012,.024),.008,1,rot(-28,0,x*-26)); E((x*.079,-1.126,1.870),(.020,.025,.019),.008,1,rot(-38,0,0)); C((x*.080,-1.075,1.945),(x*.082,-1.06,1.915),.018,.014,.030,1); C((x*.072,-1.20,1.760),(x*.064,-1.33,1.640),.013,.010,.030,1)
    C((-.05,-1.447,1.519),(.05,-1.447,1.519),.0035,.0035,.004,1); [C((x*.036,-1.455,1.521),(x*.052,-1.385,1.545),.0038,.0030,.004,1) for x in(-1,1)]
    # the legs, standing
    J={k:np.array(v[1]) for k,v in bones().items()}
    for s,x in(('l',1),('r',-1)):
        for h in(0,1):
            X=np.array([1.,0,0])
            if not h: a,b,d=np.array([x*.140,-.43,.945]),J['f2'+s],J['f3'+s]; e=d+[0,-.060,-.117]
            else: a,b,d=np.array([x*.150,.42,.96]),J['b3'+s],J['b4'+s]; e=d+[0,-.065,-.125]
            u=norm(b-a); v=norm(d-b); bk=norm(np.cross([1,0,0],v)); bk=bk*(1 if bk[1]>0 else -1)
            if not h:
                bu=norm(np.cross([1,0,0],u)); bu=bu*(1 if bu[1]>0 else -1); C(a,b,.068*w,.036,.05); C(a+u*.02-bu*.030,a+u*.27-bu*.018,.048,.029,.022); C(a+bu*.040+X*x*.012,a+u*.28+bu*.020,.046,.022,.022)
                E(b,(.041,.044,.052),.022); [C(b-bk*.020+X*q-v*.02,b-bk*.020+X*q*.9+v*.022,.020,.018,.012) for q in(.018,-.018)]; E(b+bk*.036-v*.006,(.018,.018,.027),.014)
            else:
                C(a,b,.082*w,.034,.05); C(a+[0,.06,-.02],a+u*.24+[0,.055,.0],.058,.028,.03); C(a+u*.02+X*x*.02,a+u*.27+X*x*.010,.050,.026,.025); C(a+u*.22+[0,.070,.0],b+[0,.050,.050],.015,.014,.018)
                E(b,(.037,.051,.060),.022); C(b+[0,.028,.030],b+[0,.066,.052],.026,.019,.018); C(b+[0,.040,.02],b+bk*.028+v*.09,.020,.016,.018)
            C(b,d,.029,.027,.020); C(b+bk*.029+v*.05,d+bk*.026-v*.035,.0135,.0145,.010); E(d,(.037,.039,.039),.016); E(d+bk*.026+v*.008,(.025,.018,.022),.014); C(d,e,.029,.033,.016); C(e-norm(e-d)*.012,e,.038,.042,.010)
    return P
AX=norm(np.array([0,-1.40,1.56])-np.array([0,-1.02,1.92])); UP=norm(np.cross(AX,[1,0,0])); UP=UP if UP[2]>0 else -UP
along=lambda p:(p-np.array([0,-1.02,1.92]))@AX                    # down the face from the poll, and above its line
above=lambda p:(p-np.array([0,-1.02,1.92]))@UP
EYE=lambda p:np.minimum(9,np.linalg.norm(p*[0,1,1]-[0,-1.122,1.868],axis=1)-.038+np.where(np.abs(p[:,0])<.035,1,0))
FACE=both(lambda p:.36-along(p),lambda p:along(p)+.03,lambda p:above(p)+.055+.05*along(p),lambda p:-.93-p[:,1],EYE)
BREAST=both(lambda p:p[:,1]+.86+.6*np.clip(p[:,2]-1.42,0,1),pl((0,-.30,1.2),(0,-1,0)),pl((0,0,.95),(0,0,1)),pl((0,-.62,1.44),(0,-.45,-1)))
RUMP=both(pl((0,.36,1.2),(0,1,0)),lambda p:p[:,2]-1.0-.03*np.cos(p[:,1]*30))
def horse(coat,mane,eye,mat='hide',gaunt=0.,heavy=0.,long=1.,hoof=G(.16,.14,.12),shoe=None,points=None,muzzle=None,dapple=0.,tris=13500):
    c=np.asarray(coat,float); pt=np.asarray(points if points is not None else c*.45,float); mz=np.asarray(muzzle if muzzle is not None else c*.35,float); g=gaunt; r=np.random.default_rng(5); m_=np.asarray(mane,float)
    def disp(q):
        x,y,z=q.T; m=ss(-.36,-.22,y)*(1-ss(.36,.50,y))*ss(.90,.99,z)*(1-ss(1.30,1.40,z))*ss(.09,.17,np.abs(x)); ph=(y+.34*(z-1.2))/.074; return m*(.0012+g*.0135)*np.cos(2*np.pi*ph)+.0014*fbm(q,2,8,3)+.0035*g*fbm(q,2,14,5)
    F=Field(anatomy(gaunt,heavy),(-.40,-1.62,-.02),(.40,1.02,2.22),.0075,disp)
    def paint(ct):
        x,y,z=ct.T; q=mix(np.tile(c,(len(ct),1)),c*.72,ss(-.1,.5,fbm(ct,3,6,2))*.45); q=mix(q,c*.78,(1-ss(.92,1.05,z))*.5)
        if dapple: q=mix(q,c*.62,ss(-.10,.18,fbm(ct,1,15,8))*ss(-.6,.2,fbm(ct,2,2.2,4))*(z>.8)*(y>-.8)*dapple)
        q=mix(q,pt,(1-ss(.42,.78,z))*.85*(np.abs(y+1.2)>.5)); q=mix(q,mz,ss(.40,.53,along(ct))*(y<-1.2)*.92); de=np.minimum(9,np.linalg.norm((np.stack([np.abs(x),y,z],1)-[.074,-1.126,1.870])/[1.6,1.35,1.2],axis=1)); return mix(q,mz*.8,(1-ss(.016,.034,de))*.9)
    with part('S:skin'),M(mat):                              # the head gets more of the triangles than its size
        F.draw(paint,int(tris*.72),lambda p:p[:,1]+.93+.0*p[:,2]); F.draw(paint,int(tris*.28),lambda p:-.93-p[:,1])
    J={k:np.array(v[1]) for k,v in bones().items()}
    for b in('f3l','f3r','b4l','b4r'):                       # the hooves
        with part('S:'+b),M('gloss'):
            e=J[b]+([0,-.060,-.117] if b[0]=='f' else [0,-.065,-.125]); h=e[2]-.004; R=[]; t_=np.arange(16)*2*np.pi/16
            for t in(0.,.14,.93,1.): q=e+np.array([0,-.036*t,-h*t]); R.append([q+[(.040+.027*t)*math.cos(s),-((.043+.029*t)*max(math.sin(s),0)+(.040+.012*t)*min(math.sin(s),0)),.022*(1-t)*math.sin(s)] for s in t_])
            P=np.array(R)[:,::-1]; V=P.reshape(-1,3); f=np.array(grid(4,16,True)); f=np.concatenate([f[:,[0,1,2]],f[:,[0,2,3]]]); n=np.cross(V[f[:,1]]-V[f[:,0]],V[f[:,2]]-V[f[:,0]]); f=f if (n*(V[f].mean(1)-V.mean(0))).sum()>0 else f[:,::-1]; emit(V,f,hoof)
            if shoe is not None:
                with M('gold'): hoop(P[-1]+[0,0,.006],.007,shoe,4)
    with part('S:head'):
        for x in(-1,1):
            o=np.array([x*.047,-1.020,1.992]); up=norm(np.array([x*.10,-.16,1.])); fr=norm(np.array([x*.55,-1,0])); fr=norm(fr-up*(fr@up)); s=np.cross(up,fr); G_=[]
            for t in np.linspace(0,1,8): q=.0275*(math.sin(math.pi*min(1,.24+.76*t))**.75)*(1 if t<.98 else .3)+.0008; op=.50+.75*math.sin(math.pi*t)**.7; G_.append([o+up*.155*t+fr*.010*t*t+fr*q*1.1*math.cos(k)+s*q*math.sin(k) for k in np.linspace(op,2*np.pi-op,9)])
            with M(mat): surf(np.array(G_),c*.95,False,.0045)
            o=np.array([x*.0655,-1.126,1.870]); ux=norm(np.array([x*.92,-.38,.0])); al=norm(np.array([0,-.72,-.60])); al=norm(al-ux*(al@ux)); pe=np.cross(ux,al); pe=pe if pe[2]>0 else -pe
            with M('gloss'): ball(W0,o,(.0205,.0245,.0215),G(.10,.05,.03),0,2)
            ball(Fr(o+ux*.0165,np.stack([ux,al,pe],1)),(0,0,0),(.0055,.0100,.0062),eye,1,1)
            with M(mat): [rod([o+ux*(.0165-.010*abs(math.cos(k))**2)+al*.0265*math.cos(k)+pe*sg*h*math.sin(k) for k in np.linspace(-.1,math.pi+.1,9)],rr*np.array([.5,.7,.9,1,1,1,.9,.7,.5]),mz*.7,4) for sg,h,rr in((1,.0125,.0068),(1,.0195,.0050),(-1,.0145,.0050))]
    def lock(q,pts,w,n,k=8,spread=.012):
        C0=curve(pts,k); t=np.linspace(0,1,k)[:,None]
        for _ in range(n): rod(C0[0]+(C0-C0[0])*r.uniform(.82,1.05)+r.normal(size=3)*spread*.6*np.minimum(1,.35+t)+r.normal(size=3)*spread*[1.6,1.6,.6]*t**1.6,w*np.interp(t[:,0],[0,.2,.6,1],[.8,1.2,1.05,.12]),m_*r.uniform(.60,1.30),3,False)
    K=curve([(0,-1.000,2.012),(0,-.90,1.990),(0,-.72,1.868),(0,-.52,1.682),(0,-.37,1.500)],60)
    with M('hair'):
        with part('S:skin'):
            for i in range(64): t=(i+r.random())/64; q=K[int(t*59)]+[r.normal()*.006,0,-.006]; l=(.24+.13*math.sin(t*3))*long*r.uniform(.72,1.12); s=1 if r.random()<.90 else -1; h=.052+.075*t**1.2; lock(q,[q,q+[s*.028,.006,.020],q+[s*(h+.008),.016,-.045],q+[s*(h+.030),.050+.02*r.normal(),-l*.55],q+[s*(h+.030)+r.normal()*.015,.085+r.normal()*.035,-l]],.0074,4)
        with part('S:head'):
            for i in range(10): q=np.array([r.normal()*.012,-1.015,2.010]); lock(q,[q,q+[r.normal()*.018,-.055,.004],q+[r.normal()*.030,-.125,-.085],q+[r.normal()*.036,-.185,-.175*long-.02*r.random()]],.0060,4,7)
        with part('S:tail'):
            for i in range(38): a=r.uniform(0,6.28); q=np.array([.020*math.cos(a),.800,1.345+.020*math.sin(a)]); d=r.normal(size=3); lock(q,[q,q+[d[0]*.012,.065,.004],q+[d[0]*.030,.115+.015*d[1],-.14],q+[d[0]*.045,.105+.03*d[1],-.46],q+[d[0]*.045,.085+.045*d[1],-.86*r.uniform(.78,1.03)]],.0088,4,9,.018)
    return F
def tack(F,lt,metal,saddle=None):
    nose=lambda p:(p[:,1]<-.94)&(p[:,2]>1.42)
    with M('velvet'):
        with part('S:head'): F.draw(lt,260,lambda p:np.where(nose(p),.012-np.abs(along(p)-.345),-1),.008,.006); F.draw(lt,260,lambda p:np.where(nose(p)&(along(p)>.0)&(along(p)<.345),.011-np.abs(above(p)+.055+.03*along(p)),-1),.007,.005)
        with part('S:trunk'):
            F.draw(lt,320,lambda p:np.where((p[:,1]<-.18)&(p[:,2]<1.36)&(p[:,2]>1.0),.024-np.abs(p[:,2]-1.15-.10*np.abs(p[:,1]+.72)),-1),.012); F.draw(np.asarray(saddle if saddle is not None else lt*1.2),700,both(lambda p:.27-np.abs(p[:,1]-.02),lambda p:p[:,2]-1.10-.35*np.abs(p[:,1]-.02)),.030)
            sd=np.asarray(saddle if saddle is not None else lt)*.8; pipe([(-.13,-.25,1.46),(0,-.26,1.58),(.13,-.25,1.46)],[.035,.045,.035],sd,8,8); pipe([(-.16,.30,1.47),(0,.33,1.60),(.16,.30,1.47)],[.040,.055,.040],sd,8,8)
    with part('S:head'),M('gold'): [pipe([(x*.064,-1.290,1.545),(x*.072,-1.305,1.525),(x*.066,-1.315,1.500)],[.012,.014,.012],metal,4,6) for x in(-1,1)]
def bard(F,col,mat,rim,pieces=((FACE,'S:head',900),(BREAST,'S:trunk',1100),(RUMP,'S:trunk',1100)),off=.022,tw=.013):
    """its armour: over the face, the breast, the rump"""
    for S,b,n in pieces:
        with part(b):
            with M(mat): F.draw(col,n,S,off)
            with M('gold' if mat=='enamel' else mat): F.draw(rim,int(n*.55),both(S,lambda p,S=S:tw-S(p)),off+.006,.011)
def crinet(F,col,mat,rim,n=8,off=.020):
    """plates down its neck, one over the other"""
    K=curve([(0,-.965,1.930),(0,-.84,1.80),(0,-.70,1.645),(0,-.555,1.50)],n+1)
    for i in range(n):
        c=(K[i]+K[i+1])/2; d=norm(K[i+1]-K[i]); up=norm(np.array([0,-d[2],d[1]])); up=up if up[2]>0 else -up; q=lambda p,c=c,d=d,up=up:(p-c)@d+.35*np.clip(-((p-c)@up),0,1); S=both(lambda p,q=q:.045-np.abs(q(p)),lambda p,c=c,up=up:(p-c)@up+.075+.005*n)
        with part('S:'+('neck2' if K[i][1]<-.74 else 'neck')):
            with M(mat): F.draw(col,170,S,off+.0035*(i%2)+.002)
            with M('gold' if mat=='enamel' else mat): F.draw(rim,90,both(S,lambda p,S=S,q=q:np.where(q(p)>0,.009-S(p),-1)),off+.0035*(i%2)+.006,.006)

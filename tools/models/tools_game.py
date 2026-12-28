# the survivors' tools. The grip (right hand) is the origin; f points forward (+Z in the game), z up, x to the left of
# whoever holds it. `with part('slide')`: a piece that moves or comes off (Hero3D, Moves): it keeps the tool's origin
from game import *
import marine
from marine import loft,katana,cut,rubbed,finish,VOID,BLOOD
from mathutils.geometry import tessellate_polygon
K=Fr(); GUN=G(.205,.21,.225); POLY=G(.15,.15,.155); STEEL_=G(.46,.47,.49); WALNUT=G(.27,.155,.085); RUB=G(.085,.085,.088); BRASS=G(.66,.50,.22); BRONZE=G(.50,.35,.15); OLIVE=G(.26,.29,.17); TAN=G(.40,.35,.26)
V=lambda x,f,z:np.array([x,-f,z],float)
def prof(pts,w,col,b=.004,x=0.,edge=None,taper=None):
    """a side view given a thickness: points (f, z), concave shapes too; its two outlines are cut off by b"""
    P=np.array(pts,float); a=(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1]).sum(); P=P if a>0 else P[::-1]; n=len(P)
    d=np.roll(P,-1,0)-P; d/=np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-9); q=np.roll(d,1,0); m=np.stack([-(d+q)[:,1],(d+q)[:,0]],1); m/=np.maximum(np.linalg.norm(m,axis=1,keepdims=True),1e-6); k=np.clip((m*np.stack([-d[:,1],d[:,0]],1)).sum(1),.45,1); I=P+m*(b/k)[:,None]
    W=np.full(n,w) if taper is None else np.array([taper(*p) for p in P]); R=[(I,-W),(P,-W+b),(P,W-b),(I,W)]; vs=np.concatenate([np.stack([x+s,-p[:,0],p[:,1]],1) for p,s in R]); col=np.asarray(col,float); e=rubbed(col)*.8+col*.2 if edge is None else np.asarray(edge,float); f=[];c=[]
    for r in range(3):
        for i in range(n): j=(i+1)%n; f+=[[r*n+i,r*n+j,(r+1)*n+j],[r*n+i,(r+1)*n+j,(r+1)*n+i]]; c+=[col if r==1 else e]*2
    T=[list(t) for t in tessellate_polygon([[Vector((p[0],p[1],0)) for p in I]])]
    for t in T: u,w_=I[t[1]]-I[t[0]],I[t[2]]-I[t[0]]; t=t if u[0]*w_[1]-u[1]*w_[0]>0 else t[::-1]; f+=[[3*n+k for k in t],[k for k in t[::-1]]]; c+=[col,col]
    f=np.array(f); t=vs[f]; f=f if (np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])*(t.mean(1)-vs.mean(0))).sum()>0 else f[:,::-1]; emit(vs,f,np.array(c),0,0,.03)
def rod(f0,f1,z,r,col,r1=None,n=14,x=0.,gl=0): tube(K,V(x,f0,z),V(x,f1,z),r,r if r1 is None else r1,col,n,gl)
def axle(x0,x1,f,z,r,col,r1=None,n=16,gl=0): tube(K,V(x0,f,z),V(x1,f,z),r,r if r1 is None else r1,col,n,gl)
def bx(x,f,z,sx,sf,sz,col,b=.003): cut([V(x+i*sx/2,f+j*sf/2,z+k*sz/2) for i in(-1,1) for j in(-1,1) for k in(-1,1)],col,b)
def slot(x,f,z,sx,sf,sz,col=VOID,gl=0): hull([V(x+i*sx/2,f+j*sf/2,z+k*sz/2) for i in(-1,1) for j in(-1,1) for k in(-1,1)],col,gl,0)
def path(pts,r,col,n=8): chain(K,[V(*p) for p in pts],[r]*len(pts),col,n); [ball(K,V(*p),r*.99,col) for p in pts[1:-1]]
def rail(f0,f1,z,w=.011): slot(0,(f0+f1)/2,z,w*1.5,f1-f0,.006,GUN); [slot(0,f,z+.005,w*2,.007,.006,GUN*1.25) for f in np.arange(f0+.006,f1,.0145)]
def screws(ps,x,r=.0045):
    for f,z in ps: [axle(s*x,s*(x+.0015),f,z,r,STEEL_*.7,n=6) for s in(-1,1)]
def guard(f0,f1,z0,z1): path([(0,f0,z0),(0,f0-.004,z1+.012),(0,f0-.016,z1),(0,f1+.016,z1),(0,f1,z0)],.0045,GUN,6); path([(0,(f0+f1)/2+.004,z0),(0,(f0+f1)/2-.004,(z0+z1)/2),(0,(f0+f1)/2+.004,z1+.014)],.0042,STEEL_*.6,6)
def muzzle(f,z,r,x=0.): rod(f-.001,f+.0008,z,r,VOID,n=12,x=x)
def lens(f,z,r,c,d=1,x=0.): rod(f,f+.0012*d,z,r,c,n=14,x=x,gl=1)
def pistol():                                                 # a heavy service pistol, with a lamp under the barrel
    prof([(-.080,.046),(.270,.046),(.270,.012),(.128,.006),(.100,-.004),(.046,-.010),(.034,-.040),(.012,-.158),(-.066,-.146),(-.050,-.052),(-.076,.012),(-.094,.030)],.024,POLY,.006); [prof([(.026-i*.0045,-.030-i*.020),(-.044-i*.003,-.024-i*.020),(-.045-i*.003,-.031-i*.020),(.0245-i*.0045,-.037-i*.020)],.0258,RUB*1.6,.002) for i in range(5)]
    prof([(.010,-.158),(.006,-.172),(-.070,-.160),(-.066,-.146)],.023,GUN,.003); guard(.118,.040,.0,-.050); rod(.27,.305,.075,.0155,STEEL_*.75); muzzle(.305,.075,.009); screws([(.085,.024),(-.040,.022)],.024)
    prof([(.150,.010),(.262,.010),(.268,-.004),(.262,-.030),(.160,-.030),(.148,-.012)],.017,GUN,.004); lens(.264,-.011,.011,(1,.92,.75)); slot(.018,.205,-.012,.002,.030,.006,(.9,.12,.05),1)
    with part('slide'):
        prof([(-.090,.048),(.284,.048),(.284,.088),(.268,.104),(-.070,.104),(-.092,.086)],.0245,GUN*1.15,.006); [slot(s*.0246,-.066+i*.0105,.076,.0015,.0045,.044) for s in(-1,1) for i in range(6)]; [slot(s*.0246,.215+i*.0105,.076,.0015,.0045,.040) for s in(-1,1) for i in range(4)]
        slot(-.012,.088,.0985,.026,.062,.013,STEEL_*.8); slot(0,.268,.108,.006,.014,.012,GUN); [slot(s*.009,-.072,.109,.008,.012,.012,GUN) for s in(-1,1)]; [slot(s*.009,-.0785,.111,.003,.0012,.004,(.35,1,.4),1) for s in(-1,1)]; slot(0,.2605,.111,.003,.0012,.004,(1,.45,.1),1); prof([(-.092,.084),(-.106,.082),(-.108,.066),(-.092,.060)],.006,STEEL_*.6,.002)
def shell12(x,f,z,l=.052): tube(K,V(x,f,z),V(x,f,z+l),.0125,.0125,(.42,.045,.03),10); tube(K,V(x,f,z-.013),V(x,f,z),.0135,.0135,BRASS,10)
def shotgun():                                                # pump action: steel and walnut, spare shells on the side
    prof([(-.060,.030),(.020,.014),(.180,.014),(.215,.032),(.215,.098),(.185,.112),(-.030,.112),(-.074,.082)],.029,GUN*1.1,.007); slot(-.0292,.105,.080,.002,.085,.030,STEEL_*.9); slot(-.0296,.105,.0655,.002,.088,.003); slot(0,.110,.0135,.026,.090,.003); screws([(.155,.034),(.005,.034),(-.035,.060)],.029,.005)
    rod(.215,.835,.086,.0205,GUN*1.3,n=16); muzzle(.835,.086,.0155); rod(.215,.690,.040,.0195,GUN*1.1,n=14); rod(.690,.722,.040,.0235,STEEL_*.6,n=14); prof([(.655,.028),(.680,.028),(.680,.100),(.655,.100)],.012,GUN,.003); ball(K,V(0,.822,.110),.006,BRASS); slot(0,.52,.1085,.009,.60,.004,GUN*1.2); [slot(0,f,.1055,.006,.012,.006,GUN) for f in np.arange(.24,.82,.052)]
    guard(.112,.030,.014,-.040); prof([(-.050,.088),(-.056,.026),(-.012,.010),(.012,-.010),(.004,-.050),(-.026,-.068),(-.062,-.054),(-.110,-.018),(-.170,-.008),(-.402,-.066),(-.402,.056),(-.180,.074),(-.100,.080)],.026,WALNUT,.012,edge=WALNUT*1.15); [prof([(-.004-i*.010,-.012-i*.006),(-.014-i*.010,-.016-i*.006),(-.030-i*.010,.004-i*.001),(-.020-i*.010,.008-i*.001)],.0268,WALNUT*.45,.001) for i in range(5)]
    prof([(-.402,-.068),(-.430,-.074),(-.434,.052),(-.402,.058)],.027,RUB,.006); prof([(.020,.040),(.150,.040),(.150,.074),(.020,.074)],.004,POLY,.001,x=.033); [shell12(.047,.038+i*.031,.040) for i in range(4)]
    with part('pump'):
        prof([(.350,.020),(.362,.006),(.560,.004),(.590,.022),(.590,.052),(.560,.066),(.362,.066),(.350,.054)],.033,WALNUT,.012,edge=WALNUT*1.15); [prof([(f,.0),(f+.007,.0),(f+.007,.060),(f,.060)],.0342,WALNUT*.4,.0015) for f in np.arange(.378,.56,.021)]; [slot(s*.024,.29,.052,.004,.14,.010,STEEL_*.7) for s in(-1,1)]
def machinegun():                                             # a light machine gun, fed by a drum
    prof([(-.090,.030),(.020,.012),(.190,.010),(.215,.030),(.215,.112),(.190,.122),(-.080,.122),(-.100,.100)],.030,GUN,.007); slot(-.0302,.085,.088,.002,.085,.024,STEEL_*.7); slot(-.0312,.085,.074,.002,.088,.004,GUN*.5); rail(-.07,.50,.123); screws([(-.050,.052),(.165,.034),(.180,.100)],.030); axle(.030,.040,-.03,.092,.007,STEEL_*.7,n=8)
    prof([(.215,.028),(.500,.034),(.512,.048),(.512,.106),(.500,.118),(.215,.120)],.034,POLY*1.1,.010); [slot(s*.0342,.262+i*.052,.078,.002,.034,.016) for s in(-1,1) for i in range(5)]; [slot(0,.262+i*.052,.0325,.026,.030,.004) for i in range(5)]
    rod(.51,.765,.080,.0145,GUN*1.4,n=14); rod(.51,.63,.108,.008,GUN*1.2,n=8); prof([(.610,.066),(.640,.066),(.636,.110),(.630,.158),(.620,.158),(.614,.110)],.008,GUN,.003); rod(.765,.845,.080,.021,GUN,n=12); [slot(math.cos(a)*.0205,.808,.080+math.sin(a)*.0205,.006,.046,.006) for a in np.arange(6)*1.047+.52]; muzzle(.845,.080,.010)
    [path([(s*.016,.505,.030),(s*.022,.700,.022)],.0062,GUN*1.2,6) or bx(s*.022,.706,.021,.014,.024,.016,RUB) for s in(-1,1)]                     # folded bipod
    prof([(.040,.016),(-.034,.018),(-.076,-.130),(-.068,-.150),(-.010,-.156),(.002,-.110),(.022,-.050)],.021,POLY,.007); [slot(s*.0212,-.026-i*.006,-.040-i*.020,.0015,.046,.006,POLY*.45) for s in(-1,1) for i in range(5)]; guard(.110,.036,.012,-.040)
    rod(-.095,-.300,.085,.019,GUN*1.2,n=12); prof([(-.190,.112),(-.350,.112),(-.392,.106),(-.396,-.050),(-.360,-.056),(-.330,.020),(-.205,.058)],.020,POLY*1.1,.006); prof([(-.392,-.054),(-.414,-.054),(-.414,.108),(-.392,.108)],.022,RUB,.005)
    prof([(.020,.128),(.110,.128),(.106,.150),(.098,.186),(.034,.186),(.024,.150)],.021,GUN*1.1,.004); slot(0,.1005,.163,.028,.006,.034,(.012,.02,.03)); slot(0,.0335,.163,.028,.004,.034,(.02,.03,.045)); slot(0,.0312,.163,.004,.001,.004,(1,.10,.05),1)
    with part('mag'):
        prof([(.045,.016),(.135,.016),(.130,-.040),(.050,-.040)],.018,GUN,.004); axle(-.052,.052,.088,-.112,.098,GUN*1.1,n=20); [axle(s*.052,s*.060,.088,-.112,.084,GUN*.8,n=20) for s in(-1,1)]; [axle(s*.060,s*.068,.088,-.112,.020,STEEL_*.7,n=10) for s in(-1,1)]; [hull([V(s*.0605+i*.003,.088+math.cos(a)*r+math.sin(a)*k*.004,-.112+math.sin(a)*r-math.cos(a)*k*.004) for i in(-1,1) for r in(.026,.078) for k in(-1,1)],GUN*1.5) for s in(-1,1) for a in np.arange(6)*1.047]
def eagle():                                                  # a bolt-action sniper: long fluted barrel, big scope, chassis stock, bipod
    prof([(-.085,.040),(.225,.040),(.225,.108),(.205,.120),(-.060,.120),(-.092,.092)],.026,GUN*1.1,.008); slot(-.0262,.085,.098,.002,.105,.026,VOID); slot(-.024,.085,.092,.002,.100,.010,STEEL_*.8); rail(-.05,.30,.121)
    prof([(-.100,.040),(.560,.044),(.585,.058),(.585,.078),(.560,.090),(.225,.090),(.225,.050),(-.100,.050)],.031,TAN,.008); prof([(-.100,.044),(.250,.046),(.290,.030),(.200,.010),(.030,.010),(.020,.016),(-.060,.020)],.027,TAN*.92,.007); [slot(s*.0312,.300+i*.062,.068,.002,.042,.016) for s in(-1,1) for i in range(4)]; screws([(.030,.028),(.205,.030),(-.070,.032)],.027)
    rod(.225,.430,.088,.0245,GUN*1.2,n=16); rod(.430,1.020,.088,.0205,GUN*1.2,.0165,n=16); [slot(math.cos(a)*.0185,.740,.088+math.sin(a)*.0185,.005,.420,.005,GUN*.35) for a in np.arange(6)*1.047]
    prof([(1.015,.066),(1.130,.062),(1.142,.072),(1.142,.104),(1.130,.114),(1.015,.110)],.031,GUN,.006); [slot(s*.0312,1.045+i*.034,.088,.002,.016,.034) for s in(-1,1) for i in range(3)]; muzzle(1.142,.088,.011)
    Z=.186; rod(-.075,.245,Z,.0215,GUN*.9,n=16); rod(.245,.300,Z,.0215,GUN*.9,.0385,n=18); rod(.300,.385,Z,.0385,GUN*.9,n=18); lens(.3846,Z,.0335,(.012,.02,.05)); lens(.3852,Z+.010,.013,(.08,.16,.32),x=-.008); rod(-.075,-.115,Z,.0215,GUN*.9,.031,n=16); rod(-.115,-.160,Z,.031,GUN*.9,n=16); lens(-.160,Z,.026,(.02,.05,.08),-1)       # the scope
    rod(.085,.135,Z,.028,GUN,n=8); tube(K,V(0,.110,Z+.020),V(0,.110,Z+.052),.0175,.0165,GUN*1.3,12); tube(K,V(-.020,.110,Z),V(-.050,.110,Z),.0165,.0155,GUN*1.3,12); [prof([(f,.128),(f+.026,.128),(f+.026,Z+.026),(f,Z+.026)],.0275,GUN*1.2,.004) for f in(-.030,.190)]
    prof([(-.090,.092),(-.090,.036),(-.255,.026),(-.300,-.070),(-.418,-.086),(-.418,.094),(-.300,.094)],.0225,TAN,.008); slot(0,-.345,-.040,.0455,.050,.050,VOID); prof([(-.130,.100),(-.300,.100),(-.306,.134),(-.290,.142),(-.140,.142),(-.126,.130)],.020,POLY,.008); prof([(-.418,-.090),(-.444,-.092),(-.448,.096),(-.418,.098)],.0245,RUB,.006); [axle(s*.0225,s*.031,-.215,.112,.012,GUN*1.3,n=10) for s in(-1,1)]
    prof([(.026,.024),(-.048,.026),(-.080,-.124),(-.066,-.146),(-.014,-.146),(-.002,-.100),(.012,-.040)],.022,POLY,.008); [slot(s*.0222,-.028-i*.005,-.036-i*.021,.0015,.044,.007,POLY*.45) for s in(-1,1) for i in range(5)]; guard(.108,.028,.014,-.036)
    axle(-.034,.034,.500,.036,.011,GUN*1.2,n=10); [path([(s*.026,.500,.034),(s*.030,.700,.020)],.0085,GUN*1.25,8) or path([(s*.030,.700,.020),(s*.031,.795,.013)],.0060,STEEL_*.7,8) or ball(K,V(s*.031,.800,.012),.0115,RUB) for s in(-1,1)]
    with part('mag'): prof([(.110,.024),(.196,.024),(.190,-.090),(.182,-.098),(.100,-.090)],.0185,GUN*.9,.004); [slot(s*.0187,.146-i*.002,-.012-i*.022,.0015,.062,.005,GUN*.35) for s in(-1,1) for i in range(4)]; prof([(.092,-.088),(.192,-.098),(.190,-.108),(.092,-.099)],.021,POLY,.003)
    with part('bolt'): rod(.0,.090,.098,.0125,STEEL_*1.1,n=12); path([(-.012,.062,.096),(-.045,.060,.084),(-.082,.052,.056)],.0068,STEEL_*1.05,8); ball(K,V(-.088,.050,.050),.0165,RUB*1.5)
def grapple():                                                # a line launcher: a drum of cable, compressed air, a folding hook
    Y=G(.62,.46,.08); prof([(-.070,.020),(.030,.012),(.250,.010),(.262,.030),(.262,.096),(.240,.112),(-.040,.112),(-.076,.084)],.036,GUN*1.15,.010); axle(-.062,.062,.055,.062,.080,STEEL_*.45,n=20); [axle(x,x+.0085,.055,.062,.098,STEEL_*(.62 if i%2 else .40),n=18) for i,x in enumerate(np.linspace(-.052,.043,10))]; [axle(s*.062,s*.072,.055,.062,.112,Y*.8,n=20) for s in(-1,1)]; [axle(s*.072,s*.084,.055,.062,.030,GUN*1.3,n=10) for s in(-1,1)]
    [slot(s*.0725,.055+math.cos(a)*.070,.062+math.sin(a)*.070,.003,.030,.030) for s in(-1,1) for a in np.arange(5)*1.257]; path([(.084,.055,.062),(.096,.055,.110),(.118,.055,.112)],.007,STEEL_*.8,8)                    # the crank
    rod(.262,.300,.062,.050,GUN,n=16); rod(.300,.470,.062,.040,GUN*1.25,n=16); [rod(f,f+.012,.062,.0435,GUN*.9,n=16) for f in(.330,.380,.430)]; rod(.470,.486,.062,.046,Y,n=16); muzzle(.486,.062,.034); rod(.120,.400,.002,.024,G(.34,.10,.07),n=14); rod(.400,.420,.002,.024,G(.34,.10,.07),.010,n=14); rod(.095,.120,.002,.014,BRASS,n=8)
    path([(.0,.420,.002),(.0,.440,.012),(.0,.440,.030)],.006,BRASS*.8,6); axle(.036,.046,.200,.080,.016,BRASS,n=12); axle(.046,.0468,.200,.080,.013,(.55,.55,.48),n=12,gl=1); prof([(.034,.014),(-.038,.016),(-.074,-.128),(-.062,-.146),(-.010,-.146),(.004,-.090)],.021,POLY,.007); guard(.108,.030,.010,-.042)
    with part('lead'):
        rod(.40,.620,.062,.0135,STEEL_,n=12); rod(.560,.610,.062,.024,STEEL_*.7,n=12); rod(.620,.690,.062,.018,STEEL_*1.1,.002,n=10); path([(0,.470,.062),(0,.520,.062)],.017,STEEL_*.5,8)
        for i in range(4): a=i*math.pi/2+.785; c,s=math.cos(a),math.sin(a); R=lambda f,r:V(c*r,f,.062+s*r); chain(K,[R(.585,.020),R(.640,.075),R(.630,.118),R(.575,.140)],[.0125,.0115,.009,.0015],STEEL_*1.05,7); ball(K,R(.640,.075),.0115,STEEL_); hull([R(.600,.126),R(.585,.139),R(.612,.100),R(.590,.106)],STEEL_*1.2)
def grenade():                                                # a fragmentation grenade: ribbed body, lever, pin and its ring
    F=Fr(V(0,.06,0)); S=[(-.088,.030),(-.076,.052),(-.050,.071),(-.018,.080),(.018,.080),(.048,.070),(.072,.050),(.084,.030)]; loft(F,[(z,r,r) for z,r in S],OLIVE,16,2)
    for z,r in((-.050,.0725),(-.018,.0812),(.018,.0812),(.048,.0715)): loft(F,[(z-.0025,r,r),(z+.0025,r,r)],OLIVE*.35,16,2)
    for a in np.arange(8)*math.pi/4: chain(F,[(math.cos(a)*r*1.004,math.sin(a)*r*1.004,z) for z,r in S[1:-1]],[.0028]*6,OLIVE*.35,4)
    tube(F,(0,0,.082),(0,0,.108),.025,.023,STEEL_*.7,12); tube(F,(0,0,.108),(0,0,.128),.018,.015,STEEL_*.8,10); Q=[(0,.010,.132),(0,-.030,.134),(0,-.062,.112),(0,-.092,.050),(0,-.094,-.020)]
    for a,b in zip(Q,Q[1:]): hull([F((s*.011,p[1],p[2]+k)) for s in(-1,1) for p in(a,b) for k in(0,.005)],OLIVE*1.35)
    chain(F,[(.014+.021+.021*math.cos(a),.0,.118+.021*math.sin(a)) for a in np.arange(13)*math.pi/6],[.0026]*13,STEEL_,5); tube(F,(-.020,0,.118),(.020,0,.118),.003,.003,STEEL_,6); loft(F,[(.052,.0668,.0668),(.058,.0625,.0625)],G(.62,.50,.12),16,2)
def chainsaw():                                               # a real one: engine, hand guard, wrap-around handle, a chain with teeth
    OR=G(.62,.17,.045); D=POLY*1.1; prof([(.060,-.105),(.400,-.112),(.425,-.090),(.430,.030),(.405,.085),(.330,.125),(.150,.128),(.085,.085),(.055,.030)],.088,OR,.018); prof([(.050,-.122),(.430,-.128),(.440,-.095),(.050,-.090)],.094,D,.006); prof([(.120,.105),(.345,.102),(.330,.146),(.290,.160),(.165,.160),(.130,.140)],.058,OR*.85,.016); [slot(0,.165+i*.022,.1605,.070,.008,.003) for i in range(6)]
    axle(.086,.106,.235,-.010,.088,D,n=20); [slot(.1065,.235+math.cos(a)*.056,-.010+math.sin(a)*.056,.002,.012 if i%2 else .030,.030 if i%2 else .012) for i,a in enumerate(np.arange(10)*.628)]; axle(.106,.110,.235,-.010,.024,OR,n=12); path([(.100,.160,.070),(.100,.150,.098)],.006,RUB,6); bx(.100,.147,.106,.014,.044,.016,RUB)                 # the starter
    prof([(.200,-.090),(.430,-.094),(.450,-.050),(.440,.046),(.250,.056),(.200,.020)],.012,STEEL_*.28,.005,x=-.098); screws([(.330,-.020),(.380,-.020)],.104,.010); prof([(.375,-.086),(.448,-.082),(.452,-.016),(.375,-.010)],.034,STEEL_*.45,.008,x=.040); [slot(.040,.4525,-.030-i*.014,.040,.002,.006) for i in range(4)]; axle(.088,.098,.110,-.072,.022,D*1.6,n=12); axle(.088,.098,.375,.040,.020,D*1.6,n=12)
    path([(.060,.085,.020),(.010,.040,.026),(0,-.070,.022),(0,-.112,-.012),(0,-.112,-.068),(0,-.070,-.100),(0,.070,-.108)],.0205,RUB*1.3,10); path([(0,.030,.004),(0,.022,-.026),(0,.030,-.036)],.006,D*2,6)       # rear handle, throttle
    path([(-.104,.280,-.060),(-.112,.285,.060),(-.098,.300,.175),(-.060,.304,.205),(.060,.304,.205),(.098,.300,.175),(.112,.285,.060),(.104,.280,-.060)],.0145,RUB*1.3,10); prof([(.385,.070),(.402,.070),(.440,.215),(.432,.250),(.418,.250),(.420,.215)],.082,D,.005)          # front handle, hand guard
    n=9; nose=[(1.095+.052*math.sin(a),.052*math.cos(a)) for a in np.linspace(0,math.pi,n)]; prof([(.40,.056)]+nose+[(.40,-.056)],.0062,STEEL_*1.05,.0015); slot(0,.72,0,.0135,.44,.012,STEEL_*.35); axle(-.008,.008,1.092,0,.014,STEEL_*.6,n=10)
    L=[(.40+i*.0235,.060) for i in range(30)]+[(1.095+.058*math.sin(a),.058*math.cos(a)) for a in np.linspace(.18,math.pi-.18,8)]+[(1.082-i*.0235,-.060) for i in range(30)]; C=np.array(L)
    for i in range(len(C)-1):
        a,b=C[i],C[i+1]; t=norm(b-a); o=np.array([-t[1],t[0]]); red=mix(np.array([STEEL_*.75]),BLOOD*.8,[max(0,(a[0]-.72)/.42)*.9])[0]
        hull([V(s*.0088,*(p+o*k)) for s in(-1,1) for p in(a+t*.002,b-t*.002) for k in(-.004,.009)],red*(.6 if i%2 else .9))
        if i%2==0: q=a+t*.004; hull([V(s*w,*(q+t*u+o*k)) for s,w in((1 if i%4 else -1,.0115),(1 if i%4 else -1,.004)) for u,k in((0,.006),(.017,.006),(.001,.021),(.006,.022))],mix(np.array([STEEL_*1.25]),BLOOD,[max(0,(a[0]-.72)/.42)*.7])[0])
def saber(): katana(K)
def shocker():                                                # two coils and their electrodes: a transformer torn out of a wall
    prof([(-.050,.010),(.190,.004),(.215,.030),(.215,.110),(.190,.128),(-.030,.128),(-.060,.100)],.066,G(.20,.24,.16),.012); [slot(s*.0665,.020+i*.022,.066,.0015,.010,.060) for s in(-1,1) for i in range(5)]; [slot(s*.0668,.165+i*.018,.066,.001,.009,.080,G(.66,.50,.06) if i%2 else VOID) for s in(-1,1) for i in range(3)]; slot(0,-.0605,.090,.060,.002,.024,(.30,.9,.55),1)
    for s in(-1,1):
        rod(-.010,.215,.152,.018,G(.10,.10,.11),n=12,x=s*.036); [rod(.0+i*.0125,.0095+i*.0125,.152,.0265,G(.58,.28,.12)*(1. if i%2 else .75),n=14,x=s*.036) for i in range(16)]; [rod(.215+i*.020,.227+i*.020,.090-.0*i,.030-.003*i,G(.60,.58,.52),n=14,x=s*.044) for i in range(4)]; rod(.215,.330,.090,.013,STEEL_*.6,n=10,x=s*.044)
        chain(K,[V(s*.044,.325,.090),V(s*.078,.380,.088),V(s*.060,.440,.078),V(s*.026,.472,.070)],[.012,.012,.010,.004],STEEL_,8); path([(s*.036,.200,.152),(s*.050,.225,.140),(s*.044,.235,.108)],.006,RUB*1.6,6)
    ball(K,V(0,.440,.076),.020,(.9,.85,.55),1); rs=np.random.default_rng(3)
    for q in range(3): e=[V(s_*(.030-.0*q)*(1-2*abs(t-.5))*0+(-.030+.060*t),.462-.012*q+rs.uniform(-.018,.018),.074+rs.uniform(-.018,.018)) for t,s_ in zip(np.linspace(0,1,6),[1]*6)]; chain(K,e,[.0026]*6,(1,.9,.6),4,1)
    prof([(.034,.010),(-.038,.012),(-.070,-.126),(-.058,-.144),(-.008,-.144),(.006,-.090)],.021,POLY,.007); guard(.106,.030,.006,-.044)
def vacuum():                                                 # a turbine: intake, blades, an air tank
    F=limbF_(K); prof([(-.060,.010),(.200,.002),(.200,.120),(-.040,.120),(-.070,.092)],.064,GUN*1.2,.012); [slot(s*.0645,-.010+i*.024,.062,.0015,.012,.064) for s in(-1,1) for i in range(5)]; screws([(.180,.020),(.180,.104)],.064,.006)
    n=20; an=np.arange(n)*2*math.pi/n; O=[(.200,.075),(.230,.092),(.300,.100),(.350,.112),(.440,.158),(.500,.176),(.512,.176),(.512,.164),(.440,.142),(.360,.098),(.330,.094)]; P=np.concatenate([np.stack([r*np.cos(an),np.full(n,-f),.055+r*np.sin(an)],1) for f,r in O]); f_=[];c_=[]
    for i in range(len(O)-1):
        for j in range(n): k=(j+1)%n; f_+=[[i*n+j,(i+1)*n+k,i*n+k],[i*n+j,(i+1)*n+j,(i+1)*n+k]]; c_+=[GUN*1.15 if i<4 else (STEEL_*.7 if i<8 else GUN*.6)]*2
    f_=np.array(f_); t=P[f_[0]]; f_=f_ if np.dot(np.cross(t[1]-t[0],t[2]-t[0]),t.mean(0)-[0,t.mean(0)[1],.055])>0 else f_[:,::-1]; emit(P,f_,np.array(c_),0,0,.03)
    rod(.318,.330,.055,.096,VOID,n=20); rod(.330,.375,.055,.026,STEEL_*.8,.008,n=14); [hull([V(math.cos(a+d)*r,.336+e,.055+math.sin(a+d)*r) for r in(.022,.090) for d,e in((-.13,.0),(.13,.020),(-.11,.003),(.15,.023))],STEEL_*.55) for a in np.arange(9)*.698]; [rod(f,f+.006,.055,r+.004,G(.60,.45,.08),n=20) for f,r in((.232,.093),)]
    chain(K,[V(.170*math.cos(a),.513,.055+.170*math.sin(a)) for a in np.arange(21)*2*math.pi/20],[.0035]*21,(.25,.62,1),5,1); rod(-.070,.170,.172,.052,G(.16,.27,.38),n=18); rod(.170,.200,.172,.052,G(.16,.27,.38),.026,n=18); rod(-.070,-.096,.172,.052,G(.16,.27,.38),.028,n=18); [rod(f,f+.014,.172,.0545,STEEL_*.6,n=18) for f in(-.030,.110)]; rod(.200,.222,.172,.013,BRASS,n=8)
    H=[(.0,.222,.172),(.050,.240,.165),(.088,.215,.120),(.092,.180,.080)]; H=[np.array(H[0])*(1-t)**3+3*np.array(H[1])*t*(1-t)**2+3*np.array(H[2])*t*t*(1-t)+np.array(H[3])*t**3 for t in np.linspace(0,1,13)]; [tube(K,V(*a),V(*b),.0135 if i%2 else .0165,.0135 if i%2 else .0165,RUB*1.3,8) for i,(a,b) in enumerate(zip(H,H[1:]))]
    prof([(.034,.010),(-.038,.012),(-.070,-.126),(-.058,-.144),(-.008,-.144),(.006,-.090)],.021,POLY,.007); guard(.106,.030,.004,-.046)
def syringe():                                                # glass, steel and something green
    rod(.012,.236,0,.040,(.035,.26,.085),n=18,gl=1); [rod(f,f+.0025,0,.0408,(.45,.55,.48),n=18,gl=1) for f in np.arange(.040,.225,.032)]; [tube(K,V(math.cos(a)*.047,-.010,math.sin(a)*.047),V(math.cos(a)*.047,.250,math.sin(a)*.047),.006,.006,STEEL_,6) for a in np.arange(4)*math.pi/2+.785]; rod(-.030,.012,0,.054,STEEL_*.8,n=18); rod(.236,.262,0,.054,STEEL_*.8,n=18); rod(.262,.290,0,.030,STEEL_,.014,n=14); rod(.290,.318,0,.011,BRASS,n=10); rod(.318,.470,0,.0045,STEEL_*1.5,.0008,n=8)
    [path([(s*.050,-.010,0),(s*.086,-.014,0),(s*.092,.012,0)],.0085,STEEL_*.7,8) for s in(-1,1)]
    with part('plunger'): rod(-.180,-.030,0,.0125,STEEL_,n=10); rod(-.196,-.180,0,.046,STEEL_*.75,n=16); [rod(f,f+.004,0,.0135,STEEL_*.4,n=10) for f in np.arange(-.160,-.040,.022)]
def net():                                                    # a rolled-up net and its weights
    R=G(.36,.30,.18); ball(K,V(0,.10,0),(.108,.100,.100),R*.45)
    for t in np.arange(7)*.449:
        for q in(1,-1): u=np.array([math.cos(t),0,math.sin(t)*q]); w=np.array([-math.sin(t)*.5*q,1,math.cos(t)*.5]); w=norm(w-u*(u@w)); chain(K,[V(0,.10,0)+(u*math.cos(a)+w*math.sin(a))*.112*np.array([1.05,1,1]) for a in np.arange(17)*math.pi/8],[.0062]*17,R*(1.1 if q>0 else .85),5)
    for i in range(6): a=i*1.047; ball(K,V(.112*math.cos(a),.10+.03*math.sin(3*a),.112*math.sin(a)),.020,STEEL_*.55)
def link(c,t,up,l,w,r,col):
    """one oval link of a chain"""
    s=np.cross(t,up); chain(W0,[c+t*(math.copysign(max(l/2-w/2,0),math.cos(a))+w/2*math.cos(a))+s*w/2*math.sin(a) for a in np.arange(9)*2*math.pi/8+.393],[r]*9,col,4)
AMBER=(1,.45,.08)
def claw(f,z):                                                # the end of the chain: a bronze collar, three barbed fingers
    rod(f-.055,f-.030,z,.026,BRONZE,n=12); rod(f-.030,f+.020,z,.040,BRONZE,.056,n=16); rod(f+.020,f+.032,z,.060,BRONZE*1.2,n=16)
    for a in(.52,2.62,4.71): c,s=math.cos(a),math.sin(a); R=lambda g,r:V(c*r,f+g,z+s*r); chain(K,[R(.010,.046),R(.060,.088),R(.110,.098),R(.160,.076),R(.198,.032)],[.019,.017,.015,.011,.0015],STEEL_*.95,8); [ball(K,R(*p),.0155,STEEL_*.8) for p in((.060,.088),(.110,.098))]; hull([R(.126,.096),R(.150,.080),R(.138,.126),R(.144,.094)],STEEL_*1.2)
def links(f0,f1,z0,z1=None,x=0.,r=.0078,w=.034):
    z1=z0 if z1 is None else z1; n=max(1,round((f1-f0)/.044))
    for i in range(n+1): t=i/n; link(V(x,f0+(f1-f0)*t,z0+(z1-z0)*t),norm(V(0,f1-f0,z1-z0)),V(1,0,0) if i%2 else V(0,0,1),.062,w,r,STEEL_*.85)
def grip(col=POLY,z=0.): prof([(.034,.014),(-.038,.016),(-.074,-.128),(-.062,-.146),(-.010,-.146),(.004,-.090)],.021,col,.007); [slot(s*.0212,-.026-i*.006,-.036-i*.020,.0015,.044,.006,col*.45) for s in(-1,1) for i in range(5)]
def wound(f,z,r,x0,x1,rows,n=14):                             # chain rolled on a drum across the weapon
    for q,x in enumerate(np.linspace(x0,x1,rows)):
        for i in range(n): a=i*2*math.pi/n+q*.2; t=V(0,-math.sin(a),math.cos(a)); o=V(0,math.cos(a),math.sin(a)); link(V(x,f,z)+o*r,t,o if i%2 else V(1,0,0),2*math.pi*r/n*1.35,.032,.0076,STEEL_*(.78 if i%2 else .56))
def shackle():                                                # Gold's chain cannon. Short, heavy, a cylinder of chain turning around the barrel
    prof([(-.070,.020),(.020,.010),(.150,.004),(.170,.030),(.170,.150),(.140,.170),(-.050,.170),(-.085,.140)],.050,GUN*1.1,.012); [slot(s*.0505,-.030+i*.022,.092,.0015,.010,.070) for s in(-1,1) for i in range(5)]; slot(-.0508,.110,.120,.0015,.040,.022,AMBER,1); screws([(-.050,.045),(.140,.030),(.140,.145)],.050,.007)
    for f in(.170,.392): rod(f,f+.026,.085,.108,BRONZE,n=26); rod(f+.004,f+.022,.085,.112,BRONZE*1.15,n=26)
    rod(.190,.400,.085,.072,GUN*.7,n=22)
    for q,f in enumerate(np.linspace(.222,.366,5)):
        for i in range(13): a=i*2*math.pi/13+q*.24; t=V(-math.sin(a),0,math.cos(a)); o=V(math.cos(a),0,math.sin(a)); link(V(0,f,.085)+o*.082,t,o if i%2 else V(0,1,0),.054,.032,.0080,STEEL_*(.8 if i%2 else .58))
    [tube(K,V(math.cos(a)*.104,.196,.085+math.sin(a)*.104),V(math.cos(a)*.104,.392,.085+math.sin(a)*.104),.0085,.0085,GUN*1.4,8) for a in np.arange(6)*1.047+.52]
    rod(.418,.560,.085,.052,GUN*1.25,n=20); [rod(f,f+.012,.085,.058,GUN*.9,n=20) for f in(.440,.470,.500)]; rod(.560,.610,.085,.056,BRONZE,.074,n=22); rod(.610,.624,.085,.077,BRONZE*1.2,n=22); muzzle(.624,.085,.062)
    path([(0,-.020,.165),(0,.010,.225),(0,.060,.246),(0,.250,.246),(0,.300,.225),(0,.330,.196)],.012,GUN*1.3,10); rod(.080,.230,.246,.0165,RUB*1.4,n=12)
    prof([(.440,.034),(.560,.034),(.552,.012),(.530,-.004),(.522,-.090),(.506,-.104),(.476,-.104),(.462,-.090),(.462,-.004),(.446,.012)],.020,WALNUT*.8,.008)
    prof([(-.080,.140),(-.080,.050),(-.180,.030),(-.300,.016),(-.300,.150)],.030,GUN*.95,.010); prof([(-.300,.004),(-.330,.000),(-.334,.156),(-.300,.160)],.036,RUB,.007); slot(0,-.190,.088,.062,.090,.045,VOID); grip(); guard(.106,.030,.010,-.044)
    with part('lead'): links(.628,.650,.085); claw(.705,.085)
def forge():                                                  # his hammer: ash haft bound in leather, a head that never cools down
    L=[(-.150,.024),(-.120,.027),(.100,.023),(.360,.021)]; loft(Fr(K.o,rot(90,0,0)),[(f,r,r*1.15) for f,r in L],WALNUT*.9,10,2.3); [rod(f,f+.014,0,.0305 if i%2 else .0290,G(.17,.10,.06)*(1.2 if i%2 else .9),n=10) for i,f in enumerate(np.arange(-.100,.095,.0145))]; rod(-.172,-.150,0,.034,BRONZE,.030,n=12); rod(.330,.352,0,.036,BRONZE,n=12)
    H=GUN*1.4; cut([V(x,.420+f,z) for x,f,z in [(a*.058,b*.058,c) for a in(-1,1) for b in(-1,1) for c in(-.110,.110)]],H,.016); [cut([V(a*w,.420+b*w,s*z) for a in(-1,1) for b in(-1,1) for w,z in((.048,.105),(.076,.138),(.076,.182))],H*1.15,.014) for s in(-1,1)]; [cut([V(a*.0805,.420+b*.0805,s*z) for a in(-1,1) for b in(-1,1) for z in(.138,.152)],BRONZE,.006) for s in(-1,1)]
    HOT=(1,.30,.04); rs=np.random.default_rng(5)
    for s in(-1,1):
        for q in range(3): p=[(.390+q*.030+rs.uniform(-.012,.012),z) for z in np.linspace(-.095,.095,6)]; [hull([V(s*x,a[0]+k*.0028,a[1]) for x in(.0565,.0588) for k in(-1,1)]+[V(s*x,b[0]+k*.0028,b[1]) for x in(.0565,.0588) for k in(-1,1)],HOT,1) for a,b in zip(p,p[1:])]
    rod(.476,.486,0,.030,BRONZE,n=6)
def limbF_(K): return Fr((0,-.27,.05),rot(90,0,0))
def done(n):
    """the shadows and the wear, then the file. Wood, rubber and leather don't shine"""
    vs=[];Q=[];o=0
    for v,f,c,g_,t_ in A: vs+=[tuple(p) for p in v]; Q+=[tuple(int(k)+o for k in q) for q in f]; o+=len(v)
    tree=BVHTree.FromPolygons(vs,Q); marine.CLOTH.clear()
    for i,(v,f,c,g_,t_) in enumerate(A):
        if not g_: c=grime(v[f].mean(1),c,.45,9,seed=3)
        k=c.mean(0); dull=k[0]>k[2]*2.6 and k[0]<.13 or k.max()<.0085; v,f,c=finish(v,f,c,tree,g_,.05); A[i]=(v,f,c,g_ if g_ else (0 if dull else 3),t_)
    assemble(n,{'body':(None,(0,0,0)),**{k:(None,(0,0,0)) for k in sorted({t for t in TAG if t})}},1.,False)
if __name__=='__main__':
    for t in(pistol,shotgun,machinegun,eagle,grapple,chainsaw,saber,shocker,vacuum,syringe,grenade,net,shackle,forge):
        if ARGS and t.__name__ not in ARGS: continue
        go(t,'tool_'+t.__name__,done,dim=.92,smooth=34); save('x')

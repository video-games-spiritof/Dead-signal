from cast import *
def mirror(ps): return ps+[ (q[0],q[1]*[-1,1,1],q[2]*[-1,1,1] if q[0]=='c' else q[2],*q[3:]) for q in ps]
def dog(name='dog',mut=False,mech=False,ey=None,green=False):
    R=G(.50,.05,.04) if not mut else G(.62,.10,.05); M=G(.30,.03,.03); s=1.18 if mut else 1.
    if mech: R=G(.42,.46,.54); M=G(.22,.24,.30)
    if green: R=G(.18,.38,.08); M=G(.10,.21,.05)
    mus=G(.62,.20,.14) if not mech else R*1.2
    leg=[C_((.115,-.36,.62),(.135,-.44,.40),.085,.050,R),C_((.135,-.44,.40),(.125,-.38,.17),.050,.032,M),C_((.125,-.38,.17),(.125,-.44,.03),.032,.036,M),C_((.125,-.44,.03),(.125,-.52,.025),.038,.028,M),
         C_((.11,.36,.64),(.145,.24,.40),.105,.060,R),C_((.145,.24,.40),(.135,.44,.24),.052,.030,M),C_((.135,.44,.24),(.13,.37,.03),.030,.034,M),C_((.13,.37,.03),(.13,.29,.025),.038,.028,M)]
    ps=mirror(leg)+[C_((0,-.32,.68),(0,.08,.70),.165,.125,R),C_((0,.08,.70),(0,.38,.70),.115,.125,R),C_((0,-.36,.74),(0,-.60,.90),.115,.085,mus),E_((0,-.68,.93),(.095,.125,.095),R),C_((0,-.76,.915),(0,-.95,.885),.058,.040,R),C_((0,-.70,.84),(0,-.90,.775),.044,.026,M),C_((-.05,-.74,.985),(.05,-.74,.985),.03,.03,R),
        C_((0,.45,.76),(0,.66,.86),.035,.022,M),C_((0,.66,.86),(0,.86,1.02),.022,.006,M)]
    ps+=mirror([E_((.045,-.785,.955),(.024,.03,.018),BLACK*.4,sub=1),C_((.055,-.62,1.0),(.10,-.56,1.14),.038,.006,R)])
    if not mech: ps+=[E_((.19,-.05,.68),(.075,.13,.085),BLOOD*.35,sub=1),E_((-.19,-.05,.68),(.075,.13,.085),BLOOD*.35,sub=1)]
    if mut:                                                 # a swollen, crooked brute
        big={0:1.35,1:1.4,2:1.3,8:1.35,9:1.4,10:1.3,16:1.32,17:1.15,18:1.45}; ps=[(q[0],q[1],q[2],q[3]*big[i],q[4]*big.get(i,1)*(1 if i!=16 else .95),*q[5:]) if i in big and q[0]=='c' else q for i,q in enumerate(ps)]
        ps[16]=C_((0,-.32,.72),(0,.08,.70),.225,.155,R)
    sdf(ps,1250 if mut else 1100,k=.055,res=.0135,bump=.007 if not mech else .001,parts=['leg_fl']*4+['leg_bl']*4+['leg_fr']*4+['leg_br']*4+['body']*3+['head','head','jaw','head','tail','tail']+(['head']*4)+([] if mech else ['body']*2),paint=(lambda c,n,q:grime(c,gore(c,q,.6,4,.2),.45)) if not mech else (lambda c,n,q:grime(c,q,.4)),F=Fr((0,0,0),I3*s))
    F=Fr((0,0,0),I3*s); ey=ey or ((1,.62,.04) if not mech else (.1,.9,1))
    for sx in(-1,1):
        CUR[0]='head'; ball(F,(sx*.050,-.800,.955),.019,ey,1)
        for i in range(5): CUR[0]='head'; tube(F,(sx*(.034-.004*i*.5),-.93+.035*i,.862),(sx*.034,-.935+.035*i,.862-(.048 if i in(0,3) else .026)),.009,.001,BONE,4); CUR[0]='jaw'; tube(F,(sx*.022,-.885+.03*i,.795),(sx*.024,-.888+.03*i,.835),.007,.001,BONE,4)
        for lx,y in((.125,-.555),(.13,.255)): CUR[0]=('leg_f' if y<0 else 'leg_b')+('l' if sx>0 else 'r'); [tube(F,(sx*lx+d,y+.02,.022),(sx*lx+d*1.2,y-.045,.004),.011,.002,BONE*.7 if not mech else STEEL,4) for d in(-.022,0,.022)]
        CUR[0]='body'
        if not mech:
            for i in range(4): chain(F,[(sx*.10,-.15+i*.065,.79),(sx*.158,-.14+i*.065,.70),(sx*.125,-.13+i*.065,.605)],[.010,.013,.008],BONE,4)
    if not mech:
        for i in range(8): y=-.42+i*.105; h=(.10+.09*math.sin(i/7*3.1))*(1.35 if mut else 1); tube(F,(0,y,.80-.015*(i>5)),(rg.uniform(-.015,.015),y+.055,.80+h),.024,.002,BONE,4)
    else:
        for y in(-.25,-.08,.09,.26): box(F,(0,y,.835),(.10,.12,.05),M,.3); box(F,(0,y,.866),(.05,.075,.012),ey,.2,1)
        for sx in(-1,1): box(F,(sx*.15,.0,.70),(.05,.34,.16),R,.3); box(F,(sx*.18,0,.70),(.012,.20,.03),ey,.2,1); ball(F,(sx*.13,-.40,.53),.05,M); ball(F,(sx*.14,.26,.45),.055,M)
    if mut:
        for p_,r in(((.10,.22,.80),.085),((-.13,-.24,.92),.12),((.17,-.40,.86),.085),((-.02,-.40,.97),.07),((-.17,-.02,.80),.07)): ball(F,p_,r,G(.75,.55,.12) if not green else (.17,.42,.03),int(green))
        for sx,y in((.12,-.30),(-.14,-.30),(.05,-.46),(-.02,-.12)): tube(F,(sx,y,.88),(sx*2.4,y-.10,1.16+abs(sx)*.4),.022,.001,BONE,4)
    if green:                                               # the Ravener: a maw too big for its head, tusks, spikes on its shoulders
        for sx in(-1,1):
            CUR[0]='jaw'; [tube(F,(sx*.040,-.86+i*.05,.79),(sx*.052,-.88+i*.05,.90-.02*i),.014,.001,BONE,5) for i in range(3)]
            CUR[0]='head'; [tube(F,(sx*.044,-.92+i*.05,.875),(sx*.052,-.935+i*.05,.775+.02*i),.014,.001,BONE,5) for i in range(3)]; tube(F,(sx*.075,-.60,1.02),(sx*.17,-.44,1.22),.034,.002,BONE*.7,5)
            CUR[0]='body'; [tube(F,(sx*x,y,z),(sx*(x+.13),y+.06,z+.13),.032,.001,BONE*.7,5) for x,y,z in((.17,-.34,.84),(.19,-.20,.82),(.15,.26,.80))]
    CUR[0]=None; save(name)
def spider(name,s,body,eggs,queen,EYE_=(1,.85,.12)):
    D=body*.45; F=Fr((0,0,0),I3*s); H=.62; ps=[E_((0,.36,H+.10),(.30,.40,.27) if queen else (.25,.32,.23),body),E_((0,-.10,H),(.19,.22,.15),body),E_((0,-.36,H+.03),(.155,.15,.125),body*1.1),C_((-.05,-.47,H-.04),(.05,-.47,H-.04),.045,.045,D)]
    if not queen: ps+=[E_((0,.02,H-.20),(.24,.26,.19),np.array([.55,.90,.05])*.9),]
    sdf(ps,650,parts=['body','body','head','head']+([] if queen else ['body']),k=.07,res=.018,bump=.012,bs=9,F=F,paint=lambda c,n,q:mix(q,q*.4,ss(.0,.5,fbm(c,3,7,2))*.8))
    for sx in(-1,1):
        for i,(a,l) in enumerate(((-58,.95),(-20,.85),(22,.88),(58,1.05))):
            CUR[0]='leg_'+'fmnb'[i]+('l' if sx>0 else 'r'); d=np.array([sx*math.cos(math.radians(a)),math.sin(math.radians(a)),0]); b=np.array([0,-.10,H])+d*[.16,.18,0]; k=b+d*.40*l+[0,0,.36]; m=b+d*.72*l+[0,0,-.02]; e=np.array([*(b+d*.92*l)[:2],0]); chain(F,[b,k,m,e],[.050,.040,.030,.004],D*1.3,5); ball(F,k,.050,body); 
            for t in(.3,.6): q=k+(m-k)*t; tube(F,q,q+d*.07+[0,0,.05],.010,.001,D,4)
        CUR[0]='head'; tube(F,(sx*.055,-.48,H-.02),(sx*.060,-.54,H-.12),.032,.026,D,5); tube(F,(sx*.060,-.54,H-.12),(sx*.030,-.53,H-.26),.024,.001,BONE,5)
        for (x,y,z,r) in((.050,-.488,H+.045,.030),(.105,-.445,H+.075,.022),(.030,-.475,H+.105,.016),(.125,-.40,H+.03,.015)): ball(F,(sx*x,y,z),r,EYE_,1)
    CUR[0]='body'; n=9 if queen else 6
    for i in range(n): y=-.30+i*(.95/n); z=H+.12+(.24 if y>.05 else .02)*math.sin(min(max((y+.05)/.8,0),1)*3.1); hh=.15+.10*math.sin(i/n*3); tube(F,(0,y,z),(rg.uniform(-.03,.03),y+.06,z+hh),.030,.001,D,4)
    if queen:
        for i in range(10): a=rg.uniform(-1.2,1.2); y=rg.uniform(.12,.62); R_=.27*math.sqrt(max(1-((y-.36)/.42)**2,.1)); ball(F,(math.sin(a)*R_*1.05,y,H+.12+math.cos(a)*R_*.95),rg.uniform(.045,.085),(.62,.90,.08),1 if i%2 else 0)
        for i in range(7): a=(i-3)*.32; tube(F,(math.sin(a)*.13,-.30,H+.12),(math.sin(a)*.36,-.18,H+.40-.05*abs(i-3)),.022,.001,D*1.4,4)
    else:
        for x,y,z,r in((.10,-.16,H-.24,.05),(-.12,-.10,H-.28,.04),(.02,-.20,H-.20,.035)): ball(F,(x,y,z),r,(.72,1.,.10),1)
    CUR[0]=None; save(name)
RUST=G(.42,.36,.22); RUD=G(.24,.22,.18); YEL=G(.72,.50,.10)
def limb(F,pts,w,col,jc,n=8,tag=None):
    for i_,(a,b,k) in enumerate(zip(pts,pts[1:],w)): CUR[0]=tag[i_] if tag else CUR[0]; a,b=np.array(a,float),np.array(b,float); d=b-a; tube(F,a+d*.06,b-d*.06,k*.55,k*.5,jc,n); K=look(F(a+d*.5),F.R@norm(d),F.R@np.array([0,-1,.1])); box(K,(0,0,0),(k*1.7,np.linalg.norm(d)*.62,k*1.7),col,.2)
    for i_,(p,k) in enumerate(zip(pts,list(w)+[w[-1]*.8])): CUR[0]=tag[min(i_,1)] if tag else CUR[0]; ball(F,p,k*.95,jc)
def robot():
    CUR[0]='body'; F=W0; box(F,(0,0,1.02),(.46,.30,.40),RUST,.18,0,1.12); box(F,(0,-.165,1.05),(.30,.05,.22),RUD,.2); [box(F,(-.105+i*.07,-.195,1.05),(.04,.02,.05),(1,.45,.05),.2,1) for i in range(4)]; box(F,(0,0,.76),(.30,.22,.14),RUD); tube(F,(0,0,.80),(0,0,.90),.09,.10,DARK,8)
    tube(F,(0,0,1.22),(0,0,1.30),.07,.07,DARK,8); CUR[0]='head'; H_=Fr((0,-.02,1.42),rot(6,4,-8)); box(H_,(0,0,0),(.28,.26,.24),RUD*1.2,.2); box(H_,(0,-.135,.02),(.21,.03,.075),BLACK,.2); CUR[0]='eye'; box(H_,(.0,-.152,.02),(.16,.02,.045),(1,.10,.03),.2,1); CUR[0]='head'; box(H_,(0,-.13,-.08),(.14,.04,.035),DARK*1.5); [tube(H_,(sx*.14,0,0),(sx*.175,0,0),.05,.04,RUST,7) for sx in(-1,1)]; tube(H_,(.09,.05,.12),(.11,.07,.34),.008,.005,DARK,5); ball(H_,(.11,.07,.35),.018,(1,.12,.05),1)
    for sx in(-1,1): CUR[0]='body'; ball(F,(sx*.28,0,1.17),.09,RUD); limb(F,[(sx*.13,0,.72),(sx*.15,-.05,.40),(sx*.15,.02,.10)],[.075,.065],RUD*1.2,DARK,tag=['leg_l','shin_l'] if sx>0 else ['leg_r','shin_r']); box(F,(sx*.15,-.05,.05),(.15,.28,.10),RUD,.2)
    CUR[0]='arm_l'; limb(F,[(.29,0,1.15),(.40,.02,.88),(.34,-.20,.72)],[.06,.055],RUST,DARK); [tube(F,(.34+d,-.22,.70),(.34+d*1.6,-.32,.64),.016,.006,STEEL,5) for d in(-.035,0,.035)]
    CUR[0]='arm_r'; limb(F,[(-.29,0,1.15),(-.38,-.04,.92),(-.32,-.30,.88)],[.06,.06],RUST,DARK); K=Fr((-.32,-.40,.88)); box(K,(0,0,0),(.13,.22,.13),RUD); [tube(K,(x,-.08,z),(x,-.30,z),.020,.020,DARK,7) for x,z in((-.03,.03),(.03,.03),(0,-.03))]
    CUR[0]='body'; tube(F,(-.12,.17,.92),(-.12,.17,1.16),.06,.06,RUD,8); tube(F,(.12,.17,.92),(.12,.17,1.28),.028,.028,DARK,6); chain(F,[(.22,.05,1.20),(.30,.13,1.05),(.20,.16,.85)],[.012]*3,BLOOD,5); CUR[0]=None; save('robot')
def drone():
    CUR[0]='body'
    F=Fr((0,0,1.0),rot(12,0,0)); GR=G(.36,.37,.40); sdf([E_((0,0,0),(.20,.24,.13),GR),C_((0,.10,.05),(0,.32,.09),.05,.02,DARK*2)],220,k=.05,res=.016,bump=.004,F=F,paint=lambda c,n,q:grime(c,q,.5)); ball(F,(0,-.19,.0),(.085,.07,.075),DARK); ball(F,(0,-.235,.0),(.052,.04,.048),(1,.10,.04),1)
    for sx in(-1,1):
        chain(F,[(sx*.14,.0,.04),(sx*.34,.02,.10),(sx*.52,.02,.10)],[.034,.026,.03],DARK*1.8,6); tube(F,(sx*.52,.02,.04),(sx*.52,.02,.18),.05,.04,GR,8); box(F,(sx*.15,0,-.02),(.05,.2,.09),YEL*.7,.2)
        CUR[0]='rotor_l' if sx>0 else 'rotor_r'
        for i in range(3): a=i*2.094+sx*.5; d=np.array([math.cos(a),math.sin(a),0]); w=np.array([-d[1],d[0],0]); c=np.array([sx*.52,.02,.185]); hull([F(q) for q in(c+w*.018,c-w*.012,c+d*.27+w*.035,c+d*.27-w*.02,c+d*.26+[0,0,.008],c+[0,0,.012])],STEEL)
        CUR[0]='body'
    box(F,(0,-.04,-.16),(.09,.16,.09),DARK*1.4); [tube(F,(x,-.10,-.17),(x,-.36,-.17),.017,.015,STEEL*.7,7) for x in(-.024,.024)]; chain(F,[(.04,.06,-.12),(.02,.10,-.22),(.05,.08,-.30)],[.007]*3,BLOOD,4); CUR[0]=None; save('drone',0)
def foreman():
    CUR[0]='body'
    F=W0; ST=G(.28,.29,.32)
    box(F,(0,.02,1.72),(1.12,.72,.70),YEL,.12,0,1.08); box(F,(0,.02,2.09),(1.00,.64,.08),YEL*.7,.2); box(F,(0,-.36,1.50),(1.0,.06,.14),BLACK); 
    for i in range(8): x=-.44+i*.125; hull([F(q) for y in(-.385,-.396) for q in((x-.03,y,1.44),(x+.03,y,1.44),(x+.07,y,1.56),(x+.01,y,1.56))],YEL*1.2)
    box(F,(-.22,-.37,1.80),(.40,.05,.28),ST,.15); [box(F,(-.22,-.40,1.70+i*.065),(.32,.02,.025),BLACK) for i in range(4)]; box(F,(.28,-.37,1.82),(.30,.05,.24),YEL*.55,.15); [ball(F,(.20+i*.08,-.40,1.86),.022,c,1) for i,c in enumerate(((1,.1,.05),(1,.6,.05),(.1,1,.2)))]
    box(F,(0,0,1.26),(.60,.46,.26),ST*.8); CUR[0]='head'; H_=Fr((-.02,-.12,2.30),rot(8,0,8)); box(H_,(0,0,0),(.50,.44,.38),YEL*.55,.16); box(H_,(0,-.22,.0),(.36,.04,.22),BLACK*.6,.15); box(H_,(-.075,-.245,.02),(.10,.015,.035),(.85,.95,1),.2,1); box(H_,(.075,-.245,.02),(.10,.015,.035),(.85,.95,1),.2,1); tube(H_,(0,.02,.19),(0,.02,.24),.09,.08,DARK,8); ball(H_,(0,.02,.28),(.075,.075,.07),(1,.12,.03),1)
    CUR[0]='body'
    for x,h in((.34,.50),(.46,.34)): tube(F,(x,.26,2.0),(x,.26,2.1+h),.065,.065,ST,8); tube(F,(x,.26,2.1+h),(x,.26,2.16+h),.08,.08,DARK,8)
    for sx in(-1,1): limb(F,[(sx*.30,0,1.18),(sx*.36,-.10,.66),(sx*.36,.05,.18)],[.16,.15],ST,DARK*1.5,tag=['leg_l','shin_l'] if sx>0 else ['leg_r','shin_r']); box(F,(sx*.37,-.08,.09),(.36,.60,.18),ST*.75,.18); [box(F,(sx*.37+d,-.40,.06),(.09,.10,.10),YEL*.6,.2) for d in(-.11,0,.11)]; CUR[0]='body'; ball(F,(sx*.68,0,1.90),.20,ST); box(F,(sx*.72,0,2.02),(.38,.46,.16),YEL,.2)
    CUR[0]='arm_l'; limb(F,[(.70,0,1.88),(.98,.02,1.42),(.88,-.38,1.10)],[.13,.13],ST,DARK*1.5); 
    for a in range(3): an=a*2.094+.5; d=np.array([math.cos(an),0,math.sin(an)]); c=np.array([.88,-.48,1.08]); chain(F,[c+d*.08,c+d*.20+[0,-.16,0],c+d*.07+[0,-.36,0]],[.05,.045,.008],STEEL*.8,5)
    CUR[0]='arm_r'; limb(F,[(-.70,0,1.88),(-.94,-.06,1.46),(-.84,-.44,1.26)],[.13,.13],ST,DARK*1.5); K=Fr((-.84,-.66,1.24)); box(K,(0,0,0),(.24,.34,.24),YEL*.55); CUR[0]='barrels'; [tube(K,(.07*math.cos(i*1.047),-.12,.07*math.sin(i*1.047)),(.07*math.cos(i*1.047),-.56,.07*math.sin(i*1.047)),.024,.024,DARK*1.6,6) for i in range(6)]; tube(K,(0,-.40,0),(0,-.45,0),.10,.10,ST,9)
    CUR[0]=None
    for a in A: a[2][:]=a[2] if a[3] else grime(a[0][a[1]].mean(1),a[2],.55,3)
    save('foreman')
def mimic():
    F=W0; ST=G(.32,.36,.44); DR=G(.15,.05,.16); LG=G(.16,.03,.12)
    box(F,(0,0,.62),(.95,.62,.10),ST*.8,.2); [box(F,(sx*.455,y,.42),(.07,.07,.42),ST*1.1,.2) for sx in(-1,1) for y in(-.29,.29)]; box(F,(0,.29,.42),(.88,.05,.36),ST*.8); [box(F,(sx*.455,0,.42),(.05,.56,.36),ST*.85) for sx in(-1,1)]; box(F,(0,-.29,.32),(.88,.05,.17),ST*.85); box(F,(0,0,.22),(.92,.60,.06),ST*.6)
    A.pop(0); L=Fr((0,.30,.66),rot(-34,3,0)); box(L,(0,-.31,.05),(1.0,.66,.12),ST,.15); [box(L,(x,-.31,.12),(.08,.64,.03),ST*1.2) for x in(-.3,.3)]; box(F,(0,-.33,.36),(.18,.03,.12),GOLD*.8,.2)
    sdf([E_((0,.02,.42),(.42,.25,.14),DR),C_((0,-.10,.50),(.05,-.42,.50),.085,.075,BLOOD*1.3),C_((.05,-.42,.50),(.12,-.60,.30),.075,.035,BLOOD*1.5),C_((.12,-.60,.30),(.02,-.70,.16),.035,.010,BLOOD*1.5)],360,k=.06,res=.017,bump=.012,F=F)
    for i in range(11): x=-.42+i*.084; tube(F,(x,-.30,.41),(x+rg.uniform(-.01,.01),-.335,.41+rg.uniform(.10,.19)),.030,.001,BONE,4); tube(L,(x,-.61,.0),(x+rg.uniform(-.01,.01),-.63,-rg.uniform(.10,.18)),.030,.001,BONE,4)
    for x,y,z,r in((-.20,-.08,.58,.060),(.16,-.02,.60,.075),(-.02,.08,.62,.05),(.30,-.12,.56,.04)): ball(F,(x,y,z),r,(.9,.85,.55)); ball(F,(x,y-r*.72,z+r*.12),r*.5,(1,.08,.04),1)
    for sx in(-1,1):
        for i,y in enumerate((-.24,-.02,.22)): b=np.array([sx*.46,y,.32]); k=np.array([sx*.80,y*1.5,.70-.06*i]); m=np.array([sx*.93,y*1.8,.32]); e=np.array([sx*1.0,y*2.1,0]); chain(F,[b,k,m,e],[.045,.036,.027,.003],LG,5); ball(F,k,.045,LG*1.6)
    save('mimic')
def skeleton():
    p=person(dict(macro=mac(1,.5,.3,.1,.5),targets={},bighead=1.,bighand=0,pose=[('spine04',[('x',9)]),('spine02',[('x',8),('z',14)]),('head',[('z',-10),('x',-8),('y',8)]),('ikleg.L',((.15,.10,.08),(.2,-1.2,.5))),('ikleg.R',((-.14,-.10,.08),(-.2,-1.3,.5))),('ik.L',((.30,-.42,1.24),(.9,.2,.8))),('ik.R',((-.18,-.10,1.25),(-1.,.3,1.2)))])); bones(p,(.10,.85,1),True)
    CUR[0]='arm_l'; J=p.J; L=J['wrist.L']+norm(J['wrist.L']-J['lowerarm01.L'])*.05; R=J['wrist.R']; d=norm(L-R); K=look(L,d); pts=[K((0,.02+.17*(abs(t)**2)*1,t*.52)) for t in np.linspace(-1,1,9)]; chain(W0,pts,[.008,.016,.021,.024,.026,.024,.021,.016,.008],WOOD,6); tube(W0,pts[0],pts[-1],.0035,.0035,BONE,4) if GAME else [tube(W0,pts[i],R,.0035,.0035,BONE,4) for i in(0,-1)]; tube(W0,R if not GAME else L-d*.18,L+d*.12,.007,.007,BONE,5); tube(W0,L+d*.12,L+d*.20,.022,.001,BONE*.8,4); CUR[0]=None; save('skeleton')
def bones(p,eye,rags=True,arms=True,legs=True,s=1.55,col=BONE):
    J=p.J; F=W0; H_=Fr(p.head((0,.02,.0)),p.head.R); skull(H_,s,col,eye)
    sp=[J[n] for n in('spine05','spine04','spine03','spine02','spine01','neck01','neck02','head')]; k=len(sp)
    for a,b in zip(sp,sp[1:]):
        for t in(.25,.75): q=a+(b-a)*t; ball(F,q+[0,.02,0],(.030,.032,.022),col); tube(F,q+[0,.03,0],q+[0,.085,.01],.010,.004,col,4)
    c=(J['spine02']+J['spine01'])/2; up=norm(J['neck01']-J['spine03']); T=look(c,norm(np.cross(norm(J['upperarm01.R']-J['upperarm01.L']),up)*-1) if False else norm(np.cross(up,norm(J['upperarm01.L']-J['upperarm01.R']))*np.sign(np.cross(up,norm(J['upperarm01.L']-J['upperarm01.R']))[1])*-1),up); p.T=T
    for i in range(6):
        z=.13-i*.052; w=.105+.040*math.sin((i+1)/6*2.6); 
        for sx in(-1,1): chain(T,[(sx*.02,.045,z),(sx*w*.85,.055,z-.005),(sx*w*1.12,-.03,z-.028),(sx*w*.75,-.115,z-.050),(sx*.020,-.130,z-.040 if i<5 else z-.055)][:5 if i<5 else 4],[.012,.013,.013,.011,.010],col*rg.uniform(.8,1.05),5)
    box(T,(0,-.135,.03),(.035,.016,.20),col); [chain(T,[(sx*.02,-.12,.150),(sx*.11,-.07,.185),(sx*.175,.0,.170)],[.014,.013,.018],col,5) for sx in(-1,1)]
    pe=(J['upperleg01.L']+J['upperleg01.R'])/2; sdf([E_(pe+[sx*.075,.02,.045],(.070,.045,.085),col) for sx in(-1,1)]+[C_(pe+[-.05,.03,.02],pe+[.05,.03,.02],.035,.035,col)]+[E_(pe+[sx*.062,-.03,-.01],(.035,.06,.035),BLACK,sub=1) for sx in(-1,1)],200,k=.03,res=.011,bump=.003)
    def bone(a,b,r): d=b-a; sdf([C_(a+d*.05,b-d*.05,r*.62,r*.62,col),E_(a+d*.03,(r*1.25,)*3,col),E_(b-d*.04,(r*1.2,)*3,col)],64,k=.02,res=.010,bump=.002)
    if legs:
        for sd in'LR': bone(J['upperleg01.'+sd],J['lowerleg01.'+sd],.030); bone(J['lowerleg01.'+sd],J['foot.'+sd],.024); ft=J['foot.'+sd]; box(Fr(ft),(0,-.05,-.055),(.065,.20,.035),col,.25,0,.8); [tube(Fr(ft),(x,-.13,-.055),(x*1.4,-.21,-.062),.012,.007,col,4) for x in(-.028,0,.028)]
    if arms:
        for sd in'LR': bone(J['upperarm01.'+sd],J['lowerarm01.'+sd],.025); bone(J['lowerarm01.'+sd],J['wrist.'+sd],.020); handbones(p,sd,col)
def handbones(p,sd,col=BONE,claw=0,r=1.):
    J=p.J; w=J['wrist.'+sd]
    for i in range(1,6):
        q=[w]+[J[f'finger{i}-{j}.{sd}'] for j in(1,2,3)]; e=q[-1]+norm(q[-1]-q[-2])*(.03+claw); chain(W0,q+[e],[.011*r,.010*r,.009*r,.008*r,.002],col,5)
def ghost(name,cloth,eye,h,mage=None):
    """floating robes: wraith, skeleton mage, lich, death"""
    L=dict(wraith=((.36,-.40,1.10),(-.36,-.36,1.02)),skeleton_mage=((.30,-.28,1.05),(-.34,-.30,1.12)),lich=((.40,-.34,1.32),(-.36,-.28,1.10)),death=((.18,-.34,1.02),(-.34,-.26,1.24)))[name]
    p=person(dict(macro=mac(1,.5,.3,.15,.6),targets={},bighead=1.,bighand=0,pose=[('spine04',[('x',12)]),('spine02',[('x',10)]),('head',[('x',-16),('z',6)]),('ik.L',(L[0],(1.,.4,.7))),('ik.R',(L[1],(-1.,.4,.7))),('curl.L',12 if name in('wraith','lich') else 45),('curl.R',12 if name=='wraith' else 45)])); J=p.J; W=cloth
    n1=J['neck01']; wa=J['spine04']; g0=np.array([0,.05,.03 if name!='wraith' else .12]); dk=lambda c,k:np.asarray(c)*k
    hemc=dict(wraith=W*.4,skeleton_mage=W*.35,lich=W*.4,death=W*.6)[name]
    robe([(n1+[0,.015,.02],.075,.075),((J['upperarm01.L']+J['upperarm01.R'])/2+[0,.02,.035],.215,.125),(J['spine02'],.200,.145),(wa,.165,.135),(wa*[1,1,0]+[0,.02,.82],.225,.20),(g0*[1,1,0]+[0,.02,.50],.29,.27),(g0*[1,1,0]+[0,.05,.26],.35,.33),(g0,.42,.40)],W,22,8,.13,.17 if name!='wraith' else .26,hem=hemc,seed=len(name))
    for sd,sg in(('L',1),('R',-1)):
        a,b,c=J['upperarm01.'+sd],J['lowerarm01.'+sd],J['wrist.'+sd]; d=norm(c-b); tube(W0,a+[0,0,.01],b,.080,.075,W,8); n=9; an=np.arange(n)*2*np.pi/n; u=norm(np.cross(d,[0,0,1])); w=np.cross(d,u); w*=np.sign(-w[2]); V=[];f=[]
        for i,(q,r_,dr) in enumerate(((b-d*.02,.078,0),(b+(c-b)*.55,.090,.03),(c-d*.03,.115,.13))): V+=[q+r_*(math.cos(t)*u+math.sin(t)*w)+w*dr*max(math.sin(t),0)+(d*rg.uniform(-.03,.05) if i==2 else 0) for t in an]
        for i in range(2):
            for j in range(n): k=(j+1)%n; f+=[[i*n+j,(i+1)*n+j,i*n+k],[i*n+k,(i+1)*n+j,(i+1)*n+k]]
        emit(V,f,W*.92,0,1); V=np.array(V); 
        handbones(p,sd,BONE if name!='wraith' else W*.35,.10 if name=='wraith' else .0,1.35 if name=='wraith' else 1.25)
    H_=Fr(p.head((0,.02,.0)),p.head.R)
    if name=='wraith': [setattr_ for setattr_ in ()]; hood(H_,1.12,W*1.05,1.5); CUR.__setitem__(0,'head'); [ball(H_,(sx*.038,-.10,.012),(.020,.014,.014),eye,1) for sx in(-1,1)]; CUR.__setitem__(0,None); [robe([(J['spine01']+[sx*.12,.10,0],.06,.03),(J['spine03']+[sx*.22,.22,-.1],.09,.04),(np.array([sx*.34,.42,.55]),.03,.02)],W*.6,8,3,.2,.12) for sx in(-1,1)]
    else:
        skull(H_,1.45 if name!='lich' else 1.5,BONE,eye,.012)
        if name!='lich': hood(Fr(H_((0,.022,.012)),H_.R),1.30,W*1.1,1.3 if name=='skeleton_mage' else 1.6)
    if name=='skeleton_mage':
        CUR[0]='arm_r'; R=J['finger3-1.R']; K=Fr(R,rot(6,-5,0)); chain(K,[(0,0,-1.02),(.01,0,-.4),(0,0,.30),(.02,0,.56)],[.018,.017,.019,.022],WOOD,6); ball(K,(.02,0,.66),.075,(.55,.85,1),1,2); [chain(K,[(.02,0,.55),(.02+.09*math.cos(a),.09*math.sin(a),.62),(.02+.07*math.cos(a),.07*math.sin(a),.75)],[.013,.012,.002],WOOD*1.2,4) for a in(0,2.1,4.2)]; CUR[0]='body'; box(Fr(J['spine04']+[0,-.0,0]),(0,0,0),(.36,.30,.05),GOLD*.6)
    if name=='lich':
        CUR[0]='head'
        for i in range(9): a=i*2*np.pi/9; q=H_((.112*math.cos(a),.03+.135*math.sin(a),.135)); q2=H_((.118*math.cos(a),.03+.142*math.sin(a),.185)); a2=(i+1)*2*np.pi/9; box(look(q,(q2-q)*0+[-math.sin(a),math.cos(a),0]),(0,0,0),(.016,.10,.05),GOLD,.1); tube(W0,q2-[0,0,.03],q2+H_.R@np.array([.03*math.cos(a),.03*math.sin(a),.09 if i%2 else .14]),.024,.001,GOLD,4)
        CUR[0]='body'; T=look(J['spine01'],norm(p.fw*[1,1,0])); hull([T(q) for q in((-.20,-.10,.10),(.20,-.10,.10),(0,-.19,-.22),(0,-.17,.12),(-.18,-.13,.07),(.18,-.13,.07))],GOLD*.8); [box(T,(sx*.23,.0,.09),(.16,.22,.07),GOLD*.7,.3) for sx in(-1,1)]; ball(T,(0,-.20,-.02),.028,(.85,.15,1),1)
        CUR[0]='arm_r'; R=J['finger3-1.R']; K=Fr(R,rot(4,-6,0)); chain(K,[(0,0,-1.05),(0,0,-.3),(0,0,.42)],[.018,.018,.022],WOOD*.8,6); ball(K,(0,0,.66),.095,(.9,.18,1),1,2); [chain(K,[(0,0,.40),(.13*math.cos(a),.13*math.sin(a),.52),(.12*math.cos(a),.12*math.sin(a),.72),(.04*math.cos(a),.04*math.sin(a),.84)],[.016,.016,.013,.002],GOLD,5) for a in(.5,2.07,3.64,5.21)]
        CUR[0]='halo' if GAME else None
        for sg in(-1,1):
            for r_ in(.70,.84): an=np.linspace(-1.25,1.25,12); chain(W0,[np.array([sg*r_*math.cos(t),.42,1.02+r_*1.12*math.sin(t)]) for t in an],[.012]*12,(.62,.10,1),4,1)
        CUR[0]='arm_l'; ball(W0,p.J['finger3-3.L']+[0,-.02,.12],.05,(.45,.85,1),1)
    CUR[0]='arm_r' if name=='death' else None
    if name=='death': scythe(Fr(J['finger3-1.R'],rot(8,4,0)),1.15)
    CUR[0]=None; save(name)
def scythe(K,lo):
    chain(K,[(0,0,-lo),(.012,0,-.4),(0,0,.25),(.02,0,.72)],[.019,.018,.018,.020],WOOD*.8,6); pts=[(.02,.70,.075),(.22,.79,.075),(.44,.76,.062),(.62,.64,.042),(.72,.48,.004)]; 
    for (x,z,w),(x2,z2,w2) in zip(pts,pts[1:]): hull([K((a,y,b)) for a,b,ww in((x,z,w),(x2,z2,w2)) for y in(-.012,.012)]+[K((x-.02,0,z-w)),K((x2-.03,0,z2-w2))],STEEL*1.3)
if __name__=='__main__':
    J_={'dog':dog,'mutant':lambda:dog('mutant',True),'wolf':lambda:dog('wolf',False,True),'spitter':lambda:spider('spitter',.85,G(.30,.14,.42),0,False),'queen':lambda:spider('queen',1.75,G(.36,.16,.50),1,True),'robot':robot,'drone':drone,'foreman':foreman,'mimic':mimic,'skeleton':skeleton,
     'wraith':lambda:ghost('wraith',G(.20,.42,.44),(.9,1,1),0),'skeleton_mage':lambda:ghost('skeleton_mage',G(.12,.25,.46),(.45,.85,1),0),'lich':lambda:ghost('lich',G(.25,.09,.36),(.95,.2,1),0),'death':lambda:ghost('death',G(.10,.09,.12),(1,.08,.05),0)}
    import traceback
    for w in sys.argv[1:] or J_:
        try: A.clear(); J_[w]()
        except Exception: traceback.print_exc()

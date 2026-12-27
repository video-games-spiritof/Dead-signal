from beasts import *
KE=lambda lo,hi=9:(lambda r,a,z:(r[:,2]>z['hip']+lo)&(r[:,2]<z['neck']+hi))
PIN=lambda r,z:r[:,2]>z['neck']+.0
def pants(col,ll=.12,lr=.12,holes=(),blood=(),s=11,loose=.14): return dict(name='pants',s=s,off=.012,loose=loose,col=col,keep=lambda r,a,z:(r[:,2]<z['hip']+.11)&(r[:,2]>z['ank']+.01)&(a<.3),pin=lambda r,z:r[:,2]>z['hip']+.075,tear=pants_tear(ll,lr,list(holes)),blood=list(blood))
def shirt(col,sl=.5,sr=.5,hem=-.03,holes=(),openv=0.,blood=(),s=4,loose=.13,off=.015,paint=None):
    d=dict(name='shirt',s=s,off=off,loose=loose,col=col,keep=lambda r,a,z:(r[:,2]>z['hip']+hem-.03)&(r[:,2]<z['neck']+.04),pin=PIN,tear=shirt_tear(sl,sr,hem,list(holes),openv=openv),blood=list(blood))
    if paint: d['paint']=paint
    return d
LEGS=[('ikleg.L',((.19,-.06,.085),(.25,-1.2,.5))),('ikleg.R',((-.19,.10,.085),(-.25,-1.2,.5)))]
CH=lambda j,m:(0,j['spine01'][1]-.10,j['neck01'][2]-.10)
def skirt(p,z1,col,rx=.24,ry=.21,n=20,rag=.05,amp=.08,hem=None,open_=None,top='spine04',flare=1.35,seed=2,folds=7,dx=(0,0)):
    c=p.J[top]; robe([(c+[0,-.01,.03],rx*.80,ry*.86),(c+[0,-.01,-.10],rx,ry),(np.array([c[0]+dx[0]*.4,c[1]+dx[1]*.4,(c[2]+z1)/2-.02]),rx*(1+flare)/2,ry*(1+flare)/2),(np.array([c[0]+dx[0],c[1]+dx[1],z1]),rx*flare,ry*flare)],col,n,folds,amp,rag,hem=hem,open_=open_,seed=seed)
def prisoner():
    p=person(dict(macro=mac(1,.52,1.,.85,.8),targets={'head/head-fat-incr':.4},bighead=1.15,bighand=.35,skin=[.29,.25,.18],handblood=.1,boots=[.02,.018,.016],pose=[('spine04',[('x',12),('z',8)]),('spine02',[('x',10),('z',6)]),('head',[('x',-12),('z',-10)])]+LEGS+[('ik.R',((-.42,-.34,1.04),(-1.0,.7,.9))),('grip.R',((-.06,-.62,.78),.026)),('ik.L',((.50,-.28,1.02),(1.2,.3,.9))),('curl.L',30)],clothes=[pants([.045,.043,.040],.10,.12)]))
    J=p.J; AP=G(.36,.17,.08); tor=lambda r:np.abs(r[:,0])<.25; jr=p.jr; gr=lambda c,q:gore(c,grime(c,q,.6,4),.95,5,.18); wa=jr['spine04'][2]; ch=jr['neck01'][2]
    skin(p,220,240,420,1.35); 
    clothes(p,dict(pants=170,boots=110),1.5)
    plate(p,[((0,0,ch-.13),(0,0,-1)),((0,0,wa-.10),(0,0,1)),((0,jr['spine03'][1]-.02,0),(0,-1,0)),((.150,0,ch-.15),(-1,0,-.12)),((-.150,0,ch-.15),(1,0,-.12))],.034,AP,130,tor,.012,gr)
    [chain(W0,[p.v[np.argmin(np.linalg.norm(p.r-q,axis=1))]+p.n[np.argmin(np.linalg.norm(p.r-q,axis=1))]*.022 for q in (np.array([sx*x,jr['spine02'][1]+y,ch+z]) for x,y,z in((.11,-.13,-.12),(.10,-.10,-.02),(.09,.03,.02),(.05,.13,-.06)))],[.014]*4,AP*.6,5) for sx in(-1,1)]
    skirt(p,.56,AP,.27,.25,26,.06,.05,hem=G(.3,.02,.02),open_=lambda a,t:math.sin(a)>-.70,flare=1.12); plate(p,[((0,0,wa-.05),(0,0,-1)),((0,0,wa-.11),(0,0,1))],.036,DARK,80,tor,.014)
    CUR[0]='head'
    F=Fr(p.head((0,.02,.02)),p.head.R); IR=G(.24,.23,.23); R_=.205
    for z in(-.20,.0,.215): 
        q=[F((R_*math.cos(a),R_*1.05*math.sin(a),z)) for a in np.linspace(0,2*np.pi,9)]; chain(W0,q,[.016]*9,IR,5)
    for a in np.arange(12)*2*np.pi/12: chain(F,[(R_*math.cos(a),R_*1.05*math.sin(a),-.20),(R_*math.cos(a),R_*1.05*math.sin(a),.215)],[.011,.011],IR*rg.uniform(.8,1.5),5)
    hull([F((R_*1.06*math.cos(a),R_*1.1*math.sin(a),z)) for a in np.arange(9)*2*np.pi/9 for z in(.215,.245)],IR); box(F,(.0,-.222,-.02),(.07,.04,.09),IR*1.6,.2); eyes(p,(1,.55,.03),1.25); CUR[0]=None
    for sd,sg in(('L',1),('R',-1)):
        a=J['wrist.'+sd]; d=norm(a-J['lowerarm01.'+sd]); tube(W0,a-d*.10,a-d*.03,.072,.066,IR,9); chain(W0,[a-d*.06+[sg*.06,0,-.03],a-d*.06+[sg*.10,.01,-.13],a-d*.06+[sg*.08,.02,-.23]],[.016,.014,.014],IR*1.3,5)
    CUR[0]='cleaver'; K=held(p,'R'); tube(K,(0,0,-.13),(0,0,-.10),.034,.034,STEEL*.6,7); tube(K,(0,0,-.12),(0,0,.22),.026,.024,WOOD,7); hull([K((sx*.012,y,z)) for sx in(-1,1) for y,z in((-.06,.22),(.05,.22),(.05,.92),(-.20,.92),(-.24,.86),(-.24,.27))]+[K((0,-.265,.30)),K((0,-.265,.86))],STEEL*1.15); hull([K((sx*.0155,y,z)) for sx in(-1,1) for y,z in((-.13,.30),(-.262,.36),(-.262,.80),(-.10,.74),(-.05,.5))],BLOOD); hull([K((sx*.0145,y,z)) for sx in(-1,1) for y,z in((-.02,.84),(-.05,.84),(-.05,.87),(-.02,.87))],BLACK)
    CUR[0]=None; save('prisoner')
def doctor():
    WH=[.50,.50,.45]; bl=[(CH,[.10,.2,.12],.8),(lambda j,m:(.09,-.1,j['spine04'][2]),[.10,.2,.10],1)]
    p=person(dict(macro=mac(1,.62,.45,.4,.9),targets={**GAUNT},bighead=1.4,bighand=.35,skin=[.33,.27,.20],handblood=-.5,boots=[.012,.012,.013],pose=[('spine04',[('x',9),('z',-8)]),('spine02',[('x',8)]),('head',[('x',-10),('y',7),('z',8)])]+LEGS+[('ik.R',((-.32,-.36,1.12),(-1.1,.6,.8))),('grip.R',((.05,-.66,.74),.022)),('ik.L',((.33,-.30,1.02),(1.1,.7,1.0))),('grip.L',((-.12,-.90,.42),.034))],clothes=[pants([.03,.035,.04]),shirt(WH,.60,.60,.02,blood=bl,loose=.10)]))
    clothes(p,dict(pants=130,shirt=380,boots=120),1.15,1.1); hs=(np.abs(p.r[:,0])>.40)&(np.abs(p.r[:,0])>abs(p.jr['wrist.L'][0])-.05); skin(p,300,230,0,1.35)
    J=p.J; skirt(p,.36,np.array(WH)*1.05,.245,.20,24,.03,.07,hem=G(.45,.05,.04),open_=lambda a,t:abs(((a-4.71+np.pi)%(2*np.pi))-np.pi)<.22+.25*t,flare=1.35)
    CUR[0]='head'; F=p.head; b=p.bh; sdf([E_((0,-.075*b,-.055*b),(.060*b,.055*b,.055*b),G(.35,.55,.52)),C_((-.075*b,.0,-.03*b),(.075*b,.0,-.03*b),.010*b,.010*b,G(.35,.55,.52))],110,k=.03,res=.012,bump=.003,F=F,paint=lambda c,n,q:gore(c,q,.8,9,.28)); [chain(F,[(sx*.045*b,-.085*b,z*b),(sx*.082*b,.01*b,z2*b)],[.006,.006],G(.6,.62,.6),4) for sx in(-1,1) for z,z2 in((-.035,.0),(-.08,-.03))]
    q=[F((.092*b*math.cos(a),.02+.112*b*math.sin(a),.060*b)) for a in np.linspace(0,2*np.pi,11)]; chain(W0,q,[.013]*11,DARK*1.5,5); tube(F,(0,-.090*b,.075*b),(0,-.125*b,.075*b),.052*b,.056*b,STEEL,10); tube(F,(0,-.126*b,.075*b),(0,-.129*b,.075*b),.042*b,.042*b,(1,.97,.85),10,1); eyes(p,(1,.72,.04),1.3)
    cap(p,[.10,.09,.08],.006,-.02)
    CUR[0]='arm_l'; K=held(p,'L'); K=Fr(K.o,K.R@rot(-90,0,0)); tube(K,(0,.10,0),(0,-.20,0),.034,.036,(.15,.95,.40),8,1); [tube(K,(0,y,0),(0,y-.03,0),.044,.044,STEEL,8) for y in(.12,-.19)]; tube(K,(0,.12,0),(0,.24,0),.012,.012,STEEL,6); tube(K,(0,.24,0),(0,.255,0),.036,.036,STEEL,8); tube(K,(0,-.21,0),(0,-.45,0),.007,.001,STEEL*1.4,5)
    CUR[0]='arm_r'; K=held(p,'R'); tube(K,(0,0,-.10),(0,0,.09),.024,.022,WOOD,7); ball(K,(0,0,-.10),.030,WOOD*.8); hull([K((sx*.006,y,z)) for sx in(-1,1) for y,z in((-.05,.08),(.045,.08),(.03,.54),(-.045,.54))],STEEL*1.2); [hull([K((-.005,-.046,.10+i*.032)),K((.005,-.046,.10+i*.032)),K((0,-.046,.128+i*.032)),K((0,-.075,.115+i*.032))],BLOOD) for i in range(13)]
    CUR[0]=None; save('doctor')
def screamer():
    GO=[.20,.36,.31]
    p=person(dict(macro=mac(0,.72,.2,.08,.5),targets={**GAUNT,'mouth/mouth-scale-vert-incr':1.},bighead=1.6,bighand=.55,chin=.6,skin=[.34,.25,.19],handblood=-.05,pose=[('spine04',[('x',-4)]),('spine02',[('x',-6)]),('neck01',[('x',4)]),('head',[('x',-16),('z',5)]),('jaw',[('x',42)])]+LEGS+[('ik.R',((-.52,-.24,1.00),(-1.,.6,.8))),('ik.L',((.54,-.16,1.10),(1.,.6,.8))),('curl.R',14),('curl.L',14)],clothes=[shirt(GO,.26,.30,.02,openv=.0,blood=[(CH,[.13,.2,.16],1)],loose=.14)]))
    clothes(p,dict(shirt=260),1.3); skirt(p,.42,np.array(GO)*1.2,.20,.17,20,.13,.10,hem=G(.35,.05,.04),flare=1.5); skin(p,430,260,240,1.6,hide=False); eyes(p,(1,.95,.85),.55); teeth(p,1.3,8); locks(p,9,.20,[.05,.04,.035],.007)
    for sd in'LR':
        for i in range(1,6): a,b=p.J[f'finger{i}-3.{sd}'],p.J[f'finger{i}-2.{sd}']; d=norm(a-b); tube(W0,a+d*.02,a+d*.10,.007,.001,BLACK*2,4)
    save('screamer')
def patient():
    CR=[.42,.37,.27]
    p=person(dict(macro=mac(1,.5,.5,.4,.5),targets={**GAUNT},bighead=1.6,bighand=0.,skin=[.34,.25,.19],pose=[('spine04',[('x',18)]),('spine02',[('x',16),('z',6)]),('neck01',[('x',4)]),('head',[('x',-22),('y',-14),('z',-4)]),('jaw',[('x',12)]),('ikleg.L',((.15,-.26,.085),(.2,-1.2,.5))),('ikleg.R',((-.16,.22,.12),(-.2,-1.2,.4))),('ik.R',((.12,-.36,1.08),(-.9,-.25,.7))),('ik.L',((-.12,-.40,1.02),(.9,-.25,.7)))],clothes=[pants([.34,.31,.24],.15,.20,blood=[(lambda j,m:j['lowerleg01.L']+[0,-.05,.02],[.10,.12,.12],.7)]),shirt(CR,.80,.80,.0,blood=[(CH,[.08,.2,.09],.8)],loose=.10)]))
    clothes(p,dict(pants=190,shirt=420),1.25,1.1); skin(p,430,90,60,1.6); J=p.J; BR=G(.32,.18,.09); jr=p.jr; tor=lambda r:np.abs(r[:,0])<.24
    for z in(jr['neck01'][2]-.11,jr['spine03'][2]+.0,jr['spine04'][2]-.05): plate(p,[((0,0,z+.022),(0,0,-1)),((0,0,z-.022),(0,0,1))],.036,BR,80,tor,.012)
    for sd,o in(('L','R'),('R','L')):       # closed sleeves, strapped round the back
        a,b=J['lowerarm01.'+sd],J['wrist.'+sd]; d=norm(b-a); chain(W0,[a+d*.02,b,b+d*.13],[.070,.062,.050],np.array(CR)*1.15,8); tube(W0,b+d*.03,b+d*.075,.066,.062,BR,8); e=J['upperarm01.'+o]*.35+J['lowerarm01.'+o]*.65; chain(W0,[b+d*.12,b+d*.22+[0,.05,0],e+norm(d)*.09+[0,.10,0]],[.024,.020,.020],BR,5)
    cap(p,[.045,.028,.018],.014,-.12); locks(p,16,.11,[.04,.025,.016],.014,.7); eyes(p,(1,.18,.08),1.); teeth(p,1.); save('patient')
def banshee():
    WH=G(.72,.70,.74)
    p=person(dict(macro=mac(0,.45,.2,.08,.62),targets={**GAUNT,'mouth/mouth-scale-vert-incr':1.},bighead=1.5,bighand=.45,chin=.3,handblood=-1.,skin=[.36,.36,.38],pose=[('spine04',[('x',10)]),('spine02',[('x',8)]),('head',[('x',-20),('y',8)]),('jaw',[('x',44)]),('ik.R',((-.58,-.30,1.30),(-.9,.3,.7))),('ik.L',((.60,-.26,1.22),(.9,.3,.7))),('curl.R',10),('curl.L',18)],clothes=[shirt(list(WH*.75),.36,.40,.02,openv=.03,loose=.15)]))
    clothes(p,dict(shirt=280),1.2); J=p.J; c=J['spine04']; robe([(c+[0,-.01,.05],.155,.13),(c+[0,0,-.10],.20,.17),(c*[1,1,0]+[0,.04,.72],.26,.24),(c*[1,1,0]+[.01,.10,.42],.33,.31),(c*[1,1,0]+[.02,.20,.10],.40,.38)],WH,24,9,.14,.24,hem=G(.25,.24,.30),seed=5); skin(p,430,250,70,1.35,sat=.8); eyes(p,(.95,.98,1),.75); teeth(p,1.2,8)
    for sd in'LR':
        for i in range(1,6): a,b=J[f'finger{i}-3.{sd}'],J[f'finger{i}-2.{sd}']; d=norm(a-b); tube(W0,a+d*.02,a+d*.15,.009,.001,BLACK*1.5,4)
        a,b=J['lowerarm01.'+sd],J['wrist.'+sd]; d=norm(b-a); [emit([b-d*.16*k+[0,.02,-.02],b-d*(.16*k+.09)+[0,.02,-.02],b-d*(.16*k+.06)+[0,.06,-.26+.05*k]],[[0,1,2]],WH*.7,0,1) for k in range(3)]
    HC=[.012,.011,.015]; cap(p,HC,.018,-.6,130); locks(p,58,.55,HC,.020,1.,.07,out=.22); save('banshee')
def baby():
    p=person(dict(macro=dict(mac(1,0.03,.5,.6,.5),),targets={},bighead=1.55,bighand=.45,chin=.4,handblood=-.3,iris=[.5,.1,.1],skin=[.40,.35,.35],pose=[('spine05',[('x',58)]),('spine02',[('x',10)]),('neck01',[('x',-26)]),('head',[('x',-42),('z',12),('y',8)]),('jaw',[('x',24)]),('upperleg01.L',[('x',-20),('y',-14)]),('lowerleg01.L',[('x',80)]),('upperleg01.R',[('x',8),('y',12)]),('lowerleg01.R',[('x',70)]),('upperarm01.L',[('x',-28),('y',22)]),('upperarm01.R',[('x',6),('y',-22)]),('lowerarm01.R',[('x',-24)])]))
    skin(p,430,170,260,1.35); eyes(p,(1,.12,.06),1.); teeth(p,1.1,6)
    for i,n in enumerate(('spine05','spine04','spine03','spine02','spine01')): pass
    save('baby')
def meatbag():
    SK=G(.62,.34,.28); F=W0; D=SK*.55; Y=G(.75,.66,.22)
    ps=[E_((0,.0,1.34),(1.10,.98,.98),SK),E_((0,-.30,1.08),(.86,.80,.70),SK),E_((.05,.0,2.18),(.60,.48,.36),SK),E_((.02,-.30,2.56),(.25,.26,.27),SK*1.25),E_((.02,-.34,2.33),(.30,.24,.13),SK),E_((.50,.20,1.95),(.36,.34,.30),D),E_((-.62,.05,1.15),(.34,.36,.34),SK)]
    for sx in(-1,1): ps+=[C_((sx*.66,.0,2.02),(sx*1.20,-.14,1.62),.24,.19,SK),C_((sx*1.20,-.14,1.62),(sx*1.18,-.58,1.20),.19,.15,SK),E_((sx*1.16,-.70,1.10),(.17,.19,.17),D),C_((sx*.42,.05,.75),(sx*.46,-.05,.20),.33,.24,SK),E_((sx*.48,-.20,.11),(.24,.36,.12),D)]+[C_((sx*1.16+x,-.78,1.06),(sx*1.16+x*1.2,-.90,.91),.055,.030,D) for x in(-.10,0,.10)]
    ps+=[E_((sx*.095+.02,-.555,2.60),(.050,.05,.040),BLACK*.4,sub=1) for sx in(-1,1)]+[E_((.02,-.56,2.40),(.15,.12,.065),BLACK*.4,sub=1)]
    wounds=lambda c,n,q:gore(c,mix(mix(q,q*.45,ss(0,.5,fbm(c,3,2.2,4))*.7),np.array([.10,.03,.09]),(1-ss(0,.05,np.abs(fbm(c,2,2.5,9))))*.6),.7,2.2,.42)
    sdf(ps,1500,k=.13,res=.042,bump=.028,bs=4,F=F,paint=wounds,sharp=.03); [ball(F,(sx*.095+.02,-.535,2.60),.030,(1,.62,.05),1) for sx in(-1,1)]
    for i in range(7): x=.02-.10+i*.033; tube(F,(x,-.57,2.46),(x,-.58,2.39),.016,.001,BONE,4); tube(F,(x,-.57,2.34),(x,-.58,2.395),.015,.001,BONE,4)
    S=lambda x,z:np.array([x,-.30-.81*math.sqrt(max(1-(x/.88)**2-((z-1.08)/.72)**2,.02)),z]); pts=[S(.0+.03*math.sin(i),1.62-i*.105) for i in range(10)]; chain(F,[q+[0,-.004,0] for q in pts],[.030]*10,BLOOD*1.2,5); [tube(F,q+[-.10,-.0,.02],q+[.10,-.02,-.02],.012,.012,BONE*.7,4) for q in pts[1:-1]]
    for x,z,r in((.38,1.42,.085),(-.40,1.22,.10),(.46,.95,.09),(-.30,.78,.07),(-.22,1.55,.06),(.25,.72,.055)): q=S(x,z); ball(F,q,r,Y*.8); ball(F,q+[0,-r*.7,0],r*.55,Y*1.5,0)
    for sx in(-1,1): tube(F,(sx*1.195,-.34,1.43),(sx*1.185,-.44,1.33),.20,.19,DARK*2,9)
    save('meatbag')
def horse(coat,mane,eye,arm=None):
    c=np.asarray(coat); m=np.asarray(mane); D=c*.55; s=1.
    ps=[C_((0,-.42,1.22),(0,.12,1.18),.235,.235,c),C_((0,.12,1.18),(0,.55,1.24),.23,.235,c),C_((0,-.55,1.32),(0,-.98,1.82),.185,.115,c),C_((0,-.98,1.84),(0,-1.34,1.64),.115,.062,c),E_((0,-1.34,1.62),(.062,.075,.060),D),E_((0,-1.06,1.80),(.085,.12,.10),c)]
    LG=[((sx*.145,y0,1.12),(sx*.155,y1,.66),(sx*.15,y2,.24),(sx*.15,y3,.05)) for y0,y1,y2,y3 in((-.48,-.50,-.47,-.50),(.52,.40,.60,.54)) for sx in(1,-1)] if GAME else [((.14,-.48,1.12),(.15,-.58,.68),(.15,-.90,.52),(.15,-.84,.34)),((-.14,-.46,1.12),(-.15,-.46,.62),(-.15,-.45,.18),(-.15,-.50,.05)),((.15,.52,1.15),(.17,.42,.72),(.16,.66,.42),(.16,.60,.05)),((-.15,.52,1.15),(-.17,.34,.72),(-.16,.50,.42),(-.16,.38,.05))]
    for a,b,q,e in LG: ps+=[C_(a,b,.135,.068,c),C_(b,q,.062,.040,D*1.3),C_(q,e,.040,.050,D)]
    ps+=[E_((sx*.075,-1.11,1.83),(.022,.035,.020),BLACK*.4,sub=1) for sx in(-1,1)]
    sdf(ps,1250 if not GAME else 1000,parts=['body','body','neigh','neigh','neigh','neigh']+[n for n in('leg_fl','leg_fr','leg_bl','leg_br') for _ in range(3)]+['neigh']*2,k=.075,res=.021,bump=.007,bs=8,paint=lambda ct,n,q:grime(ct,q,.55,3,tuple(m*.3)))
    for i_,(_,_,q,e) in enumerate(LG): CUR[0]=('leg_fl','leg_fr','leg_bl','leg_br')[i_]; tube(W0,np.array(e)+[0,-.01,.02],np.array(e)+[0,-.03,-.05],.060,.075,BLACK*2,7)
    CUR[0]='neigh'
    for sx in(-1,1): ball(W0,(sx*.085,-1.12,1.83),.022,eye,1); tube(W0,(sx*.055,-.95,1.92),(sx*.075,-.93,2.07),.030,.002,c,4)
    for i in range(12): t=i/11; q=np.array([0,-.98,1.96])*(1-t)+np.array([0,-.46,1.50])*t; e=q+[rg.uniform(-.09,.09),.12+rg.uniform(0,.12),.05-rg.uniform(0,.12)]; emit([q+[.022,-.05,0],q+[-.022,-.05,0],q+[0,.05,.0],e],[[0,2,3],[2,1,3],[1,0,3]],m*rg.uniform(.7,1.4),0,1)
    CUR[0]='tail'
    for i in range(9): d=rg.normal(size=3)*[.07,.05,.05]; q=np.array([0,.74,1.34]); a=q+[d[0],.14,-.10]; b=q+[d[0]*2,.24+d[1],-.55+d[2]]; emit([q+[.02,0,0],q-[.02,0,0],a+[.028,0,0],a-[.028,0,0],b],[[0,2,1],[1,2,3],[2,4,3]],m*rg.uniform(.7,1.4),0,1)
    CUR[0]=None
def rider(name):
    q=dict(conquest=dict(c=G(.68,.66,.70),h=G(.74,.70,.74),m=G(.86,.84,.86),e=(1,.15,.05)),war=dict(c=G(.42,.05,.05),h=G(.56,.09,.07),m=G(.20,.02,.02),e=(1,.65,.05)),famine=dict(c=G(.26,.21,.10),h=G(.10,.09,.12),m=G(.05,.045,.06),e=(1,.75,.05)),pale_rider=dict(c=G(.09,.08,.11),h=G(.52,.63,.50),m=G(.30,.40,.30),e=(.1,.95,.85)))[name]; c=q['c']
    horse(q['h'],q['m'],q['e']); dz=.52; J0=.0
    rein=[('ik.L',((.14,-.42,1.16),(1.1,.5,1.0))),('grip.L',((-.25,.15,.95),.011))]                 # the left hand has the reins
    HO=dict(conquest=[('ik.L',((-.02,-.56,1.40),(1.1,.2,1.1))),('grip.L',((-.30,-.05,.95),.026,(-.12,-1,0))),('meet.R',(nocked(),(-1.2,.25,1.5),None,.007,(.75,-.65,0)))],war=[('ik.R',((-.44,-.36,1.44),(-1.1,.5,1.0))),('grip.R',((-.12,-.50,.86),.024))]+rein,famine=[('ik.R',((-.34,-.42,1.42),(-1.1,.5,1.0))),('grip.R',((0,0,1),.017))]+rein,pale_rider=[('ik.R',((-.42,-.32,1.24),(-1.1,.5,1.0))),('grip.R',((-.06,-.14,1),.018))]+rein)[name]
    arm_=name in('conquest','war')
    p=person(dict(macro=mac(1,.5,.85 if arm_ else .3,.5 if arm_ else .15,.65),targets={},bighead=1.05,bighand=.35 if arm_ else 0,skin=list(DARK),boots=[.02,.018,.017],pose=[('spine04',[('x',8)]),('ikleg.L',((.33,-.10,.36),(.75,-1.3,.8))),('ikleg.R',((-.33,-.10,.36),(-.75,-1.3,.8))),]+HO,**({} if arm_ else {'bonehand':1.3})))
    k0=len(A); GAME.__setitem__('dz',dz) if GAME else 0; J=p.J; jr=p.jr; H_=Fr(p.head((0,.015,.02)),p.head.R); hp=jr['upperleg01.L'][2]; nk=jr['neck01'][2]; ch=jr['spine02'][2]; sx_=abs(jr['upperarm01.L'][0]); tor=lambda r:np.abs(r[:,0])<sx_+.02; gr=lambda ct,*x:grime(ct,x[-1],.5,5)
    if arm_:
        b=p.dense.copy(); b.data=p.dense.data.copy(); bpy.context.collection.objects.link(b); r=p.r; put(b,'col',np.tile(c*.35 if name=='conquest' else DARK,(len(r),1))); cut(b,(r[:,2]>jr['head'][2])|(r[:,2]<jr['foot.L'][2]+.03)); smp(b,420 if not GAME else 260); smp(p.o['boots'],110 if not GAME else 70,1.5,1)
        plate(p,[((0,0,nk-.03),(0,0,-1)),((0,0,ch-.12),(0,0,1)),((sx_-.03,0,nk-.1),(-1,0,-.25)),((-sx_+.03,0,nk-.1),(1,0,-.25))],.034,c,190,tor,.02,gr); plate(p,[((0,0,hp+.12),(0,0,-1)),((0,0,hp+.05),(0,0,1))],.028,GOLD if name=='conquest' else DARK*1.5,70,tor,.016)
        for sd,sg in(('L',1),('R',-1)):
            arm=lambda r,sg=sg:r[:,0]*sg>sx_-.05; leg=lambda r,sg=sg:(r[:,0]*sg>0)&(r[:,2]<hp+.02); plate(p,[*seg(p,'upperarm01.'+sd,'lowerarm01.'+sd,-.18,.40),((0,0,nk-.30),(0,0,1))],.050,c,80,arm,.024,gr); plate(p,seg(p,'lowerarm01.'+sd,'wrist.'+sd,.08,.90),.026,c,70,arm,.016,gr); plate(p,seg(p,'upperleg01.'+sd,'lowerleg01.'+sd,.25,.85),.026,c,80,leg,.016,gr); plate(p,[*seg(p,'lowerleg01.'+sd,'foot.'+sd,.0,.80)],.024,c,80,leg,.016,gr)
            if name=='war': [tube(W0,J['upperarm01.'+sd]+[sg*x,0,.06],J['upperarm01.'+sd]+[sg*x*1.7,0,.20],.025,.001,BONE,4) for x in(.05,.12)]
        CUR[0]='head'
        sdf([E_((0,.0,.03),(.140,.155,.165),c),C_((0,-.02,-.05),(0,-.02,-.12),.13,.115,c),C_((0,-.17,.10),(0,-.165,-.14),.018,.018,GOLD if name=='conquest' else c*1.4)]+[C_((sx*.025,-.175,.035),(sx*.095,-.145,.045),.018,.016,BLACK*.4,1) for sx in(-1,1)],260,k=.03,res=.011,bump=.002,F=H_,sharp=.004,paint=gr); [ball(H_,(sx*.058,-.140,.038),(.028,.012,.010),q['e'],1) for sx in(-1,1)]
        if name=='conquest':
            for i in range(9): a=i*2*np.pi/9; q2=np.array([.132*math.cos(a),.005+.145*math.sin(a),.115]); box(H_.at(q2,z=math.degrees(a)),(0,0,0),(.018,.105,.05),GOLD,.1); tube(H_,q2+[0,0,.01],q2+[.02*math.cos(a),.02*math.sin(a),.12 if i%2 else .17],.024,.001,GOLD,4)
        else: [chain(H_,[(sx*.11,.0,.10),(sx*.23,-.02,.15),(sx*.30,-.05,.29),(sx*.27,-.10,.42)],[.045,.038,.024,.002],BONE,6) for sx in(-1,1)]
        CUR[0]=None; n=J['neck01']; robe([(n+[0,.09,.0],.16,.05),(n+[0,.17,-.30],.24,.06),(n+[0,.32,-.72],.34,.08)],G(.55,.06,.06) if name=='conquest' else G(.14,.02,.03),14,5,.2,.14,seed=3)
    else:
        n1=J['neck01']; wa=J['spine04']; robe([(n1+[0,.015,.02],.075,.075),((J['upperarm01.L']+J['upperarm01.R'])/2+[0,.02,.035],.215,.125),(J['spine02'],.195,.145),(wa,.17,.14),(wa+[0,0,-.18],.27,.26),(wa+[0,.06,-.48],.36,.38),(wa+[0,.10,-.74],.40,.42)],c,20,8,.12,.17,hem=c*.5,seed=4); smp(p.o['boots'],110,1.5,1)
        for sd in'LR': a,b,w=J['upperarm01.'+sd],J['lowerarm01.'+sd],J['wrist.'+sd]; tube(W0,a+[0,0,.01],b,.080,.072,c,8); tube(W0,b,w,.070,.095,c*.9,8); handbones(p,sd,BONE if name=='pale_rider' else BONE*.6,0,1.25)
        CUR[0]='head'
        if name=='famine': hood(H_,1.15,c*1.1,1.2); [ball(H_,(sx*.040,-.10,.012),(.019,.014,.013),q['e'],1) for sx in(-1,1)]
        else: skull(H_,1.40,BONE*1.02,q['e'],.012); hood(Fr(H_((0,.022,.012)),H_.R),1.28,c*1.3,1.5)
    CUR[0]='arm_r'
    if name=='conquest':
        bow(p,GOLD,BONE,(1,.75,.15),glow=1,loose=False)
    if name=='war':
        K=held(p,'R'); K=Fr(K.o,K.R@rot(0,0,90)); ball(K,(0,0,-.17),.036,DARK*2); tube(K,(0,0,-.16),(0,0,.12),.024,.024,WOOD*.6,7); box(K,(0,0,.14),(.34,.06,.06),DARK*2,.3); hull([K((x,y,z)) for x,y,z in((-.075,0,.16),(.075,0,.16),(0,.018,.16),(0,-.018,.16),(-.065,0,1.10),(.065,0,1.10),(0,0,1.34),(0,.016,1.05),(0,-.016,1.05))],STEEL*1.1); hull([K((x,y,z)) for x in(-.018,.018) for y in(-.021,.021) for z in(.18,1.02)],(1,.32,.03),1)
    if name=='famine':
        a=p.hold['R'][0]+[0,.02,.10]; tube(W0,a+[0,-.02,-.19],a+[0,-.02,.13],.017,.017,GOLD,7); ball(W0,a+[0,-.02,-.20],.028,GOLD); ball(W0,a+[0,-.02,.15],.030,GOLD); chain(W0,[a+[-.30,-.02,.05],a+[0,-.02,.10],a+[.30,-.02,.14]],[.013,.020,.013],GOLD,6)
        for sx,z in((-.30,.05),(.30,.14)): o=a+[sx,-.02,z]; [chain(W0,[o,o+[.11*math.cos(t),.11*math.sin(t),-.30]],[.004,.004],GOLD*.7,4) for t in(.4,2.5,4.6)]; tube(W0,o+[0,0,-.31],o+[0,0,-.36],.13,.07,GOLD,9)
        ball(W0,a+[-.30,-.02,-.25],(.06,.06,.05),BONE)
    if name=='pale_rider': scythe(held(p,'R'),.72)
    if 'L' in p.hold and name!='conquest':
        CUR[0]='arm_l'; h,D,_=p.hold['L']; lt=G(.16,.09,.05); tube(W0,h-D*.07,h+D*.07,.011,.011,lt,5)
        for sx in(-1,1): chain(W0,[h-D*.07,(sx*.15,-.66,1.06),(sx*.135,-.92,1.16),(sx*.072,-1.25,1.13)],[.010]*4,lt,4)
        CUR[0]='neigh'; [ball(W0,(sx*.070,-1.25,1.13),.022,STEEL) for sx in(-1,1)]; B_=[(.072*math.cos(t),-1.25+.02*math.sin(t),1.125+.082*math.sin(t)) for t in np.linspace(0,2*np.pi,9)]; chain(W0,B_,[.011]*9,lt,4); [chain(W0,[(sx*.072,-1.25,1.13),(sx*.092,-1.02,1.36),(sx*.03,-.93,1.42)],[.010]*3,lt,4) for sx in(-1,1)]
    CUR[0]=None
    for i in range(k0,len(A)): v,f,cc,g_,t_=A[i]; A[i]=(v+[0,J0,dz],f,cc,g_,t_)
    save(name)
if __name__=='__main__':
    J_=dict(prisoner=prisoner,doctor=doctor,screamer=screamer,patient=patient,banshee=banshee,baby=baby,meatbag=meatbag,**{n:(lambda n=n:rider(n)) for n in('conquest','war','famine','pale_rider')})
    import traceback
    for w in sys.argv[1:] or J_:
        try: A.clear(); J_[w]()
        except Exception: traceback.print_exc()

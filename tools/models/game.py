"""Exports the cast for the game: every model cut into the moving parts Actor knows, as JSON (see README.md here)."""
import sys,os; OUT=os.environ.get('OUT','/tmp/models'); os.makedirs(OUT,exist_ok=True); ARGS=sys.argv[1:]; sys.argv=['x']
from folk import *
import cast as cast_,beasts,folk,machines,real,banshee as banshee_,reaper as reaper_,horse as horse_,riders as riders_
HUM={'head':('head','jaw','eye.','oris','tongue0','special','temporalis','risorius','levator','oculi','orbicularis','neck03'),'arm':('upperarm','lowerarm','wrist','finger','metacarpal'),'leg':('upperleg',),'shin':('lowerleg','foot','toe')}
def classes(p,own):
    """body vertices -> how much each moving part holds them"""
    g=p.g; n=len(p.V); W={}; tk=GAME.get('trunk','body')
    for k,pre in HUM.items():
        if k=='head': W['head']=sum((w for q,w in g.items() if q.startswith(pre) and q!='eye'),np.zeros(n)); continue
        for sd,s in(('.L','_l'),('.R','_r')): W[k+s]=sum((w for q,w in g.items() if q.startswith(pre) and q.endswith(sd)),np.zeros(n))
    names=list(own)+([tk] if tk not in own else []); M=np.zeros((n,len(names)))
    al=GAME.get('alias',{})
    for k,w in W.items(): k=al.get(k,k); M[:,names.index(k if k in names else tk)]+=w
    M[:,names.index(tk)]+=np.clip(1-sum(W.values()),0,1); return names,M/np.maximum(M.sum(1,keepdims=True),1e-6)
SHOWN={}
def assemble(name,joints,scale=1.,ground=True,yaw=0.,dz=0.):
    """joints: part -> (parent, pivot in the art's space, or None for the root). Parents first. An unlisted part is an error"""
    p=GAME.get('p'); own=[k for k in joints]; acc={k:dict(v=[],c=[],g=[],w=[]) for k in own}; names=M=kr=kp=None
    if p is not None:
        names,M=classes(p,[k for k in own if k in('head','arm_l','arm_r','leg_l','leg_r','shin_l','shin_r',GAME.get('trunk','body')) or k in GAME.get('alias',{}).values()]); bod=np.nonzero(p.g['body']>.5)[0]; kr=KDTree(len(bod)); kp=KDTree(len(bod))
        for i in bod: kr.insert(Vector(p.H['rest'][i]),int(i)); kp.insert(Vector(p.V[i]+[0,0,GAME.get('dz',0.)]),int(i))
        kr.balance(); kp.balance()
    def put_(k,v,c,gl,w=None): 
        if k not in acc: raise KeyError(f'{name}: part {k}')
        acc[k]['w'].append(None if w is None else w); acc[k]['v'].append(v); acc[k]['c'].append(c); acc[k]['g'].append(np.full(len(v),gl))
    for (v,f,c,gl,two),t in zip(A,TAG):
        tri=v[f]; 
        if two: tri=np.concatenate([tri,tri[:,::-1]]); c=np.concatenate([c,c*.55]); nf=len(f)
        def dup(a): return np.concatenate([a,a]) if two else a
        if isinstance(t,str) and t.startswith('S:'): put_('skin',tri,c,gl,horse_.weights(t[2:],tri.reshape(-1,3)).reshape(len(tri),3,-1)); continue      # on the horse's bones
        if isinstance(t,str): t=GAME.get('alias_s',GAME.get('alias',{})).get(t,t); put_(t if t in acc or t in GAME.get('strict',()) else 'body',tri,c,gl); continue
        if t is None or t[0]=='rest':
            if p is None: put_('body',tri,c,gl); continue
            if t is None:                                           # one solid piece: goes with the part it's closest to
                q=v[::max(1,len(v)//24)]; w=np.zeros(len(names))
                for a in q: _,i,d=kp.find(Vector(a)); w+=M[i]/(.02+d)
                put_(names[int(w.argmax())],tri,c,gl); continue
            w=np.stack([M[kr.find(Vector(a))[1]] for a in t[1]]); N_=names
        else: _,N_,w=t; N_=[GAME.get('alias',{}).get(n,n) for n in N_]
        best=w.argmax(1)
        for j,n in enumerate(N_):
            m=dup((best==j)|(w[:,j]>.24)); 
            if m.any(): put_(n if n in acc else 'body',tri[m],c[m],gl)
    allv=np.concatenate([x for a in acc.values() for x in a['v']]); z0=(allv[...,2][allv[...,2]>-5].min() if ground=='hero' else allv[...,2].min()) if ground else 0.
    def G3(v): v=(np.asarray(v,float)-[0,0,z0-dz])*scale; return np.stack([v[...,0],v[...,2],-v[...,1]],-1)
    D=dict(name=name,parts=[],meta=GAME.get('meta',{}),smooth=GAME.get('smooth',0)); nt=0; piv={}
    for k,(par,at) in joints.items():
        P=G3(at); piv[k]=P; e=dict(n=k,p=par,at=(P-(piv[par] if par else 0)).round(4).tolist(),s=[])
        if acc[k]['v']:
            V=G3(np.concatenate(acc[k]['v']))-P; c=np.concatenate(acc[k]['c']); g=np.concatenate(acc[k]['g'])
            for gl in sorted(set(g.tolist())):
                m=g==gl
                if m.any(): q=c[m]*(1. if gl==1 else GAME.get('dim',.74)); q=q.reshape(-1,3,3)[:,::-1] if q.shape[1]==9 else q; e['s'].append(dict(g=gl,v=V[m][:,::-1].round(4).ravel().tolist(),c=(np.clip(q,0,1)**(1/2.2)).round(3).ravel().tolist()))
                if m.any() and k=='skin': w=np.concatenate(acc[k]['w'])[m][:,::-1].reshape(int(m.sum())*3,-1); ix=np.argsort(-w,1)[:,:4]; ww=np.take_along_axis(w,ix,1); e['s'][-1].update(b=ix.ravel().tolist(),w=(ww/ww.sum(1,keepdims=True)).round(3).ravel().tolist())
                nt+=int(m.sum())
        if k=='skin': N=horse_.bones(); e['bones']=[[b,N[b][0],(G3(N[b][1])-P).round(4).tolist()] for b in N]
        D['parts'].append(e)
    h=G3(allv); json.dump(D,open(f'{OUT}/{name}.json','w')); print('GAME',name,'tris',nt,'size',(h.reshape(-1,3).max(0)-h.reshape(-1,3).min(0)).round(2),{k:sum(len(x) for x in a['v']) for k,a in acc.items()})
def biped(name,scale,arms=True,legs=True,extra=None,head='neck02'):
    p=GAME['p']; J=p.J; hip=(J['upperleg01.L']+J['upperleg01.R'])/2; hip[0]=0; jo={}
    if legs: jo['hips']=(None,hip); 
    top=hip if legs else np.array([0,hip[1],GAME.get('float',.15)]); jo['top']=(None,top); jo['body']=('top',top); jo['head']=('top',J[head])
    if arms: jo.update({'arm_l':('top',J['upperarm01.L']),'arm_r':('top',J['upperarm01.R'])})
    if legs:
        for s,q in(('l','L'),('r','R')): jo['leg_'+s]=('hips',J['upperleg01.'+q]); jo['shin_'+s]=('leg_'+s,J['lowerleg01.'+q])
    jo.update(extra(J) if extra else {}); assemble(name,jo,scale)
def go(fn,name,sv,**kw):
    A.clear(); TAG.clear(); CUR[0]=None; GAME.clear(); GAME.update(kw); GAME['on']=1; GAME['name']=name; real.MADE.clear()
    if not name.startswith(('hero_','tool_')) and name not in('red','green','white','purple','gold'): GAME.setdefault('smooth',46); GAME['save']=lambda n:(real.living(name),sv(name))
    else: GAME['save']=lambda n:sv(name)
    fn()
# ------------------------------------------------------------------ the zombies: three of them
def zombie(k):
    C=dict(chars.CHARS[k]); C.update(bighead=1.6,bighand=.45); p=person(C); g=p.g
    if k=='crew':                                                   # his ribs
        c=np.array(chars.RIB(p.jr,None)); r0,n0,v0=p.r,p.n,p.v; ii=np.nonzero(n0[:,1]<.2)[0]; kd=KDTree(len(ii)); [kd.insert(Vector((r0[i,0],0,r0[i,2])),int(i)) for i in ii]; kd.balance()
        with part('body'):
            for q in range(4):
                L=[]
                for t in np.linspace(0,1,5): i=kd.find(Vector((-.022-.10*t,0,c[2]+.064-.030*q-.030*np.sin(t*2.2))))[1]; L.append(v0[i]+n0[i]*.018)
                chain(W0,L,[.008,.011,.012,.011,.007],BONE*.9,4)
        sk=p.sk; dd=np.linalg.norm((p.r-c)/[.085,.15,.080],axis=1)+.2*fbm(p.r,2,20,3); put(sk,'col',mix(get(sk,'col'),[.075,.004,.004],1-ss(.85,1.02,dd)))
    clothes(p,dict(shirt=290,pants=240,boots=140),1.6,1.3); skin(p,460,240,110,1.75,sat=1.1); eyes(p,(1,.52,.04),1.15); teeth(p,1.1,7)
    if k=='crew': cap(p,[.022,.016,.011],.012,-.02,90); locks(p,14,.09,[.02,.015,.010],.014,.7)
    if k=='woman': cap(p,[.035,.020,.012],.014,-.5,110); locks(p,20,.26,[.03,.017,.010],.017,1.,.07,out=.25)
    save(k)
# ------------------------------------------------------------------ rebuilt for the game
def meatbag_game():
    SK=G(.62,.34,.28); D=SK*.55; Y=G(.75,.66,.22); F=W0
    wd=lambda c,n,q:gore(c,mix(mix(q,q*.45,ss(0,.5,fbm(c,3,2.2,4))*.7),np.array([.10,.03,.09]),(1-ss(0,.05,np.abs(fbm(c,2,2.5,9))))*.6),.7,2.2,.42)
    kw=dict(k=.13,res=.042,bump=.028,bs=4,paint=wd,sharp=.03)
    with part('body'): sdf([E_((0,.0,1.34),(1.10,.98,.98),SK),E_((0,-.30,1.08),(.86,.80,.70),SK),E_((.05,.0,2.18),(.60,.48,.36),SK),E_((.50,.20,1.95),(.36,.34,.30),D),E_((-.62,.05,1.15),(.34,.36,.34),SK)],720,**kw)
    with part('head'):
        sdf([E_((.02,-.30,2.56),(.25,.26,.27),SK*1.25),E_((.02,-.34,2.33),(.30,.24,.13),SK),E_((.02,-.1,2.25),(.3,.26,.16),SK)]+[E_((sx*.095+.02,-.555,2.60),(.050,.05,.040),BLACK*.4,sub=1) for sx in(-1,1)]+[E_((.02,-.56,2.40),(.15,.12,.065),BLACK*.4,sub=1)],320,k=.10,res=.026,bump=.012,bs=8,paint=wd,sharp=.02)
        for sx in(-1,1): ball(F,(sx*.095+.02,-.535,2.60),.034,(1,.62,.05),1)
        for i in range(7): x=.02-.10+i*.033; tube(F,(x,-.57,2.46),(x,-.58,2.39),.016,.001,BONE,4); tube(F,(x,-.57,2.34),(x,-.58,2.395),.015,.001,BONE,4)
    for sx,s in((1,'l'),(-1,'r')):
        with part('arm_'+s): sdf([C_((sx*.66,.0,2.02),(sx*1.20,-.14,1.62),.24,.19,SK),C_((sx*1.20,-.14,1.62),(sx*1.18,-.58,1.20),.19,.15,SK),E_((sx*1.16,-.70,1.10),(.17,.19,.17),D)]+[C_((sx*1.16+x,-.78,1.06),(sx*1.16+x*1.2,-.90,.91),.055,.030,D) for x in(-.10,0,.10)],250,**kw); tube(F,(sx*1.195,-.34,1.43),(sx*1.185,-.44,1.33),.20,.19,DARK*2,9)
        with part('leg_'+s): sdf([C_((sx*.42,.05,.75),(sx*.46,-.05,.20),.33,.24,SK),E_((sx*.48,-.20,.11),(.24,.36,.12),D)],160,**kw)
    S=lambda x,z:np.array([x,-.30-.81*math.sqrt(max(1-(x/.88)**2-((z-1.08)/.72)**2,.02)),z]); pts=[S(.0+.03*math.sin(i),1.62-i*.105) for i in range(10)]
    with part('maw'): chain(F,[q+[0,-.004,0] for q in pts],[.034]*10,BLOOD*1.2,5); [tube(F,q+[-.10,-.0,.02],q+[.10,-.02,-.02],.012,.012,BONE*.7,4) for q in pts[1:-1]]
    with part('body'):
        for x,z,r in((.38,1.42,.085),(-.40,1.22,.10),(.46,.95,.09),(-.30,.78,.07),(-.22,1.55,.06),(.25,.72,.055)): q=S(x,z); ball(F,q,r,Y*.8); ball(F,q+[0,-r*.7,0],r*.55,Y*1.5,0)
    save('meatbag')
def mimic_game():
    Cr=G(.36,.41,.50); q=lambda x,y,z:np.array([x,-z,y]); b=lambda s,c,at:box(W0,q(*at),(s[0],s[2],s[1]),c,.0005); LG=G(.16,.03,.12)
    with part('body'): n=len(A); b((1.2,.62,.8),Cr,(0,.31,0)); [b((.1,.64,.84),G(.27,.3075,.375),(x,.31,0)) for x in(-.56,.56)]; b((.3,.18,.03),G(.72,.54,.14),(0,.42,.41))
    with part('lid'): b((1.24,.26,.84),G(.42,.47,.56),(0,.75,0)); b((1.26,.05,.86),G(.252,.282,.336),(0,.64,0)); m=len(A); [tube(W0,q(-.48+i*.096,.62,.335),q(-.48+i*.096,.62-rg.uniform(.14,.24),.35),.040,.001,BONE,4) for i in range(11)]
    for i in list(range(n,m)): v,f,c,g_,t_=A[i]; k=np.array([Cr,G(.27,.3075,.375),G(.72,.54,.14),G(.42,.47,.56),G(.252,.282,.336)]); A[i]=(v,f,k[np.argmin(((c[:,None]/np.maximum(c.sum(1),1e-6)[:,None,None]*0+c.mean(0)-k[None])**2).sum(-1),1)]/.74,g_,t_)   # exactly a crate's colours
    with part('mouth'):
        b((1.06,.06,.68),G(.20,.01,.03),(0,.63,0)); sdf([E_(q(0,.66,-.05),(.40,.24,.10),G(.17,.05,.17)),C_(q(0,.70,.05),q(.05,.74,.42),.090,.080,BLOOD*1.3),C_(q(.05,.74,.42),q(.14,.52,.66),.080,.040,BLOOD*1.5),C_(q(.14,.52,.66),q(.02,.30,.74),.040,.010,BLOOD*1.5)],240,k=.06,res=.02,bump=.012)
        [tube(W0,q(-.50+i*.1,.62,.36),q(-.50+i*.1,.62+rg.uniform(.13,.24),.38),.038,.001,BONE,4) for i in range(11)]
        for x,z,y,r in((-.30,-.02,.80,.080),(.24,-.10,.84,.095),(-.04,-.18,.86,.065),(.42,.06,.76,.05)): ball(W0,q(x,y,z),r,(.80,.75,.45)); ball(W0,q(x,y+r*.25,z+r*.68),r*.55,(1,.10,.04),1)
    for sx in(-1,1):
        for i,z in enumerate((.3,0,-.3)):
            with part('leg_'+'fmb'[i]+('l' if sx>0 else 'r')): P=[q(sx*.5,.5,z),q(sx*.84,.86-.05*i,z*1.4),q(sx*.98,.42,z*1.7),q(sx*1.06,0,z*2)]; chain(W0,P,[.055,.045,.034,.004],LG,5); ball(W0,P[1],.055,LG*1.6)
    save('mimic')
def pile():
    """what's left of the archer until he gets up"""
    with part('pile'):
        skull(Fr((0,-.05,.17),rot(18,14,20)),1.6,BONE,None,.01,220)
        for i in range(9): a=i*2.4; e=np.array([math.cos(a)*.42,math.sin(a)*.34,.05]); q=np.array([-math.cos(a+.5)*.24,-math.sin(a+.5)*.24,.09]); tube(W0,e,q,.026,.022,BONE*rg.uniform(.7,1),5); ball(W0,e,.036,BONE*.9); ball(W0,q,.032,BONE*.85)
        for i in range(4): chain(W0,[(-.20+i*.10,.16,.04),(-.17+i*.10,.10,.20),(-.18+i*.10,-.04,.22),(-.20+i*.10,-.14,.10)],[.012]*4,BONE*.95,4)
def monk():
    C=G(.13,.11,.15); p=person(dict(macro=mac(1,.5,.5,.5,.7),targets={},bighead=1.,bighand=0,pose=[('spine04',[('x',10)]),('spine02',[('x',8)]),('head',[('x',-6)]),('ik.L',((.12,-.40,1.02),(1.,.3,.7))),('ik.R',((-.12,-.40,1.02),(-1.,.3,.7)))])); J=p.J; n1=J['neck01']; wa=J['spine04']; g0=np.array([0,.03,.0]); CUR[0]='body'
    robe([(n1+[0,.015,.02],.08,.08),((J['upperarm01.L']+J['upperarm01.R'])/2+[0,.02,.035],.25,.15),(J['spine02'],.25,.19),(wa,.24,.20),(wa*[1,1,0]+[0,.02,.60],.30,.27),(g0,.38,.36)],C,20,8,.09,.02,hem=C*.6,seed=2)
    for sd in'LR': a,b,c=J['upperarm01.'+sd],J['lowerarm01.'+sd],J['wrist.'+sd]; tube(W0,a+[0,0,.01],b,.095,.088,C,8); tube(W0,b,c+[0,-.02,0],.088,.125,C*.9,8); handbones(p,sd,G(.45,.42,.38),0,1.5)
    H_=Fr(p.head((0,.02,.0)),p.head.R); hood(H_,1.28,C*1.15,1.15); tube(H_,(0,-.150,.0),(0,-.185,.0),.105,.105,GOLD*.8,10); tube(H_,(0,-.186,.0),(0,-.190,.0),.072,.072,BLACK*.4,10); ball(H_,(0,-.192,.0),(.030,.014,.030),(1,.30,.05),1); chain(W0,[wa+[-.24,-.02,-.06],wa+[0,-.22,-.10],wa+[.24,-.02,-.06]],[.02]*3,GOLD*.6,5); chain(W0,[wa+[.10,-.20,-.10],wa+[.12,-.24,-.42]],[.018,.014],GOLD*.6,5); CUR[0]=None; save('monk')
D4=lambda n,legs,top,head,extra={},s=1.,g=True:(lambda _:assemble(n,{'top':(None,top),'body':('top',top),'head':('top',head),**{k:(None,v) for k,v in legs.items()},**{k:('top',v) for k,v in extra.items()}},s,g))
def dogj(n,s,k=1.): q=lambda *v:tuple(np.array(v)*k); return D4(n,{'leg_fl':q(.115,-.36,.62),'leg_fr':q(-.115,-.36,.62),'leg_bl':q(.11,.36,.64),'leg_br':q(-.11,.36,.64)},q(0,0,.62),q(0,-.56,.86),{'jaw':q(0,-.70,.865),'tail':q(0,.45,.76)},s)
def spj(n,z,s): return D4(n,{'leg_'+a+b:tuple(z*np.array([sx*.16*math.cos(math.radians(d)),-.10+.18*math.sin(math.radians(d)),.62])) for a,d in(('f',-58),('m',-20),('n',22),('b',58)) for b,sx in(('l',1),('r',-1))},(0,0,.62*z),(0,-.26*z,.65*z),{},s)
def riderj(n):
    J=GAME['p'].J; u=np.array([0,0,.52]); assemble(n,{'horse':(None,(0,.52,1.15)),'body':('horse',(0,.52,1.15)),'neigh':('horse',(0,-.55,1.36)),'tail':('horse',(0,.72,1.33)),'leg_fl':('horse',(.145,-.48,1.10)),'leg_fr':('horse',(-.145,-.48,1.10)),'man':('horse',(0,0,1.45)),'torso':('man',(0,0,1.45)),'head':('man',J['neck02']+u),'arm_l':('man',J['upperarm01.L']+u),'arm_r':('man',J['upperarm01.R']+u),'leg_bl':(None,(.145,.52,1.12)),'leg_br':(None,(-.145,.52,1.12)),**({'drawn':('arm_l',J['wrist.L']+u)} if n=='conquest' else {})},1.18)
def riderj2(n,more=()):
    J=GAME['p'].J; u=np.array([0,0,riders_.DZ]); o=(0,.52,1.15); m=(0,0,1.45); assemble(n,{'horse':(None,o),'skin':('horse',o),'man':('horse',m),'torso':('man',m),'head':('man',J['neck02']+u),'arm_l':('man',J['upperarm01.L']+u),'arm_r':('man',J['upperarm01.R']+u),**({'drawn':('arm_l',J['wrist.L']+u)} if n=='conquest' else {})},1.18)
W=lambda n,s,**k:(lambda _:biped(n,s,**k))
KIND={
 'zombie':lambda:go(lambda:zombie('crew'),'zombie',W('zombie',.91),walk=.13),'zombie_big':lambda:go(lambda:zombie('big'),'zombie_big',W('zombie_big',.95),walk=.15),'zombie_medic':lambda:go(lambda:zombie('woman'),'zombie_medic',W('zombie_medic',1.02),walk=.12),
 'prisoner':lambda:go(folk.prisoner,'prisoner',W('prisoner',1.04,extra=lambda J:{'cleaver':('arm_r',J['wrist.R'])}),walk=.17),
 'doctor':lambda:go(folk.doctor,'doctor',W('doctor',.84,extra=lambda J:{'pick':('arm_r',J['wrist.R']),'bell':('arm_r',J['wrist.R'])}),walk=.13),'screamer':lambda:go(folk.screamer,'screamer',W('screamer',1.0),walk=.12),'patient':lambda:go(folk.patient,'patient',W('patient',.96,arms=False),walk=.12),
 'skeleton':lambda:go(beasts.skeleton,'skeleton',lambda n:(pile(),biped(n,.96,extra=lambda J:{'pile':(None,(0,0,0)),'drawn':('arm_l',J['wrist.L']),'loose':('arm_l',J['wrist.L'])})),walk=.12,strict=('pile',)),
 'banshee':lambda:go(banshee_.banshee,'banshee',W('banshee',.868,legs=False,extra=banshee_.joints),float=1.20),'wraith':lambda:go(beasts_ghost('wraith'),'wraith',W('wraith',.80,legs=False)),'skeleton_mage':lambda:go(beasts_ghost('skeleton_mage'),'skeleton_mage',W('skeleton_mage',.86,legs=False)),'lich':lambda:go(beasts_ghost('lich'),'lich',W('lich',1.02,legs=False,extra=lambda J:{'halo':('top',(0,.42,1.02))})),'death':lambda:go(reaper_.death,'death',W('death',1.02,legs=False)),
 'dog':lambda:go(lambda:dog('dog'),'dog',dogj('dog',1.02)),'mutant':lambda:go(lambda:dog('mutant',True),'mutant',dogj('mutant',.86,1.18)),'ravener':lambda:go(lambda:dog('ravener',True,ey=(1,.10,.03),green=True),'ravener',dogj('ravener',.86,1.18)),'wolf':lambda:go(lambda:dog('wolf',False,True),'wolf',dogj('wolf',1.02)),'rogue_wolf':lambda:go(lambda:dog('rogue_wolf',False,True,(1,.12,.05)),'rogue_wolf',dogj('rogue_wolf',1.02)),
 'baby':lambda:go(folk.baby,'baby',lambda n:(lambda J:assemble(n,{'top':(None,J['spine03']),'body':('top',J['spine03']),'head':('top',J['neck02']),'leg_fl':(None,J['upperarm01.L']),'leg_fr':(None,J['upperarm01.R']),'leg_bl':(None,J['upperleg01.L']),'leg_br':(None,J['upperleg01.R'])},1.2))(GAME['p'].J),alias={'arm_l':'leg_fl','arm_r':'leg_fr','leg_l':'leg_bl','leg_r':'leg_br','shin_l':'leg_bl','shin_r':'leg_br'}),
 'spitter':lambda:go(lambda:spider('spitter',.85,G(.30,.14,.42),0,False),'spitter',spj('spitter',.85,1.08)),'queen':lambda:go(lambda:spider('queen',1.75,G(.36,.16,.50),1,True),'queen',spj('queen',1.75,1.3)),'spider':lambda:go(lambda:spider('spider',.36,G(.36,.38,.42),1,True,(1,.12,.05)),'spider',spj('spider',.36,1.)),
 'robot':lambda:go(machines.robot,'robot',lambda n:assemble(n,{'hips':(None,(0,0,.72)),'top':(None,(0,0,.72)),'body':('top',(0,0,.72)),'head':('top',(0,0,1.28)),'eye':('head',(0,-.17,1.44)),'arm_l':('top',(.29,0,1.15)),'arm_r':('top',(-.29,0,1.15)),'leg_l':('hips',(.13,0,.72)),'leg_r':('hips',(-.13,0,.72)),'shin_l':('leg_l',(.15,-.05,.40)),'shin_r':('leg_r',(-.15,-.05,.40))},1.0)),
 'drone':lambda:go(machines.drone,'drone',lambda n:assemble(n,{'top':(None,(0,0,1.0)),'body':('top',(0,0,1.0)),'rotor_l':('top',(.52,-.018,1.185)),'rotor_r':('top',(-.52,-.018,1.185))},1.0,False,dz=.35)),
 'foreman':lambda:go(machines.foreman,'foreman',lambda n:assemble(n,{'hips':(None,(0,0,1.18)),'top':(None,(0,0,1.18)),'body':('top',(0,0,1.18)),'head':('top',(0,-.05,2.12)),'arm_l':('top',(.70,0,1.88)),'arm_r':('top',(-.70,0,1.88)),'barrels':('arm_r',(-.84,-.66,1.24)),'leg_l':('hips',(.30,0,1.18)),'leg_r':('hips',(-.30,0,1.18)),'shin_l':('leg_l',(.36,-.10,.66)),'shin_r':('leg_r',(-.36,-.10,.66))},1.1)),
 'boss':lambda:go(meatbag_game,'boss',lambda n:assemble(n,{'hips':(None,(0,.02,.78)),'top':(None,(0,0,1.0)),'body':('top',(0,0,1.0)),'head':('top',(0,-.15,2.25)),'arm_l':('top',(.66,0,2.02)),'arm_r':('top',(-.66,0,2.02)),'maw':('top',(0,-1.05,1.15)),'leg_l':('hips',(.42,.02,.78)),'leg_r':('hips',(-.42,.02,.78))},1.27)),
 'mimic':lambda:go(mimic_game,'mimic',lambda n:assemble(n,{'top':(None,(0,0,0)),'body':('top',(0,0,0)),'mouth':('top',(0,0,.6)),'lid':('top',(0,.4,.62)),**{'leg_'+a+b:(None,(sx*.5,y,.5)) for a,y in(('f',-.3),('m',0),('b',.3)) for b,sx in(('l',1),('r',-1))}},1.0,False)),
 'monk':lambda:go(monk,'monk',lambda n:assemble(n,{'body':(None,(0,0,0))},1.12)),
 'conquest':lambda:go(riders_.conquest,'conquest',riderj2,trunk='torso',alias_s={'body':'torso'},clean=.12),
 **{q:(lambda q=q:go(lambda:rider(q),q,lambda n:riderj(n),trunk='torso',alias_s={'body':'torso'})) for q in('war','famine','pale_rider')}}
def beasts_ghost(n):
    P=dict(wraith=(G(.20,.42,.44),(.9,1,1)),skeleton_mage=(G(.12,.25,.46),(.45,.85,1)),lich=(G(.25,.09,.36),(.95,.2,1)),death=(G(.10,.09,.12),(1,.08,.05)))[n]; return lambda:ghost(n,P[0],P[1],0)
# ------------------------------------------------------------------ the heroes
import marine
def up_axes(a,b):
    # the axes Hero3D gives an arm piece that runs from a to b, in the art's space (columns: right, up, along)
    z=norm(np.asarray(b)-a); x=norm(np.cross([0,0,1],z)); return np.stack([x,np.cross(z,x),z],1)
def hero(who):
    def sv(_):
        J=GAME['jt']; S=.92; hip=np.array([0,.02,J['top'][2]]); own={}
        jo={'hips':(None,hip),'pelvis':('hips',hip),'top':(None,hip),'body':('top',hip),'rig':('body',hip),'head':('top',J['head'])}
        for s in 'lr': jo['leg_'+s]=('hips',J['leg_'+s]); jo['shin_'+s]=('leg_'+s,J['shin_'+s])
        # an arm piece lies along +Z of its own node: turn it there
        arms={}; meta={}
        for k in('upper_l','upper_r','fore_l','fore_r'):
            a,b=J[k]; R=up_axes(a,b); idx=[i for i,t in enumerate(TAG) if t==k]; arms[k]=True
            for i in idx: v,f,c,gl,two=A[i]; q=(v-a)@R; A[i]=(np.stack([q[:,0],-q[:,2],q[:,1]],1)+[0,0,-50],f,c,gl,two)     # right, along (forward is -Y), up
            meta['len_'+k]=float(np.linalg.norm(b-a)*S); jo[k]=('top',(0,0,-50))
        for s in 'lr': meta['sh_'+s]=((J['upper_'+s][0]-hip)[[0,2,1]]*[1,1,-1]*S).round(4).tolist()
        GAME['meta']=meta; assemble('hero_'+who,jo,S,ground='hero')
    go(lambda:marine.marine(who),who,sv,dim=.80,smooth=34)
for w_ in('red','green','white','purple','gold'): KIND['hero_'+w_]=lambda w_=w_:hero(w_)
if __name__=='__main__':
    import traceback; real.on([cast_,beasts,folk,banshee_,sys.modules[__name__]])
    for k in ARGS or KIND:
        try: KIND[k]()
        except Exception: print('FAIL',k); traceback.print_exc()

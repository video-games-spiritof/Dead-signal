"""The riders of the apocalypse, as Jude approved them (31 Dec. 2026): real horses, armour worked in detail"""
from horse import *
from chars import mac
WHITE_=G(.90,.88,.84); DZ=.52                                                     # how high he sits
def shift(k0):
    for i in range(k0,len(A)): v,f,c,g_,t_=A[i]; A[i]=(v+[0,0,DZ],f,c,g_,t_)
def under(p,col,keep,mat='mail',tris=2200,off=.004):
    """what shows between the plates: the body itself"""
    o=p.dense.copy(); o.data=p.dense.data.copy(); bpy.context.collection.objects.link(o); cut(o,~keep(p.r)); setco(o,co(o)+nor(o)*off); dec(o,tris); r_=get(o,'rest'); f=faces(o)
    with M(mat): emit(co(o),f,col)
    if CUR[0] is None: TAG[-1]=('rest',r_[f].mean(1))
    bpy.data.objects.remove(o)
def plates(p,c,rim,chest=.017):
    """a full harness, close to the body"""
    jr=p.jr; J=p.J; nk=jr['neck01'][2]; hp=jr['upperleg01.L'][2]; ch=jr['spine02'][2]; sx=abs(jr['upperarm01.L'][0]); T1=lambda r:np.abs(r[:,0])<sx+.02; T2=lambda r:np.abs(r[:,0])<sx+.03; c=np.asarray(c)
    with M('enamel'):
        plate(p,[((0,0,nk-.035),(0,0,-1)),((0,0,ch-.05),(0,0,1)),((sx-.035,0,nk-.1),(-1,0,-.25)),((-sx+.035,0,nk-.1),(1,0,-.25))],chest+.006,c,760,T1,.010,smooth=6)
        for i in range(3): z=ch-.045-.060*i; plate(p,[((0,0,z+.012),(0,0,-1)),((0,0,z-.062),(0,0,1))],chest-.002+.0035*i,c*.94,260,T2,.008,smooth=6)
        for i in range(3): z=hp+.075-.050*i; plate(p,[((0,0,z+.008),(0,0,-1)),((0,0,z-.054),(0,0,1))],chest+.004+.008*i,c*.94,260,T2 if i<2 else (lambda r:np.abs(r[:,0])<.30),.008,smooth=6)
        n=J['neck01']; a=np.arange(24)*2*np.pi/24; R_=((.150,-.045),(.118,-.012),(.092,.018),(.084,.055)); P=np.array([[n+[q*math.cos(x),-.012+q*1.02*math.sin(x),z+.020*math.sin(x)] for x in a] for q,z in R_])
        with part('torso'): surf(P,c,True,.009); ST['m']='gold'; hoop(P[-1]+[0,0,.003],.0065,rim); ST['m']='enamel'
        for sd,sg in(('L',1),('R',-1)):
            arm=lambda r,sg=sg:r[:,0]*sg>sx-.05; leg=lambda r,sg=sg:(r[:,0]*sg>0)&(r[:,2]<hp+.02); pt='arm_'+sd.lower(); S=lambda *q:seg_(p,*q)
            with part(pt):
                plate(p,S('upperarm01.'+sd,'lowerarm01.'+sd,.20,.86),.016,c,260,arm,.008,smooth=6); plate(p,S('lowerarm01.'+sd,'wrist.'+sd,.14,.80),.017,c,260,arm,.008,smooth=6); plate(p,S('lowerarm01.'+sd,'wrist.'+sd,.62,1.02),.028,c,220,arm,.008,smooth=6)
                e=J['lowerarm01.'+sd]; dome(e,e-(J['upperarm01.'+sd]+J['wrist.'+sd])/2,J['wrist.'+sd]-J['upperarm01.'+sd],(.060,.064,.064),c,1.45,5,14,rim)
                under(p,c*.86,lambda r,sg=sg:r[:,0]*sg>abs(jr['wrist.L'][0])-.02,'enamel',900,.005)
            plate(p,S('upperleg01.'+sd,'lowerleg01.'+sd,.22,.90),.018,c,300,leg,.009,smooth=6); plate(p,S('lowerleg01.'+sd,'foot.'+sd,.08,.94),.018,c,280,leg,.009,smooth=6); e=J['lowerleg01.'+sd]; o=norm(e-(J['upperleg01.'+sd]+J['foot.'+sd])/2); dome(e+o*.012,o,J['foot.'+sd]-J['upperleg01.'+sd],(.078,.076,.084),c,1.45,5,16,rim)
        b=p.o['boots'].copy(); b.data=p.o['boots'].data.copy(); bpy.context.collection.objects.link(b); dec(b,520); emit(co(b),faces(b),c*.9); bpy.data.objects.remove(b)
seg_=lambda p,a,b,t0,t1:cast.seg(p,a,b,t0,t1)
def limb_leaves(T,a,b,t0,t1,rows,off,L,w,col,side,span=2.2,per=5):
    """rows of leaves down a limb, on its outer side"""
    d=norm(b-a); o=norm(side-d*(np.asarray(side)@d)); s=np.cross(d,o)
    for i in range(rows):
        c=a+(b-a)*(t1+(t0-t1)*i/max(rows-1,1)); m=per-(i%2)
        for j in range(m): an=(j-(m-1)/2)*span/max(per-1,1); q=o*math.cos(an)+s*math.sin(an); h=T.ray_cast(Vector(c),Vector(q),.4)[0]; r=np.linalg.norm(np.array(h)-c) if h is not None else .05; leaf(c+q*(r+off+.004*i/rows),d+q*.10,q,L,w,col)
def shoulder(p,sd,c,col,rim,sc=1.24,n=(3,6,8,8)):
    sg=1 if sd=='L' else -1; a,b=p.J['upperarm01.'+sd],p.J['lowerarm01.'+sd]; d=norm(b-a); f=np.array([0,-1.,0])
    with M('enamel'): dome(a+[sg*-.022,0,.018],np.array([sg*.55,0,1.]),(0,1,0),(.118,.098,.112),c,1.62,7,20,rim)
    o=norm(np.array([sg*.95,0,.62])); u=norm(np.cross(o,f)); u=u if u@d>0 else -u; q=a+[sg*-.030,0,.020]
    for i in range(len(n)-1,-1,-1):
        th=.30+.46*i
        for j in range(n[i]): ph=(j-(n[i]-1)/2)*(1.75/max(n[i]-1,1)); w=u*math.cos(ph)+f*math.sin(ph); nr=norm(o*math.cos(th)+w*math.sin(th)); ta=norm(-o*math.sin(th)+w*math.cos(th)); leaf(q+nr*.100*sc-ta*.030,ta+nr*.12,nr,.105*sc,.030*sc,col)
    with M('gold'): ball(Fr(q+o*.108*sc,np.stack([u,f,o],1)),(0,0,0),(.022,.022,.012),GOLD,0,2)
def mask(p,col,lip):
    """a beautiful face, in porcelain: his own features, smoothed"""
    o=p.sk.copy(); o.data=p.sk.data.copy(); bpy.context.collection.objects.link(o); cut(o,(p.r[:,2]<p.jr['neck01'][2]+.02)|(np.abs(p.r[:,0])>.2)); v=co(o); n_=nor(o); e=np.empty(len(o.data.edges)*2,int); o.data.edges.foreach_get('vertices',e); e=e.reshape(-1,2); E_e=np.array(p.eyes); near=np.min([np.linalg.norm(v-k,axis=1) for k in E_e],0); W_=ss(.026,.045,near)*ss(.022,.040,np.linalg.norm(v-p.lips,axis=1))
    for _ in range(8): S_=np.zeros_like(v); c_=np.zeros(len(v)); np.add.at(S_,e[:,0],v[e[:,1]]); np.add.at(S_,e[:,1],v[e[:,0]]); np.add.at(c_,e.ravel(),1); v=v+(S_/np.maximum(c_,1)[:,None]-v)*(.5*W_)[:,None]
    setco(o,v+n_*.004); dec(o,4200); v=co(o); f=faces(o); bpy.data.objects.remove(o); ct=v[f].mean(1); de=np.min([np.linalg.norm((ct-k)/[1.5,2.,.9],axis=1) for k in E_e],0); c=mix(np.tile(col,(len(f),1)),GOLD*.8,(1-ss(.0155,.0185,de))); c=mix(c,lip,(1-ss(.011,.016,np.linalg.norm((ct-p.lips)/[1.7,1.6,.55],axis=1)))*.7)
    with M('enamel'): emit(v,f,c)
    T=BVHTree.FromPolygons([Vector(q) for q in v],[tuple(map(int,q)) for q in f])
    for k in E_e:
        with M('gloss'): ball(W0,k+p.fw*.0035,.0145,BLACK*.05,0,2)
        ball(W0,k+p.fw*.0165,.0040,(1,.55,.12),1,1); Q=[T.ray_cast(Vector(k+p.fw*.2-p.up*z),Vector(-p.fw),.4)[0] for z in np.linspace(.012,.066,8)]; Q=[np.array(q)+p.fw*.001 for q in Q if q]
        with M('gold'): rod(Q,np.linspace(.0032,.0006,len(Q)),GOLD,4)
def cape(p,F,col,lining,trim=GOLD,width=.66,length=1.5,collar=.20,tris=2600):
    """a cloak that falls on his horse, carried by three bones of its own (the riders' heads turn, not this)"""
    a,b=p.J['upperarm01.R']+[0,0,DZ],p.J['upperarm01.L']+[0,0,DZ]; n,m=110,130; u=np.linspace(-1,1,m); P=np.zeros((n,m,3)); mid=(a+b)/2
    for i,t in enumerate(np.linspace(0,1,n)): w=collar+(width-collar)*t**.75; s=t*length; P[i]=np.stack([mid[0]+w*u,mid[1]+.145+s*.72-(.085*np.abs(u)**3)*(1-t)+.02*np.cos(u*20)*t,mid[2]+.075-.03*np.abs(u)**2-s*.62+.030*np.cos(u*17+1)*min(1,t*3)],1)
    pin=np.zeros((n,m)); pin[:3]=1; v,f=march(F.d[::3,::3,::3],F.lo,F.res*3); vb=co(p.dense)+nor(p.dense)*.030+[0,0,DZ]; P=fall(P,False,pin,[(v,[tuple(map(int,q)) for q in f]),(vb,[tuple(q.vertices) for q in p.dense.data.polygons])],85,.03,gap=.026,stiff=8.); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P[:,m//2],axis=0),axis=1))]; L/=L[-1]
    kd=KDTree(n*m); [kd.insert(Vector(q),i) for i,q in enumerate(P.reshape(-1,3))]; kd.balance(); N=list(bones())
    def W(p_):
        t=np.array([L[kd.find(Vector(q))[1]//m] for q in p_]); M_=np.zeros((len(p_),len(N))); x=ss(.0,.30,t); y=ss(.30,.62,t); z=ss(.60,.95,t); M_[:,N.index('trunk')]=1-x; M_[:,N.index('cape1')]=x*(1-y); M_[:,N.index('cape2')]=x*y*(1-z); M_[:,N.index('cape3')]=x*y*z; return M_
    SPECIAL['cape']=W; nr=np.cross(np.gradient(P,axis=1),np.gradient(P,axis=0)); nr/=np.maximum(np.linalg.norm(nr,axis=2,keepdims=True),1e-9); nr*=np.sign((nr*(P-[0,.1,1.2])).sum())
    ro=np.unique(np.r_[np.linspace(0,n-1,34).round(),n-2]).astype(int); cl=np.linspace(0,m-1,38).round().astype(int); w=np.linalg.norm(P[-1,1]-P[-1,0])
    def sheet(Q,col,mat,out=1):                            # a whole cloth, cut straight: it looks out, or in
        h,k=Q.shape[:2]; f=np.array([[a,b,c] for a_,b_,c_,d_ in grid(h,k,False) for a,b,c in((a_,b_,c_),(a_,c_,d_))]); V=Q.reshape(-1,3); q=np.cross(V[f[:,1]]-V[f[:,0]],V[f[:,2]]-V[f[:,0]]); f=f if (q*(V[f].mean(1)-[0,.1,1.2])).sum()*out>0 else f[:,::-1]
        with M(mat): emit(V,f,col)
    with part('S:cape'):
        sheet(P[ro][:,cl],col,'velvet'); sheet((P-nr*.008)[ro][:,cl[::2]],lining,'velvet',-1); O=P+nr*.005; k=max(2,int(.05/np.linalg.norm(P[-1,m//2]-P[-2,m//2]))); kc=max(2,int(.05/np.linalg.norm(np.diff(P[n//2],axis=0),axis=1).mean()))
        for Q in(O[[n-1-k,n-1-k//2,n-1]][:,cl],O[ro][:,[0,kc//2,kc]],O[ro][:,[m-1-kc,m-1-kc//2,m-1]]): sheet(Q,trim,'gold')
    return P,nr,L
SNOW=G(.97,.965,.955)
def strand(pts,w,c,k,lift=None): C=curve(pts,k); t=np.linspace(0,1,k); rod(C,w*np.interp(t,[0,.15,.65,1],[.7,1.1,1.,.10]),c,3,False)
def curl(pts,w,c,k,turns,rad,ph):
    """a ringlet: it winds round its path, wider and wider"""
    C=curve(pts,k); t=np.linspace(0,1,k); T=np.gradient(C,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); u=np.cross(T,[1.,0,0]); u/=np.linalg.norm(u,axis=1,keepdims=True); v=np.cross(T,u); g=(2*np.pi*turns*t**1.05+ph)[:,None]; q=(rad*ss(.0,.11,t)*(1-.25*t))[:,None]
    rod(C+q*(u*np.cos(g)+v*np.sin(g)),w*np.interp(t,[0,.12,.75,1],[.8,1.1,1.,.25]),c,3,False)
def scalp(H,col,D):
    """hair combed straight back over the skull: it's on the head itself"""
    r=np.random.default_rng(8); o=np.array([0,.022,.032]); R=np.ones(3)
    def on(a,e,f=1.):                                        # over the real skull, wherever that is
        d=np.array([math.sin(a)*math.cos(e),math.cos(a)*math.cos(e),math.sin(e)]); c=H(o); g=H(o+d)-c; hit=D.ray_cast(Vector(c+g*.40),Vector(-g))[0]; l=np.linalg.norm(np.array(hit)-c) if hit is not None else .11; return c+g*(max(.085,min(l,.17))+.007+(f-1)*.16)
    def top(v,f): v=norm(v); return on(math.atan2(v[0],v[1]),math.asin(v[2]),f)
    ST['m']='hair'; low=lambda a:.55-1.05*ss(2.75,1.6,abs(a))         # the hairline: high on the brow, down to the nape behind the ears
    A_=np.linspace(-np.pi,np.pi,29); surf(np.array([[on(a,low(a)+(np.pi/2-low(a))*t) for a in A_] for t in np.linspace(0,.985,8)]),col*.60,False,.004)
    def wavy(pts,w,c,k):
        C=curve(pts,k); t=np.linspace(0,1,k)[:,None]; s=np.cross(np.gradient(C,axis=0),C-H(o)); s/=np.maximum(np.linalg.norm(s,axis=1,keepdims=True),1e-9); rod(C+s*.0065*np.sin(t*19+r.uniform(-.7,.7))+(C-H(o))*.030*np.sin(t*23+r.uniform(0,6)),w,c,3,False)
    for i in range(54):                                      # from the brow to the back, over the top
        x=-1+2*(i+r.random())/54; a=np.pi-x*1.30; b=x*1.05; p0=on(a,low(a if a<=np.pi else a-2*np.pi)-.02,1.01); wavy([p0,top([x*.80,-.42,.80+.12*(1-abs(x))],1.03),top([x*.92,.35,.72-.35*abs(x)],1.04),on(b,.12,1.07),on(b*.9,-.42,1.05)],.0100,col*r.uniform(.80,1.08),12)
def hair(H,P,nr,L,col):
    """its length, that lies on his cape: three bones of its own (horse.gd: the first goes with his head)"""
    r=np.random.default_rng(9); n,m=P.shape[:2]; up=np.array([0,0,DZ]); N=list(bones()); J={k:np.array(v[1]) for k,v in bones().items()}
    def W(q): M_=np.zeros((len(q),len(N))); d=norm(J['hair3']-J['hair2']); s=(q-J['hair2'])@d; a=ss(-.05,.07,s); b=ss(.18,.36,s); M_[:,N.index('hair')]=1-a; M_[:,N.index('hair2')]=a*(1-b); M_[:,N.index('hair3')]=a*b; return M_
    SPECIAL['hair']=W
    def lie(u,l,h): i=int(np.searchsorted(L,l)); c=int(np.clip((u+1)/2,0,1)*(m-1)); return P[i,c]+nr[i,c]*h
    def path(a,l,h,j=0.): x=math.sin(a); return [H((.108*x,.020+.118*math.cos(a),.050))+up,H((.120*x,.040+.128*math.cos(a),-.030))+up,H((.124*x,.055+.135*math.cos(a),-.095))+up,P[0,m//2]+[.138*x,-.012+.055*math.cos(a),.050],P[0,m//2]+[.160*x,.040+.045*math.cos(a),-.050]]+[lie(x*(.62-.30*t)+j*t,l*t,h*(1.25-.5*t)) for t in(.34,.56,.78,1.)]
    with part('S:hair'),M('hair'):
        A_=np.linspace(-1.2,1.2,15); surf(np.array([curve(path(a,.40-.03*abs(a),.016),18) for a in A_]).transpose(1,0,2),col*.50,False,.005)
        for i in range(74): a=-1.50+3.0*(i+r.random())/74; curl(path(a*1.02,.45*r.uniform(.72,1.06)-.05*abs(a),.034+.022*r.random(),r.normal()*.06),.0125,col*r.uniform(.78,1.10),30,r.uniform(4.6,6.0),r.uniform(.020,.031),r.uniform(0,6.28))
def conquest():
    """the Laurel King: white and gold, laurel leaves for plates"""
    IV=G(.80,.75,.65); LF=G(.88,.83,.73); F=horse(G(.80,.79,.77),G(.92,.91,.88),(1,.62,.16),points=G(.45,.44,.44),muzzle=G(.68,.61,.58),dapple=.55,long=1.15,hoof=G(.42,.36,.28),shoe=GOLD); tack(F,G(.55,.40,.20),GOLD); bard(F,IV,'enamel',GOLD); crinet(F,IV,'enamel',GOLD); T=F.tree()
    with part('S:head'): vine(T,[(0,-1.36,1.70),(0,-1.24,1.82),(0,-1.10,1.95)],(0,-.72,.70),.033,GOLD,9)
    with part('S:trunk'):
        for x in(-1,1): vine(T,[(x*.02,-.70,1.02),(x*.12,-.66,1.16),(x*.20,-.52,1.28),(x*.2,-.36,1.30)],(x*.75,-.70,.1),.036,GOLD,13,.062,.016); vine(T,[(x*.2,.42,1.10),(x*.2,.58,1.22),(x*.18,.72,1.34)],(x,.25,.15),.036,GOLD,11,.062,.016)
    k0=len(A); nocked=cast.nocked; p=person(dict(macro=mac(.40,.36,.50,.24,1.),targets={},bighead=1.05,bighand=0,bonehand=1.10,skin=list(DARK),boots=[.02,.018,.017],pose=[('spine04',[('x',1)]),('ikleg.L',((.345,-.12,.36),(.85,-1.3,.8))),('ikleg.R',((-.345,-.12,.36),(-.85,-1.3,.8))),('ik.L',((-.02,-.56,1.40),(1.1,.2,1.1))),('grip.L',((-.30,-.05,.95),.026,(-.12,-1,0))),('meet.R',(nocked(),(-1.2,.25,1.5),None,.007,(.75,-.65,0)))]))
    GAME['dz']=DZ; J=p.J; jr=p.jr; nk=jr['neck01'][2]; D=tree(p.dense)
    under(p,G(.42,.39,.35),lambda r:(r[:,2]<nk+.045)&~((r[:,2]>nk)&(r[:,1]<jr['neck01'][1]-.075))&(np.abs(r[:,0])<abs(jr['wrist.L'][0]))); plates(p,IV,GOLD)
    with M('leather'): plate(p,[((0,0,jr['upperleg01.L'][2]+.125),(0,0,-1)),((0,0,jr['upperleg01.L'][2]+.085),(0,0,1))],.034,G(.45,.32,.12),240,lambda r:np.abs(r[:,0])<.25,.010,smooth=6)
    for sd,sg in(('L',1),('R',-1)):
        a,b,c=J['upperarm01.'+sd],J['lowerarm01.'+sd],J['wrist.'+sd]; h,k,f=J['upperleg01.'+sd],J['lowerleg01.'+sd],J['foot.'+sd]
        with part('arm_'+sd.lower()):
            shoulder(p,sd,IV,LF,GOLD); limb_leaves(D,b,c,.10,.62,4,.032,.095,.023,LF,np.array([sg,-.25,.35]),2.6)
            with M('gold'): hoop(ring(D,b+(c-b)*.93,c-b,.032),.0058,GOLD); hoop(ring(D,a+(b-a)*.80,b-a,.028),.0050,GOLD)
        limb_leaves(D,h,k,.10,.60,4,.036,.125,.032,LF,np.array([sg,-.3,.6]),2.5); limb_leaves(D,k,f,.16,.66,4,.030,.110,.026,LF,np.array([sg*.8,-.7,.0]),2.3)
        with M('gold'): hoop(ring(D,k+(f-k)*.93,f-k,.030),.0055,GOLD)
    on=lambda x,z:(lambda h:(np.array(h[0]),np.array(h[1])*(-1 if h[1][1]>0 else 1)) if h[0] is not None else None)(D.ray_cast(Vector((x,-1.2,z)),Vector((0,1,0)),2.)); zb,zt=J['spine04'][2],J['neck01'][2]-.055
    with part('torso'):                                    # a branch of laurel up his breastplate
        for i in range(6,-1,-1):
            for x in(-1,1): q=on(x*.006,zb+(zt-zb-.03)*i/6.5); nr=norm(q[1]*[1,1,.5]); leaf(q[0]+nr*.041,np.array([x*(.62+.13*i),.05+.045*i,.72])+nr*.16,nr+np.array([x*.20,0,0]),.110+.009*min(i,4),.030,LF,cur=.10,rows=7)
        with M('gold'): rod([on(0,z)[0]+[0,-.046,0] for z in np.linspace(zb-.03,zt+.01,12)],.0085*np.sin(np.linspace(.5,2.8,12))**.5,GOLD,5); q=on(0,zt)[0]; ball(W0,q+[0,-.042,0],(.021,.011,.021),GOLD,0,2); ball(W0,J['spine05']+[0,-.165,.04],(.030,.014,.030),GOLD,0,2)
        with M('gloss'): ball(W0,q+[0,-.050,0],(.012,.008,.012),G(.10,.22,.55),0,2)
    H=p.head
    with part('head'):
        mask(p,G(.90,.86,.79),G(.72,.52,.44)); ST['m']='enamel'; scalp(H,SNOW,D); ST['m']='gold'; t=np.arange(30)*2*np.pi/30          # the crown: laurel standing up
        [hoop([H((.113*math.cos(x),.004+.129*math.sin(x),z)) for x in t],w,GOLD) for z,w in((.088,.0080),(.112,.0055))]; surf(np.array([[H((.111*math.cos(x),.004+.127*math.sin(x),z)) for x in t] for z in(.086,.114)]),GOLD*.9,True,.004)
        for i in range(18): a=-np.pi/2+i*2*np.pi/18; o_=np.array([math.cos(a),math.sin(a),0]); leaf(H((.113*math.cos(a),.004+.129*math.sin(a),.110)),H.R@(o_*.22+[0,0,1.]),H.R@o_,.098*(1.35 if i==0 else 1. if i%2==0 else .68),.0165,GOLD,'gold',GOLD*1.2,.10); leaf(H((.111*math.cos(a),.004+.127*math.sin(a),.110)),H.R@(o_*.22+[0,0,1.]),-(H.R@o_),.096*(1.35 if i==0 else 1. if i%2==0 else .68),.0160,GOLD*.8,'gold',GOLD,-.10,lite=True)
        ST['m']='gloss'; ball(H,(0,-.130,.100),(.012,.008,.012),G(.10,.22,.55),0,2)
    CUR[0]='arm_l'; K=held(p,'L'); S_=p.hold['R'][0]; at=lambda t:K((0,.17*t*t-.004-.035*max(0,abs(t)-.86)/.14*4*(1-abs(t))/.14*.0,t*.60)); Q=[at(t) for t in np.linspace(-1,1,23)]                         # his bow, drawn
    with M('gold'): rod(Q,.0055+.0175*np.cos(np.linspace(-1.45,1.45,23))**.55,GOLD*1.05,8)
    with M('leather'): rod([K((0,-.004,z)) for z in np.linspace(-.065,.065,8)],[.027,.0285]*4,G(.10,.17,.42),8)
    for z in(-1,1):
        for i in range(4): t=.20+.17*i; leaf(np.array(at(z*t))+K.R@np.array([0,-.014,0]),K.R@np.array([0,-.30,z*1.]),K.R@np.array([0,-1.,0]),.090,.015,GOLD,'gold',GOLD*1.15,.06)
    CUR[0]='drawn'; T_=K((0,0,.050)); d=norm(T_-S_)
    with M('leather'): [rod([e,S_],.0035,BONE,4) for e in(Q[0],Q[-1])]; rod([S_,T_+d*.12],.0070,WOOD,6)
    rod([T_+d*.12,T_+d*.14,T_+d*.23],[.006,.024,.001],(1,.75,.15),6) if 0 else emit(*(lambda R:(R,outward(R,[[0,1,2],[0,2,3],[0,3,4],[0,4,1],[5,2,1],[5,3,2],[5,4,3],[5,1,4]])))(np.array([T_+d*.24]+[T_+d*.14+q*.026 for q in(lambda u,w:(u,w*.35,-u,-w*.35))(norm(np.cross(d,[0,0,1])),np.cross(d,norm(np.cross(d,[0,0,1]))))]+[T_+d*.11])),(1,.75,.15),1)
    for a in(0,2.1,4.2): u=norm(np.cross(d,[0,0,1])); q=math.cos(a)*u+math.sin(a)*np.cross(d,u); emit([S_+d*.02,S_+d*.10,S_+d*.01+q*.030,S_+d*.07+q*.030],[[0,1,2],[1,3,2]],WHITE_,0,1)
    CUR[0]=None; ST['m']=None; shift(k0)
    with part('S:skin'),M('leather'):                      # the reins lie on its neck: he has both hands on his bow
        for x in(-1,1): pipe([(x*.02,-.50,1.72),(x*.105,-.62,1.60),(x*.125,-.80,1.58),(x*.112,-1.02,1.60),(x*.062,-1.300,1.540)],[.0075],G(.55,.40,.20),16,5)
    hair(H,*cape(p,F,G(.86,.84,.80),G(.10,.17,.42)),SNOW); save('conquest')

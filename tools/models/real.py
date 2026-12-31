"""What makes the monsters look alive (or worn out): more of the detail their bodies have, the shadows between their shapes,
duller colours, and what each piece is made of. One material draws all of it (`beast` in Bake.KINDS): it reads what a
face is from the colour's alpha, so that a horde stays cheap to draw"""
import cast
from cast import *
import marine
from marine import finish
CLOTH_,HAIR_,BONE_,FLESH,METAL=0.,.12,.3,.6,1.
MADE={}                                                    # piece -> what it's made of, when the function that drew it says so
def of_(what):
    def d(f):
        def g(*a,**k):
            n=len(A); r=f(*a,**k)
            if GAME.get('on'): [MADE.setdefault(i,what) for i in range(n,len(A))]
            return r
        return g
    return d
MACHINES={'robot','drone','foreman','wolf','rogue_wolf','spider'}
#      detail of the body, of the colours, how light
LOOK={'zombie':(1.25,.80,.95),'zombie_big':(1.5,.80,.95),'zombie_medic':(1.25,.78,.95),'patient':(1.2,.85,.90),'screamer':(2.,.80,.95),'baby':(1.9,.85,.85),'skeleton':(1.1,.85,.85),'skeleton_mage':(1.5,.70,.85),'wraith':(1.6,.75,.9),
 'dog':(1.7,.66,.52),'mutant':(1.7,.66,.60),'wolf':(2.2,.8,.8),'rogue_wolf':(2.2,.8,.8),'spider':(2.4,.8,.8),'spitter':(2.6,.62,.85),'monk':(1.6,.9,1.),
 'boss':(5.,.70,.80),'ravener':(3.4,.62,.75),'prisoner':(2.8,.75,.9),'banshee':(2.3,1.05,1.18),'queen':(4.,.60,.85),'doctor':(2.8,.78,.88),'lich':(2.,.75,.85),'death':(2.,.9,1.1),'conquest':(1.,1.,.95),'war':(3.,.66,.55),'famine':(3.,.8,1.1),'pale_rider':(3.,.62,.75)}
def on(mods):
    """hooks the shapes the monsters are drawn with"""
    def every(n,f): [setattr(m,n,f) for m in mods if hasattr(m,n)]
    for n,w in(('clothes',CLOTH_),('robe',CLOTH_),('hood',CLOTH_),('cap',HAIR_),('locks',HAIR_),('skull',BONE_),('handbones',BONE_),('bones',BONE_),('teeth',BONE_)):
        if hasattr(cast,n) or any(hasattr(m,n) for m in mods): every(n,of_(w)(next(getattr(m,n) for m in mods if hasattr(m,n))))
    dec0,tube0,ball0=cast.dec,cast.tube,cast.ball; k=lambda:LOOK.get(GAME.get('name'),(1,1,1))[0]
    every('dec',lambda o,t:dec0(o,int(t*k()))); every('tube',lambda F,a,b,ra,rb,c,n=7,gl=0:tube0(F,a,b,ra,rb,c,n if k()<1.3 or max(ra,rb)<.012 else max(n,int(n*(1.5 if max(ra,rb)>.03 else 1.2))),gl)); every('ball',lambda F,c,r,col,gl=0,sub=1:ball0(F,c,r,col,gl,sub+(1 if k()>1.6 and sub==1 and np.max(r)>.028 else 0)))
def made(i,c,name,part):
    if name in MACHINES: return METAL
    if i in MADE: return MADE[i]
    m=c.mean(0); lum_=m.mean(); sat=(m.max()-m.min())/max(m.max(),1e-6)
    if name in('conquest','war') and part in('torso','man','arm_l','arm_r','head') and i>0: return METAL
    if len(c)<140 and sat<.22 and .015<lum_<.45: return METAL
    if len(c)<140 and m[0]>m[2]*1.8 and lum_>.10 and sat<.75: return METAL if m[1]>m[0]*.5 and name in('lich','famine','conquest','monk','skeleton_mage') else BONE_
    return FLESH if lum_>.012 or name in('boss','dog','mutant','ravener','queen','spitter') else CLOTH_
def living(name):
    """after a monster is drawn, before it's cut into its moving parts"""
    vs=[];Q=[];o=0; _,sat,gain=LOOK.get(name,(1,.85,.9))
    for v,f,c,g_,t_ in A: v=np.asarray(v,float); vs+=[tuple(p) for p in v]; Q+=[tuple(int(k)+o for k in q) for q in f]; o+=len(v)
    tree=BVHTree.FromPolygons(vs,Q); V=np.array(vs); size=np.ptp(V[V[:,2]>-5],axis=0).max(); reach=.085*size
    for i,(v,f,c,g_,t_) in enumerate(A):
        v=np.asarray(v,float); part=TAG[i] if isinstance(TAG[i],str) else ''
        if name=='mimic' and part in('body','lid'): A[i]=(v,f,np.repeat(c[:,None],3,1).reshape(-1,9),g_,t_); continue           # the same as a crate
        if g_: A[i]=(v,f,np.repeat(c[:,None],3,1).reshape(-1,9),g_,t_); continue
        w=made(i,c,name,part); k=c.mean(1,keepdims=True); c=(k+(c-k)*sat)*gain; ct=v[f].mean(1)
        c=grime(ct,c,GAME.get('clean',.35 if w<METAL else .55),3.2/size*1.8,seed=4); v,f,k=finish(v,f,np.ones((len(f),3)),tree,0,reach,False); each=np.repeat(c[:,None],3,1)
        if w<.75 and len(f)>30:                          # skin and cloth: the colours run into each other
            S=np.zeros((len(v),3)); n_=np.zeros(len(v)); np.add.at(S,f.ravel(),each.reshape(-1,3)); np.add.at(n_,f.ravel(),1); each=each*.2+.8*(S/np.maximum(n_,1)[:,None])[f]
        c=(each*k.reshape(-1,3,3)).reshape(-1,9); A[i]=(v,f,np.clip(c,0,1),4+w,t_)
    MADE.clear()

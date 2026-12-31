"""Shapes for the riders of the apocalypse: plates, leaves, cloth, mail. `with M('gold')` says what they're made of, and
`with part('S:head')` (cast.py) which bones of the horse carry them (horse.py)"""
from cast import *
import cast,real
from reaper import grid,fall
CLEAN=.8                                                   # kept metal and enamel: it shines and never rusts (BEAST in bake.gd)
WHAT=dict(enamel=CLEAN,gold=CLEAN,iron=1.,steel=1.,cloth=0.,velvet=.04,mail=1.,leather=0.,hide=.68,skin=.6,hair=.12,bone=.3,gloss=CLEAN)
ST=dict(m=None); _emit=cast.emit
def emit(v,f,c,gl=0,two=0,jit=.10):
    _emit(v,f,c,gl,two,jit if ST['m'] is None else 0 if gl else .02)
    if ST['m'] is not None: real.MADE[len(A)-1]=WHAT[ST['m']]
cast.emit=emit
class M:
    def __init__(s,n): s.n=n
    def __enter__(s): s.o=ST['m']; ST['m']=s.n
    def __exit__(s,*a): ST['m']=s.o
def curve(pts,n):
    from scipy.interpolate import CubicSpline
    pts=np.asarray(pts,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; return CubicSpline(t,pts)(np.linspace(0,t[-1],n))
def rod(P,rs,col,n=6,ends=True):
    """a round thing along a line. rs: its radius, or one for each point"""
    P=np.asarray(P,float); k=len(P); rs=np.broadcast_to(np.asarray(rs,float),k); u=None; V=[];f=[]; an=np.arange(n)*2*np.pi/n
    for i,q in enumerate(P): d=norm(P[min(i+1,k-1)]-P[max(i-1,0)]); u=norm(np.cross(d,[.3,.2,1] if abs(d[2])<.9 else [1,.1,0])) if u is None else norm(u-d*(u@d)); w=np.cross(d,u); V+=list(q+rs[i]*(np.cos(an)[:,None]*u+np.sin(an)[:,None]*w))
    for i in range(k-1):
        for j in range(n): a,b=i*n+j,i*n+(j+1)%n; f+=[[a,b,a+n],[b,b+n,a+n]]
    if ends:
        V+=[P[0],P[-1]]
        for j in range(n): f+=[[k*n,(j+1)%n,j],[k*n+1,(k-1)*n+j,(k-1)*n+(j+1)%n]]
    c=np.asarray(col,float); c=c if c.ndim==1 else np.repeat((c[:-1]+c[1:])/2,2*n,0) if not ends else np.concatenate([np.repeat((c[:-1]+c[1:])/2,2*n,0),np.stack([c[0],c[-1]]*n)]); emit(np.array(V),f,c)
def hoop(P,r,col,n=5): P=np.asarray(P); rod(np.r_[P,P[:1],P[1:2]],r,col,n,False)
def pipe(pts,r,col,n=10,s=6): q=curve(pts,n) if len(pts)>2 else np.linspace(pts[0],pts[1],n); rod(q,np.interp(np.linspace(0,1,n),np.linspace(0,1,len(np.atleast_1d(r))),np.atleast_1d(r)),col,s)
def faces(o): return np.array([[q.vertices[0],q.vertices[i],q.vertices[i+1]] for q in o.data.polygons for i in range(1,len(q.vertices)-1)])
def surf(P,col,wrap=False,thick=0.,trim='',tw=.03,tcol=GOLD,tmat='gold',tris=None,two=0):
    """a sheet from a grid of points (thick=0: no thickness, seen from its outer side, or both with two=1), with a border:
    'e' at its end, 't' at its start, 's' on its sides"""
    n,m=P.shape[:2]; G_=grid(n,m,wrap); l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P[:,m//2],axis=0),axis=1))]; w=np.cumsum(np.linalg.norm(np.gradient(P,axis=1),axis=2),1)
    ed=np.full((n,m),9.); 
    if 'e' in trim: ed=np.minimum(ed,(l[-1]-l)[:,None])
    if 't' in trim: ed=np.minimum(ed,l[:,None])
    if 's' in trim: ed=np.minimum(ed,np.minimum(w,w[:,-1:]-w))
    o=mesh('s',P.reshape(-1,3),G_,{'e':ed.ravel()})
    if tris: dec(o,tris)
    if thick: ev(o,[solid(thick,0)])
    v=co(o); f=faces(o); e=get(o,'e')[f].mean(1); bpy.data.objects.remove(o); g=e<tw
    if (~g).any(): emit(v,f[~g],col,0,two)
    if g.any():
        with M(tmat): emit(v,f[g],tcol,0,two)
def march(d,lo,res,off=0.):
    v,f,_,_=marching_cubes(d,off,spacing=(res,)*3); v=v+lo; f=f[:,::-1]; n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); return v,(f if (n*v[f].mean(1)).sum()>0 else f[:,::-1])
class Field:
    """a body made of shapes (cast.C_, E_), each with its own softness and the group it belongs to. Only the surroundings of
    each one are worked out"""
    def __init__(s,P,lo,hi,res=.0075,disp=None):
        lo,hi=np.array(lo),np.array(hi); n=np.ceil((hi-lo)/res).astype(int); ax=[lo[i]+np.arange(n[i])*res for i in range(3)]; d=np.full(n,.12,np.float32)
        for q,k,_ in P:
            if q[0]=='c': a,b=np.minimum(q[1],q[2])-max(q[3],q[4]),np.maximum(q[1],q[2])+max(q[3],q[4])
            else: e=np.abs(q[3])@q[2]; a,b=q[1]-e,q[1]+e
            m=.075+k; sl=tuple(slice(max(0,int((a[i]-m-lo[i])/res)),min(n[i],int((b[i]+m-lo[i])/res)+2)) for i in range(3)); p=np.stack(np.meshgrid(*[ax[i][sl[i]] for i in range(3)],indexing='ij'),-1); e=dist(p,q); o=d[sl]
            if q[6]: h=np.maximum(k-np.abs(o+e),0)/k; d[sl]=np.maximum(o,-e)+h*h*k*.25
            else: h=np.maximum(k-np.abs(o-e),0)/k; d[sl]=np.minimum(o,e)-h*h*k*.25
        if disp is not None: i=np.nonzero(np.abs(d)<.05); d[i]+=disp(np.stack([ax[j][i[j]] for j in range(3)],1))
        s.d,s.lo,s.res=d,lo,res
    def shell(s,tris,S=None,off=0.,thick=0.,smooth=0):
        """the skin (vertices, faces), or what's worn `off` above it, only where S(points)>0"""
        from banshee import clip
        v,f=march(s.d,s.lo,s.res,off)
        if S is not None:
            v,f,_=clip(v,[list(map(int,q)) for q in f],-S(v)); v=np.asarray(v); f=np.array(f)
            if not len(f): return v,f
            u=np.unique(f); ix=np.full(len(v),-1); ix[u]=np.arange(len(u)); v,f=v[u],ix[f]
        o=mesh('w',v,[tuple(int(i) for i in q) for q in f]); dec(o,tris)
        if thick: ev(o,[solid(thick,-1)])
        v,f=co(o),faces(o); bpy.data.objects.remove(o); return v,f
    def draw(s,col,tris,S=None,off=0.,thick=0.):
        v,f=s.shell(tris,S,off,thick)
        if len(f): emit(v,f,col(v[f].mean(1)) if callable(col) else col)
    def tree(s): v,f=march(s.d[::2,::2,::2],s.lo,s.res*2); return BVHTree.FromPolygons([Vector(q) for q in v],[tuple(map(int,q)) for q in f])
def both(*fs): return lambda p:np.min([f(p) for f in fs],0)
pl=lambda c,n:(lambda p:(p-np.array(c))@norm(n))
def leaf(o,d,nr,L,w,col,mat='enamel',edge=GOLD,cur=.16,rows=6,lite=False):
    """a laurel leaf hammered out of a plate: pointed, bent along its rib, the rib and the rim gilded"""
    d=norm(d); nr=norm(nr-d*(np.asarray(nr)@d)); s=np.cross(d,nr); X=np.array([-1,-.80,-.07,.07,.80,1]) if not lite else np.array([-1,-.08,.08,1]); V=[];f=[];g=[]
    for t in np.linspace(0,1,rows): b=w*(math.sin(math.pi*min(1,.12+.88*t**.80))**.80 if t<1 else 0)+.0004; V+=[o+d*L*t+s*b*x+nr*(cur*L*(t-t*t*1.15)-abs(x)**1.6*b*.42+(.0035*(1-t) if abs(x)<.1 else 0)) for x in X]
    m=len(X)
    for i in range(rows-1):
        for j in range(m-1): a=i*m+j; f+=[[a,a+1,a+m],[a+1,a+m+1,a+m]]; q=j==(m-2)//2 or (not lite and j in(0,m-2)); g+=[q,q]
    f=np.array(f); g=np.array(g); V=np.array(V); n=np.cross(V[f[:,1]]-V[f[:,0]],V[f[:,2]]-V[f[:,0]]).sum(0); f=f if n@nr>0 else f[:,::-1]
    with M(mat): emit(V,f[~g],col)
    with M('gold' if mat in('enamel','gold') else mat): emit(V,f[g],edge)
def tree(ob): return BVHTree.FromPolygons([Vector(q) for q in co(ob)],[tuple(q.vertices) for q in ob.data.polygons])
def ring(T,c,ax,off,n=20,far=.6):
    """points round a limb, `off` above the body"""
    ax=norm(ax); u=norm(np.cross(ax,[0,1,0])); v=np.cross(ax,u); R=[]
    for a in np.arange(n)*2*np.pi/n: d=u*math.cos(a)+v*math.sin(a); h=T.ray_cast(Vector(np.asarray(c)+d*.002),Vector(d),far)[0]; R.append((np.array(h) if h is not None else np.asarray(c)+d*.06)+d*off)
    R=np.array(R)
    for _ in range(3): R=(np.roll(R,1,0)+2*R+np.roll(R,-1,0))/4
    return R
def dome(c,o,f,s,col,a1=1.6,n=6,m=18,rim=None):
    """a shell that bulges towards o; s: its radii (across, out, along f)"""
    o,f=norm(o),norm(f); u=np.cross(o,f); P=np.array([[np.asarray(c)+u*s[0]*math.sin(x)*math.cos(y)+o*s[1]*math.cos(x)+f*s[2]*math.sin(x)*math.sin(y) for y in np.arange(m)*2*np.pi/m] for x in np.linspace(.04,a1,n)]); G_=np.array(grid(n,m,True)); F_=np.concatenate([G_[:,[0,1,2]],G_[:,[0,2,3]]]); V=P.reshape(-1,3); nn=np.cross(V[F_[:,1]]-V[F_[:,0]],V[F_[:,2]]-V[F_[:,0]]); F_=F_ if (nn*(V[F_].mean(1)-c)).sum()>0 else F_[:,::-1]; emit(V,F_,col)
    if rim is not None:
        with M('gold'): hoop(P[-1],.007,rim)
def vine(T,pts,dr,off,col,n=14,L=.055,w=.015):
    """a laurel branch in relief, laid on the horse's armour. dr: where it's seen from"""
    dr=norm(dr); Q=[(lambda h:(np.array(h[0])+np.array(h[1])*off,np.array(h[1])) if h[0] is not None else None)(T.ray_cast(Vector(q+dr*.5),Vector(-dr),.9)) for q in curve(pts,n)]; Q=[q for q in Q if q]
    if len(Q)<4: return
    with M('gold'): rod([q[0] for q in Q],np.linspace(.0055,.002,len(Q)),col,4)
    for i in range(1,len(Q)-1): t=norm(Q[i+1][0]-Q[i-1][0]); s=np.cross(Q[i][1],t); [leaf(Q[i][0],t+s*x*.95,Q[i][1],L*(1-.35*i/len(Q)),w,col,mat='gold',edge=col*1.15,cur=.10,rows=4,lite=True) for x in(-1,1)]

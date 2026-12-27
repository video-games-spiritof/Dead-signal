import bpy,sys,os,math,json
import numpy as np
from mathutils import Matrix,Vector,Quaternion
MPFB=os.environ.get('MPFB','/tmp/mh/mpfb2'); sys.path.insert(0,MPFB+'/src'); os.makedirs('/tmp/mpfbuser',exist_ok=True)
bpy.utils.extension_path_user=lambda p,path="",create=False: os.path.join('/tmp/mpfbuser',path) if path else '/tmp/mpfbuser'
bpy.ops.preferences.addon_enable(module='mpfb'); bpy.ops.preferences.addon_enable(module='cycles')
from mpfb.services.humanservice import HumanService
from mpfb.services.targetservice import TargetService
T=MPFB+'/src/mpfb/data/targets/'
def clear():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def human(macro,targets,pose):
    """returns dict: verts (posed), rest, polys(list), groups name->bool array, weights"""
    h=HumanService.create_human(mask_helpers=False,detailed_helpers=True,extra_vertex_groups=True,macro_detail_dict=macro)
    for t,w in targets.items():
        cat,n=t.split('/')
        names=[n] if not n.startswith('*') else ['l-'+n[1:],'r-'+n[1:]]
        for m in names: TargetService.load_target(h,T+cat+'/'+m+'.target.gz',weight=w)
    TargetService.bake_targets(h)
    rig=HumanService.add_builtin_rig(h,'default')
    rest=np.empty(len(h.data.vertices)*3); h.data.vertices.foreach_get('co',rest); rest=rest.reshape(-1,3)
    bpy.context.view_layer.update()
    hold={}
    def pose_ik(sd,tg,pole,leg=False):
        tg,pole=Vector(tg),Vector(pole); A_,B_,C_=('upperarm01.','lowerarm01.','wrist.') if not leg else ('upperleg01.','lowerleg01.','foot.')
        P=lambda n: rig.pose.bones[n+sd].matrix.translation.copy()
        def turn(n,fr,to):
            pb=rig.pose.bones[n+sd]; M=pb.matrix.copy(); p=M.translation.copy(); pb.matrix=Matrix.Translation(p)@fr.rotation_difference(to).to_matrix().to_4x4()@Matrix.Translation(-p)@M; bpy.context.view_layer.update()
        for _i in range(2):
            a0,b0,c0=P(A_),P(B_),P(C_); l1,l2=(b0-a0).length,(c0-b0).length; d=tg-a0; L=min(d.length,(l1+l2)*.995); d.normalize(); x=(l1*l1-l2*l2+L*L)/(2*L); hh=math.sqrt(max(l1*l1-x*x,0)); pl=(pole-a0); pl-=d*pl.dot(d); pl.normalize(); el=a0+d*x+pl*hh
            turn(A_,b0-a0,el-a0); turn(B_,P(C_)-P(B_),(a0+d*L)-P(B_))
    def rise(n,q):                      # turns a bone about its head
        pb=rig.pose.bones[n]; M=pb.matrix.copy(); p=M.translation.copy(); pb.matrix=Matrix.Translation(p)@q.to_matrix().to_4x4()@Matrix.Translation(-p)@M; bpy.context.view_layer.update()
    def grip(sd,D,r,along=None):
        """closes a hand round a handle of radius r that leaves it on the thumb's side along D; keeps where the handle is in hold[sd]"""
        P=lambda n: rig.pose.bones[n+'.'+sd].matrix.translation.copy(); D=Vector(D).normalized(); fo=(P('wrist')-P('lowerarm01')).normalized(); a1=Vector(along) if along is not None else fo; a1=(a1-D*a1.dot(D)).normalized(); sg=1 if sd=='L' else -1
        def frame(a,c): c=c.normalized(); a=(a-c*a.dot(c)).normalized(); return Matrix((a,c,a.cross(c))).transposed()
        def now(): K=[P(f'finger{i}-1') for i in(2,3,4,5)]; return frame(sum(K,Vector())/4-P('wrist'),K[0]-K[3])
        to=frame(a1,D); q=(to@now().transposed()).to_quaternion(); tw=2*math.atan2(Vector((q.x,q.y,q.z)).dot(fo),q.w); tw=(tw+math.pi)%(2*math.pi)-math.pi
        rise('lowerarm02.'+sd,Quaternion(fo,tw*.6)); rise('wrist.'+sd,(to@now().transposed()).to_quaternion())
        F=now(); a,n=F.col[0].copy(),F.col[2]*sg; H=sum((P(f'finger{i}-1') for i in(2,3,4,5)),Vector())/4-a*.008+n*(r+.012); R=r+.0085
        def wrap(b,sense,lift=0.):
            pb=rig.pose.bones[b+'.'+sd]; p=pb.matrix.translation.copy(); v=H-p; v-=D*v.dot(D); t=Quaternion(D,sense*math.asin(min(1,R/max(v.length,1e-5))))@v.normalized(); rise(b+'.'+sd,(pb.tail-pb.head).normalized().rotation_difference((t+D*lift).normalized()))
        s=1 if (Quaternion(D,.5)@n).dot(a)>0 else -1
        for i in(2,3,4,5):
            for j in(1,2,3): wrap(f'finger{i}-{j}',s)
        pb=rig.pose.bones['finger1-1.'+sd]; rise('finger1-1.'+sd,(pb.tail-pb.head).normalized().rotation_difference((H+D*.030-a*(R+.006)+n*r*.3-pb.head).normalized())); wrap('finger1-2',-s,.15); wrap('finger1-3',-s,-.1)
        hold[sd]=(np.array(H),np.array(D),np.array(a))
    for name,rots in pose:              # world axis rotations about bone head
        if name.startswith('grip'): grip(name[-1],*rots); continue
        if name.startswith('palm'):     # an open hand, facing that way
            sd=name[-1]; P=lambda n: rig.pose.bones[n+'.'+sd].matrix.translation.copy(); n1,a1=[Vector(q).normalized() for q in rots]; a1=(a1-n1*a1.dot(n1)).normalized(); K=[P(f'finger{i}-1') for i in(2,3,4,5)]; a=(sum(K,Vector())/4-P('wrist')).normalized(); c=K[0]-K[3]; c=(c-a*c.dot(a)).normalized(); n=a.cross(c)*(1 if sd=='L' else -1)
            fr=lambda a,n: Matrix((a,n,a.cross(n))).transposed(); rise('wrist.'+sd,(fr(a1,n1)@fr(a,n).transposed()).to_quaternion()); continue
        if name.startswith('meet'):     # this hand takes the same thing as the other one: at `at`, given what that one holds
            sd=name[-1]; at,pole,D,r,along,k=rots; o='L' if sd=='R' else 'R'; ho=hold[o]; w=np.array(rig.pose.bones['wrist.'+o].matrix.translation); goal=np.array(at(w+(ho[0]-w)*k,ho[1],ho[2])); tg=goal.copy()
            for _ in range(5):
                pose_ik(sd,tg,pole); grip(sd,D if D is not None else ho[1],r,along); w=np.array(rig.pose.bones['wrist.'+sd].matrix.translation); tg=tg+(goal-(w+(hold[sd][0]-w)*k))
            print('MEET off by',np.linalg.norm(goal-(w+(hold[sd][0]-w)*k)).round(3)); continue
        if name.startswith('ik'): pose_ik(name.split('.')[1],*rots,name.startswith('ikleg')); continue
        if name.startswith('curl'):
            _,sd=name.split('.'); Q=lambda n: rig.pose.bones[n+'.'+sd].matrix.translation.copy()
            w=Q('wrist'); n_=(Q('finger2-1')-w).cross(Q('finger5-1')-w).normalized(); 
            if (Q('finger1-3')-w).dot(n_)<0: n_=-n_
            for i in range(1,6):
                for j in (1,2,3):
                    pb=rig.pose.bones[f'finger{i}-{j}.{sd}']; M=pb.matrix.copy(); p=M.translation.copy(); dr=(pb.tail-pb.head).normalized(); ax=dr.cross(n_)
                    if ax.length<.05: continue
                    pb.matrix=Matrix.Translation(p)@Matrix.Rotation(math.radians(rots*(.45 if i==1 else 1)),4,ax.normalized())@Matrix.Translation(-p)@M; bpy.context.view_layer.update()
            continue
        for b in ([name] if not name.endswith('*') else [name[:-1]+'.L',name[:-1]+'.R']):
            pb=rig.pose.bones[b]
            for ax,deg in rots:
                a=Vector({'x':(1,0,0),'y':(0,1,0),'z':(0,0,1)}[ax]) if isinstance(ax,str) else Vector(ax)
                if b.endswith('.R') and name.endswith('*') and ax in('y','z'): deg=-deg
                M=pb.matrix.copy(); p=M.translation.copy()
                pb.matrix=Matrix.Translation(p)@Matrix.Rotation(math.radians(deg),4,a)@Matrix.Translation(-p)@M
                bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get(); e=h.evaluated_get(dg); m=e.to_mesh()
    v=np.empty(len(m.vertices)*3); m.vertices.foreach_get('co',v); v=v.reshape(-1,3)
    polys=[tuple(p.vertices) for p in m.polygons]
    G={}
    for g in h.vertex_groups: G[g.index]=(g.name,np.zeros(len(v)))
    for i,vv in enumerate(h.data.vertices):
        for g in vv.groups: G[g.group][1][i]=g.weight
    joints={b.name:np.array(b.head) for b in rig.pose.bones}; jr={b.name:np.array(b.head_local) for b in rig.data.bones}
    mw=np.array(h.matrix_world); 
    out=dict(v=v,rest=rest,polys=polys,g={n:w for n,w in G.values()},j=joints,jr=jr,hold=hold)
    bpy.data.objects.remove(h); bpy.data.objects.remove(rig)
    return out
def mesh(name,v,polys,attrs={}):
    me=bpy.data.meshes.new(name); me.from_pydata(v.tolist(),[],polys); me.update()
    for k,a in attrs.items():
        a=np.asarray(a,dtype=np.float32)
        if a.ndim==1: at=me.attributes.new(k,'FLOAT','POINT'); at.data.foreach_set('value',a)
        else: at=me.attributes.new(k,'FLOAT_VECTOR','POINT'); at.data.foreach_set('vector',a.ravel())
    me.shade_smooth() if hasattr(me,'shade_smooth') else None
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); return o
def sub(H,mask,name,extra={}):
    """object from the vertices where mask"""
    idx=np.full(len(mask),-1); ids=np.nonzero(mask)[0]; idx[ids]=np.arange(len(ids))
    ps=[tuple(int(idx[i]) for i in p) for p in H['polys'] if all(mask[i] for i in p)]
    at={'rest':H['rest'][ids]}; at.update({k:a[ids] for k,a in extra.items()})
    return mesh(name,H['v'][ids],ps,at)

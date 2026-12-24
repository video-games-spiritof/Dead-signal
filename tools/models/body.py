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
    for name,rots in pose:              # world axis rotations about bone head
        if name.startswith('ik'):
            _,sd=name.split('.'); tg,pole=[Vector(q) for q in rots]; A_,B_,C_=('upperarm01.','lowerarm01.','wrist.') if not name.startswith('ikleg') else ('upperleg01.','lowerleg01.','foot.')
            P=lambda n: rig.pose.bones[n+sd].matrix.translation.copy()
            def turn(n,fr,to):
                pb=rig.pose.bones[n+sd]; M=pb.matrix.copy(); p=M.translation.copy(); pb.matrix=Matrix.Translation(p)@fr.rotation_difference(to).to_matrix().to_4x4()@Matrix.Translation(-p)@M; bpy.context.view_layer.update()
            for _i in range(2):
                a0,b0,c0=P(A_),P(B_),P(C_); l1,l2=(b0-a0).length,(c0-b0).length; d=tg-a0; L=min(d.length,(l1+l2)*.995); d.normalize(); x=(l1*l1-l2*l2+L*L)/(2*L); hh=math.sqrt(max(l1*l1-x*x,0)); pl=(pole-a0); pl-=d*pl.dot(d); pl.normalize(); el=a0+d*x+pl*hh
                turn(A_,b0-a0,el-a0); turn(B_,P(C_)-P(B_),(a0+d*L)-P(B_))
            continue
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
    out=dict(v=v,rest=rest,polys=polys,g={n:w for n,w in G.values()},j=joints,jr=jr)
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

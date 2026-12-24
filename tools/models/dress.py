from body import *
rng=np.random.default_rng(3)
_P=rng.permutation(256); _P=np.r_[_P,_P]; _G=rng.normal(size=(256,3)); _G/=np.linalg.norm(_G,axis=1)[:,None]
def pn(p):
    i=np.floor(p).astype(int); f=p-i; i&=255; u=f*f*f*(f*(f*6-15)+10); r=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1):
                h=_P[_P[_P[i[:,0]+a&255]+(i[:,1]+b&255)]+(i[:,2]+c&255)]
                d=(_G[h]*(f-[a,b,c])).sum(1)
                r=r+d*(u[:,0] if a else 1-u[:,0])*(u[:,1] if b else 1-u[:,1])*(u[:,2] if c else 1-u[:,2])
    return r*1.6
def fbm(p,o=4,s=1.,seed=0.):
    p=p*s+seed*17.3; r=0;a=1
    for k in range(o): r=r+a*pn(p*2**k+k*5.1); a*=.5
    return r
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): t=np.asarray(t)[:,None]; return a*(1-t)+np.asarray(b)*t
def ev(o,mods=()):
    for f in mods: f(o)
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get(); m=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); old=o.data; o.data=m; bpy.data.meshes.remove(old)
def subs(n):
    def f(o): m=o.modifiers.new('s','SUBSURF'); m.levels=n; m.render_levels=n; m.boundary_smooth='PRESERVE_CORNERS'
    return f
def solid(t,off=-1):
    def f(o): m=o.modifiers.new('t','SOLIDIFY'); m.thickness=t; m.offset=off
    return f
def co(o): a=np.empty(len(o.data.vertices)*3); o.data.vertices.foreach_get('co',a); return a.reshape(-1,3)
def setco(o,v): o.data.vertices.foreach_set('co',v.ravel()); o.data.update()
def nor(o): a=np.empty(len(o.data.vertices)*3,dtype=np.float32); o.data.vertices.foreach_get('normal',a); return a.reshape(-1,3).astype(float)
def get(o,k):
    at=o.data.attributes[k]
    if at.data_type=='FLOAT': a=np.empty(len(at.data),dtype=np.float32); at.data.foreach_get('value',a); return a.astype(float)
    a=np.empty(len(at.data)*3,dtype=np.float32); at.data.foreach_get('vector',a); return a.reshape(-1,3).astype(float)
def put(o,k,a):
    a=np.asarray(a,dtype=np.float32)
    if k in o.data.attributes: o.data.attributes.remove(o.data.attributes[k])
    if a.ndim==1: at=o.data.attributes.new(k,'FLOAT','POINT'); at.data.foreach_set('value',a)
    else: at=o.data.attributes.new(k,'FLOAT_VECTOR','POINT'); at.data.foreach_set('vector',a.ravel())
def cut(o,kill):
    import bmesh
    b=bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table()
    k=np.asarray(kill)
    bmesh.ops.delete(b,geom=[f for f in b.faces if all(k[v.index] for v in f.verts)],context='FACES')
    b.to_mesh(o.data); b.free(); o.data.update()
# ---- material: colour/roughness/wetness from vertices, fine detail in the shader
def material(name,bump=(180,.12),var=.35,sss=0.,weave=0.,metal=0.,spec=.5,tear=0.):
    m=bpy.data.materials.new(name); 
    if not m.node_tree: m.use_nodes=True
    t=m.node_tree; N=t.nodes; L=t.links; bs=[n for n in N if n.type=='BSDF_PRINCIPLED'][0]
    def A(k): n=N.new('ShaderNodeAttribute'); n.attribute_name=k; return n
    def No(s,d=4): n=N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=s; n.inputs['Detail'].default_value=d; L.new(R.outputs['Vector'],n.inputs['Vector']); return n
    R=A('rest'); C=A('col'); W=A('wet')
    n1=No(bump[0]*.35,6); mr=N.new('ShaderNodeMapRange'); mr.inputs[1].default_value=.3; mr.inputs[2].default_value=.7; mr.inputs[3].default_value=1-var; mr.inputs[4].default_value=1+var*.6; L.new(n1.outputs[0],mr.inputs[0])
    vm=N.new('ShaderNodeVectorMath'); vm.operation='SCALE'; L.new(C.outputs['Vector'],vm.inputs[0]); L.new(mr.outputs[0],vm.inputs['Scale']); L.new(vm.outputs[0],bs.inputs['Base Color'])
    n2=No(bump[0],8); bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump[1]; bp.inputs['Distance'].default_value=.004; L.new(n2.outputs[0],bp.inputs['Height'])
    if weave:
        wv=N.new('ShaderNodeTexWave'); wv.inputs['Scale'].default_value=weave; wv.bands_direction='DIAGONAL'; wv.inputs['Distortion'].default_value=1.5; L.new(R.outputs['Vector'],wv.inputs['Vector'])
        b2=N.new('ShaderNodeBump'); b2.inputs['Strength'].default_value=.12; b2.inputs['Distance'].default_value=.002; L.new(wv.outputs[1],b2.inputs['Height']); L.new(bp.outputs[0],b2.inputs['Normal']); bp=b2
    L.new(bp.outputs[0],bs.inputs['Normal'])
    ro=N.new('ShaderNodeMapRange'); ro.inputs[3].default_value=.72 if not weave else .92; ro.inputs[4].default_value=.16; L.new(W.outputs['Fac'],ro.inputs[0])
    ad=N.new('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=.25; L.new(n1.outputs[0],ad.inputs[0]); L.new(ro.outputs[0],ad.inputs[2]); L.new(ad.outputs[0],bs.inputs['Roughness'])
    bs.inputs['Specular IOR Level'].default_value=spec
    if sss: bs.inputs['Subsurface Weight'].default_value=sss; bs.inputs['Subsurface Radius'].default_value=(.9,.35,.2); bs.inputs['Subsurface Scale'].default_value=.008
    bs.inputs['Metallic'].default_value=metal
    if tear:
        K=A('cut'); nn=No(420,3); ma=N.new('ShaderNodeMath'); ma.operation='MULTIPLY_ADD'; ma.inputs[1].default_value=tear; L.new(nn.outputs[0],ma.inputs[0]); L.new(K.outputs['Fac'],ma.inputs[2])
        gt=N.new('ShaderNodeMath'); gt.operation='GREATER_THAN'; gt.inputs[1].default_value=tear*.5; L.new(ma.outputs[0],gt.inputs[0]); L.new(gt.outputs[0],bs.inputs['Alpha'])
    return m
BLOODC=np.array([.030,.0030,.0022]); FRESH=np.array([.085,.0045,.003]); BONEC=np.array([.50,.42,.27]); FLESH=np.array([.105,.014,.010])
def build(C,seed=1):
    clear(); H=human(C['macro'],C['targets'],C['pose']); g=H['g']
    if C.get('bighead'):
        w=np.clip(sum(x for n,x in g.items() if n.startswith(('head','jaw','eye.','oris','tongue0','special','temporalis','risorius','levator','oculi','orbicularis'))),0,1); fj=ss(H['jr']['head'][2]-.02,H['jr']['head'][2]+.05,H['rest'][:,2]); w=np.maximum(w,fj*(np.abs(H['rest'][:,0])<.14)); p0=H['j']['head']; H['v']=p0+(H['v']-p0)*(1+(C['bighead']-1)*w)[:,None]
        hw=np.clip(sum(x for n,x in g.items() if n.startswith(('finger','metacarpal','wrist'))),0,1)
        for sd,sg in(('.L',1),('.R',-1)): m=hw*(H['rest'][:,0]*sg>0); p0=H['j']['wrist'+sd]; H['v']=p0+(H['v']-p0)*(1+C.get('bighand',.28)*m)[:,None]
    jr=H['jr']; rest=H['rest']; out={}
    mouth=rest[g['lips']>.5].mean(0); eyeL=rest[g['helper-l-eye']>0].mean(0); eyeR=rest[g['helper-r-eye']>0].mean(0)
    hipz=jr['upperleg01.L'][2]; neckz=jr['neck01'][2]; kneez=jr['lowerleg01.L'][2]; ankz=jr['foot.L'][2]
    # ------------ skin
    b=sub(H,g['body']>0,'skin',{'nail':g['fingernails'],'lip':g['lips'],'scalp':g['scalp'],'hand':np.clip(sum(w for n,w in g.items() if n.startswith(('finger','metacarpal','wrist')) and n!='fingernails'),0,1)})
    bodylow=sub(H,g['body']>0,'collider')
    ev(b,[subs(3 if C.get('hi') else 2)]); r=get(b,'rest'); v=co(b); n=nor(b); hand=get(b,'hand'); lip=get(b,'lip'); nail=get(b,'nail'); scalp=get(b,'scalp')
    sk=np.array(C['skin']); f1=fbm(r,4,9,seed); f2=fbm(r,4,28,seed+1); f3=fbm(r,3,70,seed+2)
    col=np.tile(sk,(len(r),1)); col=mix(col,sk*[.62,.55,.72],ss(-.05,.5,f1)*.8); col=mix(col,sk*[1.15,1.1,.8],ss(.05,.5,-f1)*.5)
    vein=np.abs(fbm(r,2,13,seed+5)); vm=(1-ss(0,.035,vein))*ss(-.2,.3,fbm(r,2,6,seed+6)); col=mix(col,sk*[.35,.42,.5],vm*.55)
    d=n*0; dis=.0012*f2+.0006*f3+.0010*vm
    de=np.minimum(np.linalg.norm((r-eyeL)/[1.25,1.6,1.],axis=1),np.linalg.norm((r-eyeR)/[1.25,1.6,1.],axis=1)); sock=1-ss(.012,.034,de); col=mix(col,[.050,.018,.020],sock*.88)
    dis-=.0032*(ss(.016,.024,de)*(1-ss(.026,.038,de)))
    col=mix(col,[.055,.028,.028],ss(.2,.9,lip)*.85)
    # rot patches
    rot=ss(.38,.75,fbm(r,4,11,seed+9)+C.get('rot',0.)); dis-=.0028*rot; col=mix(col,mix(np.tile(FLESH,(len(r),1)),[.03,.02,.012],ss(-.2,.4,f2)),rot*.9); wet=rot*.6
    # blood
    dr=fbm(r*[1,1,.12],3,60,seed+3); q=(r-mouth)/[1.0,1.5,1.]; dm=np.linalg.norm(q,axis=1)
    bl=ss(.052,.022,dm+f2*.012+f3*.006) if False else (1-ss(.020,.052,dm+f2*.022+f1*.01))*ss(-.35,.25,fbm(r,4,55,seed+13)+.25)
    down=(r[:,2]<mouth[2]+.004)*(1-ss(.022,.045+.03*C.get('chin',1),np.abs(r[:,0]-mouth[0])+f2*.012))*ss(-.28,.02,r[:,2]-mouth[2])*(r[:,1]<mouth[1]+.13); bl=np.maximum(bl,down*ss(-.25,.12,dr+.12))
    bl=np.maximum(bl,ss(.1,.75,hand)*ss(-.35,.15,fbm(r,4,16,seed+4)+C.get('handblood',0.)))
    sp=ss(.46,.50,fbm(r,2,110,seed+8)); bl=np.maximum(bl,sp*.8*(r[:,2]>hipz))
    col=mix(col,mix(np.tile(BLOODC,(len(r),1)),FRESH,ss(-.3,.3,f2)),np.clip(bl,0,1)*.93); wet=np.maximum(wet,bl*.95)
    col=mix(col,[.035,.022,.014],nail*.85); wet=np.maximum(wet,nail*.4); col=mix(col,[.03,.026,.02],hand*ss(0,.35,fbm(r,3,22,seed+12))*.5)
    # wounds: list of (centre rest, radii, depth, kind)
    for w in C.get('wounds',[]):
        c=np.array(w['at'](jr,mouth)); q=(r-c)/w['r']; dd=np.linalg.norm(q,axis=1)+.22*f1+.13*f2; wm=1-ss(.72,1.,dd); rim=ss(.8,1.0,dd)*(1-ss(1.0,1.35,dd))
        dis+=-w['d']*wm+.004*rim; fl=mix(np.tile(FLESH,(len(r),1)),[.045,.006,.006],ss(-.3,.35,f2+.4*f3)); col=mix(col,[.07,.012,.012],rim*.85); col=mix(col,fl,wm); wet=np.maximum(wet,np.maximum(wm,rim*.6)); dis+=.0035*wm*f3
        if w.get('ribs'):
            ph=(r[:,2]-c[2]+.55*np.abs(r[:,0])*np.sign(1)-.10*(r[:,1]))/.030; rb=np.abs(ph-np.round(ph)); rib=(1-ss(.17,.29,rb))*wm*(1-ss(.55,.95,dd)); dis+=w['d']*.78*rib
            col=mix(col,mix(np.tile(BONEC,(len(r),1)),FLESH,ss(-.05,.4,f2)*.8),rib)
    setco(b,v+n*dis[:,None]); put(b,'col',col); put(b,'wet',np.clip(wet,0,1))
    ck=C.get('cheek')
    if ck:
        c=mouth+np.array(ck); q=(r-c)/[.021,.030,.0165]; dd=np.linalg.norm(q,axis=1)+.25*f2+.15*f3; col=mix(col,FLESH*.8,1-ss(1.0,1.45,dd)); put(b,'col',col); put(b,'wet',np.maximum(wet,1-ss(1.,1.5,dd))); put(b,'cut',(dd-1)*.02); cut(b,dd<(1 if C.get('lp') else .6))
    b.data.materials.append(material('skin',(230,.4),.30,sss=.12,tear=.004 if ck else 0)); out['skin']=b
    # ------------ eyes, teeth, tongue
    for k,c in(('helper-l-eye',eyeL),('helper-r-eye',eyeR)):
        e=sub(H,g[k]>0,k); ev(e,[subs(3)]); r=get(e,'rest'); q=r-c; q/=np.linalg.norm(q,axis=1)[:,None]; an=np.degrees(np.arccos(np.clip(-q[:,1],-1,1)))
        cl=mix(np.tile([.50,.44,.33],(len(r),1)),[.30,.04,.03],ss(.0,.3,fbm(r,3,120,2))*.8); cl=mix(cl,C.get('iris',[.42,.45,.40]),1-ss(24,27,an)); cl=mix(cl,[.10,.10,.09],ss(20,24,an)*(1-ss(25,28,an))*.8); cl=mix(cl,[.05,.05,.05],1-ss(7,10,an)); put(e,'col',cl); put(e,'wet',np.ones(len(r))); e.data.materials.append(material('eye',(60,.02),.08)); out[k]=e
    for k in('helper-upper-teeth','helper-lower-teeth','helper-tongue'):
        e=sub(H,g[k]>0,k); ev(e,[subs(2)]); r=get(e,'rest'); f=fbm(r,3,90,4)
        cl=mix(np.tile(BONEC*.9 if 'teeth' in k else [.10,.02,.025],(len(r),1)),[.10,.012,.008],ss(-.25,.35,f)*.85); put(e,'col',cl); put(e,'wet',np.ones(len(r))*.8); e.data.materials.append(material(k,(120,.1),.2)); out[k]=e
    # ------------ clothes
    ti=g['helper-tights']>0; wg=lambda *p: np.clip(sum(w for n,w in g.items() if n.startswith(p)),0,1)
    armw=wg('upperarm','lowerarm','wrist'); 
    m=bodylow.modifiers.new('c','COLLISION'); bodylow.collision.thickness_outer=.004; bodylow.collision.cloth_friction=20
    s=bpy.context.scene; s.frame_start=1; s.frame_end=46; G=[]
    for q in C['clothes']:
        keep=ti&q['keep'](rest,armw,dict(hip=hipz,neck=neckz,knee=kneez,ank=ankz)); o=sub(H,keep,q['name'],{'armw':armw}); ev(o,[subs(1)])
        r=get(o,'rest'); v=co(o); n=nor(o); setco(o,v+n*q['off'])
        vg=o.vertex_groups.new(name='pin')
        for i in np.nonzero(q['pin'](r,dict(hip=hipz,neck=neckz,knee=kneez)))[0]: vg.add([int(i)],1.,'REPLACE')
        cm=o.modifiers.new('cl','CLOTH'); cs=cm.settings; cs.quality=7; cs.mass=.25; cs.tension_stiffness=cs.compression_stiffness=18; cs.shear_stiffness=6; cs.bending_stiffness=q.get('bend',.25); cs.shrink_min=-q['loose']; cs.vertex_group_mass='pin'; cs.pin_stiffness=1; cm.collision_settings.distance_min=.005; cm.collision_settings.collision_quality=3; cm.point_cache.frame_end=46; G.append((q,o))
    for f in range(1,47): s.frame_set(f)
    for q,o in G:
        ev(o); s.frame_set(46) if False else None
    bodylow.hide_render=True; bodylow.hide_viewport=True
    for q,o in G:
        ev(o,[subs(2)]); r=get(o,'rest'); v=co(o); n=nor(o); f1=fbm(r,4,7,seed+q['s']); f2=fbm(r,4,24,seed+q['s']); f3=fbm(r,2,80,seed+q['s'])
        setco(o,v+n*(.0025*f2-.0055*np.abs(fbm(r*[1,1,1.9]+.02*fbm(r,2,9,3)[:,None],3,15,seed+30)))[:,None])
        base=np.array(q['col']); cl=mix(np.tile(base,(len(r),1)),base*.42,ss(-.1,.45,f1)*.85); cl=mix(cl,[.055,.042,.028],ss(.05,.5,fbm(r,4,5,seed+40))*.55); wt=np.zeros(len(r))
        if 'paint' in q: cl=q['paint'](cl,r,f2,jr)
        bl=np.zeros(len(r))
        for (c,rad,p) in q.get('blood',[]):
            c=np.array(c(jr,mouth)); dd=np.linalg.norm((r-c)/rad,axis=1)+.45*f1+.28*f2; bl=np.maximum(bl,(1-ss(.75,1.05,dd))*p); st=(r[:,2]<c[2])*(1-ss(.6,.95,np.abs(r[:,0]-c[0])/rad[0]))*ss(-.42,-.04,r[:,2]-c[2])*ss(.08,.3,fbm(r*[1,1,.07],2,42,seed+3)); bl=np.maximum(bl,st*p)
        sf=fbm(r,2,4,seed+22); bl=np.maximum(bl,ss(.50,.54,fbm(r,2,95,seed+21)+.45*sf)*.8); bl=np.maximum(bl,ss(.25,.6,fbm(r,4,9,seed+23)+.5*sf)*.55)
        cl=mix(cl,mix(np.tile(BLOODC*.6,(len(r),1)),FRESH*.7,ss(-.2,.4,f2)),bl*.93); wt=np.maximum(wt,bl*.6)
        S=q['tear'](r,f1,f2,f3,jr,mouth,get(o,'armw')); cl=mix(cl,cl*.35,(1-ss(0,.010,S))*.8); put(o,'col',cl); put(o,'wet',wt); put(o,'cut',S); cut(o,S<(0 if C.get('lp') else -.012)); C.get('lp') or ev(o,[solid(q.get('thick',.0022))]); o.data.materials.append(material(q['name'],(160,.30),.35,weave=q.get('weave',150),spec=.25,tear=.012)); out[q['name']]=o
    # ------------ boots
    if C.get('boots') is not None:
        fz=ankz+.13; lo=rest[ti][:,2].min(); sd=[]
        o=sub(H,ti&(rest[:,2]<fz+.03),'boots'); ev(o,[subs(2)]); r=get(o,'rest'); v=co(o); n=nor(o); zz=r[:,2]-lo; yy=r[:,1]-jr['foot.L'][1]; ft=1-ss(.05,.10,zz); toe=ss(-.03,-.12,yy)*ft; sole=1-ss(.016,.019,zz+.002*0)
        lace=ss(.045,.06,zz)*(1-ss(.17,.18,zz))*(yy<0)*(1-ss(.016,.020,np.abs(np.abs(r[:,0])-abs(jr['foot.L'][0])-.03*ss(0,-.1,yy)))); lb=lace*(np.abs((zz/.020)%1-.5)<.17)
        dn=n.copy(); dn[:,2]=np.where(zz<.03,dn[:,2]*.35,dn[:,2]); dis=.013+.010*toe*ss(.015,.05,zz)+.011*sole+.0014*fbm(r,3,24,7)+.0045*lb+.004*ss(.012,.0,np.abs(zz-.075-.35*np.maximum(yy,-.02)*0))*0-.0020*(np.abs(zz-.052+.10*yy)<.0022)+.006*ss(.205,.215,zz)*(zz<.235)
        setco(o,v+dn*dis[:,None]); m=o.modifiers.new('sm','CORRECTIVE_SMOOTH') if False else None
        bc=np.array(C['boots']); f=fbm(r,4,16,5); cl=mix(np.tile(bc,(len(r),1)),bc*2.4+.008,ss(.05,.5,f)*.7); cl=mix(cl,[.10,.085,.06],lb*.8); cl=mix(cl,bc*.3,(lace*(1-lb))*.8); cl=mix(cl,[.010,.009,.008],sole*.95); cl=mix(cl,[.05,.04,.03],ss(.1,.5,fbm(r,4,30,8))*(1-ss(.03,.09,zz))*.6); bb=ss(.3,.45,fbm(r,3,20,9)); cl=mix(cl,BLOODC,bb*.8); put(o,'col',cl); put(o,'wet',.22+.4*bb); C.get('lp') or ev(o,[solid(.006)]); o.data.materials.append(material('boots',(140,.25),.35)); out['boots']=o
    if C.get('hair') and not C.get('lp'): out['hair']=hair(H,C['hair'],seed)
    bpy.data.objects.remove(bodylow)
    return H,out
def hair(H,h,seed):
    g=H['g']; ps=[p for p in H['polys'] if all(g['scalp'][i]>.5 for i in p)]; V=H['v']; R=H['rest']; rg=np.random.default_rng(seed)
    P=np.array([p[:4] if len(p)>3 else (*p,p[0]) for p in ps]); ar=np.linalg.norm(np.cross(V[P[:,1]]-V[P[:,0]],V[P[:,3]]-V[P[:,0]]),axis=1); k=rg.choice(len(P),h['n'],p=ar/ar.sum()); a,b=rg.random((2,h['n'],1))
    bi=lambda X:(X[P[k,0]]*(1-a)+X[P[k,1]]*a)*(1-b)+(X[P[k,3]]*(1-a)+X[P[k,2]]*a)*b
    p=bi(V); r=bi(R); nn=np.cross(V[P[k,1]]-V[P[k,0]],V[P[k,3]]-V[P[k,0]]); nn/=np.linalg.norm(nn,axis=1)[:,None]
    ok=(fbm(r,3,16,seed+50)>h['bald']); p,r,nn=p[ok],r[ok],nn[ok]; c=V[g['scalp']>.5].mean(0)-[0,0,.02]
    clump=np.stack([fbm(r,2,38,seed+s) for s in(60,61,62)],1); L=h['len']*(.55+.6*rg.random(len(p)))*(1+.8*fbm(r,2,20,seed+70)); S=9; pts=[p]; d=nn*.22+clump*.7+rg.normal(size=p.shape)*.07+[0,.10,-.40]+np.stack([np.sign(r[:,0]-.015)*h.get('part',0.),0*r[:,0],0*r[:,0]],1); rad0=np.linalg.norm((p-c),axis=1)
    for i in range(1,S):
        d=d/np.linalg.norm(d,axis=1)[:,None]; q=pts[-1]+d*(L/(S-1))[:,None]; qq=q-c; rr=np.linalg.norm(qq,axis=1); low=rad0+.0025+.0012*i; push=(rr<low)&(q[:,2]>c[2]-.06); q[push]=c+qq[push]/rr[push][:,None]*low[push][:,None]; pts.append(q); d=d+[0,0,-h.get('grav',.45)]+rg.normal(size=p.shape)*.06
    if h.get('face'):
        F=(V[g['helper-l-eye']>0].mean(0)+V[g['helper-r-eye']>0].mean(0))/2-c; up=V[g['scalp']>.5].mean(0)-V[g['lips']>.5].mean(0); F-=up*(F@up)/(up@up); F/=np.linalg.norm(F); up/=np.linalg.norm(up); lat=np.cross(F,up)
        X=np.stack(pts,1)-c; bad=((X@F>.035)&(np.abs(X@lat+h.get('side',0.))<h['face'])&(X@up<.055)).any(1); pts=[a[~bad] for a in pts]; p=p[~bad]
    X=np.stack(pts,1); cu=bpy.data.hair_curves.new('hair'); cu.add_curves([S]*len(p)); at=cu.attributes.get('position') or cu.attributes.new('position','FLOAT_VECTOR','POINT'); at.data.foreach_set('vector',X.astype(np.float32).ravel())
    ra=cu.attributes.get('radius') or cu.attributes.new('radius','FLOAT','POINT'); ra.data.foreach_set('value',np.tile(np.linspace(.00034,.00010,S),len(p)).astype(np.float32))
    o=bpy.data.objects.new('hair',cu); bpy.context.collection.objects.link(o); m=bpy.data.materials.new('hair'); t=m.node_tree or (setattr(m,'use_nodes',True) or m.node_tree); hb=[n for n in t.nodes if n.type=='BSDF_PRINCIPLED'][0]; hb.inputs['Base Color'].default_value=(*h['col'],1); hb.inputs['Roughness'].default_value=.55; hb.inputs['Specular IOR Level'].default_value=.25; cu.materials.append(m); return o

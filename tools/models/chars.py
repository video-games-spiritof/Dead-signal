R={'asian':.1,'caucasian':.8,'african':.1}
def mac(g,a,m,w,h,p=.4): return dict(gender=g,age=a,muscle=m,weight=w,proportions=p,height=h,cupsize=.4,firmness=.3,race=R)
GAUNT={'cheek/*cheek-volume-decr':1.,'cheek/*cheek-inner-decr':.8,'cheek/*cheek-bones-incr':.7,'head/head-fat-decr':.9,'eyes/*eye-bag-in':.8,'mouth/mouth-scale-horiz-incr':.5,'mouth/mouth-lowerlip-volume-decr':.8,'mouth/mouth-upperlip-volume-decr':.8,'mouth/mouth-upperlip-middle-up':.9,'mouth/mouth-upperlip-height-decr':.7,'hands/*hand-fingers-length-incr':.5,'hands/*hand-fingers-diameter-decr':.4}
FING=[(f'finger{i}-{j}*',[('x',0)]) for i in range(1,6) for j in (1,2,3)]
P_CREW=[('spine04',[('x',10),('y',-5)]),('spine02',[('x',9),('z',7)]),('neck01',[('x',6),('y',9)]),('head',[('y',11),('x',-13),('z',-9)]),('jaw',[('x',25)]),
 ('clavicle.L',[('y',12)]),
 ('upperarm01.L',[('y',42),('x',-34)]),('lowerarm01.L',[('x',-46),('z',12)]),('wrist.L',[('x',32)]),
 ('upperarm01.R',[('y',-30),('x',-12)]),('lowerarm01.R',[('x',-22)]),('wrist.R',[('x',18),('y',12)]),
 ('upperleg01.L',[('x',-17),('y',-2)]),('lowerleg01.L',[('x',20)]),('foot.L',[('x',-3)]),
 ('upperleg01.R',[('x',13),('y',5),('z',-16)]),('lowerleg01.R',[('x',14)]),('foot.R',[('x',4)])]
CHARS={'crew':dict(macro=mac(1,.68,.42,.22,.6),targets=GAUNT,pose=P_CREW)}
import numpy as np
from dress import fbm,ss,mix
def shirt_tear(slL,slR,hem,holes=(),openv=0.,hz=.0):
    def f(r,f1,f2,f3,jr,mouth,armw):
        e=f1*.035+f2*.03+f3*.008; ax=np.abs(r[:,0]); lim=np.where(r[:,0]>0,slL,slR)*1.0
        s=np.minimum(lim-ax+e, r[:,2]-(jr['upperleg01.L'][2]+hem)+e*1.5)
        for c,rad in holes:
            c=np.array(c(jr,mouth)); s=np.minimum(s,(np.linalg.norm((r-c)/rad,axis=1)-1+.55*f1+.35*f2)*min(rad))
        if openv:
            zt=jr['neck01'][2]-r[:,2]; w=openv*(1-zt/.22); s=np.where((r[:,1]<jr['neck01'][1])&(zt<.22),np.minimum(s,ax-np.maximum(w,0)+e*.3),s)
        return s
    return f
def pants_tear(ll,lr,holes=()):
    def f(r,f1,f2,f3,jr,mouth,armw):
        e=f1*.05+f2*.04+f3*.01; s=r[:,2]-np.where(r[:,0]>0,ll,lr)+e
        for c,rad in holes:
            c=np.array(c(jr,mouth)); s=np.minimum(s,(np.linalg.norm((r-c)/rad,axis=1)-1+.55*f1+.35*f2)*min(rad))
        return s
    return f
RIB=lambda j,m:(-.070,j['spine02'][1]-.115,j['spine02'][2]+.045)
CHEST=lambda j,m:(0,j['spine01'][1]-.10,j['neck01'][2]-.10)
def uniform(cl,r,f2,jr):
    ax=np.abs(r[:,0]); fr=r[:,1]<jr['spine01'][1]-.02
    cl=mix(cl,cl*.45,(np.abs(ax-.0)<.0035)*fr*1.)                       # button line
    z=jr['spine01'][2]
    pk=(np.abs(r[:,0]-.085)<.043)&(np.abs(r[:,2]-z+.02)<.045)&fr; ed=pk&~((np.abs(r[:,0]-.085)<.040)&(np.abs(r[:,2]-z+.02)<.042)); cl=mix(cl,cl*.4,ed*1.)
    return mix(cl,[.34,.12,.03],((np.abs(r[:,0]-.085)<.030)&(np.abs(r[:,2]-z-.012)<.008)&fr)*.75)
CHARS['crew'].update(skin=[.255,.255,.205],rot=.02,cheek=[-.034,.014,.004],boots=[.028,.022,.018],
 hair=dict(n=13000,bald=.16,len=.042,col=(.016,.012,.009),grav=.35),
 wounds=[dict(at=RIB,r=[.088,.10,.105],d=.024,ribs=1),dict(at=lambda j,m:(-.055,j['neck02'][1]-.01,j['neck02'][2]+.0),r=[.032,.045,.036],d=.012),dict(at=lambda j,m:j['lowerarm01.R']*.55+j['wrist.R']*.45+[0,-.03,0],r=[.05,.05,.045],d=.009),dict(at=lambda j,m:(-.045,m[1]+.035,m[2]+.115),r=[.022,.03,.018],d=.004)],
 clothes=[dict(name='pants',s=11,off=.010,loose=.16,col=[.040,.043,.050],keep=lambda r,a,z:(r[:,2]<z['hip']+.11)&(r[:,2]>z['ank']+.01)&(a<.3),pin=lambda r,z:r[:,2]>z['hip']+.075,tear=pants_tear(.11,.20,[(lambda j,m:j['lowerleg01.L']+[0,-.05,.0],[.05,.09,.055]),(lambda j,m:j['upperleg02.R']+[0,-.08,.0],[.03,.09,.06])]),blood=[(lambda j,m:j['lowerleg01.L']+[0,-.05,.02],[.10,.12,.12],.9)]),
  dict(name='shirt',s=4,off=.016,loose=.17,col=[.062,.088,.118],keep=lambda r,a,z:(r[:,2]>z['hip']-.03)&(r[:,2]<z['neck']+.05),pin=lambda r,z:r[:,2]>z['neck']+.02,paint=uniform,tear=shirt_tear(.36,.50,.02,[(RIB,[.105,.14,.125]),(lambda j,m:j['spine03']+[.06,-.1,-.05],[.02,.1,.05])],openv=.055),blood=[(RIB,[.15,.2,.13],1),(CHEST,[.10,.16,.15],1)])])

FAT={'stomach/stomach-pregnant-incr':.35,'stomach/stomach-tone-decr':.8,'cheek/*cheek-volume-decr':.3,'eyes/*eye-bag-in':.8,'mouth/mouth-upperlip-height-decr':.6,'mouth/mouth-angles-down':.8,'head/head-fat-incr':.3,'neck/neck-double-incr':.6}
P_BIG=[('spine04',[('x',7),('y',6)]),('spine02',[('x',6),('z',-8)]),('neck01',[('x',10),('y',-6)]),('head',[('y',-10),('x',-10),('z',8)]),('jaw',[('x',22)]),
 ('upperarm01.L',[('y',22),('x',-10)]),('lowerarm01.L',[('x',-30)]),('wrist.L',[('x',20)]),
 ('upperarm01.R',[('y',-20),('x',-20)]),('lowerarm01.R',[('x',-34)]),('wrist.R',[('x',22)]),
 ('upperleg01.L',[('x',9),('y',-4),('z',14)]),('lowerleg01.L',[('x',12)]),('upperleg01.R',[('x',-14),('y',2)]),('lowerleg01.R',[('x',16)])]
P_WOM=[('spine04',[('x',14),('y',4)]),('spine02',[('x',12),('z',-10)]),('neck01',[('x',2),('y',-12)]),('head',[('y',-14),('x',-32),('z',6)]),('jaw',[('x',27)]),
 ('upperarm01.L',[('y',34),('x',-58)]),('lowerarm01.L',[('x',-22),('z',8)]),('wrist.L',[('x',36)]),
 ('upperarm01.R',[('y',-34),('x',-44)]),('lowerarm01.R',[('x',-34),('z',-8)]),('wrist.R',[('x',40)]),
 ('upperleg01.L',[('x',14),('y',-3),('z',12)]),('lowerleg01.L',[('x',16)]),('upperleg01.R',[('x',-18),('y',6)]),('lowerleg01.R',[('x',18)])]
BELLY=lambda j,m:(.055,j['spine04'][1]-.21,j['spine04'][2]+.02)
SHO=lambda j,m:(.15,j['neck01'][1]-.02,j['neck01'][2]-.05)
def tank_tear(r,f1,f2,f3,jr,mouth,armw):
    ax=np.abs(r[:,0]); z=jr['neck01'][2]-r[:,2]; e=f1*.02+f2*.018+f3*.006
    s=np.minimum(.155+.12*ss(.10,.30,z)-ax+e, z-.055*(ax<.085)-.0+e*.3-.05*(ax<.07)*(r[:,1]<0)); s=np.where((ax>.2)&(z<.18),-1,s)
    s=np.minimum(s,r[:,2]-jr['upperleg01.L'][2]-.05+e*1.6)
    for c,rad in[(BELLY,[.09,.13,.085])]:
        s=np.minimum(s,(np.linalg.norm((r-np.array(c(jr,mouth)))/rad,axis=1)-1+.55*f1+.35*f2)*.08)
    return s
def grease(cl,r,f2,jr): return mix(cl,[.05,.04,.018],ss(-.2,.4,fbm(r,4,6,77))*.7)
CHARS['big']=dict(macro=mac(1,.62,.40,1.,.5),targets=FAT,pose=P_BIG,skin=[.235,.215,.165],rot=.10,handblood=.15,chin=2,boots=[.02,.018,.016],iris=[.5,.47,.35],
 wounds=[dict(at=BELLY,r=[.075,.10,.07],d=.022),dict(at=SHO,r=[.06,.07,.05],d=.014),dict(at=lambda j,m:(-.022,m[1]+.03,m[2]+.115),r=[.026,.035,.022],d=.0045)],
 clothes=[dict(name='pants',s=23,off=.012,loose=.16,col=[.075,.062,.040],keep=lambda r,a,z:(r[:,2]<z['hip']+.10)&(r[:,2]>z['ank']+.01)&(a<.3),pin=lambda r,z:r[:,2]>z['hip']+.065,tear=pants_tear(.17,.10,[(lambda j,m:j['lowerleg01.R']+[0,-.05,.02],[.05,.09,.07])])),
  dict(name='shirt',s=9,off=.010,loose=.09,col=[.21,.20,.165],paint=grease,keep=lambda r,a,z:(r[:,2]>z['hip']-.01)&(r[:,2]<z['neck']+.03),pin=lambda r,z:(r[:,2]>z['neck']-.05),tear=tank_tear,blood=[(BELLY,[.15,.2,.12],1),(CHEST,[.12,.2,.13],1)])])
LAPEL=lambda cl,r,f2,jr: mix(cl,cl*.4,((np.abs(np.abs(r[:,0])-.11)<.045)&(np.abs(np.abs(np.abs(r[:,0])-.11)-.042)<.003)&(np.abs(r[:,2]-jr['spine04'][2])<.06))*1.)
CHARS['woman']=dict(macro=mac(0,.60,.30,.18,.5),targets=GAUNT,pose=P_WOM,skin=[.27,.27,.225],rot=.05,cheek=[.030,.014,.004],boots=[.03,.02,.016],handblood=.25,chin=1.4,
 hair=dict(n=12000,bald=-.10,len=.17,part=.55,face=.062,side=.012,col=(.022,.012,.007),grav=.55),
 wounds=[dict(at=lambda j,m:(.05,j['neck02'][1]-.02,j['neck02'][2]-.01),r=[.036,.05,.045],d=.013),dict(at=lambda j,m:j['lowerleg01.R']+[0,-.04,-.10],r=[.05,.06,.08],d=.012),dict(at=lambda j,m:j['lowerarm01.L']*.6+j['wrist.L']*.4,r=[.05,.05,.05],d=.010)],
 clothes=[dict(name='pants',s=33,off=.012,loose=.18,col=[.060,.105,.095],keep=lambda r,a,z:(r[:,2]<z['hip']+.12)&(r[:,2]>z['ank']+.01)&(a<.3),pin=lambda r,z:r[:,2]>z['hip']+.085,tear=pants_tear(.13,.40)),
  dict(name='shirt',s=14,off=.014,loose=.16,col=[.080,.135,.120],paint=LAPEL,keep=lambda r,a,z:(r[:,2]>z['hip']-.06)&(r[:,2]<z['neck']+.03),pin=lambda r,z:r[:,2]>z['neck']+.0,tear=shirt_tear(.30,.36,-.03,[(lambda j,m:j['spine03']+[-.08,-.12,.02],[.03,.12,.05])],openv=.07),blood=[(CHEST,[.13,.2,.2],1),(lambda j,m:j['spine03']+[-.08,-.12,.02],[.08,.15,.09],1)])])

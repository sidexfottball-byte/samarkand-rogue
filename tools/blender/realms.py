"""Два яруса за Маридом. Сетка собирается для каждой позы заново.
Удар: до 0.4 замах, 0.4–0.65 след оружия, 0.65–1 возврат.
Съёмка и упаковка как в mobs.py. Все длины в точках до увеличения.
"""
from math import sin, cos, pi
import numpy as np
from body import (Mesh, v3, rgb, unit, rx, ry, rz, bend, INK, GOLD,
                  HEAD, HAIRS, TORSO, SASH, ARM_R, ARM_L, LEG_R, LEG_L)
from beasts import keys, ease, tone
from depths import line

GEAR, GLOW = 14, 15
IVORY, GLACIER, ICE, NAVY, INDIGO = map(rgb, ("fff1ce","96ccdf","69f6ff","193056","34537f"))
COPPER, EMBER, HOT, WINE, BLACK = map(rgb, ("bc6633","ff591c","fff15b","902238","312338"))
def V(x,f,h): return v3(x,-f,h)
def beat(anim,t,name):
    if anim != name: return 0.,0.,0.
    return ease(t/.4),ease((t-.4)/.25),ease((t-.68)/.32)
def spike(m,a,b,r,c,part=GEAR):
    line(m,[a,.55*a+.45*b,b],[r,r*.68,.12],c,part,n=7)
def bead(m,p,r,c,part=GEAR):
    m.ball(p,(r,r,r),c,part,n=6)
def strap(m,p,q,r,c,part=GEAR):
    line(m,[p,q],[r,r],c,part,cap=False,n=10)
def weapon(m,path,second=False):
    setattr(m,"tool2" if second else "tool",path)

# Ок-Барс. Сгиб передней лапы направлен назад, задней — вперёд.
# Пятна и космы расположены на поперечных сечениях тела и идут за позвоночником.
def irbis(anim,t,k,n):
    m=Mesh()
    a=2*pi*k/n if anim in ("walk","idle") else 0
    run=anim=="walk"
    w,s,b=beat(anim,t,"rake")
    reach=s*(1-b)
    raise_paw=w*(1-s)
    pounce=anim=="bound"
    leap=keys(t,(0,0),(.28,-1),(.48,1),(.69,1),(.8,-.4),(1,0)) if pounce else 0
    howl=sin(pi*t)**2 if anim=="howl" else 0
    pant=sin(pi*t)**.7 if anim=="spent" else 0
    turn=rz(.38*raise_paw-.28*reach)
    breath=.7*cos(2*a) if run else .64*sin(a)
    dz=breath+leap*6+4*raise_paw-3*reach-5*pant
    hip=V(0,-12,16+breath*.6+leap*3-3*pant)
    chest=turn@V(0,10+reach*4,17+dz+howl*5)
    def back(u):
        return hip*(1-u)+chest*u+V(0,0,1.8*sin(u*pi))
    q=np.linspace(0,pi*2,28,endpoint=False)
    P=[]; C=[]
    rings=[(-.3,.8),(-.23,5),(-.09,7.3),(.08,8),(.28,7.1),(.52,7.3),(.72,8.2),(.91,9.3),(1.05,8.4),(1.23,6),(1.31,1.4)]
    for i,(u,r) in enumerate(rings):
        P.append([back(u)+turn@V(r*cos(x),0,r*1.08*sin(x)) for x in q])
        C.append([IVORY if sin(x)<-.38 else (INDIGO if sin(x)>.8 else GLACIER) for x in q])
    m.grid(np.array(P),np.array(C),TORSO)
    for i,(u,r) in enumerate(rings[2:-2]):
        for d in (-1,1):
            for j in range(2):
                z=(.46 if j else -.03)+.14*sin(i*3+j)
                m.ball(back(u)+turn@V(d*r*(1-z*z)**.5,0,r*z),(1.0,1.35,.95),NAVY,TORSO,turn,n=5)
    # Длинный полосатый хвост с подвижной кистью.
    pts=[]
    for i in range(16):
        u=i/15
        pts.append(hip+V((sin(a-4*u)*7+15*(raise_paw-reach))*u,-3-28*u+12*u**3,1+16*u*u+sin(7*u-a)*u*5))
    line(m,pts,[2.8-.6*i/15 for i in range(16)],np.array([NAVY if i%3==1 else GLACIER for i in range(16)]),HAIRS)
    spike(m,pts[-2],pts[-1]+V(2,-3,6),3.7,ICE)
    for d in (-1,1):
        for front in (False,True):
            ph=a+(pi if d==1 else 0)+(pi*.80 if front else 0)
            leg=(ARM_L if d==1 else ARM_R) if front else (LEG_L if d==1 else LEG_R)
            base=(chest if front else hip)+turn@V(6.7*d,0,.4)
            pad=V(7.5*d, (14 if front else -11)+(7.2*cos(ph) if run else 2*d),2.5+(5*max(0,sin(ph)) if run else 0))
            if pounce:
                pad+=V(1.7*d,leap*(14 if front else -10),max(0,leap)*(10 if front else 7))
            if d==-1 and front:
                start=V(-20,11,34)
                strike=V(9,34,4)
                pad=(1-w*(1-b))*pad+w*(1-b)*(start*(1-s)+strike*s+V(-3,6,6)*sin(pi*s))
            elbow,pad=bend(base,pad,12,13,turn@V(.38*d,-1 if front else 1,.12))
            line(m,[base,base*.42+elbow*.58,elbow,pad],[5.3,4.7,3.8,2.9],GLACIER,leg)
            strap(m,elbow*.34+pad*.66,elbow*.2+pad*.8,3.55,GOLD)
            m.ball(pad,(4.1,5,2.8),IVORY,leg,n=9)
            for toe in [-1,0,1]:
                mark=pad+V(toe*2.35,3.0,.2)
                spike(m,mark,mark+V(.3*toe,3.4+reach*3,-1.7),1.25,ICE if front else NAVY)
            if d==-1 and front:
                weapon(m,[(base,3.8,INDIGO),(elbow,4,GLACIER),(pad,4.7,IVORY),(pad+V(0,7,-1.6),2.3,ICE)])
    neck=chest+turn@V(0,4.5,4+howl*3)
    head=neck+turn@V(0,5-3*howl,2+6*howl-3*pant)
    rot=turn@rx(-.66*howl+.17*pant-.1*leap)
    def h(x,y,z): return head+rot@V(x,y,z)
    m.ball(neck,(10.6,8.3,11.3),NAVY,HAIRS,turn,14)
    for i in range(18):
        u=2*pi*i/18
        root=neck+turn@V(8*cos(u),2,8*sin(u))
        end=neck+turn@V((14+i%3)*cos(u),-4+sin(i)*2,15*sin(u)+howl*3)
        spike(m,root,end,3.5,GLACIER if i%2 else IVORY,HAIRS)
    m.ball(head,(9.8,8.6,8.1),GLACIER,HEAD,rot,14)
    m.ball(h(0,6,-3.6),(6,3.9,3.1),NAVY,HEAD,rot,10)
    bottom=h(0,6,-5-4*howl-2*raise_paw)
    m.ball(bottom,(5.1,4,1.6),IVORY,HEAD,rot,n=8)
    for d in (-1,1):
        line(m,[h(d*6,-1,4),h(d*8,-2,7),h(d*9,-3,11)],[3.6,2.8,.4],NAVY,GEAR,flat=.38)
        m.ball(h(d*4.4,6.7,1.3),(3.1,1.65,2.0),NAVY,HEAD,rot,n=9)
        bead(m,h(d*4.2,8,1.3),1.42,ICE,GLOW)
        line(m,[h(d*1.2,8.2,2.8),h(d*5.2,7.3,4.2),h(d*9,3,4.7)],[1.5,1.8,.7],INDIGO,GEAR)
        m.ball(h(d*2.65,8,-1.9),(3.35,3.15,2.45),IVORY,HEAD,rot,10)
        line(m,[h(d*4.2,9,-2.4),h(d*4,10,-5.7),h(d*3.4,10.6,-9.6)],[1.35,1.05,.12],IVORY,GEAR)
        for i in range(3):
            spike(m,h(d*7,4,1-2*i),h(d*(11.8-i),1,-2-i*2),1.65,NAVY if i!=1 else IVORY)
        line(m,[h(d*3,3,6),h(d*7,0,9),h(d*9,-3,13),h(d*11,-10,17)],[2.5,2.4,1.7,.1],np.array([GOLD,INDIGO,GLACIER,ICE]),GEAR)
        spike(m,h(d*8,-2,11),h(d*9,1,16),1.4,ICE)
    m.ball(h(0,10.3,-.4),(2.45,1.5,1.45),NAVY,GEAR,rot,8)
    bead(m,h(0,7,5),2.5,GOLD)
    bead(m,h(0,8.4,5),1.6,ICE,GLOW)
    return m

# Шах пепла. Верхняя пара рук ведёт два клинка, нижняя бросает печать.
# В развороте ноги удерживают корпус, плащ и концы кушака отстают.
def shah(anim,t,k,n):
    m=Mesh()
    a=2*pi*k/n if anim in ("walk","idle") else 0.
    gait=anim=="walk"
    w,s,b=beat(anim,t,"sunder")
    l,h,j=beat(anim,t,"reap")
    cross=sin(pi*t)**2 if anim=="brand" else 0.
    tired=sin(pi*t)**.65 if anim=="kneel" else 0.
    ready=w*(1-s)
    down=s*(1-b)
    swing=(l-2*h)*(1-j)
    twist=1.28*swing+.09*sin(a)
    dz=abs(1.7*cos(a)) if gait else .58*sin(a)
    pel=V(0,4*down,21.5+dz-4*down-8*tired-2*l*(1-j))
    R=rx(-.12*ready+.57*down+.5*tired)@rz(twist)
    def p(x,y,z): return pel+R@V(x,y,z)
    iron=rgb("49405b"); cloth=rgb("69203c"); skin=rgb("67405a")
    for d in (-1,1):
        limb=LEG_R if d<0 else LEG_L
        leg=a+(pi if d==1 else 0)
        ankle=V(d*8, d*3.2+(7*cos(leg) if gait else 0),3+(5*max(0,sin(leg)) if gait else 0))
        hip=pel+V(d*4,0,0)
        knee,ankle=bend(hip,ankle,11,11,V(d*.67,1,.1))
        line(m,[hip,hip*.34+knee*.66,knee,knee*.4+ankle*.6,ankle],[5,6.2,5,3.8,3.4],iron,limb)
        line(m,[knee*.82+ankle*.18,ankle],[4.7,3.65],BLACK,limb)
        strap(m,knee*.8+ankle*.2,knee*.67+ankle*.33,5,GOLD)
        line(m,[ankle,ankle+V(0,5,-.4),ankle+V(.3*d,8.5,1.3)],[3.6,3,.6],COPPER,limb)
        for q in range(3):
            # Полы кафтана
            v=rz(-.58*twist+sin(a+q)*.12)
            line(m,[p(6*d,-1-q,1),p(d*9,-3-q*2,-5),pel+v@V(d*(12+q),-6-3*q,-14+q*3+sin(a+q))],[3.5,4,1],WINE if q!=1 else GOLD,SASH,flat=.38)
    line(m,[p(0,0,0),p(0,0,7),p(0,0,15),p(0,0,19)],[8,9,13,7.5],BLACK,TORSO,flat=.68,n=20)
    for i in range(4):
        r=9+i*1.1
        z=3.0+i*3.5
        line(m,[p(0,0,z),p(0,0,z+2.7)],[r,r-.6],iron if i%2 else INDIGO,TORSO,flat=.68,n=20,cap=False)
        line(m,[p(-r*.8,r*.4,z+.9),p(0,r*.7,z-1.6),p(r*.8,r*.4,z+.9)],[1,.85,1],GOLD,GEAR)
    for i in range(2):
        line(m,[p(0,0,i*1.7-1),p(0,0,i*1.7+.55)],[9.8,9.7],WINE,SASH,n=16,cap=False,flat=.8)
    bead(m,p(0,8,1),3.7,GOLD); bead(m,p(0,10,1),2,EMBER,GLOW)
    # Медная маска с тёмной щелью и гребнем из пяти языков.
    def face(x,f,z): return p(x,1.6+f,25+z)
    m.ball(face(0,0,0),(7.6,7.5,8),BLACK,HEAD,R,n=15)
    for d in (-1,1):
        line(m,[face(d*6,2,2),face(d*6,5,-3),face(d*3,6,-8)],[2.5,2.1,.5],COPPER,GEAR)
        line(m,[face(d*1,7,.4),face(d*4,6.7,1.6)],[1,1.3],HOT,GLOW)
        line(m,[face(0,8,3),face(d*6,6,4.6),face(d*10,3,7)],[1.8,2,.1],GOLD,GEAR)
        for r in (0,1,2):
            line(m,[face(d*(1+r*1.25),7-r*.48,-2),face(d*(1+r*1.2),7-r*.48,-6+r)],[.48,.5],GOLD,GEAR)
        line(m,[face(d*6,-1,3),face(d*11,-2,7),face(d*13,-4,13)],[2.6,2.3,.12],np.array([COPPER,GOLD,HOT]),GEAR)
    for z,col in ((5,WINE),(7,cloth),(8.6,WINE),(10,GOLD)):
        line(m,[face(0,-.8,z),face(0,-.8,z+1.7)],[8.6-(z-5)*.4,8-(z-5)*.4],col,HEAD,cap=False,n=18)
    for d in range(-2,3):
        q=d*1.55
        line(m,[face(q,0,10),face(1.35*q,-1,14),face(2*q+sin(a+d)*1.6,-2,20-abs(d)*3+sin(2*a+d))],
             [2.4,1.65,.12],np.array([COPPER,EMBER,HOT]),GLOW)
    bead(m,face(0,7.3,6.4),2.6,GOLD)
    bead(m,face(0,9,6.4),1.6,EMBER,GLOW)
    for d in (-1,1):
        # Верхние руки. Оттягивает рукояти за спину, наносит удар и вытягивает мечи.
        part=ARM_L if d==1 else ARM_R
        sh=p(11*d,0,16)
        hand=p(d*(19-7*down+4*abs(swing)),6+12*down+8*abs(swing),20+12*ready-17*down+sin(a+d))
        elbow,hand=bend(sh,hand,11.8,12.5,R@V(d,-.45,-1))
        line(m,[sh,elbow,elbow*.55+hand*.45,hand],[4.8,3.6,4.5,3.15],skin,part)
        strap(m,elbow*.74+hand*.26,elbow*.28+hand*.72,4.4,COPPER)
        strap(m,elbow*.31+hand*.69,elbow*.20+hand*.8,4.6,GOLD)
        m.ball(sh,(6.5,6.3,5.6),COPPER,GEAR,R,n=10)
        spike(m,sh+R@V(0,0,3.6),sh+R@V(4*d,0,9),2.1,GOLD)
        bead(m,sh+R@V(0,5.3,.3),2.3,HOT,GLOW)
        bead(m,hand,3.7,BLACK,part)
        # Изогнутое лезвие имеет отдельную заточенную кромку.
        ang=.32 - 1.05*ready + .70*down + (1.13-.19*d)*l*(1-j)
        blade=R@unit(V(d*(.42+.32*abs(swing)),sin(ang),cos(ang)))
        normal=R@V(0,cos(ang),-sin(ang))
        u=hand+blade*6
        strap(m,hand-blade*5,u,1.3,GOLD)
        line(m,[u-normal*4,u,u+normal*4],[.65,2.0,.65],GOLD,GEAR)
        path=[u+blade*z+normal*y for z,y in ((0,0),(6,0),(14,1.4),(20,4.6),(23,9))]
        line(m,path,[1.6,2.4,4.0,2.6,.15],np.array([COPPER,EMBER,EMBER,GOLD,HOT]),GEAR,side=normal,flat=.34)
        line(m,[q+normal*z for q,z in zip(path,[1.5,2.4,3.8,2.4,0])],[.55,.8,1.1,1,.2],HOT,GLOW)
        weapon(m,[(sh,4,skin),(elbow,4,COPPER),(hand,3.5,GOLD),(u,2,EMBER),(path[2],4,EMBER),(path[-1],1.6,HOT)],d>0)
        # Нижняя пара: создаёт солнце между ладонями.
        sh2=p(9*d,-.5,8)
        palm=p(d*(16-11*cross),10+6*cross,1+12*cross+1.6*sin(a+d))
        el,palm=bend(sh2,palm,10,11,R@V(d,-1,-1))
        line(m,[sh2,el,palm],[3.6,3.15,2.9],skin,part)
        strap(m,.3*el+.7*palm,.16*el+.84*palm,3.7,GOLD)
        bead(m,palm,3.2,COPPER)
        for finger in (-1,0,1):
            spike(m,palm+V(finger*1.3,1,0),palm+V(finger*2,4,3.4),1.1,GOLD)
    if cross>.04:
        bead(m,p(0,16,15),7*cross,EMBER,GLOW)
        bead(m,p(0,21,15),4.3*cross,HOT,GLOW)
    return m

# Серпокрыл. Крыло складывается в локте, перья раскрываются веером.
def tern(anim,t,k,n):
    m=Mesh()
    a=2*pi*k/n
    w,s,b=beat(anim,t,"fan")
    diving=anim=="dive"
    flap=.76*sin(a) if anim=="fly" else .19*sin(a)
    up=flap*(1-w)+w*(1-s)*1.12-.69*s*(1-b)
    z=31+sin(a)*2+up*5-9*s*(1-b)
    R=rx(.9 if diving else .28+.3*s*(1-b))
    def p(x,y,h): return V(0,0,z)+R@V(x,y,h)
    m.ball(p(0,0,0),(5,5,8),NAVY,TORSO,R,10)
    m.ball(p(0,3,-1),(4,3.8,6),IVORY,TORSO,R,8)
    line(m,[p(0,1,3),p(0,4,8),p(0,8,11)],[3.3,2.4,2.8],GLACIER,HEAD)
    m.ball(p(0,8,11),(4,5,4.2),IVORY,HEAD,R,n=9)
    spike(m,p(0,11,10),p(0,22,8),2.3,GOLD)
    for d in (-1,1):
        m.ball(p(d*3.1,10,11.8),(1.6,2.5,1.3),NAVY,HEAD,R,7)
        bead(m,p(d*3.9,10.6,12),.86,ICE,GLOW)
        line(m,[p(d*1.1,8,14),p(d*3,3,17),p(d*3.3,-4,18)],[1.6,1.25,.1],rgb("eb5563"),SASH)
        line(m,[p(d*2,0,-6),p(d*2.6,-7,-9),p(d*2.8,-13,-9)],[1.2,.75,.48],GOLD,LEG_L)
        spike(m,p(d*2,-2,-4),p(d*5,-17,-14),3,GLACIER)
        part=ARM_L if d>0 else ARM_R
        sh=p(4*d,0,3)
        elbow=p(12*d,-1,6+7*up)
        fold=.45 if diving else 1-.22*abs(up)
        wrist=p(d*(12+10*fold),4+s*(1-b)*8,6+up*15)
        line(m,[sh,elbow,wrist],[3,4,2],INDIGO,part)
        tips=[]
        for i in range(9):
            u=i/8
            start=sh*u+wrist*(1-u)
            tip=p(d*(7+(32-26*u)*fold),-5-8*u+(15-8*u)*s*(1-b),2-9*u+(26-14*u)*up)
            tips.append(tip)
            line(m,[start,start*.6+tip*.4,tip],[1.6,3,.2],np.array([NAVY,GLACIER if i%2 else IVORY,ICE]),part,n=7,side=V(0,1,0),flat=.38)
        line(m,[sh,elbow,wrist,tips[0]],[1.8,2,1.6,.1],GOLD,GEAR)
        weapon(m,[(sh,2.6,NAVY),(elbow,4,GLACIER),(wrist,3.6,ICE),(tips[0],1.3,IVORY)],d>0)
    return m

# Игольник. Длинные полые иглы встают дыбом перед выстрелом.
def quill(anim,t,k,n):
    m=Mesh()
    a=k*2*pi/n
    load=keys(t,(0,0),(.4,1),(.62,-.3),(1,0)) if anim=="salvo" else 0
    z=9+.5*sin(a*2)-2*load
    def p(x,y,h):return V(x,y,z+h)
    m.ball(p(0,-2,0),(10,13,9),INDIGO,TORSO,n=13)
    for i in range(5):
        for j in range(7):
            angle=(j-3)*.51
            base=p(8*sin(angle),7-4.1*i,7.3*cos(angle))
            high=cos(angle)*(.55+.49*load)
            end=base+V(7*sin(angle),-(10+i*1.9)*(1-.68*load),high*(17+i%2*4))
            line(m,[base,base*.67+end*.33,end*.8+base*.2,end],[2.25,2.6,1.26,.15],
                 np.array([NAVY,NAVY if j%2 else INDIGO,GLACIER,ICE]),HAIRS,n=6)
    m.ball(p(0,10,0),(7,6,6),rgb("b48367"),HEAD,n=10)
    m.ball(p(0,14,-1.7),(4.5,5,3),IVORY,HEAD,n=8)
    bead(m,p(0,18.3,-1.4),1.85,INK)
    for d in (-1,1):
        bead(m,p(d*5.7,9,4),2.4,COPPER)
        bead(m,p(d*3.5,14,1.35),1.8,NAVY)
        bead(m,p(d*3.4,15,1.3),1.0,ICE,GLOW)
        spike(m,p(d*2.4,15,-3),p(d*4.3,17,0),.9,IVORY)
        for side in (-1,1):
            ph=a+(pi if side*d>0 else 0)
            stride=3*cos(ph) if anim=="walk" else 0.
            foot=V(d*6,side*7+stride,1.8+(max(0,sin(ph))*3 if anim=="walk" else 0))
            line(m,[p(d*6,side*7,-2),foot],[2.9,1.8],NAVY,LEG_R)
            m.ball(foot,(2.3,3.4,1.75),COPPER,LEG_R,n=6)
    if anim=="salvo":
        weapon(m,[(p(0,2,6),3,INDIGO),(p(0,3,9+load*8),4.4,GLACIER),(p(0,7+14*(1-load),10+load*11),2,ICE)])
    return m

# Пепельный ловчий. Локоть ведёт рукоять, груз отстаёт при замахе.
def gaoler(anim,t,k,n):
    m=Mesh()
    a=2*pi*k/n if anim!="whip" else 0.
    w,s,b=beat(anim,t,"whip")
    draw=w*(1-s); throw=s*(1-b)
    z=16+.8*abs(sin(a))-3*throw
    R=rx(.17+.46*throw-.35*draw)@rz(.56*draw-.26*throw)
    def p(x,y,h): return V(0,0,z)+R@V(x,y,h)
    for d in (-1,1):
        phase=a+(pi if d==1 else 0)
        x=6 if anim=="walk" else 1.6
        foot=V(d*4.5,x*cos(phase)+d*3,2.1+(4*max(0,sin(phase)) if anim=="walk" else 0))
        root=V(d*3.6,0,z)
        knee,foot=bend(root,foot,8.5,8,V(.3*d,1,0))
        line(m,[root,knee,foot],[4.2,2.8,2],BLACK,LEG_L if d>0 else LEG_R)
        strap(m,.6*knee+.4*foot,.46*knee+.54*foot,2.8,GOLD)
        line(m,[foot,foot+V(0,4,0)],[2.4,1.8],COPPER,LEG_L)
    line(m,[p(0,0,-2),p(0,0,6),p(0,0,12)],[6,5.6,8],WINE,TORSO,flat=.78)
    strap(m,p(0,0,1),p(0,0,3),6.8,BLACK)
    bead(m,p(0,6,2),1.8,GOLD)
    m.ball(p(0,0,17),(6.1,5.4,6.7),BLACK,HEAD,R,11)
    m.ball(p(0,0,20.2),(6.6,6,4.8),WINE,HEAD,R,10)
    strap(m,p(0,0,19),p(0,0,20),6.45,COPPER)
    line(m,[p(-3,-4,19),p(-6,-9,16),p(-9+sin(a)*3,-13,10+draw*5),p(-12,-19,7+draw*6)],[2,2.3,1.9,.13],WINE,SASH)
    for d in (-1,1):
        bead(m,p(d*2.4,5.1,17.4),.96,HOT,GLOW)
        spike(m,p(d*4,4,16),p(d,6,11),2.2,GOLD)
        sh=p(d*6,0,10)
        hand=p(-10,6+8*throw-11*draw,8+14*draw+4*throw) if d<0 else p(10,6-8*throw,5+2*cos(a))
        el,hand=bend(sh,hand,8,8,R@V(d,-.5,-1))
        line(m,[sh,el,hand],[3.2,2.7,2],BLACK,ARM_L if d>0 else ARM_R)
        strap(m,el*.6+hand*.4,el*.21+hand*.79,2.9,GOLD)
        bead(m,sh,3.9,COPPER)
        if d<0:
            end=hand+V(7*throw,-8+draw*5+throw*44,6*sin(a)*.3-7+21*draw-2*throw)
            pts=[hand*(1-u)+end*u+V(-sin(pi*u)*3,0,-sin(pi*u)*(2+3*draw)) for u in np.linspace(0,1,12)]
            line(m,pts,[.76]*12,np.array([GOLD if i%2 else BLACK for i in range(12)]),GEAR,n=5)
            bead(m,end,3.2,INK)
            for i in range(6):
                spike(m,end,end+V(5*cos(i*pi/3),0,5*sin(i*pi/3)),1.6,EMBER)
            weapon(m,[(el,2.8,COPPER),(hand,2,GOLD),(pts[6],1.7,GOLD),(end,4.2,EMBER)])
    return m

# Жерловик: земноводное с раскалённым горлом и тяжёлым языком.
def cinder(anim,t,k,n):
    m=Mesh()
    a=2*pi*k/n
    w,s,b=beat(anim,t,"lash")
    puff=w*(1-s)
    tongue=s*(1-b)
    hop=abs(sin(a)) if anim=="walk" else 0
    z=10+hop*5+.6*sin(a)-3*puff
    def p(x,y,h):return V(x,y+3*tongue,z+h)
    m.ball(p(0,-3,1),(11,12,8),BLACK,TORSO,n=11)
    for i in range(3):
        for d in (-1,1):
            bead(m,p(d*(5-i*.5),-i*4,7.6-i),2.1,EMBER,GLOW)
    m.ball(p(0,5,0),(12,8,6+2*puff),COPPER,HEAD,n=13)
    m.ball(p(0,9,-2),(10,5,2+1.4*tongue),INK,HEAD,n=9)
    m.ball(p(0,8,-4.5),(7+3*puff,5.4+3*puff,4.1+3*puff),EMBER,GLOW,n=11)
    for d in (-1,1):
        eye=p(7*d,7,5)
        bead(m,eye,4,BLACK,HEAD)
        bead(m,eye+V(d*.5,2.6,1),2.5,HOT,GLOW)
        line(m,[eye+V(d*.6,5,0),eye+V(d*.6,5,2.3)],[.7,.45],INK,GEAR)
        spike(m,eye+V(0,0,2),p(d*11,2,14),2.9,COPPER)
        hip=p(d*8,-6,0)
        knee=p(d*14,-2,1)
        foot=V(15*d,-10-5*hop,1.5+hop*2)
        line(m,[hip,knee,foot],[5.3,4.4,1.6],WINE,LEG_R)
        pad=V(13*d,10+3*hop,1.7+hop*4)
        line(m,[p(d*9,3,-1),p(d*13,1,-3),pad],[2.6,2.4,1.4],BLACK,ARM_R)
        for i in (-1,0,1):
            line(m,[pad,pad+V(i*2,3,-.6)],[.8,.6],GOLD,GEAR,n=5)
        for i in range(3):
            spike(m,p(d*(3+2*i),13-i,.3),p(d*(3+2*i),14-i,-2.5),.8,IVORY)
    if anim=="lash":
        base=p(0,11,-1.8)
        end=base+V(0,1+31*tongue,14*puff-2*tongue)
        mid=(base+end)*.5+V(0,0,6*4*tongue*(1-tongue))
        if tongue>.05:
            line(m,[base,mid,end],[1.7,1.3,2.3],EMBER,GLOW)
            bead(m,end,3.6,HOT,GLOW)
        weapon(m,[(base,2.2,WINE),(mid,2,EMBER),(end,3.9,HOT)])
    return m

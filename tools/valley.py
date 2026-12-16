"""Generate the low-poly landscape and terrace details. No external assets."""
from math import cos, sin, tau
import random
from mesh import Mesh

rng = random.Random(43)
skyline = Mesh()
court = Mesh()
red, ink, gold, ivory = 'c54028', '193747', 'ffb438', 'ffe3ae'


def post(mesh, x, z, bottom, top, r0, r1, color, sides=8):
    mesh.loft([[(x+r*cos(tau*i/sides), y, z+r*sin(tau*i/sides))
                for i in range(sides)] for y, r in [(bottom, r0), (top, r1)]], color)


def box(mesh, x, y, z, width, height, depth, color):
    mesh.loft([[(x+dx*width/2, yy, z+dz*depth/2)
                for dx, dz in ((1,1), (1,-1), (-1,-1), (-1,1))]
               for yy in (y-height/2, y+height/2)], color)


def crown(x, y, z, r, h, color, n=7):
    angles = [tau*i/n for i in range(n)]
    skyline.loft([[(x+r*s*cos(a+phase), y+h*(e+rng.uniform(-.12,.12)), z+r*s*sin(a+phase))
                   for a in angles] for s,e,phase in ((.52,-.9,0),(1,-.15,.2),(.76,.6,0),(.28,1,.1))], color)


def peak(x, z, radius, height, tint):
    base = [(cos(i*tau/15), sin(i*tau/15), rng.uniform(.72,1.15)) for i in range(15)]
    rings = []
    for t, w in [(-.22,1.35), (.22,.84), (.51,.44), (.68,.31), (1,.035)]:
        rings.append([(x+a*radius*w*s, height*(t+rng.uniform(-.025,.025)*
                       (4 if t==.68 else 1)), z+b*radius*w*s) for a,b,s in base])
    skyline.loft(rings, lambda j,i: 'fff6ed' if j==3 or j==-1 else tint)


def tree(x, z, h, maple):
    trunk = '64403c'
    post(skyline,x,z,-2,h*.85,.053*h,.026*h,trunk,7)
    if maple:
        shades = rng.choice([('b4372c','ea5024','ff7f2e'),('dc6375','ff9c98','ffd4b9')])
        for a,b,c in [(-.23,.61,.03),(.22,.7,-.05),(0,.75,.14),(-.035,.96,-.065)]:
            if a:
                skyline.loft([[(x+h*(u+r*cos(i*tau/6)),h*v,z+h*(w+r*sin(i*tau/6))) for i in range(6)]
                              for u,v,w,r in [(0,.25,0,.048),(a,b,c,.023)]],trunk)
            crown(x+a*h,b*h,z+c*h,.285*h,.18*h,shades[0 if b<.68 else 1])
            crown(x+a*h,(b+.083)*h,z+c*h,.236*h,.13*h,shades[2])
    else:
        for j,color in enumerate(('174650','21605f','358575')):
            post(skyline,x,z,(.15+j*.235)*h,(.61+j*.235)*h,
                 (.235-j*.034)*h,.012*h,color,7)


def landscape():
    # A lake, then overlapping foothills with open sight lines to the snowy peaks.
    box(skyline,0,-1.62,0,200,.2,200,'459fb0')
    for _ in range(155):
        x,z = rng.uniform(-42,42),rng.uniform(-42,42)
        box(skyline,x,-1.513,z,rng.uniform(.25,3),.006,.08,'a5dddd')
    for i in range(20):
        a = i*tau/20
        peak(64*sin(a),-64*cos(a),rng.uniform(16,26),
             16 if i==0 else rng.uniform(10,24),rng.choice(['8296b5','869bbc','9aacc3']))
        crown(41*cos(a),rng.uniform(14,19),41*sin(a),rng.uniform(3.5,6),.85,'fffcf0')
    for i in range(25):
        a = (i+.35)*tau/25
        crown(40*sin(a),-2,40*cos(a),rng.uniform(7,13),rng.uniform(3,6),'598598')
        crown(31*sin(a),-1.6,31*cos(a),rng.uniform(5,9),rng.uniform(1.7,3.8),'42767b')
    for side in range(4):
        for i in range(15):
            x = (i-7)*1.7
            z = rng.uniform(12.8,16.3)
            x,z = [(x,z),(-z,x),(x,-z),(z,x)][side]
            if abs(x)<4 or abs(z)<4:
                continue
            tree(x,z,rng.uniform(3.2,7.5),i in (3,4,10,11))
        for i in range(20):
            x,z = (i-9.5),11.2
            x,z = [(x,z),(-z,x),(x,-z),(z,x)][side]
            crown(x, -1.7 if min(abs(x),abs(z))<3 else -.95, z,1.35,rng.uniform(.85,1.5),'536775',5)
            if abs(x)>3 and abs(z)>3:
                crown(x,.18,z,1,rng.uniform(.4,1),rng.choice(['427956','78a54e','b8b94f']),5)


def arch():
    # Torii. Each major member has a matching solid shape in Level.
    for x in (-1.6,1.6):
        post(court,x,-7,0,3.8,.18,.18,red,16)
        for y,h,r,col in [(0,.16,.245,ink),(.16,.55,.192,ink),(.71,.055,.195,gold),
                          (3.27,.06,.19,gold),(3.48,.13,.23,ink)]:
            post(court,x,-7,y,y+h,r,r,col,16)
    box(court,0,2.88,-7,4.5,.20,.21,red)
    box(court,0,3.63,-7,5.1,.22,.38,red)
    box(court,0,3.78,-7,5.35,.10,.46,gold)
    box(court,0,3.92,-7,5.55,.20,.55,ink)
    box(court,0,3.255,-7,.42,.55,.22,gold)
    box(court,0,3.255,-7,.35,.48,.235,ink)
    for dz in [-.12,.12]:
        court.face([(0,3.43,-7+dz),(.115,3.255,-7+dz),(0,3.08,-7+dz),(-.115,3.255,-7+dz)],
                   gold,(0,0,dz))
    # Brass finials and lanterns suspended from the outer ends of the lintel.
    for sign in (-1,1):
        x = sign*2.08
        post(court,x,-7,2.57,2.8,.014,.014,ink)
        for y,r,tint,h in [(2.48,.19,ink,.09),(2.12,.175,'ff962c',.36),(2.06,.14,ink,.06)]:
            post(court,x,-7,y,y+h,r,r,tint,10)
        for y in (2.18,2.37,2.42):
            post(court,x,-7,y,y+.017,.178,.178,ivory,10)


def chest(x, z, size, trim):
    # Four wood panels with brass studs, an inset diamond and reinforced corners.
    for sign in (-1,1):
        for facing in (0,1):
            def face_point(u,v,offset):
                a = u*size
                b = sign*(.5*size+offset)
                return (x+a,v*size,z+b) if facing else (x+b,v*size,z+a)
            for y in (.075,.925):
                box(court,*face_point(0,y,.003),size if facing else .012,
                    .11*size,.012 if facing else size,trim)
            for u in (-.41,.41):
                box(court,*face_point(u,.5,.005),.09*size if facing else .014,
                    .75*size,.014 if facing else .09*size,trim)
                for v in (.075,.925):
                    box(court,*face_point(u,v,.013),.045,.045,.045,gold)
            for w,col,d in [(.27,trim,.005),(.19,gold,.009),(.14,ink,.012),(.073,ivory,.015)]:
                court.face([face_point(u,v+.5,d) for u,v in [(0,w),(w,0),(0,-w),(-w,0)]],
                           col,(0,0,sign) if facing else (sign,0,0))
        box(court,x+sign*.41*size,size+.003,z,.09*size,.008,size,trim)


def terrace():
    chest(-2.2,-3.8,1,'632c27')
    chest(1.8,-2.7,.7,'143347')
    for y,h,col in [(0,.23,ink),(.23,.05,gold),(.46,.13,ivory),(1.6,.38,ivory),
                    (2.4,.05,gold),(2.45,.42,'ffbe49'),(2.87,.13,ink)]:
        post(court,3.4,-5.8,y,y+h,.405,.405,col,16)
    # Bronze inlay marks the original standing position. No raised geometry.
    for r,w,color in [(1.13,.027,ink),(1.05,.012,ink),(.32,.02,gold)]:
        for i in range(64):
            court.face([(a*sin(t*tau/64),.004,a*cos(t*tau/64)) for a,t in
                       [(r,i),(r,i+1),(r+w,i+1),(r+w,i)]],color,(0,1,0))
    for j in range(8):
        a = j*tau/8
        tip = .99 if j%2==0 else .63
        for sign in (-1,1):
            court.face([(u*cos(a)+v*sin(a),.006,u*sin(a)-v*cos(a))
                        for u,v in [(0,tip),(sign*.12,.3),(0,.1)]],
                       'b6462b' if j==0 else (ink if sign>0 else '458483'),(0,1,0))
    box(court,0,-.8,0,20,1.58,20,'3d5158')


if __name__ == '__main__':
    landscape()
    skyline.save('valley')
    arch()
    terrace()
    court.save('terrace')

"""Rebuild two independent hand meshes with their origins at the wrist."""
from math import cos, sin, tau
from mesh import Mesh


def hand(side):
    mesh = Mesh()

    # Measurements below in mm. Right thumb lies on the -X side with palm down.
    def point(x, y, depth):
        return side*x/1000, y/1000, -depth/1000

    def oval(x, y, depth, width, height, angle=0, count=10):
        ring = []
        for i in range(count):
            u = width*cos(tau*i/count)
            ring.append(point(x+u*cos(angle), y+height*sin(tau*i/count), depth-u*sin(angle)))
        return ring

    skin = 'd79f88'
    # Taper from the wrist into the thenar eminence and curved knuckle line.
    profile = [(-1, 0), (-.94, .64), (-.67, .92), (-.23, 1), (.24, .97), (.68, .80),
               (.95, .53), (1, -.06), (.88, -.67), (.48, -.92), (0, -.77), (-.6, -1), (-.93, -.65)]
    palm = []
    for z, x, w, h, bulge in [(-6, 0, 29, 15, 0), (12, -1, 31, 16, 0), (39, -3, 42, 18, 0),
                             (64, 0, 42, 16, 1), (86, 0, 44, 14, 6), (97, 0, 42, 11, 10),
                             (101, 0, 40, 8, 10)]:
        palm.append([point(x+w*u, h*v, z-bulge*(u+.17)**2) for u, v in profile])
    mesh.loft(palm, skin)

    # Proximal, middle and distal phalanges. Rounded tip and recessed nail border.
    def finger(rows, angle=0):
        rings = [oval(*r, angle) for r in rows]
        mesh.loft(rings, lambda j, i: 'd2947b' if j in (2, 5) else skin)
        nail = []
        for j, f in ((-4, .44), (-3, .56), (-2, .38)):
            x, y, z, w, h = rows[j]
            nail.append([point(x+w*t*cos(angle), y+h*(1-.32*abs(t))+.37, z-w*t*sin(angle))
                         for t in (-f, 0, f)])
        for a, b in zip(nail, nail[1:]):
            for i in range(2):
                mesh.face([a[i], a[i+1], b[i+1], b[i]], 'ffddc6', (0, 1, 0))

    for x, base, length, width, spread, bend in [
            (-31, 94, 82, 10.6, -7, 9), (-10, 98, 89, 10.8, -1, 14),
            (11, 94, 82, 10.1, 5, 18), (30, 85, 69, 8.6, 10, 21)]:
        rows = []
        for t, scale in [(-.08, 1.09), (.13, 1.01), (.42, .90), (.49, .96), (.55, .88),
                         (.74, .79), (.80, .83), (.92, .74), (.98, .51), (1, .24)]:
            rows.append((x+spread*t, 1-bend*t*t, base+t*length, width*scale, width*scale*.94))
        finger(rows)
    finger([(-21,-3,26,15,12), (-34,-5,44,19,15), (-43,-6,57,16,14),
            (-51,-6,68,13,12), (-59,-6,78,12,11), (-65,-6,85,11,10),
            (-69,-6,91,11,10), (-75,-5,99,10,9), (-78,-5,104,7,7),
            (-80,-5,106,3,3)], -.67)

    # A two-tone hiking cuff, with a woven stripe and small contrasting tab.
    cuff = [(-21,32,20), (-18,34,21), (-14,34,21), (-12,34,21), (-3,33,20), (1,31,18)]
    mesh.loft([oval(0,0,z,w,h,0,16) for z,w,h in cuff],
              lambda j, i: ['183346','275769','f6b44d','255267','183346'][j])
    mesh.loft([oval(0,19,z,9,3,0,8) for z in (-16,-5)], 'de6037')
    mesh.save('hand_right' if side == 1 else 'hand_left')


if __name__ == '__main__':
    hand(1)
    hand(-1)

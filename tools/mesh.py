"""Small offline glTF writer for the original flat-shaded meshes. Units: metres."""
import json
import struct
from math import sqrt
from pathlib import Path

MODELS = Path(__file__).resolve().parents[1] / "project_files/assets/models"


def sub(a, b):
    return tuple(x-y for x, y in zip(a, b))


def cross(a, b):
    x, y, z = a
    u, v, w = b
    return (y*w-z*v, z*u-x*w, x*v-y*u)


def dot(a, b):
    return sum(x*y for x, y in zip(a, b))


def center(points):
    return tuple(sum(values)/len(values) for values in zip(*points))


def linear(rgb):
    return tuple(((int(rgb[i:i+2], 16)/255 + .055)/1.055)**2.4 for i in (0, 2, 4))


class Mesh:
    def __init__(self):
        self.positions, self.normals, self.colors = [], [], []

    def face(self, points, color, outward):
        """Triangle fan. Fix winding before export, including on the left hand."""
        a = points[0]
        for b, c in zip(points[1:], points[2:]):
            n = cross(sub(b, a), sub(c, a))
            size = sqrt(dot(n, n))
            if size < 1e-12:
                continue
            if dot(n, outward) < 0:
                b, c = c, b
                size *= -1
            self.positions.extend((a, b, c))
            self.normals.extend([tuple(v/size for v in n)]*3)
            self.colors.extend([linear(color)]*3)

    def loft(self, rings, color, caps=True):
        """Connect matching cross sections around a possibly curved axis."""
        for j, (first, last) in enumerate(zip(rings, rings[1:])):
            mid = center(first + last)
            for i in range(len(first)):
                quad = [first[i-1], first[i], last[i], last[i-1]]
                tint = color(j, i) if callable(color) else color
                self.face(quad, tint, sub(center(quad), mid))
        if caps:
            for a, b in ((0, 1), (-1, -2)):
                self.face(rings[a], color(a, 0) if callable(color) else color,
                          sub(center(rings[a]), center(rings[b])))

    def save(self, name):
        data = bytearray()
        views, accessors = [], []
        for values in (self.positions, self.normals, self.colors):
            views.append(dict(buffer=0, byteOffset=len(data), byteLength=len(values)*12))
            for v in values:
                data.extend(struct.pack('<3f', *v))
            accessors.append(dict(bufferView=len(views)-1, componentType=5126,
                                  count=len(values), type="VEC3"))
        accessors[0].update(min=list(map(min, zip(*self.positions))),
                            max=list(map(max, zip(*self.positions))))
        primitive = dict(attributes=dict(POSITION=0, NORMAL=1, COLOR_0=2), material=0)
        material = dict(name=name, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.89))
        gltf = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])],
                    nodes=[dict(name=name, mesh=0)], meshes=[dict(primitives=[primitive])],
                    materials=[material], buffers=[dict(byteLength=len(data))],
                    bufferViews=views, accessors=accessors)
        header = json.dumps(gltf, separators=(',', ':')).encode()
        header += b' '*(-len(header) % 4)
        buf = struct.pack('<4sII', b'glTF', 2, 28+len(header)+len(data))
        buf += struct.pack('<I4s', len(header), b'JSON') + header
        buf += struct.pack('<I4s', len(data), b'BIN\0') + data
        (MODELS / (name+'.glb')).write_bytes(buf)
        print(name, len(self.positions)//3, "triangles", accessors[0]['min'], accessors[0]['max'])

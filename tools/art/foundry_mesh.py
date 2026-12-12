"""Blender 4.5 mesh workshop for Rustgrave. Author in right/up/front pixels.

All parts sharing a pivot are a single mesh. The exporter keeps only material
slot names and geometry. Godot binds the room's shared PBR surfaces on load.
"""
from math import cos, sin, tau, pi
from pathlib import Path

import bpy
from mathutils import Vector as V, Matrix

OUT = Path(__file__).resolve().parents[2] / "assets/models"
UNIT = .02
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
O = V((0, 0, 0))


def blender(p):
    return V((p[0], -p[2], p[1])) * UNIT


def ellipse(r, angle):
    return V((cos(angle) * r, sin(angle) * r, 0))


def orient(axis):
    z = V(axis).normalized()
    x = (Y if abs(z.y) < .96 else -Z).cross(z).normalized()
    return x, z.cross(x), z


class Part:
    def __init__(self, name, pivot=O, parent=None):
        self.name = name
        self.parent = parent
        self.pivot = V(pivot)
        self.verts = []
        self.faces = []
        self.mats = {}
        self.slots = []
        self.smooth = []

    def points(self, pts):
        start = len(self.verts)
        self.verts.extend(pts)
        return list(range(start, len(self.verts)))

    def face(self, indices, mat, smooth=False):
        self.faces.append(indices)
        self.slots.append(self.mats.setdefault(mat, len(self.mats)))
        self.smooth.append(smooth)

    def bridge(self, a, b, mat, smooth=False, closed=True):
        for i in range(0 if closed else 1, len(a)):
            self.face((a[i-1], a[i], b[i], b[i-1]), mat, smooth)

    def prism(self, contour, z, depth, mat, edge=None):
        """Contour is CCW on XY."""
        a, b = [self.points((u, v, z + gap) for u, v in contour) for gap in (-depth/2, depth/2)]
        self.face(a[::-1], mat)
        self.bridge(a, b, edge or mat)
        self.face(b, mat)

    def box(self, p, size, mat="iron", bevel=0, rot=0, basis=None):
        p = V(p)
        w, h, d = V(size) / 2
        e = min(bevel, min(w, h, d) * .48)
        r = basis if basis is not None else Matrix.Rotation(rot, 3, 'Z')
        layers = [(-d, e), (-d+e, 0), (d-e, 0), (d, e)] if e else [(-d, 0), (d, 0)]
        for i, (z, inset) in enumerate(layers):
            a, b = w - inset, h - inset
            k = e * .8
            outline = [(-a, -b), (a, -b), (a, b), (-a, b)]
            if e:
                outline = [(-a+k, -b), (a-k, -b), (a, -b+k), (a, b-k),
                           (a-k, b), (-a+k, b), (-a, b-k), (-a, -b+k)]
            ring = self.points(p + r @ V((x, y, z)) for x, y in outline)
            if i == 0:
                self.face(ring[::-1], mat)
            else:
                self.bridge(prev, ring, mat)
            prev = ring
        self.face(prev, mat)

    def beam(self, a, b, width, depth, mat="iron", bevel=0):
        a, b = V(a), V(b)
        axis = (b - a).normalized()
        x = axis.cross(Z if abs(axis.z) < .95 else X).normalized()
        self.box((a + b)/2, (width, (b-a).length, depth), mat, bevel,
                 basis=Matrix([x, axis, x.cross(axis)]).transposed())

    def lathe(self, p, profile, mat="iron", axis=Y, n=24, hollow=False, smooth=True, phase=0):
        """Pairs of (distance, radius), bottom to top; hollow profiles loop."""
        p = V(p)
        x, y, z = orient(axis)
        spokes = [cos(phase + tau*i/n) * x + sin(phase + tau*i/n) * y for i in range(n)]
        loops = [self.points(p + z * h + v * r for v in spokes) for h, r in profile]
        for i in range(0 if hollow else 1, len(loops)):
            axial = abs(profile[i][0] - profile[i-1][0])
            self.bridge(loops[i-1], loops[i], mat, smooth and axial > .0001)
        if not hollow:
            self.face(loops[0][::-1], mat)
            self.face(loops[-1], mat)

    def drum(self, p, radius, length, mat="iron", axis=Z, n=20, bevel=0):
        k = min(bevel, length * .35, radius * .45)
        h = length / 2
        profile = [(-h, radius), (h, radius)]
        if k:
            profile = [(-h, radius-k), (-h+k, radius), (h-k, radius), (h, radius-k)]
        self.lathe(p, profile, mat, axis, n, smooth=n > 9)

    def ring(self, p, r, width, depth, mat="brass", axis=Z, n=36):
        h = depth / 2
        self.lathe(p, [(-h, r), (h, r), (h, r-width), (-h, r-width)], mat, axis, n, True)

    def torus(self, p, r, gauge, mat="brass", axis=Z, n=36, sides=6):
        profile = [(gauge*sin(tau*i/sides), r + gauge*cos(tau*i/sides)) for i in range(sides)]
        self.lathe(p, profile, mat, axis, n, True)

    def tube(self, path, r, mat="iron", n=10):
        path = list(map(V, path))
        for i, point in enumerate(path):
            direction = (path[min(i+1, len(path)-1)] - path[max(0, i-1)]).normalized()
            if i == 0:
                x, y, _ = orient(direction)
            else:
                y = direction.cross(x).normalized()
                x = y.cross(direction)
            ring = self.points(point + (cos(tau*j/n)*x + sin(tau*j/n)*y)*r for j in range(n))
            if i == 0:
                self.face(ring[::-1], mat)
            else:
                self.bridge(prev, ring, mat, True)
            prev = ring
        self.face(prev, mat)

    def arc(self, p, r, w, depth, a, b, mat="iron", n=20):
        p = V(p)
        for i in range(n+1):
            t = a + (b-a)*i/n
            ring = self.points(p + ellipse(R, t) + Z*z for R, z in [
                (r, depth/2), (r, -depth/2), (r-w, -depth/2), (r-w, depth/2)])
            if i:
                self.bridge(prev, ring, mat)
            else:
                self.face(ring[::-1], mat)
            prev = ring
        self.face(prev, mat)

    def export(self, materials):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([blender(p) for p in self.verts], [], self.faces)
        for key in self.mats:
            mesh.materials.append(materials[key])
        mesh.polygons.foreach_set('material_index', self.slots)
        mesh.polygons.foreach_set('use_smooth', self.smooth)
        mesh.update()
        node = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(node)
        node.location = blender(self.pivot)
        if self.parent:
            node.parent = self.parent.node
        self.node = node


class Scene:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.parts = []

    def part(self, *args, **kwargs):
        part = Part(*args, **kwargs)
        self.parts.append(part)
        return part

    def save(self, filename):
        path = OUT / (filename + ".glb")
        path.parent.mkdir(exist_ok=True, parents=True)
        materials = {}
        for part in self.parts:
            for key in part.mats:
                if key not in materials:
                    materials[key] = bpy.data.materials.new(key)
            part.export(materials)
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True,
                                  export_animations=False, export_texcoords=False,
                                  export_materials='EXPORT', export_normals=True,
                                  export_cameras=False, export_lights=False)
        print("Exported", path.name, len(self.parts), "parts,", path.stat().st_size, "bytes")

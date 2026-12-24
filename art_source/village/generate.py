"""Generate every model of the village. Blender -Y faces Godot +Z, metres."""
from math import cos, exp, pi, sin
from pathlib import Path
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

folder = Path(__file__).resolve().parent
game = folder.parents[1] / "game"
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(4207)

material = bpy.data.materials.new("Soft")
material.use_nodes = True
tint = material.node_tree.nodes.new("ShaderNodeVertexColor")
tint.layer_name = "Color"
surface = material.node_tree.nodes.get("Principled BSDF")
surface.inputs["Roughness"].default_value = .85
material.node_tree.links.new(tint.outputs["Color"], surface.inputs["Base Color"])


def linear(hexa):
    values = [v / 255 for v in bytes.fromhex(hexa)]
    return Vector([v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in values])


class Piece:
    """Joins rounded shapes in one mesh with a colour per vertex."""

    def __init__(self):
        self.verts, self.faces, self.colors = [], [], []

    def add(self, mesh, low, high=None, matrix=None, mottle=0.0):
        """Blend from low to high colour along the height of the shape."""
        if matrix:
            mesh.transform(matrix)
        mesh.normal_update()
        low, high = linear(low), linear(high or low)
        heights = [v.co.z for v in mesh.verts]
        bottom, span = min(heights), max(max(heights) - min(heights), 1e-6)
        start = len(self.verts)
        mesh.verts.index_update()
        for v in mesh.verts:
            color = low.lerp(high, (v.co.z - bottom) / span)
            color = color * (1 + mottle * noise.noise(v.co * 5))
            self.verts.append(v.co.copy())
            self.colors.append(color)
        self.faces += [[start + v.index for v in face.verts] for face in mesh.faces]
        mesh.free()

    def build(self, name, reach=.35, shade=.6, parent=None, floor=False):
        data = bpy.data.meshes.new(name)
        data.from_pydata(self.verts, [], self.faces)
        data.update()
        for polygon in data.polygons:
            polygon.use_smooth = True
        # Bake soft contact shadows in the colours, so that they cost nothing on a phone.
        tree = BVHTree.FromPolygons(self.verts, self.faces)
        spiral = [Vector((cos(i * 2.39996) * (1 - ((i + .5) / 32) ** 2) ** .5,
                          sin(i * 2.39996) * (1 - ((i + .5) / 32) ** 2) ** .5, (i + .5) / 32)) for i in range(32)]
        layer = data.color_attributes.new(name="Color", type='FLOAT_COLOR', domain='POINT')
        for v in data.vertices:
            turn = v.normal.to_track_quat('Z', 'Y')
            origin, hidden = v.co + v.normal * .004, 0.0
            for ray in spiral:
                direction = turn @ ray
                distance = tree.ray_cast(origin, direction, reach)[3]
                if floor and direction.z < 0 and origin.z / -direction.z < reach:
                    distance = min(distance or reach, origin.z / -direction.z)
                if distance is not None:
                    hidden += 1 - distance / reach
            light = 1 - shade * min(1.0, 1.6 * hidden / len(spiral))
            layer.data[v.index].color = (*(self.colors[v.index] * light), 1)
        obj = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(obj)
        data.materials.append(material)
        obj.parent = parent
        return obj


def ball(x, y, z, sx, sy=None, sz=None, detail=3):
    mesh = bmesh.new()
    bmesh.ops.create_icosphere(mesh, subdivisions=detail, radius=1)
    sy, sz = sy or sx, sz or sx
    mesh.transform(Matrix.Translation((x, y, z)) @ Matrix.Diagonal((sx, sy, sz, 1)))
    return mesh


def block(x, y, z, w, d, h, round_=.03, segments=3):
    mesh = bmesh.new()
    bmesh.ops.create_cube(mesh, size=1)
    mesh.transform(Matrix.Diagonal((w, d, h, 1)))
    bmesh.ops.bevel(mesh, geom=mesh.edges[:], offset=min(round_, w * .49, d * .49, h * .49),
                    segments=segments, profile=.5, affect='EDGES')
    mesh.transform(Matrix.Translation((x, y, z)))
    return mesh


def lathe(profile, sides=24, wave=None):
    """Turn a (radius, height) profile. wave(angle, step) scales each radius."""
    mesh = bmesh.new()
    rings = []
    for step, (radius, height) in enumerate(profile):
        if radius < 1e-5:
            rings.append([mesh.verts.new((0, 0, height))])
            continue
        ring = []
        for i in range(sides):
            angle = 2 * pi * i / sides
            r, dz = (radius, 0) if wave is None else wave(angle, step, radius)
            ring.append(mesh.verts.new((cos(angle) * r, sin(angle) * r, height + dz)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            face = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            unique = list(dict.fromkeys(face))
            if len(unique) > 2:
                mesh.faces.new(unique)
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces[:])
    return mesh


def limb(a, b, ra, rb, sides=14):
    """Rounded limb between two points."""
    a, b = Vector(a), Vector(b)
    length = (b - a).length
    arc = [i * pi / 8 for i in range(5)]
    profile = [(ra * sin(t), -ra * cos(t)) for t in arc] + [(rb * cos(t), length + rb * sin(t)) for t in arc]
    profile[0], profile[-1] = (0, -ra), (0, length + rb)
    mesh = lathe(profile, sides)
    mesh.transform(Matrix.Translation(a) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4())
    return mesh


def at(x, y, z, rx=0, ry=0, rz=0):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(ry, 4, 'Y') @ Matrix.Rotation(rx, 4, 'X')


def export(path):
    """Path of the GLB inside game/, without extension."""
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=str(game / (path + ".glb")), export_format='GLB', export_yup=True,
                              export_materials='EXPORT', use_selection=True)
    triangles = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == 'MESH' for p in o.data.polygons)
    print(f"MODEL {path}: {triangles} triangles")
    bpy.ops.object.delete(use_global=False)


def smooth(a, b, x):
    t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


# Same outline as sea.gdshader. Godot angle measured from +X towards +Z.
def coast(angle):
    return 5.35 + .2 * sin(2 * angle + .6) + .16 * sin(3 * angle + 2.1) + .1 * sin(5 * angle + .4)


def island():
    mesh = bmesh.new()
    sides, colors, rings = 176, [], []
    # Share of the coast radius and height: meadow, rounded lip, rock, beach and sea bed.
    profile = [(i / 22 * .84, None) for i in range(1, 23)]
    profile += [(.87, 1.075), (.90, 1.035), (.918, .99), (.93, .935), (.938, .885), (.943, .84), (.947, .79), (.95, .74), (.954, .66), (.962, .5), (.972, .3), (.985, .08),
                (1.0, -.14), (1.02, -.32), (1.05, -.45), (1.09, -.54), (1.14, -.62), (1.2, -.74), (1.3, -.98), (1.45, -1.4)]
    grass, sun, moss = linear("5E9A3A"), linear("8DBB45"), linear("447F37")
    stone, warm, sand, bed = linear("806F68"), linear("BE9F80"), linear("E8CF96"), linear("5FBFAE")
    center = mesh.verts.new((0, 0, 1.18))
    colors.append(grass.lerp(sun, .5))
    for share, height in profile:
        ring = []
        for i in range(sides):
            angle = 2 * pi * i / sides
            radius = coast(angle) * share
            x, y = cos(angle) * radius, sin(angle) * radius * .82
            z = height
            if z is None:
                z = 1.18 - .06 * smooth(.5, .84, share)
            cliff = smooth(.93, .96, share) * (1 - smooth(1.02, 1.08, share))
            if cliff:
                # Broad vertical folds read as rock without sharp facets.
                fold = abs(noise.noise((cos(angle) * 7, sin(angle) * 7, z * .5)))
                small = noise.noise((cos(angle) * 11, sin(angle) * 11, z * 1.6))
                push = 1 + cliff * (.055 - .2 * fold + .012 * small)
                x, y = x * push, y * push
            ring.append(mesh.verts.new((x, -y, z)))
            patch = noise.noise((x * .55, y * .55, 3)) + .45 * noise.noise((x * 1.7, y * 1.7, 9))
            color = grass.lerp(sun, smooth(-.35, .55, patch)).lerp(moss, .75 * smooth(.84, .95, share))
            rock = stone.lerp(warm, .75 * smooth(-.1, 1.1, z) + .25 * smooth(-.3, .4, noise.noise((x, y, z * 2))))
            edge = .94 + .007 * noise.noise((cos(angle) * 9, sin(angle) * 9, 5))
            color = color.lerp(rock, smooth(edge - .003, edge + .003, share))
            color = color.lerp(sand, smooth(1.02, 1.06, share)).lerp(bed, smooth(1.12, 1.25, share))
            colors.append(color)
        rings.append(ring)
    for i in range(sides):
        mesh.faces.new((center, rings[0][i], rings[0][(i + 1) % sides]))
    for a, b in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            mesh.faces.new((a[i], b[i], b[j], a[j]))
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces[:])
    piece = Piece()
    piece.add(mesh, "FFFFFF")
    piece.colors = colors
    piece.build("Island", reach=.9, shade=.55)
    export("world/models/island")


def pine():
    piece = Piece()
    piece.add(lathe([(0, 0), (.15, 0), (.115, .12), (.1, .3), (.09, .5), (0, .5)], 14), "5F3A26", "8A5A38")
    tiers = [(.3, .62, .78), (.68, .53, .72), (1.05, .42, .66), (1.4, .29, .6)]
    for k, (z, r, h) in enumerate(tiers):
        lobes, turn = 9 - k, k * .7

        def wave(angle, step, radius):
            weight = [0, .5, 1, .9, .55, .3, .12, 0, 0][step]
            bump = cos(lobes * angle + turn)
            return radius * (1 + .075 * weight * bump), -.035 * weight * bump
        profile = [(0, z + .09), (r * .62, z + .05), (r * .97, z - .005), (r, z + .045), (r * .84, z + .16),
                   (r * .56, z + h * .48), (r * .3, z + h * .74), (r * .11, z + h * .94), (0, z + h)]
        piece.add(lathe(profile, 36, wave), ["2F6B3A", "38783C", "43863F", "4F9443"][k], ["5DA047", "6BAE4B", "7DBB50", "9ACB59"][k])
    piece.build("Pine", reach=.45, shade=.65, floor=True)
    export("world/models/pine")


def lumps(points, voxel, passes=6):
    """Melt several balls in one continuous rounded volume."""
    mesh = bmesh.new()
    for x, y, z, r in points:
        part = ball(x, y, z, r, detail=3)
        data = bpy.data.meshes.new("part")
        part.to_mesh(data)
        part.free()
        mesh.from_mesh(data)
    data = bpy.data.meshes.new("lumps")
    mesh.to_mesh(data)
    mesh.free()
    obj = bpy.data.objects.new("lumps", data)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    remesh = obj.modifiers.new("Remesh", 'REMESH')
    remesh.mode, remesh.voxel_size = 'VOXEL', voxel
    soft = obj.modifiers.new("Smooth", 'SMOOTH')
    soft.factor, soft.iterations = .5, passes
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    result = bmesh.new()
    result.from_mesh(evaluated.data)
    bpy.data.objects.remove(obj)
    return result


def bush():
    piece = Piece()
    leaves = [(0, 0, .2, .24), (.17, .05, .16, .17), (-.17, .03, .17, .18), (.04, -.16, .15, .17), (-.03, .17, .17, .17), (.03, .02, .34, .16)]
    volume = lumps(leaves, .035, 4)
    tree = BVHTree.FromBMesh(volume)
    piece.add(volume, "3F7F38", "8CC152", mottle=.25)
    for i in range(11):
        angle, rise = i * 2.4, -.1 + .1 * i
        outside = Vector((cos(angle), sin(angle), rise)) + Vector((0, 0, .2))
        spot = tree.ray_cast(outside, (Vector((0, 0, .2)) - outside).normalized())[0]
        piece.add(ball(*spot, .048, detail=2), "C6283A", "F2566A")
    piece.build("Bush", reach=.25, shade=.6, floor=True)
    export("world/models/bush")


def rocks():
    piece = Piece()
    big = lumps([(0, 0, .22, .3), (.1, .04, .42, .2), (-.14, .02, .18, .24), (.05, -.12, .16, .22)], .04, 5)
    for v in big.verts:
        v.co += v.normal * .035 * noise.noise(v.co * 4.5)
    piece.add(big, "7F8791", "C3CAD0", mottle=.2)
    for x, y, r in [(.3, -.2, .13), (-.3, -.22, .09), (.2, -.33, .07)]:
        piece.add(ball(x, y, r * .55, r, r * .9, r * .75), "868E97", "CDD3D7")
    piece.build("Rock", reach=.35, shade=.65, floor=True)
    export("world/models/rock")


def hearth():
    piece = Piece()
    piece.add(ball(0, 0, .0, .24, .24, .03), "4A3A33", "5A463B")
    for i in range(8):
        angle = 2 * pi * i / 8
        piece.add(ball(cos(angle) * .24, sin(angle) * .24, .045, .078, .068, .06), "7E838A", "BFC3C6")
    for i in range(3):
        angle = i * pi / 3 + .2
        piece.add(limb((-cos(angle) * .17, -sin(angle) * .17, .06), (cos(angle) * .13, sin(angle) * .13, .13), .036, .032), "6B3F28", "9A6240")
    piece.build("Hearth", reach=.15, shade=.6, floor=True)
    flame = Piece()
    def flicker(angle, step, radius):
        return radius * (1 + .1 * sin(3 * angle + step)), 0
    flame.add(lathe([(0, .07), (.09, .09), (.12, .16), (.095, .26), (.05, .36), (0, .46)], 18, flicker), "FFD75E", "FF6A2B")
    flame.build("Flame", shade=0)
    export("world/models/hearth")


def cabin():
    """Stages share the names used by the game: Base, Frame, Walls and Roof."""
    base = Piece()
    base.add(block(0, 0, .035, .7, .66, .11, .045), "8B8781", "C4BFB4")
    base.add(block(0, -.36, .015, .26, .14, .06, .028), "9A968F", "CBC6BB")
    base.build("Base", reach=.15, floor=True)
    frame = Piece()
    for x in (-.28, .28):
        for y in (-.245, .245):
            frame.add(limb((x, y, .08), (x, y, .56), .038, .036), "6E4229", "A06A43")
    for y in (-.245, .245):
        frame.add(limb((-.28, y, .56), (.28, y, .56), .034, .034), "7A4A2E", "A06A43")
    frame.build("Frame", reach=.15)
    walls = Piece()
    walls.add(block(0, 0, .33, .56, .49, .52, .05), "D9B98C", "FBEBCB")
    gable = bmesh.new()
    front = [gable.verts.new((x, -.235, z)) for x, z in [(-.28, .55), (.28, .55), (.05, .86), (-.05, .86)]]
    back = [gable.verts.new((v.co.x, .235, v.co.z)) for v in front]
    gable.faces.new(front)
    gable.faces.new(back[::-1])
    for i in range(4):
        gable.faces.new((front[i], back[i], back[(i + 1) % 4], front[(i + 1) % 4]))
    bmesh.ops.recalc_face_normals(gable, faces=gable.faces[:])
    bmesh.ops.bevel(gable, geom=gable.edges[:], offset=.02, segments=3, profile=.5, affect='EDGES')
    walls.add(gable, "F3DDB6", "FBEBCB")
    door = [(0, -.25, .26, .19, .05, .32)]
    for x, y, z, w, d, h in door:
        walls.add(block(x, y, z, w, d, h, .022), "70442B", "A56B41")
        walls.add(lathe([(0, -.03), (.095, -.03), (.1, -.02), (.1, .02), (.095, .03), (0, .03)], 24), "A56B41", None, at(x, y - .0, z + h / 2 - .01, pi / 2))
        walls.add(ball(x + .055, y - .035, z + .02, .016, detail=2), "F0B94A")
    walls.add(lathe([(0, 0), (.058, 0), (.062, .012), (.05, .02), (0, .02)], 24), "A56B41", None, at(0, -.236, .69, pi / 2))
    walls.add(lathe([(0, 0), (.04, 0), (.04, .025), (0, .027)], 24), "FFD679", None, at(0, -.238, .69, pi / 2))
    for x in (-.29, .29):
        walls.add(block(x, -.01, .36, .03, .2, .19, .012), "8A5636", "A56B41")
        walls.add(block(x * 1.04, -.01, .36, .025, .14, .13, .01), "FFC95C", "FFE08A")
        walls.add(block(x * 1.12, -.01, .245, .07, .2, .05, .018), "7E4C2F", "9C6440")
        for k in range(4):
            walls.add(ball(x * 1.14, -.08 + k * .047, .285, .029, detail=2), ["E8485A", "F7C948", "F27FA0", "E8485A"][k])
    walls.build("Walls", reach=.2)
    roof = Piece()
    tones = [("B8452F", "DD6B45"), ("C04D33", "E67A4F"), ("CC5838", "EE8A5B"), ("D4633F", "F39A69")]
    slope = .82
    for side in (-1, 1):
        for row in range(4):
            along = .5 - row * .148
            x, z = side * (along * cos(slope) + .0), .955 - along * sin(slope)
            for k in range(5):
                y = -.3 + k * .15 + (.03 if row % 2 else -.03) * 0
                low, high = tones[(row + k * 3) % 4]
                tile = block(0, 0, 0, .2, .158, .055, .024)
                roof.add(tile, low, high, at(x, y, z + .012 * row * 0, 0, side * (slope - .09), 0))
    roof.add(limb((0, -.38, .965), (0, .38, .965), .05, .05, 16), "C24E34", "F09363")
    roof.add(block(.2, .14, .9, .13, .13, .5, .025), "9A8F86", "D6CDC0")
    roof.add(block(.2, .14, 1.16, .17, .17, .05, .02), "A79C92", "E2D9CC")
    roof.build("Roof", reach=.18, shade=.55)
    export("buildings/shelter/shelter")


def worker():
    """Same parts and pivots as the current worker, so its animation still applies."""
    skin, blush = ("EFA878", "FFC79C"), "F08C74"

    def part(name, pivot, piece, **options):
        node = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(node)
        node.location = pivot
        piece.build(name + "Mesh", parent=node, **options)

    body = Piece()
    body.add(lathe([(0, .27), (.14, .275), (.2, .32), (.21, .4), (.195, .5), (.16, .6), (.1, .67), (0, .69)], 28), "1E7F86", "45B5AC")
    body.add(lathe([(.205, .365), (.222, .375), (.222, .415), (.203, .425)], 28), "6B3B25", "8E5434")
    body.add(ball(0, -.215, .395, .034, .016, .03, 2), "FFC640")
    body.add(lathe([(.09, .625), (.155, .635), (.165, .67), (.12, .705), (.08, .7)], 28), "D2452F", "F0704A")
    body.add(ball(0, 0, .9, .245, .235, .23), *skin)
    body.add(ball(0, .06, .955, .256, .225, .205), "4A2A22", "7A4632")
    for sign in (-1, 1):
        body.add(ball(sign * .085, -.222, .915, .026, .016, .037, 2), "2A1A18")
        body.add(ball(sign * .092, -.236, .93, .009, .006, .01, 1), "FFFFFF")
        body.add(ball(sign * .145, -.19, .85, .042, .02, .028, 2), blush)
        body.add(ball(sign * .24, -.01, .89, .042, .034, .05, 2), *skin)
    body.add(ball(0, -.245, .868, .034, .03, .03, 2), "E88F66", "F6AD84")
    body.add(ball(0, -.205, .795, .062, .02, .02, 2), "7A4632")
    hat = [(0, 1.05), (.2, 1.045), (.335, 1.02), (.352, 1.035), (.335, 1.056), (.235, 1.082), (.222, 1.15), (.19, 1.22), (.11, 1.258), (0, 1.266)]
    body.add(lathe(hat, 36), "D99430", "FFD468")
    body.add(lathe([(.232, 1.075), (.242, 1.085), (.24, 1.12), (.224, 1.13)], 36), "B23A2A", "D9503A")
    part("Body", (0, 0, 0), body, reach=.18, shade=.6)
    for sign, side in ((-1, "Left"), (1, "Right")):
        leg = Piece()
        leg.add(limb((0, 0, 0), (0, 0, -.2), .075, .066), "39415C", "4A5474")
        leg.add(ball(0, -.035, -.275, .08, .115, .062), "5A3322", "86502F")
        part(side + "Leg", (sign * .098, 0, .333), leg, reach=.1, shade=.4)
        arm = Piece()
        arm.add(limb((0, 0, 0), (sign * .015, 0, -.16), .066, .06), "E8DCC0", "FFF6DC")
        arm.add(ball(sign * .018, 0, -.25, .062, .062, .066), *skin)
        part(side + "Arm", (sign * .237, 0, .61), arm, reach=.1, shade=.35)
    axe = Piece()
    axe.add(limb((0, .11, 0), (0, -.33, 0), .025, .022), "7C4A2C", "A66B40")
    axe.add(block(0, -.29, .03, .07, .11, .2, .025), "5B6B7C", "7F909F")
    axe.add(block(0, -.29, .13, .05, .17, .07, .022), "C6D4DB", "F3F8FA")
    part("Axe", (.237, 0, .36), axe, shade=.2)
    log = Piece()
    log.add(lathe([(0, -.4), (.115, -.4), (.14, -.38), (.142, 0), (.14, .38), (.115, .4), (0, .4)], 22), "8A4F2E", None, at(0, 0, 0, 0, pi / 2))
    for sign in (-1, 1):
        log.add(lathe([(0, 0), (.112, 0), (.1, .012), (0, .014)], 22), "F2C98C", None, at(sign * .4, 0, 0, 0, sign * pi / 2))
        log.add(lathe([(.045, .012), (.055, .017), (.065, .012)], 22), "CF9759", None, at(sign * .4, 0, 0, 0, sign * pi / 2))
    part("Log", (0, -.32, .62), log, shade=.25)
    export("worker/worker")


def details():
    tuft = Piece()
    for i in range(6):
        angle = i * 2.4
        lean = .05 + .015 * (i % 3)
        tuft.add(limb((cos(angle) * .02, sin(angle) * .02, 0), (cos(angle) * lean, sin(angle) * lean, .1 + .02 * (i % 3)), .016, .005, 7), "5E9C3C", "B8DB62")
    tuft.build("Tuft", shade=.2)
    flower = Piece()
    flower.add(limb((0, 0, 0), (0, 0, .1), .009, .008, 6), "5E9C3C")
    for i in range(5):
        angle = 2 * pi * i / 5
        flower.add(ball(cos(angle) * .033, sin(angle) * .033, .115, .026, .026, .013, 1), "FFFFFF")
    flower.add(ball(0, 0, .122, .02, .02, .014, 1), "FFC83D")
    flower.build("Flower", shade=.15)
    stone = Piece()
    slab = [(0, 0), (.2, 0), (.24, .02), (.235, .045), (.19, .06), (0, .064)]
    stone.add(lathe(slab, 20, lambda a, step, r: (r * (1 + .07 * sin(2 * a + 1) + .05 * sin(3 * a)), 0)), "B79A78", "EAD4AE")
    stone.build("Stone", shade=.2)
    export("world/models/details")


def furrow(piece, y, half, z, size):
    """Loose earth heaped in a row."""
    steps = 13
    profile = [(0, -half - size * .6)]
    for k in range(steps):
        end = .72 if k in (0, steps - 1) else 1
        profile.append((size * end * random.uniform(.86, 1.12), -half + 2 * half * k / (steps - 1)))
    profile.append((0, half + size * .6))
    row = lathe(profile, 10)
    row.transform(Matrix.Diagonal((1, 1, .8, 1)) @ Matrix.Rotation(pi / 2, 4, 'Y'))
    piece.add(row, "4C2F1E", "8B5C3C", at(0, y, z), mottle=.5)


def sprout(piece, x, y, z):
    for side in (-1, 1):
        piece.add(ball(0, 0, 0, .012, .009, .03, 1), "5E9C3C", "A9DB5C", at(x + side * .014, y, z + .02, 0, side * .6))


def soil():
    """Fertile land without a farm. Low enough to keep the marks of the plots on top."""
    piece = Piece()
    piece.add(ball(0, 0, -.008, .45, .45, .034, 3), "4A2E1E", "5C3A26", mottle=.4)
    for k in range(4):
        y = -.255 + k * .17
        furrow(piece, y, .33 if k in (1, 2) else .27, -.012, .056)
        for n in range(3):
            sprout(piece, -.2 + n * .2 + random.uniform(-.04, .04), y, .025)
    piece.build("Soil", reach=.12, floor=True)
    export("world/models/soil")


def farm():
    """Stages from the ground up: Soil, Fence, Crops and Scarecrow. The front has no fence."""
    earth = Piece()
    earth.add(block(0, 0, .02, .7, .7, .1, .045), "4A2E1E", "5F3C28", mottle=.4)
    rows = (-.2, -.03, .14)
    for y in rows:
        furrow(earth, y, .26, .065, .066)
    earth.build("Soil", reach=.12, floor=True)
    fence = Piece()
    posts = [(-.32, -.32), (-.32, 0), (-.32, .32), (0, .32), (.32, .32), (.32, 0), (.32, -.32)]
    for x, y in posts:
        fence.add(limb((x, y, .04), (x, y, .27), .03, .027, 12), "7A4A2E", "B98253")
    for a, b in zip(posts, posts[1:]):
        for z in (.13, .215):
            fence.add(limb((*a, z), (*b, z), .017, .017, 8), "8A5636", "C08C5C")
    fence.build("Fence", reach=.12)
    crops = Piece()
    for y in rows:
        for k in range(6):
            x = -.24 + k * .096 + random.uniform(-.012, .012)
            for turn in range(2):
                lean, high = random.uniform(-.03, .03), random.uniform(.25, .31)
                foot = (x + turn * .03 - .015, y + turn * .04 - .02, .1)
                tip = (foot[0] + lean, foot[1] + random.uniform(-.02, .02), high)
                crops.add(limb(foot, tip, .009, .009, 5), "7FA03C", "D9B84A")
                crops.add(ball(tip[0], tip[1], high + .035, .024, .024, .052, 2), "E0A02E", "FFDD6E")
    crops.build("Crops", reach=.12, shade=.5)
    figure = Piece()
    x, y = .12, .235
    figure.add(limb((x, y, .05), (x, y, .56), .022, .02, 10), "7A4A2E", "A56B41")
    figure.add(limb((x - .19, y, .47), (x + .19, y, .47), .018, .018, 10), "7A4A2E", "A56B41")
    figure.add(limb((x - .12, y, .47), (x + .12, y, .47), .048, .048, 14), "C9472F", "F0704A")
    figure.add(lathe([(0, .27), (.085, .275), (.09, .33), (.07, .46), (.04, .51), (0, .515)], 18), "B53D2A", "F0704A", at(x, y, 0))
    figure.add(ball(x, y - .005, .6, .078, .075, .078, 3), "E2BE7C", "FBE3AC")
    for sign in (-1, 1):
        figure.add(ball(x + sign * .028, y - .074, .612, .01, .007, .012, 2), "3A2620")
    figure.add(lathe([(0, .635), (.13, .628), (.135, .64), (.08, .655), (.07, .71), (.03, .745), (0, .748)], 24), "8A5A34", "C99253", at(x, y, 0))
    figure.build("Scarecrow", reach=.14)
    export("buildings/farm/farm")


def timber(piece, a, b, radius):
    """Log with light cut ends."""
    a, b = Vector(a), Vector(b)
    half = (b - a).length / 2
    pose = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4()
    piece.add(lathe([(0, -half), (radius * .85, -half), (radius, -half + .015), (radius, half - .015), (radius * .85, half), (0, half)], 14), "8A4F2E", "9C6038", pose)
    for sign in (-1, 1):
        turn = Matrix.Translation((0, 0, sign * half)) @ (Matrix.Identity(4) if sign > 0 else Matrix.Rotation(pi, 4, 'X'))
        piece.add(lathe([(0, .004), (radius * .8, 0), (radius * .72, .008), (0, .01)], 14), "F2C98C", None, pose @ turn)


def sawmill():
    """Stages: Base, Frame, Saw and Roof. An open shed, so the saw is seen from the front."""
    base = Piece()
    base.add(block(0, 0, .03, .7, .68, .1, .04), "8B8781", "C4BFB4")
    for k in range(5):
        base.add(block(-.26 + k * .13, 0, .09, .122, .62, .035, .012), ["A87345", "B98253"][k % 2], ["C08C5C", "CF9B68"][k % 2])
    base.build("Base", reach=.15, floor=True)
    frame = Piece()
    for x in (-.29, .29):
        frame.add(limb((x, -.27, .1), (x, -.27, .6), .034, .03), "6E4229", "A06A43")
        frame.add(limb((x, .27, .1), (x, .27, .78), .034, .03), "6E4229", "A06A43")
        frame.add(limb((x, -.29, .6), (x, .29, .78), .028, .028), "7A4A2E", "A06A43")
    for y, z in ((-.27, .6), (.27, .78)):
        frame.add(limb((-.31, y, z), (.31, y, z), .028, .028), "7A4A2E", "A06A43")
    frame.build("Frame", reach=.15)
    saw = Piece()
    saw.add(block(.02, -.05, .27, .5, .2, .045, .015), "8A5636", "B98253")
    for x in (-.18, .22):
        for y in (-.12, .02):
            saw.add(limb((x, y, .1), (x, y, .26), .022, .02, 10), "6E4229", "8A5636")
    timber(saw, (-.24, -.09, .345), (.06, -.09, .345), .055)
    teeth = lathe([(0, -.008), (.12, -.008), (.128, 0), (.12, .008), (0, .008)], 36, lambda a, step, r: (r * (1 + .06 * (sin(12 * a) > 0)), 0))
    saw.add(teeth, "AEBBC4", "F3F8FA", at(.12, -.08, .33, 0, pi / 2))
    saw.add(lathe([(0, -.014), (.03, -.014), (.03, .014), (0, .014)], 16), "4E5A66", None, at(.12, -.08, .33, 0, pi / 2))
    for k in range(4):
        saw.add(block(.17, .2, .13 + k * .034, .22 - .012 * k, .1, .028, .008), ["E3B878", "F0CB8E"][k % 2], ["F0CB8E", "F8DCA8"][k % 2])
    for y, z in ((.17, .15), (.25, .15), (.21, .222)):
        timber(saw, (-.26, y, z), (.0, y, z), .042)
    saw.build("Saw", reach=.13, shade=.5)
    roof = Piece()
    tones = [("2E7C74", "55B09F"), ("35877D", "62BCA9"), ("2A746E", "4DA697")]
    slope = .32
    for row in range(5):
        along = -.36 + row * .18
        for k in range(5):
            tile = block(0, 0, 0, .152, .215, .045, .018)
            y, z = along * cos(slope), .745 + along * sin(slope)
            roof.add(tile, *tones[(row + k * 2) % 3], at(-.3 + k * .15, y, z, slope - .07))
    roof.add(limb((-.38, .36, .885), (.38, .36, .885), .035, .035), "25665F", "55B09F")
    roof.build("Roof", reach=.18, shade=.5)
    export("buildings/sawmill/sawmill")


def quarry():
    """Stages: Base, Blocks, Crane and Load."""
    base = Piece()
    base.add(ball(0, 0, .0, .37, .36, .07, 3), "8E877D", "BDB4A5", mottle=.4)
    for i in range(11):
        angle, size = i * 2.4, random.uniform(.03, .055)
        base.add(ball(cos(angle) * .31, sin(angle) * .3, .05, size, size * .9, size * .7, 2), "868E97", "CDD3D7")
    base.build("Base", reach=.15, floor=True)
    blocks = Piece()
    for x, y, z, w, d, h, turn in [(-.17, .16, .13, .24, .2, .16, .1), (.07, .2, .12, .2, .18, .14, -.12), (-.1, .17, .28, .2, .17, .14, -.08),
                                   (-.24, -.08, .11, .15, .15, .12, .3), (.24, .06, .1, .13, .14, .1, .5)]:
        blocks.add(block(0, 0, 0, w, d, h, .022), "8C949C", "D3D9DD", at(x, y, z, 0, 0, turn), mottle=.15)
    blocks.build("Blocks", reach=.15)
    crane = Piece()
    top = (.12, .02, .84)
    for x, y in ((.3, .24), (.3, -.06), (.02, .02)):
        crane.add(limb((x, y, .06), top, .028, .024), "7A4A2E", "B98253")
    crane.add(limb((.22, .1, .74), (-.17, -.16, .9), .027, .022), "8A5636", "C08C5C")
    crane.add(lathe([(0, -.02), (.05, -.02), (.038, 0), (.05, .02), (0, .02)], 18), "C9472F", "F0704A", at(-.16, -.155, .885, pi / 2, 0, .6))
    crane.build("Crane", reach=.12)
    load = Piece()
    load.add(limb((-.16, -.155, .44), (-.16, -.155, .87), .009, .009, 8), "D9B98C", "FBEBCB")
    load.add(block(-.16, -.155, .37, .17, .15, .13, .02), "98A0A8", "DCE1E4")
    load.add(block(-.16, -.155, .37, .178, .03, .138, .008), "C9A36A", "F0CB8E")
    load.add(block(-.16, -.155, .37, .03, .158, .138, .008), "C9A36A", "F0CB8E")
    load.build("Load", reach=.1, shade=.45)
    export("buildings/quarry/quarry")


def workshop():
    """Stages: Base, Walls, Tools and Roof. Closed at the back, with the anvil in the open front."""
    base = Piece()
    base.add(block(0, 0, .035, .7, .68, .11, .045), "8B8781", "C4BFB4")
    base.build("Base", reach=.15, floor=True)
    walls = Piece()
    walls.add(block(0, .24, .36, .6, .07, .54, .03), "CDB08A", "F3E1C0")
    for x in (-.275, .275):
        walls.add(block(x, .12, .36, .06, .28, .54, .025), "CDB08A", "F3E1C0")
        walls.add(limb((x, -.26, .08), (x, -.26, .62), .034, .03), "6E4229", "A06A43")
        walls.add(limb((x, -.27, .62), (x, .25, .64), .028, .028), "7A4A2E", "A06A43")
    walls.add(limb((-.3, -.26, .62), (.3, -.26, .62), .028, .028), "7A4A2E", "A06A43")
    walls.build("Walls", reach=.18)
    tools = Piece()
    tools.add(lathe([(0, .08), (.09, .08), (.095, .1), (.085, .24), (.08, .25), (0, .25)], 18), "6E4229", "A06A43", at(-.1, -.12, 0))
    tools.add(block(-.1, -.12, .275, .1, .08, .05, .015), "3F4A57", "66727F")
    tools.add(block(-.1, -.12, .325, .2, .1, .055, .02), "4E5A66", "8996A2")
    tools.add(limb((-.19, -.12, .33), (-.27, -.12, .345), .035, .008, 12), "4E5A66", "8996A2")
    tools.add(block(.15, .1, .19, .2, .2, .22, .03), "8B8781", "BDB6AA")
    tools.add(ball(.15, .08, .3, .075, .075, .035, 2), "E2552B", "FFC34D")
    tools.add(limb((-.12, .19, .5), (.0, .19, .36), .014, .014, 8), "8A5636", "C08C5C")
    tools.add(block(-.13, .185, .5, .09, .04, .05, .012), "5B6B7C", "AEBBC4")
    tools.add(limb((-.2, .19, .34), (-.2, .19, .52), .014, .014, 8), "8A5636", "C08C5C")
    tools.add(ball(-.2, .185, .53, .035, .015, .04, 2), "5B6B7C", "AEBBC4")
    tools.build("Tools", reach=.13, shade=.5)
    roof = Piece()
    tones = [("4C4A86", "7F7CC4"), ("545294", "8C88D0"), ("454379", "7471B6")]
    slope = .62
    for side in (-1, 1):
        for row in range(3):
            along = .43 - row * .165
            x, z = side * along * cos(slope), .9 - along * sin(slope)
            for k in range(5):
                tile = block(0, 0, 0, .21, .158, .05, .022)
                roof.add(tile, *tones[(row + k * 2) % 3], at(x, -.3 + k * .15, z, 0, side * (slope - .08), 0))
    roof.add(limb((0, -.38, .91), (0, .38, .91), .045, .045, 16), "3E3C70", "7F7CC4")
    roof.add(block(.17, .16, .88, .14, .14, .4, .025), "8B8781", "CFC8BC")
    roof.add(block(.17, .16, 1.09, .18, .18, .05, .02), "9A8F86", "E2D9CC")
    roof.build("Roof", reach=.18, shade=.5)
    export("buildings/workshop/workshop")


for make in (island, pine, bush, rocks, hearth, cabin, worker, details, soil, farm, sawmill, quarry, workshop):
    make()

"""Generate articulated meshes in metres. Blender -Y faces Godot +Z."""
from pathlib import Path
from math import pi
import bpy

folder = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
mat = bpy.data.materials.new("Village")
mat.use_nodes = True
nodes = mat.node_tree.nodes
color = nodes.new("ShaderNodeVertexColor")
color.layer_name = "Color"
shader = nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = .95
mat.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
skin, hair, cloth, leather = "F6A868", "562823", "FFF0BF", "77361F"


def part(name, pivot):
    global group
    group = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(group)
    group.location = pivot


def piece(xyz, size, tint, sides=0, angle=0):
    if sides:
        bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=.5, depth=1)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.object
    obj.parent = group
    obj.location = xyz
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.y = angle
    obj.data.materials.append(mat)
    layer = obj.data.color_attributes.new(name="Color", type='BYTE_COLOR', domain='CORNER')
    rgba = [v / 255 for v in bytes.fromhex(tint)] + [1]
    for corner in layer.data:
        corner.color_srgb = rgba


part("Body", (0, 0, 0))
piece((0, 0, .49), (.395, .285, .39), "168081", 8)
piece((0, 0, .38), (.408, .31, .088), leather, 8)
piece((0, -.16, .38), (.083, .032, .065), "FFB72E")
piece((0, 0, .68), (.44, .36, .1), "CB4025", 8)
piece((0, 0, .9), (.48, .445, .4), skin, 8)
piece((0, .047, .99), (.515, .427, .31), hair, 8)
piece((0, -.21, .928), (.082, .09, .084), "DC7542")
piece((0, -.156, .785), (.39, .188, .143), hair, 8)
for sign in [-1, 1]:
    piece((.105*sign, -.206, .966), (.043, .035, .069), "271823")
    piece((.22*sign, -.04, .904), (.083, .12, .12), skin, 6)
    piece((.178*sign, -.145, .842), (.083, .094, .145), hair)
piece((0, 0, 1.103), (.68, .68, .058), "CC7B1F", 10)
piece((0, 0, 1.19), (.49, .49, .158), "F5B637", 10)
piece((0, 0, 1.148), (.508, .508, .069), "9C3920", 10)
for sign, side in [(-1, "Left"), (1, "Right")]:
    part(side+"Leg", (sign*.098, 0, .333))
    piece((0, 0, -.108), (.154, .183, .24), "353C50", 6)
    piece((0, -.03, -.264), (.168, .234, .138), leather)
    part(side+"Arm", (sign*.237, 0, .61))
    piece((0, 0, -.073), (.146, .187, .208), cloth, 6)
    piece((0, 0, -.237), (.13, .144, .17), skin, 6)
part("Axe", (.237, 0, .36))
piece((0, -.11, 0), (.047, .47, .049), leather)
piece((0, -.29, .022), (.094, .117, .207), "526279")
piece((0, -.29, .13), (.102, .16, .064), "DFEAF0")
part("Log", (0, -.32, .62))
piece((0, 0, 0), (.285, .285, .79), "89411C", 8, pi/2)
for sign in [-1, 1]:
    piece((sign*.399, 0, 0), (.23, .23, .017), "F9BD60", 8, pi/2)
    piece((sign*.41, 0, 0), (.113, .113, .018), "CB762B", 8, pi/2)

# Join each rigid part around its own pivot to limit draw calls.
for parent in [o for o in bpy.context.scene.objects if o.type == 'EMPTY']:
    bpy.ops.object.select_all(action='DESELECT')
    for child in parent.children:
        child.select_set(True)
    bpy.context.view_layer.objects.active = parent.children[0]
    bpy.ops.object.join()
    bpy.context.object.name = parent.name + "Mesh"
bpy.ops.wm.save_as_mainfile(filepath=str(folder / "worker.blend"))
bpy.ops.export_scene.gltf(filepath=str(folder.parents[1] / "game/worker/worker.glb"),
                          export_format='GLB', export_yup=True)

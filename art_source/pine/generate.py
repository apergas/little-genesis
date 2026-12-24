"""Run from Blender with --background --factory-startup --python."""
from math import cos, sin, tau
from pathlib import Path
import bpy

folder = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
vertices, faces, colors = [], [], []


def ring(radius, height, angle, count, jagged=False):
    indices = []
    for i in range(count):
        a = angle + tau * i / count
        r = radius * (0.87 if jagged and i % 2 else 1)
        z = height + (0.075 if jagged and i % 2 else 0)
        indices.append(len(vertices))
        vertices.append((r * cos(a), r * sin(a), z))
    return indices


def face(indices, hex_color):
    faces.append(indices)
    colors.append(tuple(bytes.fromhex(hex_color)) + (255,))


def tier(radius, base, tip, angle, palette):
    edge = ring(radius, base, angle, 8, True)
    apex = len(vertices)
    vertices.append((0, 0, tip))
    face(edge[::-1], palette[0])
    for i in range(8):
        face([edge[i-1], edge[i], apex], palette[1 + i % 3])


foot = ring(.18, 0, 0, 6)
neck = ring(.105, 1, 0, 6)
face(foot[::-1], '59341E')
face(neck, '85502B')
for i in range(6):
    face([foot[i-1], foot[i], neck[i], neck[i-1]], ['804523', '99572E'][i % 2])
tier(.74, .60, 1.76, .12, ['173B29', '286038', '387637', '336B31'])
tier(.59, 1.18, 2.20, .48, ['254C27', '548A30', '437D32', '669835'])
tier(.43, 1.72, 2.61, .23, ['436421', '91B63D', '73A32C', 'A4BF39'])

mesh = bpy.data.meshes.new("Pine")
mesh.from_pydata(vertices, [], faces)
attribute = mesh.color_attributes.new(name="Color", type='BYTE_COLOR', domain='CORNER')
for polygon, rgba in zip(mesh.polygons, colors):
    for index in polygon.loop_indices:
        attribute.data[index].color_srgb = [v / 255 for v in rgba]
obj = bpy.data.objects.new("Pine", mesh)
bpy.context.collection.objects.link(obj)
material = bpy.data.materials.new("Forest")
material.use_nodes = True
nodes = material.node_tree.nodes
color = nodes.new("ShaderNodeVertexColor")
color.layer_name = attribute.name
shader = nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = .95
material.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
mesh.materials.append(material)
bpy.ops.wm.save_as_mainfile(filepath=str(folder / "pine.blend"))
bpy.ops.export_scene.gltf(filepath=str(folder.parents[1] / "game/world/pine/pine.glb"),
                          export_format='GLB', export_yup=True)

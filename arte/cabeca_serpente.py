"""Cabeça da serpente de água: focinho comprido, mandíbula aberta, chifres e barbatanas. Sai olhando para +Z (Godot)."""
import bpy, math, sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
def bola(p, e, r=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, location=p, rotation=r); o = bpy.context.object; o.scale = e; return o
def chifre(p, q, r, s):   # do ponto p ao q, engrossura r, curva s
    p, q = Vector(p), Vector(q); n = 7
    for i in range(n):
        a, b = i/n, (i+1)/n; f = lambda t: p.lerp(q, t)+Vector(s)*math.sin(t*math.pi/2)*t
        A, B = f(a), f(b); d = B-A; bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=r*(1-a)+.01, radius2=r*(1-b)+.006, depth=d.length*1.25, location=(A+B)/2, rotation=d.to_track_quat('Z', 'Y').to_euler())
# Blender: frente = -Y
bola((0, .15, 0), (.50, .62, .46)); bola((0, -.42, .06), (.36, .62, .24), (.10, 0, 0)); bola((0, -.95, .02), (.25, .36, .17), (.12, 0, 0)); bola((0, -1.18, .12), (.17, .15, .11))
bola((0, -.35, -.34), (.30, .62, .12), (.38, 0, 0)); bola((0, -.82, -.55), (.20, .36, .09), (.42, 0, 0))
for s in (-1, 1):
    bola((s*.27, -.28, .27), (.16, .26, .13), (0, 0, s*.25)); bola((s*.40, .02, -.08), (.18, .36, .26))
    chifre((s*.24, .20, .30), (s*.42, 1.0, .46), .10, (0, 0, .16)); chifre((s*.40, .25, .05), (s*.68, .72, .06), .09, (0, 0, .12)); chifre((s*.40, .20, -.18), (s*.60, .62, -.34), .08, (0, 0, -.10)); chifre((s*.12, -1.12, .16), (s*.34, -.92, .42), .05, (0, 0, .05))
    for k in range(4): chifre((s*(.13+.05*k), -1.10+.22*k, -.08), (s*(.13+.05*k), -1.12+.22*k, -.30), .045, (0, 0, 0))
    for k in range(3): chifre((s*(.10+.05*k), -.98+.22*k, -.50+.08*k), (s*(.10+.05*k), -1.04+.22*k, -.30+.08*k), .035, (0, 0, 0))
for k in range(5): chifre((0, .05+.2*k, .42-.03*k), (0, .28+.2*k, .62-.05*k), .06, (0, 0, 0))
bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]; bpy.ops.object.join(); o = bpy.context.object
m = o.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = .035; m = o.modifiers.new('s', 'SMOOTH'); m.iterations = 3; m = o.modifiers.new('d', 'DECIMATE'); m.ratio = .30
bpy.ops.object.convert(target='MESH'); bpy.ops.object.shade_smooth()
uv = o.data.uv_layers.new(name='UVMap')
for l in o.data.loops: v = o.data.vertices[l.vertex_index].co; uv.data[l.index].uv = (.5+v.y*.05, math.atan2(v.x, v.z)/6.2832+.5)
print('vertices', len(o.data.vertices)); bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format='GLB', export_materials='NONE')

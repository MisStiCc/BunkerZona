# -*- coding: utf-8 -*-
# Превью 16 кандидатов боссов: Workbench 380px, 3/4 ракурс.
import bpy
import os
import math
from mathutils import Vector

HERE = r'E:/StalkerRevert/StalkerRevert/inbox/hunt_bosses_v2/models_raw'
OUT = r'E:/StalkerRevert/StalkerRevert/inbox/hunt_bosses_v2\preview_raw'
os.makedirs(OUT, exist_ok=True)


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def find_fbx(root):
    for dirpath, _, files in os.walk(root):
        for f in files:
            if f.lower().endswith('.fbx'):
                return os.path.join(dirpath, f)
    return None


DIRS = sorted(d for d in os.listdir(HERE) if os.path.isdir(os.path.join(HERE, d)))
for d in DIRS:
    fbx = find_fbx(os.path.join(HERE, d))
    if not fbx:
        print('NO FBX', d)
        continue
    clean()
    try:
        bpy.ops.import_scene.fbx(filepath=fbx)
        meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
        if not meshes:
            print('NO MESH', d)
            continue
        mn = Vector((1e9,) * 3)
        mx = Vector((-1e9,) * 3)
        for m in meshes:
            for c in m.bound_box:
                w = m.matrix_world @ Vector(c)
                mn = Vector(map(min, mn, w))
                mx = Vector(map(max, mx, w))
        dim = max((mx - mn).length, 0.1)
        ctr = (mn + mx) / 2
        az = math.radians(32)
        cam = bpy.data.cameras.new('C')
        cam.lens = 55
        co = bpy.data.objects.new('C', cam)
        bpy.context.scene.collection.objects.link(co)
        dist = dim * 1.15
        dv = Vector((math.sin(az) * dist, -math.cos(az) * dist, dim * 0.08))
        co.location = ctr + dv
        look = (ctr - co.location).normalized()
        co.rotation_euler = look.to_track_quat('-Z', 'Y').to_euler()
        bpy.context.scene.camera = co
        sun = bpy.data.objects.new('S', bpy.data.lights.new('S', 'SUN'))
        sun.data.energy = 2.6
        sun.rotation_euler = (math.radians(55), 0, math.radians(-35))
        bpy.context.scene.collection.objects.link(sun)
        sc = bpy.context.scene
        sc.render.engine = 'BLENDER_WORKBENCH'
        sc.display.shading.color_type = 'TEXTURE'
        sc.display.shading.show_shadows = False
        sc.render.resolution_x = sc.render.resolution_y = 380
        sc.render.image_settings.file_format = 'PNG'
        sc.render.filepath = os.path.join(OUT, d[:36] + '.png')
        bpy.ops.render.render(write_still=True)
        print('PREV OK', d[:36])
    except Exception as e:
        print('PREV FAIL', d[:36], e)
print('PREVIEWS DONE')

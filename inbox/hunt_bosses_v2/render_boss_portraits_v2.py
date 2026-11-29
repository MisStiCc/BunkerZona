# -*- coding: utf-8 -*-
# Портреты боссов v2: Cycles RGBA 840px -> композ 612px (тёмная сцена,
# акцентный свет по боссу, виньетка, рамка). Для ui/cards/bosses/ (слот
# 220px арены) и аватарок.
import bpy
import os
import math
from mathutils import Vector

HERE = r'E:/StalkerRevert/StalkerRevert/inbox/hunt_bosses_v2'
RAW = os.path.join(HERE, 'portrait_raw_v2')
os.makedirs(RAW, exist_ok=True)
BOSSES = ['pozhiratel', 'kostolom', 'tumannitsa', 'stolp', 'hromets', 'mat_bolota']
ACCENT = {
    'pozhiratel': (255, 170, 70), 'kostolom': (200, 190, 160),
    'tumannitsa': (160, 170, 210), 'stolp': (255, 150, 60),
    'hromets': (90, 200, 255), 'mat_bolota': (150, 220, 100),
}


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


for name in BOSSES:
    clean()
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, 'models_anim', name + '_anim.glb'))
    arm = next((o for o in bpy.context.scene.objects if o.type == 'ARMATURE'), None)
    if arm:
        if arm.animation_data is None:
            arm.animation_data_create()
        for a in bpy.data.actions:
            if a.name == 'idle':
                arm.animation_data.action = a
                if arm.animation_data.action_slot is None and len(a.slots):
                    arm.animation_data.action_slot = a.slots[0]
                break
    mn = Vector((1e9,) * 3)
    mx = Vector((-1e9,) * 3)
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            for c in o.bound_box:
                w = o.matrix_world @ Vector(c)
                mn = Vector(map(min, mn, w))
                mx = Vector(map(max, mx, w))
    ctr = (mn + mx) / 2
    dim = max((mx - mn).length, 0.1)
    az = math.radians(30)
    cam = bpy.data.cameras.new('C')
    cam.lens = 55
    co = bpy.data.objects.new('C', cam)
    bpy.context.scene.collection.objects.link(co)
    dist = dim * 1.1
    dv = Vector((math.sin(az) * dist, -math.cos(az) * dist, dim * 0.06))
    co.location = ctr + dv
    look = (ctr - co.location).normalized()
    co.rotation_euler = look.to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.camera = co
    acc = ACCENT[name]
    sun = bpy.data.objects.new('S', bpy.data.lights.new('S', 'SUN'))
    sun.data.energy = 2.4
    sun.rotation_euler = (math.radians(55), 0, math.radians(-35))
    bpy.context.scene.collection.objects.link(sun)
    rim = bpy.data.lights.new('R', 'AREA')
    rim.energy = 320 * dim * dim
    rim.size = dim * 2
    rim.color = tuple(c / 255.0 for c in acc)
    ro = bpy.data.objects.new('R', rim)
    ro.location = ctr + Vector((-dim * 0.8, dim * 1.3, dim * 0.5))
    bpy.context.scene.collection.objects.link(ro)
    ro.rotation_euler = (ctr - ro.location).to_track_quat('-Z', 'Y').to_euler()
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 72
    sc.render.resolution_x = sc.render.resolution_y = 840
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.frame_set(8)
    sc.render.filepath = os.path.join(RAW, name + '.png')
    bpy.ops.render.render(write_still=True)
    print('RAW OK', name)
print('PORTRAITS RAW DONE')

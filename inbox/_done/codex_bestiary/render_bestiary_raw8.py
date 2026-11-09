# -*- coding: utf-8 -*-
# БЕСТИАРИЙ КОДЕКСА: портреты 18 мутантов единым форматом.
# Этап 1 (Blender): прозрачные рендеры 1024px в 3/4 — головы кропнет PIL.
import bpy
import os
import math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, 'portrait_raw')
os.makedirs(RAW, exist_ok=True)
MODELS = r'E:\StalkerRevert\StalkerRevert\models'
ANIMALS = 'E:/StalkerRevert/StalkerRevert/inbox/_done/new_mutants/models_anim'
VANILLA = ['zombie', 'dog_mutant', 'flesh', 'snork_mutant', 'pseudodog',
           'poltergeist', 'controller_mutant', 'bloodsucker', 'pseudogiant']
# химера в игре — ригованная версия
VANILLA_SRC = {m: os.path.join(MODELS, m + '.glb') for m in VANILLA}
VANILLA_SRC['chimera'] = os.path.join(MODELS, 'chimera_rig_anim.glb')
NEW8 = ['kremen', 'rzhavnik', 'sporonosets', 'chrevo', 'iskropluy',
        'kosar', 'mayak', 'horovod']
for m in NEW8:
    VANILLA_SRC[m] = os.path.join(ANIMALS, m + '_anim.glb')


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def render(name, src):
    clean()
    bpy.ops.import_scene.gltf(filepath=src)
    # idle-поза, если есть клип (восьмёрка/химера)
    arm = next((o for o in bpy.context.scene.objects if o.type == 'ARMATURE'), None)
    if arm:
        if arm.animation_data is None:
            arm.animation_data_create()
        for a in bpy.data.actions:
            if 'idle' in a.name.lower():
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
    az = math.radians(28)
    dist = dim * 1.15
    cam = bpy.data.cameras.new('C')
    cam.lens = 60
    co = bpy.data.objects.new('Cam', cam)
    bpy.context.scene.collection.objects.link(co)
    d = Vector((math.sin(az) * dist, -math.cos(az) * dist, dim * 0.05))
    co.location = ctr + d
    look = (ctr - co.location).normalized()
    co.rotation_euler = look.to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.camera = co
    sun = bpy.data.objects.new('Sun', bpy.data.lights.new('S', 'SUN'))
    sun.data.energy = 2.8
    sun.rotation_euler = (math.radians(55), 0, math.radians(-35))
    bpy.context.scene.collection.objects.link(sun)
    fill = bpy.data.lights.new('F', 'AREA')
    fill.energy = 26 * dim * dim
    fill.size = dim * 2
    fo = bpy.data.objects.new('Fill', fill)
    fo.location = ctr + Vector((dim, -dim * 0.5, dim * 0.6))
    bpy.context.scene.collection.objects.link(fo)
    fo.rotation_euler = (ctr - fo.location).to_track_quat('-Z', 'Y').to_euler()
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 48
    sc.render.resolution_x = 1024
    sc.render.resolution_y = 1024
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.frame_set(1)
    sc.render.filepath = os.path.join(RAW, name + '.png')
    bpy.ops.render.render(write_still=True)
    print('RAW OK', name)


VANILLA_SRC = {m: VANILLA_SRC[m] for m in NEW8}
for name, src in VANILLA_SRC.items():
    if not os.path.exists(src):
        print('MISS', name, src)
        continue
    try:
        render(name, src)
    except Exception as e:
        print('RAW FAIL', name, e)
print('BESTIARY RAW DONE')

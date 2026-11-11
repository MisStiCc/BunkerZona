# -*- coding: utf-8 -*-
# Волна 3 v2: карточные/аватарные рендеры ИСХОДНИКОВ Meshy (не дециматка).
# Нормализация как в батче (высота из Y-габарита FBX), прозрачный рендер.
import bpy
import os
import math
from mathutils import Vector

HERE = r'E:/StalkerRevert/StalkerRevert/inbox/mutant_wave3'
RAW = r'E:/StalkerRevert/StalkerRevert/inbox/_done/mutant_wave3/models_raw'
OUT_C = r'E:/StalkerRevert/StalkerRevert/inbox/mutant_wave3/card_raw_v2'
OUT_A = r'E:/StalkerRevert/StalkerRevert/inbox/mutant_wave3/avatar_raw_v2'
os.makedirs(OUT_C, exist_ok=True)
os.makedirs(OUT_A, exist_ok=True)
# (id, подпапка, файл, target_h)
M = [
    ('vagonchik', 'ВАГОНЧИК', 'Meshy_AI_The_Rusted_Hearth_20261108_texture.fbx', 2.2),
    ('zatvor', 'ЗАТВОР', 'Meshy_AI_Rustbound_Sentinel_20261108_texture.fbx', 2.6),
    ('plakun', 'ПЛАКУН', 'Meshy_AI_The_Luminous_Weeping_Willow_20261108_texture.fbx', 3.2),
    ('nastoinik', 'НАСТОЙНИК', 'Meshy_AI_Steampunk_Tea_Sentinel_20261108_texture.fbx', 1.8),
    ('plevun', 'ПЛЕВУН', 'Meshy_AI_Emerald_Marsh_Titan_20261108_texture.fbx', 2.0),
    ('poluden', 'ПОЛУДЕННИК', 'Meshy_AI_Solaris_Crown_Sentinel_20261108_texture.fbx', 2.8),
    ('kostrovik', 'КОСТРОВИК', 'Meshy_AI_Inferno_Ram_20261109_texture.fbx', 2.1),
    ('zvonar', 'ЗВОНАРЬ', 'Meshy_AI_Emerald_Sentinel_20261110_texture.fbx', 2.0),
]


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


for name, sub, fbx, th in M:
    clean()
    path = os.path.join(RAW, sub, fbx[:-4] + '_fbx', fbx)
    bpy.ops.import_scene.fbx(filepath=path)
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    mn = Vector((1e9,) * 3)
    mx = Vector((-1e9,) * 3)
    for m in meshes:
        for c in m.bound_box:
            w = m.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, w))
            mx = Vector(map(max, mx, w))
    # как в батче: высота по Y, лапы на Z=0
    k = th / (mx.y - mn.y)
    for o in bpy.context.scene.objects:
        o.scale = Vector((o.scale.x * k, o.scale.y * k, o.scale.z * k))
        o.location = Vector(((o.location.x - (mn.x + mx.x) / 2) * k,
                             (o.location.y - (mn.y + mx.y) / 2) * k,
                             (o.location.z - mn.z) * k))
    bpy.context.view_layer.update()
    ctr = Vector(((mn.x + mx.x) / 2 * 0, 0, (0 + th) / 2))  # центр по высоте

    def render(az, dist_k, zf, lens, size, out, zb):
        cam = bpy.data.cameras.new('C')
        cam.lens = lens
        co = bpy.data.objects.new('Cam', cam)
        bpy.context.scene.collection.objects.link(co)
        ctrv = Vector((0, 0, th * zf))
        dist = th * dist_k
        d = Vector((math.sin(az) * dist, -math.cos(az) * dist, th * zb))
        co.location = ctrv + d
        look = (ctrv - co.location).normalized()
        co.rotation_euler = look.to_track_quat('-Z', 'Y').to_euler()
        bpy.context.scene.camera = co
        sun = bpy.data.objects.new('S', bpy.data.lights.new('S', 'SUN'))
        sun.data.energy = 2.8
        sun.rotation_euler = (math.radians(55), 0, math.radians(-35))
        bpy.context.scene.collection.objects.link(sun)
        key = bpy.data.lights.new('K', 'AREA')
        key.energy = 240 * th * th
        key.size = th * 2
        ko = bpy.data.objects.new('K', key)
        ko.location = ctrv + Vector((-th, -th * 1.3, th * 0.6))
        bpy.context.scene.collection.objects.link(ko)
        ko.rotation_euler = (ctrv - ko.location).to_track_quat('-Z', 'Y').to_euler()
        sc = bpy.context.scene
        sc.render.engine = 'CYCLES'
        sc.cycles.samples = 96
        sc.render.resolution_x = sc.render.resolution_y = size
        sc.render.film_transparent = True
        sc.render.image_settings.file_format = 'PNG'
        sc.render.image_settings.color_mode = 'RGBA'
        sc.render.filepath = out
        bpy.ops.render.render(write_still=True)
        for o in (co, sun, ko):
            bpy.data.objects.remove(o, do_unlink=True)

    try:
        render(math.radians(30), 1.05, 0.5, 55, 840,
               os.path.join(OUT_C, name + '.png'), 0.05)
        render(math.radians(25), 0.55 * 1.6, 0.62, 55, 320,
               os.path.join(OUT_A, name + '.png'), 0.1)
        print('RAW2 OK', name)
    except Exception as e:
        print('RAW2 FAIL', name, e)
print('RAW2 DONE')

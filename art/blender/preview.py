"""Renders a sheet of views for checking a model. Not used by the game."""
import math
import bpy
from mathutils import Vector


def setup(height, w=520, h=640):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.eevee.taa_render_samples = 16
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    sc.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.36, 0.45, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    for d, e, c in (((-0.6, 0.9, -1.0), 3.2, (1, 0.93, 0.84)), ((0.7, -0.8, -0.1), 2.0, (0.6, 0.75, 1))):
        l = bpy.data.lights.new("sun", "SUN")
        l.energy, l.color, l.angle = e, c, 0.05
        o = bpy.data.objects.new("sun", l)
        o.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(o)
    cam = bpy.data.cameras.new("cam")
    cam.lens = 70
    co = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    return co, height


def shot(cam, path, yaw, height, dist=None, aim=None, pitch=6):
    """yaw 0 looks at the character's right side, as the game camera does."""
    aim = Vector(aim or (0, 0, height * 0.5))
    dist = dist or height * 2.6
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p)))
    cam.location = aim + d * dist
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def sheet(paths, out, cols):
    import numpy as np
    ims = []
    for p in paths:
        im = bpy.data.images.load(p)
        a = np.zeros(im.size[0] * im.size[1] * 4, dtype=np.float32)
        im.pixels.foreach_get(a)
        ims.append(a.reshape(im.size[1], im.size[0], 4))
    while len(ims) % cols:
        ims.append(np.zeros_like(ims[0]))
    rows = [np.concatenate(ims[i:i + cols], axis=1) for i in range(0, len(ims), cols)]
    a = np.concatenate(rows[::-1], axis=0)
    im = bpy.data.images.new("sheet", a.shape[1], a.shape[0])
    im.pixels.foreach_set(a.ravel())
    im.filepath_raw, im.file_format = out, "PNG"
    im.save()

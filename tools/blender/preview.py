"""Snabba granskningsbilder med Eevee."""
import bpy, math, os
from mathutils import Vector
OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'shots', 'blender'))


def stage(res=(560, 640), sky=.55):
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in type(sc.render).bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
    sc.render.resolution_x, sc.render.resolution_y = res; sc.view_settings.view_transform = 'AgX'
    w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value = (.55, .62, .72, 1); bg.inputs[1].default_value = sky
    for rot, e, c, a in (((55, 0, 50), 3.4, (1, .92, .8), .05), ((60, 0, -70), 1.0, (.7, .82, 1), .3), ((70, 0, 190), 2.0, (1, .95, .9), .2)):
        l = bpy.data.lights.new('S', 'SUN'); l.energy = e * .8; l.color = c; l.angle = a; o = bpy.data.objects.new('S', l); o.rotation_euler = [math.radians(v) for v in rot]; sc.collection.objects.link(o)
    try: sc.eevee.use_raytracing = True
    except Exception: pass


def shot(name, eye, target, lens=85):
    sc = bpy.context.scene; cam = bpy.data.objects.get('Cam')
    if not cam: cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens = lens; cam.data.clip_start = .01; cam.location = eye; cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(OUT, name + '.png'); bpy.ops.render.render(write_still=True)

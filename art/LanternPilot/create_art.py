import bpy, math, random
from mathutils import Vector
from pathlib import Path
root = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for c in list(bpy.data.collections):
    if c.name != 'Collection': bpy.data.collections.remove(c)
base=bpy.data.collections.get('Collection'); base.name='Backdrop'
def collection(name):
    c=bpy.data.collections.new(name); bpy.context.scene.collection.children.link(c); return c
lantern=collection('Lantern'); camera_col=collection('Camera')
def mat(name, color):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
    n=m.node_tree.nodes; n.clear(); out=n.new('ShaderNodeOutputMaterial'); em=n.new('ShaderNodeEmission'); em.inputs['Color'].default_value=(*color,1); m.node_tree.links.new(em.outputs[0],out.inputs['Surface']); return m
ink=mat('Ink',(.025,.025,.027)); paper=mat('Paper',(.68,.65,.61)); shade=mat('Paper silhouettes',(.68,.65,.61)); mid=mat('Quiet paper',(.23,.22,.21))
def polygon(name, verts, material, coll=base):
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(verts,[],[list(range(len(verts)))]); mesh.update(); ob=bpy.data.objects.new(name,mesh); coll.objects.link(ob); ob.data.materials.append(material); return ob
# Camera faces XY; backdrop authored as a flat theatre. Coordinates are deliberately editable.
polygon('Night field',[(-12,-6.75,0),(12,-6.75,0),(12,6.75,0),(-12,6.75,0)],ink)
polygon('Ground mark left',[(-10,-5.1,.03),(-9.6,-5.1,.03),(-9.6,-5.13,.03),(-10,-5.13,.03)],paper)
polygon('Ground mark right',[(9,-5.1,.03),(9.4,-5.1,.03),(9.4,-5.13,.03),(9,-5.13,.03)],paper)
# Sparse hand-placed stars
for i,(x,y,s) in enumerate([(-7,4.8,.07),(-4.4,2.8,.045),(-1.7,5.3,.05),(2,3.9,.06),(4.7,5.5,.04),(7,2.8,.05),(8.2,4.6,.075),(-.2,3,.035)]):
    polygon('Star %02d'%i,[(x-s,y,.04),(x,y+s*2,.04),(x+s,y,.04),(x,y-s*2,.04)],paper)
# Lantern modeled in XY with real depth, base at origin, separate named parts.
def cube(name, loc, scale, material):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc); ob=bpy.context.object; ob.name=name; ob.dimensions=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    for c in list(ob.users_collection): c.objects.unlink(ob)
    lantern.objects.link(ob); ob.data.materials.append(material); return ob
cube('Foot',(0,.08,0),(.55,.16,.24),paper)
cube('Post',(0,2.0,0),(.12,3.85,.15),paper)
cube('Arm',(.38,3.88,0),(.85,.12,.15),paper)
cube('Hood',(.77,3.73,0),(.64,.18,.24),paper)
cube('Lamp underside',(.77,3.61,0),(.38,.08,.18),paper)
# Blender XY -> export GLB coordinates converted by exporter to Godot X,Y,Z.
cam_data=bpy.data.cameras.new('Artwork camera'); cam=bpy.data.objects.new('Artwork camera',cam_data); camera_col.objects.link(cam); cam.location=(0,0,30); cam_data.type='ORTHO'; cam_data.ortho_scale=24; bpy.context.scene.camera=cam
scene=bpy.context.scene; scene.render.dither_intensity=0; scene.render.engine='CYCLES'; scene.cycles.samples=1; scene.render.resolution_x=1920; scene.render.resolution_y=1080; scene.render.resolution_percentage=100; scene.render.image_settings.file_format='PNG'; scene.view_settings.view_transform='Standard'; scene.world.color=(0,0,0)
# Keep separate source collections but hide live object during backdrop render.
lantern.hide_render=True
scene.render.filepath=str(root/'backdrop.png'); bpy.ops.render.render(write_still=True)
lantern.hide_render=False
bpy.ops.wm.save_as_mainfile(filepath=str(root/'lantern_pilot.blend'))
bpy.ops.object.select_all(action='DESELECT')
for o in lantern.objects: o.select_set(True)
bpy.context.view_layer.objects.active=lantern.objects[0]
bpy.ops.export_scene.gltf(filepath=str(root/'lantern.glb'),export_format='GLB',use_selection=True,export_yup=False)

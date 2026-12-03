import bpy, bmesh, math
from mathutils import Vector
# Antes de exec: COL_NAME, ROOT_NAME.
col = bpy.data.collections.get(COL_NAME)
if col is None:
    col = bpy.data.collections.new(COL_NAME); bpy.context.scene.collection.children.link(col)
root = bpy.data.objects.get(ROOT_NAME)
if root is None:
    root = bpy.data.objects.new(ROOT_NAME, None); col.objects.link(root)
M = {}
def mat(name, color, rough=0.7, metal=0.0, emit=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = (*color, 1)
    return m

def finish(o, m, subd=0, smooth=True, name=None):
    for c in list(o.users_collection): c.objects.unlink(o)
    col.objects.link(o)
    o.parent = root
    if name: o.name = name
    o.data.materials.clear(); o.data.materials.append(M[m])
    if smooth and o.type == 'MESH':
        for p in o.data.polygons: p.use_smooth = True
    if subd:
        md = o.modifiers.new("Subd", 'SUBSURF'); md.levels = subd; md.render_levels = subd
    return o

def sphere(name, loc, scale, m, subd=1, seg=24, rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg//2, radius=1, location=loc, rotation=rot)
    o = bpy.context.active_object; o.scale = scale
    return finish(o, m, subd, name=name)

def cyl(name, a, b, r1, r2, m, verts=20, subd=0, smooth=True):
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=d.length, location=(a + b) / 2)
    o = bpy.context.active_object
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return finish(o, m, subd, smooth, name)

def torus(name, loc, R, r, m, scale=(1,1,1), rot=(0,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=32, minor_segments=10, location=loc, rotation=rot)
    o = bpy.context.active_object; o.scale = scale
    return finish(o, m, name=name)

def box(name, loc, size, m, rot=(0,0,0), bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object; o.scale = size
    finish(o, m, smooth=False, name=name)
    if bevel:
        bv = o.modifiers.new("Bevel", 'BEVEL'); bv.width = bevel; bv.segments = 2
    return o

def tube(name, pts, m, res=12, caps=True):
    """pts: lista de (punto, radio). Tubo suave que se afina (para cola, cuernos, garras)."""
    c = bpy.data.curves.new(name, 'CURVE'); c.dimensions = '3D'
    c.bevel_depth = 1.0; c.bevel_resolution = 4; c.resolution_u = res; c.use_fill_caps = caps
    sp = c.splines.new('BEZIER'); sp.bezier_points.add(len(pts) - 1)
    for bp, (co, r) in zip(sp.bezier_points, pts):
        bp.co = co; bp.radius = r; bp.handle_left_type = bp.handle_right_type = 'AUTO'
    o = bpy.data.objects.new(name, c); col.objects.link(o); o.parent = root
    c.materials.append(M[m]); return o

def plate(name, loc, normal, size, m="plate"):
    """Placa ósea: cono aplanado que sale en la dirección `normal`."""
    n = Vector(normal).normalized()
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=1, radius2=0, depth=1, location=Vector(loc) + n * size[2] * 0.5)
    o = bpy.context.active_object
    o.scale = (size[0], size[1], size[2])
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(n)
    return finish(o, m, smooth=False, name=name)

def clear(prefix=""):
    for o in list(col.objects):
        if o is not root and o.name.startswith(prefix):
            bpy.data.objects.remove(o, do_unlink=True)

def curves_to_mesh():
    cs = [o for o in col.objects if o.type == 'CURVE']
    if not cs: return
    bpy.ops.object.select_all(action='DESELECT')
    for o in cs: o.select_set(True)
    bpy.context.view_layer.objects.active = cs[0]
    bpy.ops.object.convert(target='MESH')
    for o in cs:
        for p in o.data.polygons: p.use_smooth = True

def loft(name, rings, m, seg=32, cap_top=True, cap_bottom=True, subd=1):
    """rings: lista de (z, rx, ry, y_offset). Malla continua tipo tronco."""
    bm = bmesh.new(); rows = []
    for z, rx, ry, yo in rings:
        rows.append([bm.verts.new((math.cos(i/seg*math.tau)*rx, yo + math.sin(i/seg*math.tau)*ry, z)) for i in range(seg)])
    for r in range(len(rows) - 1):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((rows[r][i], rows[r][j], rows[r+1][j], rows[r+1][i]))
    if cap_bottom: bm.faces.new(list(reversed(rows[0])))
    if cap_top: bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); col.objects.link(o)
    return finish(o, m, subd, name=name)

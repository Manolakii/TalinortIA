# Bocetos de piel de interfaz: mismas piezas (nombre, tamaño y márgenes) que assets/ui/skin/,
# con otros materiales. Uso: blender -b -P ideas_piezas.py -- <idea> <carpeta_salida>
#   idea: cantina | planetas | comic
import bpy, bmesh, math, sys, os, random
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
IDEA, OUT = args[0], args[1]
ONLY = args[2:] if len(args) > 2 else None
os.makedirs(OUT, exist_ok=True)
PX = 0.01
random.seed(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.samples = 64
sc.cycles.use_denoising = True
sc.render.film_transparent = True
sc.render.image_settings.file_format = 'PNG'
sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'
world = bpy.data.worlds.new("W"); sc.world = world; world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
bg.inputs[0].default_value = (0.3, 0.3, 0.32, 1); bg.inputs[1].default_value = 0.5
cam_data = bpy.data.cameras.new("Cam"); cam_data.type = 'ORTHO'
cam = bpy.data.objects.new("Cam", cam_data); sc.collection.objects.link(cam); sc.camera = cam
cam.location = (0, 0, 10)

def light(name, loc, energy, size, color=(1, 0.95, 0.88)):
    d = bpy.data.lights.new(name, 'AREA'); d.energy = energy; d.size = size; d.color = color
    o = bpy.data.objects.new(name, d); sc.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
light("Key", (-4, 5, 6), 520, 5)
light("Fill", (5, -3, 4), 90, 6, (0.8, 0.85, 1.0))
light("Top", (0, 0, 8), 110, 8)

# ---------- Materiales ----------
def principled(name):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; p = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    return m, nt, p

def noisy(name, c0, c1, scale=8, rough=0.7, metal=0.0, bump=0.2, detail=8, stretch=None):
    """Material con ruido entre dos colores (vetas si `stretch`)."""
    m, nt, p = principled(name)
    p.inputs["Metallic"].default_value = metal; p.inputs["Roughness"].default_value = rough
    tex = nt.nodes.new("ShaderNodeTexNoise"); tex.inputs["Scale"].default_value = scale; tex.inputs["Detail"].default_value = detail
    if stretch:
        coord = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = stretch
        nt.links.new(coord.outputs["Object"], mp.inputs[0]); nt.links.new(mp.outputs[0], tex.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.3; ramp.color_ramp.elements[0].color = (*c0, 1)
    ramp.color_ramp.elements[1].position = 0.7; ramp.color_ramp.elements[1].color = (*c1, 1)
    nt.links.new(tex.outputs["Fac"], ramp.inputs[0]); nt.links.new(ramp.outputs[0], p.inputs["Base Color"])
    b = nt.nodes.new("ShaderNodeBump"); b.inputs["Strength"].default_value = bump
    nt.links.new(tex.outputs["Fac"], b.inputs["Height"]); nt.links.new(b.outputs[0], p.inputs["Normal"])
    return m

def emissive(name, color, strength=6.0):
    m, nt, p = principled(name)
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Emission Color"].default_value = (*color, 1); p.inputs["Emission Strength"].default_value = strength
    return m

def flat(name, color):
    """Color plano sin luz (cómic)."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type != 'OUTPUT_MATERIAL': nt.nodes.remove(n)
    out = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
    em = nt.nodes.new("ShaderNodeEmission"); em.inputs[0].default_value = (*color, 1); em.inputs[1].default_value = 1.0
    nt.links.new(em.outputs[0], out.inputs[0])
    return m

def gem_mat():
    m, nt, p = principled("Gema")
    p.inputs["Base Color"].default_value = (0.92, 0.92, 0.92, 1); p.inputs["Roughness"].default_value = 0.08
    p.inputs["Coat Weight"].default_value = 1.0
    p.inputs["Emission Color"].default_value = (1, 1, 1, 1); p.inputs["Emission Strength"].default_value = 0.35
    return m

# ---------- Geometría ----------
def to_col(o, col):
    for c in o.users_collection: c.objects.unlink(o)
    col.objects.link(o); return o

def rounded_rect(bm, w, h, r, z, segs=6):
    pts = []
    for cx, cy, a0 in [(w/2-r, h/2-r, 0), (-w/2+r, h/2-r, 90), (-w/2+r, -h/2+r, 180), (w/2-r, -h/2+r, 270)]:
        for i in range(segs + 1):
            a = math.radians(a0 + 90 * i / segs)
            pts.append(bm.verts.new((cx + r*math.cos(a), cy + r*math.sin(a), z)))
    return pts

def ring(name, w, h, border, depth, r_out, r_in, mat, col, z=0.0, bevel=True):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    ot = rounded_rect(bm, w, h, r_out, z + depth); it = rounded_rect(bm, w-2*border, h-2*border, r_in, z + depth)
    ob = rounded_rect(bm, w, h, r_out, z); ib = rounded_rect(bm, w-2*border, h-2*border, r_in, z)
    n = len(ot)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((ot[i], ot[j], it[j], it[i])); bm.faces.new((ob[j], ob[i], ot[i], ot[j])); bm.faces.new((ib[i], ib[j], it[j], it[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); col.objects.link(o); o.data.materials.append(mat)
    if bevel:
        b = o.modifiers.new("B", 'BEVEL'); b.width = min(border*0.3, depth*0.3, 0.02); b.segments = 2; b.limit_method = 'ANGLE'
    for f in o.data.polygons: f.use_smooth = True
    return o

def plate(name, w, h, r, z, mat, col, depth=0.02):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    bm.faces.new(rounded_rect(bm, w, h, r, z + depth)); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); col.objects.link(o); o.data.materials.append(mat); return o

def sphere(x, y, z, r, mat, col, sz=0.55):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, z), segments=20, ring_count=10)
    o = bpy.context.active_object; o.scale.z = sz; to_col(o, col); o.data.materials.append(mat); bpy.ops.object.shade_smooth(); return o

def cyl(x, y, z, r, depth, mat, col, rot=(0, 0, 0), verts=24):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=(x, y, z), rotation=rot, vertices=verts)
    o = bpy.context.active_object; to_col(o, col); o.data.materials.append(mat); bpy.ops.object.shade_smooth(); return o

def torus(x, y, z, R, r, mat, col, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, location=(x, y, z), rotation=rot, major_segments=64, minor_segments=12)
    o = bpy.context.active_object; to_col(o, col); o.data.materials.append(mat); bpy.ops.object.shade_smooth(); return o

def box(x, y, z, sx, sy, sz, mat, col, rot=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z), rotation=(0, 0, rot))
    o = bpy.context.active_object; o.scale = (sx, sy, sz); to_col(o, col); o.data.materials.append(mat)
    b = o.modifiers.new("B", 'BEVEL'); b.width = min(sx, sy, sz) * 0.2; b.segments = 2
    return o

def tube_rect(name, w, h, r_corner, thick, mat, col, z):
    """Tubo (neón, soga) siguiendo un rectángulo redondeado."""
    cu = bpy.data.curves.new(name, 'CURVE'); cu.dimensions = '3D'
    sp = cu.splines.new('POLY')
    bm = bmesh.new(); pts = rounded_rect(bm, w, h, r_corner, z, 8); co = [v.co.copy() for v in pts]; bm.free()
    sp.points.add(len(co) - 1)
    for i, c in enumerate(co): sp.points[i].co = (c.x, c.y, c.z, 1)
    sp.use_cyclic_u = True
    cu.bevel_depth = thick; cu.bevel_resolution = 4
    o = bpy.data.objects.new(name, cu); col.objects.link(o); o.data.materials.append(mat); return o

def rope_rect(name, w, h, r_corner, thick, mat, col, z):
    o = tube_rect(name, w, h, r_corner, thick, mat, col, z)
    return o

def new_col(name):
    col = bpy.data.collections.new(name); sc.collection.children.link(col); return col

def render(col, name, w_px, h_px):
    if ONLY and name not in ONLY: return
    for c in bpy.data.collections: c.hide_render = c != col
    sc.render.resolution_x = w_px; sc.render.resolution_y = h_px
    cam_data.ortho_scale = max(w_px, h_px) * PX
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)

GEM = gem_mat()

# Tamaños fijos de cada pieza (iguales a assets/ui/skin).
SIZES = {"panel": (320, 180, 18), "panel_chico": (200, 120, 12)}

# ============================================================ CANTINA (Birig Bamba)
def build_cantina():
    steel = noisy("Chapa", (0.08, 0.09, 0.11), (0.24, 0.26, 0.29), scale=40, rough=0.45, metal=0.9, bump=0.3)
    dark = noisy("ChapaOscura", (0.012, 0.014, 0.022), (0.03, 0.035, 0.05), scale=14, rough=0.7, metal=0.3, bump=0.15)
    enamel = noisy("Enlozado", (0.82, 0.76, 0.6), (0.95, 0.9, 0.78), scale=6, rough=0.25, bump=0.05)
    pink = emissive("NeonRosa", (1.0, 0.25, 0.75), 9); cyan = emissive("NeonCian", (0.2, 0.95, 1.0), 9)
    rivet = noisy("Remache", (0.3, 0.3, 0.32), (0.6, 0.6, 0.62), scale=80, rough=0.3, metal=1.0)

    def frame(name, w, h, border, neon):
        col = new_col(name); W, H, B = w*PX, h*PX, border*PX; inset = 8*PX
        plate(name+"_f", W-2*inset, H-2*inset, 4*PX, 0, dark, col)
        ring(name+"_m", W-2*inset, H-2*inset, B, 0.05, 4*PX, 2*PX, steel, col)
        tube_rect(name+"_n", W-2*inset-2*B-6*PX, H-2*inset-2*B-6*PX, 6*PX, 2.2*PX, neon, col, 0.03)
        # Remaches cada 16 px por el borde.
        ex, ey = W/2-inset-B/2, H/2-inset-B/2
        k = 0
        while -ex + k*16*PX <= ex + 1e-6:
            for sy in (-1, 1): sphere(-ex + k*16*PX, sy*ey, 0.05, 2.6*PX, rivet, col)
            k += 1
        k = 1
        while -ey + k*16*PX < ey - 1e-6:
            for sx in (-1, 1): sphere(sx*ex, -ey + k*16*PX, 0.05, 2.6*PX, rivet, col)
            k += 1
        render(col, name, w, h)
    frame("panel", 320, 180, 18, pink)
    frame("panel_chico", 200, 120, 13, cyan)

    col = new_col("slot"); S = 96*PX
    ring("slot", S-6*PX, S-6*PX, 9*PX, 0.05, 5*PX, 3*PX, steel, col)
    tube_rect("slot_n", S-26*PX, S-26*PX, 4*PX, 1.6*PX, cyan, col, 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1): sphere(sx*(S/2-7.5*PX), sy*(S/2-7.5*PX), 0.05, 3*PX, rivet, col)
    render(col, "slot", 96, 96)

    col = new_col("barra")
    ring("barra", 236*PX, 26*PX, 5*PX, 0.04, 12*PX, 7*PX, steel, col)
    render(col, "barra", 240, 30)

    col = new_col("aro_retrato"); R = 80*PX
    torus(0, 0, 0, R-13*PX, 9*PX, steel, col)
    torus(0, 0, 0.1, R-22*PX, 2.4*PX, pink, col)
    for k in range(12):
        a = math.radians(30*k)
        if k != 9: sphere(math.cos(a)*(R-5*PX), math.sin(a)*(R-5*PX), 0.05, 2.6*PX, rivet, col)
    cyl(0, -(R-13*PX), 0.04, 13*PX, 0.06, dark, col)
    render(col, "aro_retrato", 160, 160)

    col = new_col("gema")
    sphere(0, 0, 0, 24*PX, GEM, col, 0.8)
    render(col, "gema", 64, 64)

    # Cartel enlozado con borde de neón y tornillos en las puntas.
    col = new_col("cartel"); W, H = 420*PX, 72*PX
    plate("cartel_f", W-30*PX, H-8*PX, 10*PX, 0, enamel, col, 0.03)
    ring("cartel_m", W-30*PX, H-8*PX, 5*PX, 0.05, 10*PX, 6*PX, steel, col)
    tube_rect("cartel_n", W-48*PX, H-18*PX, 6*PX, 1.3*PX, emissive("NeonSuave", (1.0, 0.3, 0.7), 2.5), col, 0.07)
    for sx in (-1, 1):
        sphere(sx*(W/2-26*PX), 0, 0.06, 4*PX, rivet, col)
    render(col, "cartel", 420, 72)

    col = new_col("placa"); W, H = 240*PX, 48*PX
    plate("placa_f", W-6*PX, H-6*PX, 4*PX, 0, dark, col)
    ring("placa_m", W-6*PX, H-6*PX, 5*PX, 0.045, 4*PX, 2*PX, steel, col)
    box(0, -(H/2-9*PX), 0.05, W-40*PX, 2.4*PX, 2*PX, cyan, col)
    render(col, "placa", 240, 48)

# ============================================================ PLANETAS (un material por cultura)
def build_planetas():
    wood = noisy("Madera", (0.22, 0.12, 0.05), (0.48, 0.3, 0.14), scale=3, rough=0.8, bump=0.4, stretch=(1, 14, 1))
    rope = noisy("Soga", (0.45, 0.35, 0.2), (0.75, 0.62, 0.4), scale=30, rough=0.9, bump=0.5)
    bone = noisy("Hueso", (0.75, 0.7, 0.58), (0.95, 0.92, 0.82), scale=12, rough=0.6, bump=0.2)
    stone = noisy("PiedraUwey", (0.42, 0.4, 0.36), (0.68, 0.65, 0.58), scale=10, rough=0.8, bump=0.35)
    gold = noisy("OroUwey", (0.55, 0.38, 0.08), (0.95, 0.75, 0.3), scale=40, rough=0.3, metal=1.0, bump=0.1)
    lacquer = noisy("LacaGucci", (0.015, 0.01, 0.02), (0.05, 0.03, 0.07), scale=5, rough=0.15, bump=0.02)
    violet = emissive("VioletaSombra", (0.55, 0.2, 1.0), 4)
    scrap = noisy("ChatarraPipo", (0.14, 0.17, 0.1), (0.3, 0.34, 0.2), scale=25, rough=0.55, metal=0.7, bump=0.4)
    hazard = noisy("Peligro", (0.9, 0.7, 0.05), (1.0, 0.8, 0.1), scale=5, rough=0.5)
    leather = noisy("Cuero", (0.18, 0.09, 0.04), (0.38, 0.2, 0.09), scale=20, rough=0.55, bump=0.35)
    stitch = noisy("Costura", (0.8, 0.7, 0.5), (0.9, 0.8, 0.6), scale=5, rough=0.8)
    steel = noisy("Acero", (0.3, 0.3, 0.32), (0.65, 0.65, 0.68), scale=60, rough=0.3, metal=1.0)
    moss = noisy("Musgo", (0.12, 0.25, 0.08), (0.25, 0.45, 0.12), scale=30, rough=0.9, bump=0.6)
    shroom = emissive("Hongo", (0.3, 0.95, 0.8), 2.5)
    neon = emissive("NeonBirig", (1.0, 0.3, 0.75), 8)
    slate = noisy("Fondo", (0.03, 0.028, 0.03), (0.07, 0.065, 0.07), scale=9, rough=0.85, bump=0.1)

    def base(col, W, H, B, frame_mat, inset=8*PX, back=slate):
        plate(col.name+"_f", W-2*inset, H-2*inset, 4*PX, 0, back, col)
        return ring(col.name+"_m", W-2*inset, H-2*inset, B, 0.06, 5*PX, 2*PX, frame_mat, col)

    def along(W, H, inset, B, step, fn, skip=26):
        ex, ey = W/2-inset-B/2, H/2-inset-B/2
        x = -ex + step
        while x < ex - skip*PX:
            if x > -ex + skip*PX:
                fn(x, ey, 0); fn(x, -ey, 0)
            x += step
        y = -ey + step
        while y < ey - skip*PX:
            if y > -ey + skip*PX:
                fn(ex, y, 1); fn(-ex, y, 1)
            y += step
        return ex, ey

    def panel_tali(name, w, h, b):
        col = new_col(name); W, H, B = w*PX, h*PX, b*PX
        base(col, W, H, B, wood)
        rope_rect(name+"_s", W-16*PX-B, H-16*PX-B, 6*PX, 2.6*PX, rope, col, 0.07)
        ex, ey = W/2-8*PX-B/2, H/2-8*PX-B/2
        for sx in (-1, 1):
            for sy in (-1, 1):
                sphere(sx*ex, sy*ey, 0.08, 9*PX, bone, col, 0.5)
                torus(sx*ex, sy*ey, 0.06, 9*PX, 2.4*PX, rope, col)
        render(col, name, w, h)

    def panel_agucci(name, w, h, b):
        col = new_col(name); W, H, B = w*PX, h*PX, b*PX
        base(col, W, H, B, lacquer)
        tube_rect(name+"_v", W-16*PX-B*2+8*PX, H-16*PX-B*2+8*PX, 3*PX, 1.2*PX, violet, col, 0.04)
        tube_rect(name+"_o", W-16*PX, H-16*PX, 5*PX, 1.4*PX, gold, col, 0.07)
        ex, ey = W/2-8*PX-B/2, H/2-8*PX-B/2
        for sx in (-1, 1):
            for sy in (-1, 1):
                bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=10*PX, radius2=0, depth=0.06, location=(sx*ex, sy*ey, 0.07))
                to_col(bpy.context.active_object, col).data.materials.append(gold)
        render(col, name, w, h)

    def panel_maestro(name, w, h, b):
        col = new_col(name); W, H, B = w*PX, h*PX, b*PX
        base(col, W, H, B, stone)
        along(W, H, 8*PX, B, 18*PX, lambda x, y, v: box(x, y, 0.065, 5*PX, 5*PX, 2*PX, gold, col, math.radians(45)))
        ex, ey = W/2-8*PX-B/2, H/2-8*PX-B/2
        for sx in (-1, 1):
            for sy in (-1, 1):
                cyl(sx*ex, sy*ey, 0.07, 11*PX, 0.04, gold, col)
                sphere(sx*ex, sy*ey, 0.09, 5*PX, stone, col)
        render(col, name, w, h)

    def panel_pipo(name, w, h, b):
        col = new_col(name); W, H, B = w*PX, h*PX, b*PX
        base(col, W, H, B, scrap)
        along(W, H, 8*PX, B, 14*PX, lambda x, y, v: sphere(x, y, 0.065, 2.4*PX, steel, col))
        # Cinta de peligro en la esquina de arriba a la izquierda (y su par abajo a la derecha).
        ex, ey = W/2-8*PX-B/2, H/2-8*PX-B/2
        for sx, sy in ((-1, 1), (1, -1)):
            for k in range(3):
                box(sx*(ex - 0*PX), sy*ey, 0.07 + 0.001*k, B*0.9, B*0.9, 1*PX, hazard if k % 2 == 0 else scrap, col)
        for sx in (-1, 1):
            for sy in (-1, 1):
                cyl(sx*ex, sy*ey, 0.08, 8*PX, 0.03, steel, col, verts=6)
        render(col, name, w, h)

    def panel_croco(name, w, h, b):
        col = new_col(name); W, H, B = w*PX, h*PX, b*PX
        base(col, W, H, B, leather)
        along(W, H, 8*PX, B, 10*PX, lambda x, y, v: box(x, y, 0.065, 4*PX if v == 0 else 1.2*PX, 1.2*PX if v == 0 else 4*PX, 1*PX, stitch, col))
        ex, ey = W/2-8*PX-B/2, H/2-8*PX-B/2
        for sx in (-1, 1):
            for sy in (-1, 1):
                ring(name+"_h", 18*PX, 14*PX, 2.5*PX, 0.03, 2*PX, 1*PX, steel, col, 0.06).location = (sx*ex, sy*ey, 0)
        render(col, name, w, h)

    def panel_champaka(name, w, h, b):
        col = new_col(name); W, H, B = w*PX, h*PX, b*PX
        base(col, W, H, B, wood)
        along(W, H, 8*PX, B, 22*PX, lambda x, y, v: sphere(x + random.uniform(-3, 3)*PX, y, 0.07, random.uniform(3, 5)*PX, moss, col, 0.4))
        ex, ey = W/2-8*PX-B/2, H/2-8*PX-B/2
        for sx in (-1, 1):
            for sy in (-1, 1):
                cyl(sx*ex, sy*ey, 0.07, 3*PX, 0.05, bone, col)
                sphere(sx*ex, sy*ey, 0.11, 10*PX, shroom, col, 0.45)
        render(col, name, w, h)

    # Común: remiendo de culturas (madera arriba, piedra abajo, chapa a los costados, neón en una esquina).
    def panel_mix(name, w, h, b):
        col = new_col(name); W, H, B = w*PX, h*PX, b*PX; inset = 8*PX
        plate(name+"_f", W-2*inset, H-2*inset, 4*PX, 0, slate, col)
        ex, ey = W/2-inset-B/2, H/2-inset-B/2
        box(0, ey, 0.03, W-2*inset, B, 0.06, wood, col)
        box(0, -ey, 0.03, W-2*inset, B, 0.06, stone, col)
        box(ex, 0, 0.035, B, H-2*inset-2*B, 0.05, scrap, col)
        box(-ex, 0, 0.035, B, H-2*inset-2*B, 0.05, leather, col)
        cyl(-ex, ey, 0.07, B*0.75, 0.04, gold, col)
        sphere(ex, ey, 0.08, B*0.5, bone, col, 0.6)
        cyl(ex, -ey, 0.07, B*0.6, 0.03, steel, col, verts=6)
        sphere(-ex, -ey, 0.08, B*0.55, shroom, col, 0.5)
        torus(-ex, ey, 0.09, B*0.5, 1.6*PX, neon, col)
        render(col, name, w, h)

    for nm, fn in (("panel.tali", panel_tali), ("panel.agucci", panel_agucci), ("panel.maestro", panel_maestro),
                   ("panel.pipo", panel_pipo), ("panel.croco", panel_croco), ("panel.champaka", panel_champaka)):
        fn(nm, 320, 180, 18)
    panel_mix("panel", 320, 180, 18)
    panel_mix("panel_chico", 200, 120, 13)

    col = new_col("slot"); S = 96*PX
    ring("slot", S-6*PX, S-6*PX, 9*PX, 0.05, 4*PX, 2*PX, wood, col)
    for sx in (-1, 1):
        for sy in (-1, 1): sphere(sx*(S/2-7.5*PX), sy*(S/2-7.5*PX), 0.06, 3.2*PX, gold, col)
    render(col, "slot", 96, 96)

    col = new_col("barra")
    ring("barra", 236*PX, 26*PX, 5*PX, 0.04, 12*PX, 7*PX, stone, col)
    render(col, "barra", 240, 30)

    col = new_col("aro_retrato"); R = 80*PX
    torus(0, 0, 0, R-13*PX, 9*PX, wood, col)
    torus(0, 0, 0.05, R-13*PX, 3*PX, rope, col)
    for k, mat in enumerate([gold, bone, steel, shroom]):
        a = math.radians(45 + 90*k)
        sphere(math.cos(a)*(R-13*PX), math.sin(a)*(R-13*PX), 0.08, 6*PX, mat, col, 0.6)
    cyl(0, -(R-13*PX), 0.05, 13*PX, 0.05, stone, col)
    render(col, "aro_retrato", 160, 160)

    col = new_col("gema")
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=26*PX, radius2=14*PX, depth=0.12)
    to_col(bpy.context.active_object, col).data.materials.append(GEM)
    render(col, "gema", 64, 64)

    # Cartel: tabla de madera clara con puntas de metal, soga y un clavo de neón.
    light_wood = noisy("MaderaClara", (0.62, 0.46, 0.28), (0.85, 0.7, 0.48), scale=3, rough=0.8, bump=0.3, stretch=(1, 12, 1))
    col = new_col("cartel"); W, H = 420*PX, 72*PX
    box(0, 0, 0.0, W-40*PX, H-12*PX, 0.04, light_wood, col)
    for sx in (-1, 1):
        box(sx*(W/2-28*PX), 0, 0.03, 22*PX, H-4*PX, 0.07, scrap, col)
        sphere(sx*(W/2-28*PX), H*0.25, 0.08, 3*PX, steel, col)
        sphere(sx*(W/2-28*PX), -H*0.25, 0.08, 3*PX, steel, col)
        torus(sx*(W/2-44*PX), 0, 0.03, 6*PX, 2*PX, rope, col, rot=(math.radians(90), 0, 0))
    render(col, "cartel", 420, 72)

    col = new_col("placa"); W, H = 240*PX, 48*PX
    plate("placa_f", W-6*PX, H-6*PX, 4*PX, 0, slate, col)
    ring("placa_m", W-6*PX, H-6*PX, 5*PX, 0.045, 4*PX, 2*PX, stone, col)
    for sx in (-1, 1): sphere(sx*(W/2-7*PX), 0, 0.05, 3*PX, gold, col)
    render(col, "placa", 240, 48)

# ============================================================ CÓMIC
def build_comic():
    ink = flat("Tinta", (0.03, 0.02, 0.04))
    night = flat("Noche", (0.07, 0.08, 0.15))
    night2 = flat("Noche2", (0.1, 0.11, 0.2))
    cream = flat("Crema", (0.98, 0.9, 0.7))
    orange = flat("Naranja", (0.96, 0.58, 0.16))
    teal = flat("Turquesa", (0.15, 0.72, 0.66))
    white = flat("Blanco", (1, 1, 1))
    sc.cycles.samples = 8

    def rect(name, w, h, r, z, mat, col, dx=0.0, dy=0.0):
        o = plate(name, w, h, r, z, mat, col, 0.0); o.location = (dx, dy, 0); return o

    def annulus(name, R, r, z, mat, col, dx=0.0, dy=0.0):
        me = bpy.data.meshes.new(name); bm = bmesh.new(); n = 64
        if r <= 0:
            bm.faces.new([bm.verts.new((dx + R*math.cos(2*math.pi*i/n), dy + R*math.sin(2*math.pi*i/n), z)) for i in range(n)])
        else:
            outer = [bm.verts.new((dx + R*math.cos(2*math.pi*i/n), dy + R*math.sin(2*math.pi*i/n), z)) for i in range(n)]
            inner = [bm.verts.new((dx + r*math.cos(2*math.pi*i/n), dy + r*math.sin(2*math.pi*i/n), z)) for i in range(n)]
            for i in range(n):
                j = (i + 1) % n; bm.faces.new((outer[i], outer[j], inner[j], inner[i]))
        bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new(name, me); col.objects.link(o); o.data.materials.append(mat); return o

    def hollow(name, w, h, border, r, z, mat, col, dx=0.0, dy=0.0):
        o = ring(name, w, h, border, 0.0001, r, max(r - border, 1*PX), mat, col, z, bevel=False)
        o.location = (dx, dy, 0); return o

    def frame(name, w, h, band):
        col = new_col(name); W, H = (w-20)*PX, (h-20)*PX; S = 5*PX
        rect(name+"_s", W, H, 4*PX, 0.00, ink, col, S, -S)
        rect(name+"_o", W, H, 4*PX, 0.01, ink, col)
        rect(name+"_b", W-8*PX, H-8*PX, 3*PX, 0.02, orange, col)
        rect(name+"_i", W-8*PX-2*band*PX, H-8*PX-2*band*PX, 3*PX, 0.03, ink, col)
        rect(name+"_f", W-14*PX-2*band*PX, H-14*PX-2*band*PX, 2*PX, 0.04, night, col)
        hollow(name+"_c", W-24*PX-2*band*PX, H-24*PX-2*band*PX, 1.6*PX, 2*PX, 0.05, cream, col)
        for k in range(3):
            rect(name+"_r%d" % k, 6*PX, 2*PX, 1*PX, 0.06, cream, col, -W/2 + (14 + 9*k)*PX, H/2 - 4*PX - band*PX*0.5)
        render(col, name, w, h)
    frame("panel", 320, 180, 9)
    frame("panel_chico", 200, 120, 6)

    col = new_col("slot"); S = 84*PX
    hollow("slot_s", S, S, 10*PX, 4*PX, 0.0, ink, col, 4*PX, -4*PX)
    hollow("slot_o", S, S, 10*PX, 4*PX, 0.01, ink, col)
    hollow("slot_c", S-6*PX, S-6*PX, 4*PX, 3*PX, 0.02, cream, col)
    render(col, "slot", 96, 96)

    col = new_col("barra")
    hollow("barra_o", 236*PX, 26*PX, 5*PX, 12*PX, 0.01, ink, col)
    hollow("barra_c", 232*PX, 22*PX, 1.6*PX, 10*PX, 0.02, cream, col)
    render(col, "barra", 240, 30)

    col = new_col("aro_retrato"); R = 74*PX
    annulus("aro_s", R, R-18*PX, 0.0, ink, col, 4*PX, -4*PX)
    annulus("aro_o", R, R-18*PX, 0.01, ink, col)
    annulus("aro_b", R-4*PX, R-14*PX, 0.02, orange, col)
    annulus("aro_c", R-8*PX, R-10*PX, 0.03, cream, col)
    annulus("aro_e", 15*PX, 0, 0.04, ink, col, 0, -(R-9*PX))
    render(col, "aro_retrato", 160, 160)

    col = new_col("gema")
    annulus("g_o", 22*PX, 0, 0.0, ink, col)
    annulus("g_w", 17*PX, 0, 0.01, white, col)
    render(col, "gema", 64, 64)

    col = new_col("cartel"); W, H = 420*PX, 72*PX
    def ribbon(name, grow, z, mat, dx=0.0, dy=0.0):
        me = bpy.data.meshes.new(name); bm = bmesh.new()
        hw, hh = W/2 - 8*PX + grow, H/2 - 12*PX + grow
        pts = [(-hw, hh), (hw, hh), (hw - 22*PX, 0), (hw, -hh), (-hw, -hh), (-hw + 22*PX, 0)]
        bm.faces.new([bm.verts.new((x + dx, y + dy, z)) for x, y in pts]); bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new(name, me); col.objects.link(o); o.data.materials.append(mat); return o
    ribbon("c_s", 4*PX, 0.0, ink, 5*PX, -5*PX)
    ribbon("c_o", 4*PX, 0.01, ink)
    ribbon("c_f", 0, 0.02, cream)
    render(col, "cartel", 420, 72)

    col = new_col("placa"); W, H = 228*PX, 38*PX
    rect("p_s", W, H, 3*PX, 0.0, ink, col, 4*PX, -4*PX)
    rect("p_o", W, H, 3*PX, 0.01, ink, col)
    rect("p_b", W-6*PX, H-6*PX, 2*PX, 0.02, teal, col)
    rect("p_f", W-12*PX, H-12*PX, 2*PX, 0.03, night2, col)
    render(col, "placa", 240, 48)

{"cantina": build_cantina, "planetas": build_planetas, "comic": build_comic}[IDEA]()

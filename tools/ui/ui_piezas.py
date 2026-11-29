# Piezas de interfaz (estilo B: bronce grabado; cartel estilo C: pergamino) renderizadas con
# fondo transparente. Uso: blender -b -P ui_piezas.py -- <carpeta_salida> [solo_esta]
import bpy, bmesh, math, sys, os
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
ONLY = args[1:] if len(args) > 1 else None
os.makedirs(OUT, exist_ok=True)
PX = 0.01  # 1 px = 0.01 unidades

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.samples = 96
sc.cycles.use_denoising = True
sc.render.film_transparent = True
sc.render.image_settings.file_format = 'PNG'
sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'
sc.view_settings.look = 'None'
try:
    sc.cycles.device = 'GPU'
except Exception:
    pass

world = bpy.data.worlds.new("W"); sc.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
bg.inputs[0].default_value = (0.32, 0.3, 0.28, 1); bg.inputs[1].default_value = 0.6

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

# --- Materiales ---
def principled(name):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; p = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    return m, nt, p

def bronze(name="Bronce", base=(0.50, 0.30, 0.13), dark=(0.06, 0.035, 0.015)):
    m, nt, p = principled(name)
    p.inputs["Metallic"].default_value = 1.0
    # Desgaste: los bordes (pointiness / AO) más claros, los huecos oscuros.
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.08
    noise = nt.nodes.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = 60; noise.inputs["Detail"].default_value = 8
    mix_n = nt.nodes.new("ShaderNodeMath"); mix_n.operation = 'MULTIPLY'
    nt.links.new(ao.outputs["AO"], mix_n.inputs[0]); nt.links.new(noise.outputs["Fac"], mix_n.inputs[1])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.2; ramp.color_ramp.elements[0].color = (*dark, 1)
    ramp.color_ramp.elements[1].position = 0.55; ramp.color_ramp.elements[1].color = (*base, 1)
    hi = ramp.color_ramp.elements.new(0.8); hi.color = (min(base[0] * 1.7, 1), min(base[1] * 1.7, 1), min(base[2] * 1.6, 1), 1)
    nt.links.new(mix_n.outputs[0], ramp.inputs[0]); nt.links.new(ramp.outputs[0], p.inputs["Base Color"])
    rough = nt.nodes.new("ShaderNodeMapRange"); rough.inputs[3].default_value = 0.55; rough.inputs[4].default_value = 0.28
    nt.links.new(noise.outputs["Fac"], rough.inputs[0]); nt.links.new(rough.outputs[0], p.inputs["Roughness"])
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.25; bump.inputs["Distance"].default_value = 0.004
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs[0], p.inputs["Normal"])
    return m

def slate(name="Pizarra", color=(0.055, 0.05, 0.05)):
    m, nt, p = principled(name)
    p.inputs["Roughness"].default_value = 0.85
    noise = nt.nodes.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = 9; noise.inputs["Detail"].default_value = 10
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (color[0] * 0.7, color[1] * 0.7, color[2] * 0.7, 1)
    ramp.color_ramp.elements[1].color = (color[0] * 1.6, color[1] * 1.55, color[2] * 1.5, 1)
    nt.links.new(noise.outputs["Fac"], ramp.inputs[0]); nt.links.new(ramp.outputs[0], p.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.15
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs[0], p.inputs["Normal"])
    return m

def parchment(name="Pergamino"):
    m, nt, p = principled(name)
    p.inputs["Roughness"].default_value = 0.9
    noise = nt.nodes.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = 4; noise.inputs["Detail"].default_value = 12
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.3; ramp.color_ramp.elements[0].color = (0.42, 0.27, 0.13, 1)
    ramp.color_ramp.elements[1].position = 0.7; ramp.color_ramp.elements[1].color = (0.80, 0.63, 0.40, 1)
    nt.links.new(noise.outputs["Fac"], ramp.inputs[0]); nt.links.new(ramp.outputs[0], p.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.2
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs[0], p.inputs["Normal"])
    return m

def gem_mat(name="Gema"):
    m, nt, p = principled(name)
    p.inputs["Base Color"].default_value = (0.92, 0.92, 0.92, 1)
    p.inputs["Roughness"].default_value = 0.08
    p.inputs["Coat Weight"].default_value = 1.0
    p.inputs["Emission Color"].default_value = (1, 1, 1, 1); p.inputs["Emission Strength"].default_value = 0.25
    return m

BRONZE = bronze()
BRONZE_DARK = bronze("BronceOscuro", (0.28, 0.17, 0.08), (0.04, 0.025, 0.01))
SLATE = slate(color=(0.028, 0.026, 0.028))
PARCH = parchment()
GEM = gem_mat()

# --- Geometría ---
def link(obj, col):
    col.objects.link(obj); return obj

def rounded_rect(bm, w, h, r, z, segs=4):
    """Vértices de un rectángulo con esquinas redondeadas (sentido antihorario)."""
    pts = []
    corners = [(w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)]
    for cx, cy, a0 in corners:
        for i in range(segs + 1):
            a = math.radians(a0 + 90 * i / segs)
            pts.append(bm.verts.new((cx + r * math.cos(a), cy + r * math.sin(a), z)))
    return pts

def ring_mesh(name, w, h, border, depth, r_out, r_in, mat, col, z=0.0):
    """Marco rectangular hueco (como un anillo) con bisel."""
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    segs = 6
    outer_t = rounded_rect(bm, w, h, r_out, z + depth, segs)
    inner_t = rounded_rect(bm, w - 2 * border, h - 2 * border, r_in, z + depth, segs)
    outer_b = rounded_rect(bm, w, h, r_out, z, segs)
    inner_b = rounded_rect(bm, w - 2 * border, h - 2 * border, r_in, z, segs)
    n = len(outer_t)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((outer_t[i], outer_t[j], inner_t[j], inner_t[i]))
        bm.faces.new((outer_b[j], outer_b[i], outer_t[i], outer_t[j]))
        bm.faces.new((inner_b[i], inner_b[j], inner_t[j], inner_t[i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); link(o, col)
    o.data.materials.append(mat)
    bev = o.modifiers.new("Bevel", 'BEVEL'); bev.width = min(border * 0.3, depth * 0.3, 0.02); bev.segments = 2; bev.limit_method = "ANGLE"; bev.harden_normals = False
    for f in o.data.polygons: f.use_smooth = True
    return o

def plate(name, w, h, r, z, mat, col, depth=0.02):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    top = rounded_rect(bm, w, h, r, z + depth, 6); bm.faces.new(top)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); link(o, col); o.data.materials.append(mat); return o

def stud(name, x, y, z, rad, col, mat=None, height=None):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=rad, location=(x, y, z), segments=24, ring_count=12)
    o = bpy.context.active_object; o.name = name
    o.scale.z = 0.55 if height is None else height
    for c in o.users_collection: c.objects.unlink(o)
    col.objects.link(o); o.data.materials.append(mat or BRONZE)
    bpy.ops.object.shade_smooth()
    return o

def corner_boss(x, y, z, rad, col, gem=False):
    """Adorno de esquina: disco de bronce con un anillo y un remache (o gema) en el medio."""
    bpy.ops.mesh.primitive_cylinder_add(radius=rad, depth=0.06, location=(x, y, z), vertices=32)
    d = bpy.context.active_object
    for c in d.users_collection: c.objects.unlink(d)
    col.objects.link(d); d.data.materials.append(BRONZE_DARK)
    b = d.modifiers.new("B", 'BEVEL'); b.width = rad * 0.25; b.segments = 3
    bpy.ops.mesh.primitive_torus_add(major_radius=rad * 0.72, minor_radius=rad * 0.12, location=(x, y, z + 0.035))
    t = bpy.context.active_object
    for c in t.users_collection: c.objects.unlink(t)
    col.objects.link(t); t.data.materials.append(BRONZE); bpy.ops.object.shade_smooth()
    if gem:
        stud("g", x, y, z + 0.04, rad * 0.45, col, GEM, 0.6)
    else:
        stud("s", x, y, z + 0.04, rad * 0.32, col)
    # Muescas tribales: 3 triangulitos hacia afuera.
    for k in range(3):
        a = math.radians(45 + 120 * k)
        stud("m", x + math.cos(a) * rad * 1.05, y + math.sin(a) * rad * 1.05, z, rad * 0.16, col, BRONZE_DARK)

def new_col(name):
    col = bpy.data.collections.new(name); sc.collection.children.link(col); return col

def render(col, name, w_px, h_px):
    if ONLY and name not in ONLY:
        return
    for c in bpy.data.collections:
        c.hide_render = c != col
    sc.render.resolution_x = w_px; sc.render.resolution_y = h_px; sc.render.resolution_percentage = 100
    cam_data.ortho_scale = max(w_px, h_px) * PX
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("render", name)

# 1) Panel de jugador (9-slice): bronce grabado con fondo de pizarra. 320 x 180, bordes de 26 px.
def panel(name, w, h, border, boss_r, gem_corners=False):
    col = new_col(name)
    W, H, B = w * PX, h * PX, border * PX
    inset = 10 * PX
    plate(name + "_fondo", W - 2 * inset, H - 2 * inset, 8 * PX, 0.0, SLATE, col)
    ring_mesh(name + "_marco", W - 2 * inset, H - 2 * inset, B, 0.07, 10 * PX, 3 * PX, BRONZE, col, 0.0)
    # Filete interior más fino (la "línea grabada").
    ring_mesh(name + "_filete", W - 2 * inset - 2 * B + 4 * PX, H - 2 * inset - 2 * B + 4 * PX, 3 * PX, 0.03, 4 * PX, 2 * PX, BRONZE_DARK, col, 0.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            corner_boss(sx * (W / 2 - inset - B * 0.5), sy * (H / 2 - inset - B * 0.5), 0.07, boss_r * PX, col, gem_corners)
    # Grabado tribal: rombitos cada 16 px por el medio del borde (se repiten bien al estirar).
    ex, ey = W / 2 - inset - B * 0.5, H / 2 - inset - B * 0.5
    step = 16 * PX
    def diamond(x, y, rot):
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=B * 0.3, radius2=0, depth=0.035, location=(x, y, 0.075), rotation=(0, 0, rot))
        d = bpy.context.active_object
        for c in d.users_collection: c.objects.unlink(d)
        col.objects.link(d); d.data.materials.append(BRONZE_DARK)
    k = 1
    while -ex + k * step < ex - boss_r * PX * 1.4:
        x = -ex + k * step
        if abs(x + ex) > boss_r * PX * 1.4:
            for sy in (-1, 1): diamond(x, sy * ey, 0)
        k += 1
    k = 1
    while -ey + k * step < ey - boss_r * PX * 1.4:
        y = -ey + k * step
        if abs(y + ey) > boss_r * PX * 1.4:
            for sx in (-1, 1): diamond(sx * ex, y, 0)
        k += 1
    render(col, name, w, h)

panel("panel", 320, 180, 18, 15)
panel("panel_chico", 200, 120, 12, 10)

# 2) Marco de habilidad (cuadrado hueco) 96 px, borde 8.
def slot_frame(name, size, border, mat):
    col = new_col(name); S = size * PX
    ring_mesh(name, S - 6 * PX, S - 6 * PX, border * PX, 0.06, 7 * PX, 3 * PX, mat, col)
    for sx in (-1, 1):
        for sy in (-1, 1):
            stud("r", sx * (S / 2 - 3 * PX - border * PX / 2), sy * (S / 2 - 3 * PX - border * PX / 2), 0.06, border * 0.42 * PX, col)
    render(col, name, size, size)
slot_frame("slot", 96, 9, BRONZE)

# 3) Aro del retrato (redondo, hueco) 160 px, con engaste abajo para la gema.
def portrait_ring(name, size):
    col = new_col(name); R = size * PX / 2
    bpy.ops.mesh.primitive_torus_add(major_radius=R - 13 * PX, minor_radius=9 * PX, major_segments=96, minor_segments=18, location=(0, 0, 0))
    t = bpy.context.active_object
    for c in t.users_collection: c.objects.unlink(t)
    col.objects.link(t); t.data.materials.append(BRONZE); bpy.ops.object.shade_smooth()
    bpy.ops.mesh.primitive_torus_add(major_radius=R - 24 * PX, minor_radius=3 * PX, major_segments=96, minor_segments=8, location=(0, 0, 0.02))
    t2 = bpy.context.active_object
    for c in t2.users_collection: c.objects.unlink(t2)
    col.objects.link(t2); t2.data.materials.append(BRONZE_DARK); bpy.ops.object.shade_smooth()
    # Remaches alrededor.
    for k in range(12):
        if k == 9:
            continue
        a = math.radians(30 * k)
        stud("r", math.cos(a) * (R - 13 * PX), math.sin(a) * (R - 13 * PX), 0.07, 3.2 * PX, col, BRONZE_DARK)
    # Engaste abajo (donde va la gema del color del jugador).
    corner_boss(0, -(R - 13 * PX), 0.05, 15 * PX, col, False)
    render(col, name, size, size)
portrait_ring("aro_retrato", 160)

# 4) Gema (gris claro: el juego la tiñe del color del jugador). 64 px.
def gem(name, size):
    col = new_col(name)
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=size * PX * 0.42, radius2=size * PX * 0.24, depth=0.12, location=(0, 0, 0))
    g = bpy.context.active_object
    for c in g.users_collection: c.objects.unlink(g)
    col.objects.link(g); g.data.materials.append(GEM)
    bv = g.modifiers.new("B", 'BEVEL'); bv.width = 0.01
    render(col, name, size, size)
gem("gema", 64)

# 5) Marco de barra (9-slice, hueco) 240 x 30, borde 5.
def bar_frame(name, w, h, border):
    col = new_col(name)
    ring_mesh(name, (w - 4) * PX, (h - 4) * PX, border * PX, 0.04, (h / 2 - 3) * PX, (h / 2 - 3 - border) * PX, BRONZE, col)
    render(col, name, w, h)
bar_frame("barra", 240, 30, 5)

# 6) Cartel de pergamino (estilo C): rollo con los extremos enrollados. 9-slice horizontal.
def scroll(name, w, h):
    col = new_col(name)
    W, H = w * PX, h * PX
    roll_r = 13 * PX
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    # Tira de pergamino con un leve ondulado arriba y abajo.
    nx = 40
    rows = []
    for j, y in enumerate((-H / 2 + 6 * PX, H / 2 - 6 * PX)):
        rows.append([bm.verts.new((-W / 2 + 22 * PX + (W - 44 * PX) * i / nx, y + (math.sin(i * 0.9) * 1.2 * PX), 0.0)) for i in range(nx + 1)])
    for i in range(nx):
        bm.faces.new((rows[0][i], rows[0][i + 1], rows[1][i + 1], rows[1][i]))
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name + "_tira", me); link(o, col); o.data.materials.append(PARCH)
    sol = o.modifiers.new("S", 'SOLIDIFY'); sol.thickness = 0.01
    for sx in (-1, 1):
        bpy.ops.mesh.primitive_cylinder_add(radius=roll_r, depth=H + 6 * PX, location=(sx * (W / 2 - 22 * PX), 0, roll_r * 0.6), rotation=(math.radians(90), 0, 0), vertices=32)
        c = bpy.context.active_object
        for cc in c.users_collection: cc.objects.unlink(c)
        col.objects.link(c); c.data.materials.append(PARCH); bpy.ops.object.shade_smooth()
        bpy.ops.mesh.primitive_cylinder_add(radius=roll_r * 0.45, depth=H + 16 * PX, location=(sx * (W / 2 - 22 * PX), 0, roll_r * 0.6), rotation=(math.radians(90), 0, 0), vertices=24)
        k = bpy.context.active_object
        for cc in k.users_collection: cc.objects.unlink(k)
        col.objects.link(k); k.data.materials.append(BRONZE_DARK); bpy.ops.object.shade_smooth()
        # Atado con soga (dos vueltas).
        for dy in (-H * 0.28, H * 0.28):
            bpy.ops.mesh.primitive_torus_add(major_radius=roll_r * 1.02, minor_radius=2 * PX, location=(sx * (W / 2 - 22 * PX), dy, roll_r * 0.6), rotation=(math.radians(90), 0, 0))
            r = bpy.context.active_object
            for cc in r.users_collection: cc.objects.unlink(r)
            col.objects.link(r); r.data.materials.append(BRONZE_DARK)
    render(col, name, w, h)
scroll("cartel", 420, 72)

# 7) Placa de pizarra con filete de bronce (para el subtítulo y los botones). 9-slice.
def slate_plate(name, w, h, border):
    col = new_col(name)
    W, H = w * PX, h * PX
    plate(name + "_f", W - 6 * PX, H - 6 * PX, 6 * PX, 0.0, SLATE, col)
    ring_mesh(name + "_m", W - 6 * PX, H - 6 * PX, border * PX, 0.045, 6 * PX, 2 * PX, BRONZE, col)
    for sx in (-1, 1):
        stud("r", sx * (W / 2 - 3 * PX - border * PX * 0.5), 0, 0.045, border * 0.45 * PX, col, BRONZE_DARK)
    render(col, name, w, h)
slate_plate("placa", 240, 48, 6)

# Bocetos de la mezcla "actual + un planeta por personaje": la piel de bronce del juego
# (tools/ui/ui_piezas.py) con detalles de cada cultura.
# Uso: blender -b -P mezcla_piezas.py -- <ui_piezas.py> <mezcla|mezcla2> <carpeta_salida>
import sys, os, math, shutil
_args = sys.argv[sys.argv.index("--") + 1:]
BASE_SCRIPT, VARIANT, TARGET = _args[0], _args[1], _args[2]
# Arma todo lo de la piel actual sin renderizar (ONLY = una pieza que no existe).
sys.argv = [sys.argv[0], "--", TARGET, "nada"]
exec(open(BASE_SCRIPT, encoding="utf-8").read())
ONLY = None
OUT = TARGET

def mat_simple(name, color, metal=0.0, rough=0.5, emit=0.0):
    m, nt, p = principled(name)
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metal; p.inputs["Roughness"].default_value = rough
    if emit > 0:
        p.inputs["Emission Color"].default_value = (*color, 1); p.inputs["Emission Strength"].default_value = emit
    return m

GOLD = bronze("Oro", (0.85, 0.62, 0.18), (0.25, 0.15, 0.02))
STONE = slate("Piedra", (0.32, 0.3, 0.27))
LACQUER = mat_simple("Laca", (0.02, 0.012, 0.03), 0.0, 0.12)
VIOLET = mat_simple("Violeta", (0.45, 0.12, 0.9), 0.0, 0.1, 0.9)
BONE = mat_simple("Hueso", (0.86, 0.8, 0.66), 0.0, 0.6)
ROPE = mat_simple("Soga", (0.55, 0.43, 0.25), 0.0, 0.9)
STEEL = mat_simple("Acero", (0.5, 0.52, 0.55), 1.0, 0.35)
NEON = mat_simple("Neon", (1.0, 0.25, 0.7), 0.0, 0.3, 1.6)
SHROOM = mat_simple("Hongo", (0.2, 0.85, 0.7), 0.0, 0.4, 0.8)

def obj_to(col):
    o = bpy.context.active_object
    for c in o.users_collection: c.objects.unlink(o)
    col.objects.link(o); return o

def corner_culture(kind, x, y, z, r, col):
    """Adorno de esquina de cada cultura."""
    if kind == "talinorthland":
        stud("h", x, y, z + 0.03, r * 0.6, col, BONE, 0.55)
        bpy.ops.mesh.primitive_torus_add(major_radius=r * 0.85, minor_radius=r * 0.2, location=(x, y, z + 0.02))
        obj_to(col).data.materials.append(ROPE); bpy.ops.object.shade_smooth()
    elif kind == "uwey":
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=0.05, location=(x, y, z), vertices=8)
        obj_to(col).data.materials.append(STONE)
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=r * 0.7, radius2=0, depth=0.06, location=(x, y, z + 0.04))
        obj_to(col).data.materials.append(GOLD)
    elif kind == "gucci":
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=0.05, location=(x, y, z), vertices=32)
        obj_to(col).data.materials.append(LACQUER)
        bpy.ops.mesh.primitive_torus_add(major_radius=r * 0.8, minor_radius=r * 0.09, location=(x, y, z + 0.03))
        obj_to(col).data.materials.append(GOLD); bpy.ops.object.shade_smooth()
        stud("v", x, y, z + 0.04, r * 0.45, col, VIOLET, 0.6)
    elif kind == "birig":
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=0.05, location=(x, y, z), vertices=6)
        obj_to(col).data.materials.append(STEEL)
        bpy.ops.mesh.primitive_torus_add(major_radius=r * 0.55, minor_radius=r * 0.12, location=(x, y, z + 0.035))
        obj_to(col).data.materials.append(NEON); bpy.ops.object.shade_smooth()

INLAYS = [("oro", GOLD), ("violeta", VIOLET), ("hongo", SHROOM), ("neon", NEON), ("hueso", BONE)]

def panel_mix(name, w, h, border, boss_r, variant):
    col = new_col(name)
    W, H, B = w * PX, h * PX, border * PX
    inset = 10 * PX
    plate(name + "_fondo", W - 2 * inset, H - 2 * inset, 8 * PX, 0.0, SLATE, col)
    ring_mesh(name + "_marco", W - 2 * inset, H - 2 * inset, B, 0.07, 10 * PX, 3 * PX, BRONZE, col, 0.0)
    ring_mesh(name + "_filete", W - 2 * inset - 2 * B + 4 * PX, H - 2 * inset - 2 * B + 4 * PX, 3 * PX, 0.03, 4 * PX, 2 * PX, BRONZE_DARK, col, 0.0)
    ex, ey = W / 2 - inset - B * 0.5, H / 2 - inset - B * 0.5
    corners = [(-1, 1, "talinorthland"), (1, 1, "uwey"), (-1, -1, "gucci"), (1, -1, "birig")]
    for sx, sy, kind in corners:
        if variant == "mezcla":
            corner_culture(kind, sx * ex, sy * ey, 0.07, boss_r * PX, col)
        else:
            corner_boss(sx * ex, sy * ey, 0.07, boss_r * PX, col, False)
    step = 16 * PX
    counter = [0]
    def inlay(x, y):
        if variant == "mezcla":
            bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=B * 0.3, radius2=0, depth=0.035, location=(x, y, 0.075))
            obj_to(col).data.materials.append(BRONZE_DARK)
        else:
            mat = INLAYS[counter[0] % len(INLAYS)][1]
            counter[0] += 1
            stud("i", x, y, 0.075, B * 0.24, col, mat, 0.5)
    k = 1
    while -ex + k * step < ex - boss_r * PX * 1.4:
        x = -ex + k * step
        if abs(x + ex) > boss_r * PX * 1.4:
            for sy in (-1, 1): inlay(x, sy * ey)
        k += 1
    k = 1
    while -ey + k * step < ey - boss_r * PX * 1.4:
        y = -ey + k * step
        if abs(y + ey) > boss_r * PX * 1.4:
            for sx in (-1, 1): inlay(sx * ex, y)
        k += 1
    render(col, name, w, h)

panel_mix("panel", 320, 180, 18, 15, VARIANT)
panel_mix("panel_chico", 200, 120, 12, 10, VARIANT)

# Cartel: el rollo de pergamino de siempre; en "mezcla2", con un dije de cada cultura colgando
# de las sogas (hueso, oro, violeta y neón).
if VARIANT == "mezcla2":
    col = new_col("cartel_dijes")
    W, H = 420 * PX, 72 * PX
    for sx in (-1, 1):
        x = sx * (W / 2 - 48 * PX)
        for k, mat in enumerate([BONE, GOLD] if sx < 0 else [VIOLET, NEON]):
            stud("d", x - sx * 10 * k * PX, -H * 0.3, 0.08, 4 * PX, col, mat, 0.7)
    # Se renderiza junto con el rollo: se agrega a la colección del cartel.
    cartel_col = bpy.data.collections.get("cartel")
    for o in list(col.objects):
        col.objects.unlink(o); cartel_col.objects.link(o)
    render(cartel_col, "cartel", 420, 72)

# El resto de las piezas, las de la piel actual.
skin_dir = os.path.join(os.path.dirname(os.path.dirname(BASE_SCRIPT)), "..", "assets", "ui", "skin")
for piece in ("slot", "aro_retrato", "gema", "barra", "cartel", "placa"):
    dst = os.path.join(OUT, piece + ".png")
    if not os.path.exists(dst):
        shutil.copy(os.path.join(skin_dir, piece + ".png"), dst)
print("listo", VARIANT)

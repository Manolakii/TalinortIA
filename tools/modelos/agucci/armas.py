"""Dónde queda cada arma en reposo, en el espacio del modelo de Godot (para agucci_weapons.gd). Lo imprime rig.py."""
gl = lambda v: f"Vector3({v.x:.4f}, {v.z:.4f}, {-v.y:.4f})"
def show(name, y_, z_, o): y_ = Vector(y_).normalized(); z_ = (Vector(z_) - y_ * y_.dot(Vector(z_))).normalized(); print("ARMA", name, "Transform3D(" + ", ".join((gl(y_.cross(z_)), gl(y_), gl(z_), gl(Vector(o)))) + ")")
g = GRIP["R"]; show("KATANA_HAND", g["up"], g["fwd"], g["c"]); g = GRIP["L"]; show("SMG_HAND", g["up"], g["fwd"], g["c"])
for b in ("hand.L", "hand.R", "head", "hips"): print("ARMA hueso", b, gl(at_rest(b)))
print("ARMA garras", *[gl(sum((at_rest(f"fingers{i}.{s}") for i in (1, 2)), Vector()) / 2) for s in "LR"])
# Vaina cruzada sobre la capa: la boca atrás del hombro derecho y la punta hacia la cadera izquierda, de plano contra la espalda.
mouth, tip = Vector((-95, 88, 710)) * S, Vector((110, 162, 450)) * S; d = (tip - mouth).normalized(); n_ = Vector((0, 1, 0)); n_ = (n_ - d * n_.dot(d)).normalized(); y_w = (-d).cross(n_)
show("SCABBARD_BACK", -d, -y_w, mouth + d * .390); show("KATANA_BACK", d, -y_w, mouth - d * .148)
# Subfusil en la cadera derecha: el caño para abajo y un poco hacia atrás, el agarre hacia atrás.
show("SMG_HIP", (0, -.9, -.4), (-.16, .40, -.9), Vector((-117, 0, 960 - 470)) * S)

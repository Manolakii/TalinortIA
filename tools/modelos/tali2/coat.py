"""Tapado del Tali nuevo (lo corre rig.py junto con anims.py).

No es una simulación libre: cada tira cuelga de la cadera y solo puede abrirse hacia afuera. Así
la tela nunca se da vuelta ni pega saltos. En cada cuadro:
  1. cae derecha (aunque el cuerpo se incline), con un poco de retraso al girar la cadera;
  2. el viento de correr la lleva hacia atrás y le da una onda suave;
  3. si una pierna la toca, se abre lo justo para dejarla pasar. Las tiras vecinas acompañan y
     el movimiento se suaviza en el tiempo.
"""
COAT_NAMES = [nm for nm, _ in CHAINS]
COAT_ANG = np.array([a for _, a in CHAINS])
# Hacia dónde se abre cada tira. Las de adelante, al costado: la pierna sale por el medio.
_open = np.sign(COAT_ANG) * np.minimum(np.abs(COAT_ANG), 1.72)
COAT_PUSH = np.stack([np.sin(_open), np.cos(_open), np.zeros(9)], 1)
COAT_P = np.array([[skirt(a, z_) for z_ in LEVELS] for a in COAT_ANG]) * S      # [tira, nivel, xyz]
COAT_LEN = np.linalg.norm(COAT_P[:, 1:] - COAT_P[:, :-1], axis=2)
COAT_DIR = (COAT_P[:, 1:] - COAT_P[:, :-1]) / COAT_LEN[:, :, None]
FRONT = np.clip((np.abs(COAT_ANG) - 1.6) / 1.0, 0, 1)                            # 1 = borde de adelante
LAG = (.02, .045, .075)             # segundos de retraso, de la cintura al ruedo
SWEEP = np.array([.10, .20, .27])   # cuánto la lleva el viento
WAVE = np.array([.015, .05, .10])  # onda del viento, que recorre el ruedo
SWAY = np.array([.04, .11, .19])     # balanceo a los costados, una vez por ciclo de pasos
BOUNCE = np.array([.02, .05, .08])   # se infla cuando el cuerpo baja, una vez por paso
WEIGHT = np.array([.68, .52, .50])   # al moverse cae con su peso: queda más pegada que parada
OPEN_MAX = np.array([.55, .75, .85])  # tope de apertura
MARGIN = .014
LEG_R = globals().get("LEG_R", ((.088, .080), (.080, .066)))   # grosor del muslo y la pantorrilla (la Furia trae el suyo)


def _smooth(a, w, loop, op=None):
    """Suaviza en el tiempo (eje 0) con pesos w. op=np.max: en vez de promediar, toma el máximo."""
    h = len(w) // 2; n = len(a)
    idx = np.arange(n)[:, None] + np.arange(-h, h + 1)[None]
    idx = idx % n if loop else np.clip(idx, 0, n - 1)
    if op is not None: return op(a[idx], axis=1)
    return np.tensordot(a[idx], np.array(w) / np.sum(w), axes=([1], [0]))


def _np(q): return np.array(q.to_matrix())


def coat_frames(fn, length, n, loop):
    """Matrices de los huesos del tapado, por cuadro. Con loop, n cuadros sin repetir el primero."""
    hipq0 = RQ["hips"].inverted()
    turn_at = lambda t: solve(fn(t % length if loop else max(0.0, min(length, t))))["hips"].to_quaternion() @ hipq0
    Ms, D, anchor, push, floor, legs = [], [], [], [], [], []
    for i in range(n):
        t = i / FPS; pose = fn(t); M = solve(pose); Ms.append(M)
        full = M["hips"].to_quaternion() @ hipq0
        anchor.append([list(M["hips"] @ (REST["hips"].inverted() @ Vector(p))) for p in COAT_P[:, 0]])
        dirs = np.zeros((9, 3, 3))
        fwd = full @ Vector((0, -1, 0)); up = full @ Z
        lying = 1 - max(0.0, min(1.0, (up.z - .35) / .4))      # acostado, la tela sigue al cuerpo
        for j in range(3):
            q = turn_at(t - LAG[j]); f = q @ Vector((0, -1, 0))
            yaw = Quaternion(Z, math.atan2(f.x, -f.y)) if lying < 1 else full
            hang = (.55, .75, .85)[j] * (1 - lying)
            dirs[:, j] = COAT_DIR[:, j] @ _np(full.slerp(yaw, hang)).T
        ph = 2 * math.pi * (t / length)
        side = np.sin(COAT_ANG)
        w = pose.wind; mv = ease(0, .4, w) if loop else min(1.0, w) * .7      # mv: cuánto se mueve (caminar ya es bastante)
        for j in range(3):
            dirs[:, j, :2] *= 1 - (1 - WEIGHT[j]) * mv
            back = SWEEP[j] * w * (1 - .55 * FRONT)
            wave = WAVE[j] * mv * np.sin(2 * ph - 1.0 * j + 1.5 * COAT_ANG) + BOUNCE[j] * mv * math.sin(2 * ph - 1.9 - .7 * j)
            dirs[:, j, 0] += side * (w * .10 * FRONT * (.6 + .2 * j) + wave) + SWAY[j] * mv * math.sin(ph + .5 - .7 * j)
            dirs[:, j, 1] += back + np.cos(COAT_ANG) * wave * (1 - .6 * FRONT)
        D.append(dirs)
        yq = Quaternion(Z, math.atan2(fwd.x, -fwd.y)) if lying < 1 else full
        push.append(COAT_PUSH @ _np(yq).T); floor.append(pose.floor)
        lg = []
        for s in "LR":
            a, b, c = (np.array(M[f"{k}.{s}"].translation) for k in ("thigh", "shin", "foot"))
            lg += [(a, b, *LEG_R[0]), (b, c, *LEG_R[1])]
        legs.append(lg)
    D, anchor, push = np.array(D), np.array(anchor), np.array(push)
    A = np.array([[l[0] for l in f] for f in legs]); B = np.array([[l[1] for l in f] for f in legs])
    R = np.array([l[2:] for l in legs[0]]) + MARGIN

    def build(o):
        d = D + o[..., None] * push[:, :, None]
        d = d / np.linalg.norm(d, axis=-1, keepdims=True)
        p = anchor[:, :, None] + np.cumsum(d * COAT_LEN[None, :, :, None], axis=2)
        return d, np.concatenate([anchor[:, :, None], p], axis=2)

    def need(o):
        """Cuánto le falta abrirse a cada tramo para que ninguna pierna lo atraviese."""
        _, p = build(o); out = np.zeros_like(o)
        for c0, c1, mix in [(c, c, 0) for c in range(9)] + [(c, c + 1, .5) for c in range(8)]:
            q = p[:, c0] * (1 - mix) + p[:, c1] * mix; pu = push[:, c0] * (1 - mix) + push[:, c1] * mix
            pu = pu / np.linalg.norm(pu, axis=-1, keepdims=True)
            for j in range(3):
                for u in (.4, .7, 1.0):
                    pt = q[:, j] * (1 - u) + q[:, j + 1] * u
                    for k in range(4):
                        ab = B[:, k] - A[:, k]
                        s_ = np.clip(((pt - A[:, k]) * ab).sum(-1) / (ab * ab).sum(-1), 0, 1)
                        r = R[k, 0] + (R[k, 1] - R[k, 0]) * s_
                        v = pt - A[:, k] - ab * s_[:, None]
                        b = (v * pu).sum(-1); disc = b * b + r * r - (v * v).sum(-1)
                        go = np.where(disc > 0, -b + np.sqrt(np.maximum(disc, 0)), 0)
                        go = np.maximum(go, 0) / (COAT_LEN[c0, :j].sum() + COAT_LEN[c0, j] * u)
                        for c in {c0, c1}:
                            for jj in range(j + 1): out[:, c, jj] = np.maximum(out[:, c, jj], go)
        return out

    # Las acciones cortas (la esquiva) se abren menos y más despacio: si no, dan un latigazo.
    top = OPEN_MAX if loop else OPEN_MAX * .6
    o = np.zeros((n, 9, 3)); gauss = [.06, .24, .4, .24, .06]
    for _ in range(3):
        for _ in range(6): o = np.minimum(o + .7 * need(o), top)
        # Las vecinas acompañan (menos entre los dos bordes de adelante, que están abiertos).
        for _ in range(2):
            m_ = o.copy(); m_[:, 1:] = np.maximum(m_[:, 1:], .5 * o[:, :-1]); m_[:, :-1] = np.maximum(m_[:, :-1], .5 * o[:, 1:]); o = m_
        o = _smooth(o, [1] * 3, loop, np.max)
        o = _smooth(_smooth(o, gauss, loop), gauss, loop)
        o = np.minimum(o, top)
    if not loop:
        for _ in range(3): o = _smooth(o, gauss, loop)
    d, p = build(o)
    print("   tapado: abre hasta", np.round(o.max((0, 2)), 2), "| le queda por esquivar", round(float(need(o).max() * .7 * 100), 1), "cm")
    for i in range(n):
        head = anchor[i].copy()
        for c, nm in enumerate(COAT_NAMES):
            h = Vector(anchor[i, c]); full = Ms[i]["hips"].to_quaternion() @ hipq0
            for j in range(3):
                b = f"hips_coat_{nm}_{j + 1}"; di = Vector(d[i, c, j])
                if floor[i]:
                    e = h + di * COAT_LEN[c, j]
                    if e.z < .035: e.z = .035; di = (e - h).normalized()
                q = full @ RQ[b]
                q = (q @ Y).rotation_difference(di) @ q
                m_ = q.to_matrix().to_4x4(); m_.translation = h; Ms[i][b] = m_
                h = h + di * COAT_LEN[c, j]
    return Ms

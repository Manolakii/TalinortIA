"""Poses y animaciones (sale de las del Tali): cada animación es una función del tiempo que devuelve una Pose, y todo
queda horneado cuadro por cuadro. Lo que cuelga (cola, tiras, pelo) va encima, con retraso y peso, sin simulación libre."""
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
rad = math.radians
at_rest = lambda b: REST[b].translation
P_HIP, P_KNEE, P_ANK, P_BALL = (at_rest(f"{b}.L").copy() for b in ("thigh", "shin", "foot", "toe"))
L1, L2 = (P_KNEE - P_HIP).length, (P_ANK - P_KNEE).length
P_SHO, P_ELB, P_WRI = (at_rest(f"{b}.L").copy() for b in ("upper_arm", "forearm", "hand"))
A1, A2 = (P_ELB - P_SHO).length, (P_WRI - P_ELB).length
HEEL = Vector((P_ANK.x, P_ANK.y + .10, .01))
REST_FOOT = (P_BALL.x, P_BALL.y)
HANG = globals().get("HANG", {})          # lo que cuelga: prefijo -> (cuántos huesos, flojo, retraso, viento, vaivén)
MOVES = globals().get("MOVES", ("hips",))  # huesos que además de girar se corren (pose.move)
K_POLE = globals().get("K_POLE", (.22, -1, 0))  # hacia dónde apuntan las rodillas
TAIL_N, TAIL_R = globals().get("TAIL_N", 0), globals().get("TAIL_R", [])


def ease(a, b, t):
    t = max(0.0, min(1.0, (t - a) / (b - a))); return t * t * (3 - 2 * t)


def keys(t, *pts):
    """Curva suave que pasa por (tiempo, valor)."""
    if t <= pts[0][0]: return pts[0][1]
    for (a, u), (b, v) in zip(pts[:-1], pts[1:]):
        if t <= b: return u + (v - u) * ease(a, b, t)
    return pts[-1][1]


class Pose:
    """Giros en ejes del mundo, por hueso, y dónde van la cadera, los pies y (si hace falta) las manos."""
    def __init__(self):
        self.r = {}; self.hip = Vector((0, 0, 0)); self.feet = {}; self.hands = {}; self.wind = 0.0; self.floor = False; self.tail = (0, 0, 0, 0); self.fall = 0.0; self.stiff = 0.0

    def turn(self, bone, x=0.0, y=0.0, z=0.0):
        """x: hacia adelante (+) o atrás; y: ladeo; z: giro a la izquierda (+). En grados."""
        q = Quaternion(Z, rad(z)) @ Quaternion(Y, rad(y)) @ Quaternion(X, rad(x)); self.r[bone] = q @ self.r.get(bone, Quaternion()); return self

    def arm(self, s, lift=0.0, out=0.0, bend=0.0, twist=0.0, wrist=0.0, curl=0.0):
        """lift: brazo hacia adelante; out: lo separa del cuerpo; bend: dobla el codo."""
        k = 1 if s == "L" else -1
        self.turn(f"upper_arm.{s}", x=-lift, y=-out * k, z=twist * k); self.turn(f"forearm.{s}", x=-bend); self.turn(f"hand.{s}", x=-wrist)
        return self.fist(s, curl * .6, curl, curl * .3)

    def fist(self, s, a, b, thumb=0.0):
        k = 1 if s == "L" else -1
        self.turn(f"fingers1.{s}", y=a * k); self.turn(f"fingers2.{s}", y=b * k); self.turn(f"thumb.{s}", y=thumb * k); return self


def two_bone(h, tgt, a, b, pole):
    """Codo o rodilla: dónde se dobla para llegar de h a tgt."""
    d = tgt - h; ln = min(d.length, (a + b) * .9995); d.normalize(); c = max(-1, min(1, (a * a + ln * ln - b * b) / (2 * a * ln)))
    pole = (pole - d * pole.dot(d)).normalized(); return h + (d * c + pole * math.sqrt(max(0, 1 - c * c))) * a, h + d * ln


def twist_of(q, axis):
    """Parte de un giro que va alrededor de un eje."""
    v = Vector((q.x, q.y, q.z)); t = axis * v.dot(axis); r = Quaternion((q.w, t.x, t.y, t.z))
    if r.magnitude < 1e-6: return Quaternion()
    r.normalize(); return r if r.w >= 0 else -r


def solve(pose):
    """Matriz de cada hueso en el espacio del esqueleto. pose.spin: la pose entera girada sobre sus pies, en grados."""
    M = solve_still(pose); spin_ = getattr(pose, "spin", 0.0)
    if spin_: R_ = Quaternion(Z, rad(spin_)).to_matrix().to_4x4(); M = {b: R_ @ m_ for b, m_ in M.items()}
    return M


def solve_still(pose):
    M = {}; plan = {}
    for b in BN:
        par = BONES[b][0]; base = (M[par] @ REL[b]) if par else REL[b].copy(); kn, s = b.split(".")[0], b[-1]
        if b == "hips": base = Matrix.Translation(pose.hip) @ base
        elif b in MOVES: base = Matrix.Translation(getattr(pose, "move", {}).get(b, Vector())) @ base
        k = 1 if s == "L" else -1; side = lambda a: Vector((a.x * k, a.y, a.z))
        if kn in ("thigh", "shin", "foot", "toe") and b[-2] == "." and s in pose.feet:
            ank, pitch, yaw, toe = pose.feet[s]
            if kn == "thigh": plan["k" + s] = two_bone(base.translation, ank, L1, L2, Vector((k * K_POLE[0], *K_POLE[1:]))); q = side(P_KNEE - P_HIP).rotation_difference(plan["k" + s][0] - base.translation)
            elif kn == "shin": q = side(P_ANK - P_KNEE).rotation_difference(plan["k" + s][1] - base.translation)
            else: q = Quaternion(Z, rad(yaw * k)) @ Quaternion(X, rad(pitch if kn == "foot" else pitch + toe))
            M[b] = Matrix.Translation(base.translation) @ (q @ RQ[b]).to_matrix().to_4x4(); continue
        if kn == "clavicle" and s in pose.hands and b not in pose.r:                      # el hombro acompaña cuando la mano va lejos
            sh = base @ (REST[b].inverted() @ at_rest(f"upper_arm.{s}")); c_ = base.translation; to = pose.hands[s][0] - sh; far = max(0.0, min(1.0, (to.length / (A1 + A2) - .82) / .2))
            q = (sh - c_).rotation_difference(sh + to.normalized() * .5 * (sh - c_).length - c_); q = Quaternion().slerp(q, far); M[b] = Matrix.Translation(c_) @ (q @ base.to_quaternion()).to_matrix().to_4x4(); continue
        if kn in ("upper_arm", "forearm", "hand") and s in pose.hands:
            wrist, rot, pole = pose.hands[s]
            if kn == "upper_arm":
                plan["e" + s] = two_bone(base.translation, wrist, A1, A2, pole); q = side(P_ELB - P_SHO).rotation_difference(plan["e" + s][0] - base.translation)
                q = Quaternion().slerp(twist_of(rot @ q.inverted(), (plan["e" + s][0] - base.translation).normalized()), .15) @ q
            elif kn == "forearm":
                d = plan["e" + s][1] - base.translation; q = side(P_WRI - P_ELB).rotation_difference(d); q = Quaternion().slerp(twist_of(rot @ q.inverted(), d.normalized()), .6) @ q
            else: q = rot
            M[b] = Matrix.Translation(base.translation) @ (q @ RQ[b]).to_matrix().to_4x4(); continue
        q = pose.r.get(b)
        if q is not None: base = base @ (RQ[b].inverted() @ q @ RQ[b]).to_matrix().to_4x4()      # giro en ejes del mundo de reposo
        M[b] = base
    return M


def foot_at(s, x, y, pitch=0.0, lift=0.0, yaw=0.0, toe=0.0):
    """Pie apoyado en (x, y) medido en la pelota del pie. pitch > 0: talón arriba (gira sobre la pelota); < 0: punta arriba (sobre el talón)."""
    k = 1 if s == "L" else -1; piv = P_BALL if pitch >= 0 else HEEL
    ref = Vector((x, y, 0)) + Vector((piv.x - P_BALL.x, piv.y - P_BALL.y, piv.z + lift)); p = ref + Quaternion(X, rad(pitch)) @ (P_ANK - piv)
    return (Vector((p.x * k, p.y, p.z)), pitch, yaw, toe if toe else (-pitch if pitch > 0 and lift < .02 else 0.0))


def stand(p, hip=(0, 0, 0), wide=0.0, back=None, **pitch):
    """Los dos pies apoyados. back: {lado: cuánto más atrás}."""
    p.hip = Vector(hip)
    for s in "LR": p.feet[s] = foot_at(s, REST_FOOT[0] + wide, REST_FOOT[1] + (back or {}).get(s, 0), pitch.get(s, 0))
    return p


def gait(p, t, T, duty, speed, width, height, heel, strike):
    """Pasos: mientras apoya, el pie va hacia atrás justo a la velocidad del suelo (no patina)."""
    span = speed * duty * T
    for s, off in (("L", 0.0), ("R", 0.5)):
        f = (t / T + off) % 1.0; front, back = -span / 2 - .03, span / 2 - .03
        if f < duty:
            u = f / duty; p.feet[s] = foot_at(s, width, front + (back - front) * u, -strike * (1 - ease(0, .22, u)) + heel * ease(.45, 1.0, u) ** 1.3)
        else:
            u = (f - duty) / (1 - duty); pitch = heel * (1 - ease(0, .55, u)) * (1 + .25 * math.sin(math.pi * min(1, u * 2))) - strike * ease(.6, 1, u)
            p.feet[s] = foot_at(s, width, back + (front - back) * ease(0, 1, u), pitch, height * math.sin(math.pi * u) + 1e-4, 0, 12 * math.sin(math.pi * u))


# ---------------------------------------------------------------- manos que agarran
def basis(fwd, up):
    f = Vector(fwd).normalized(); u = Vector(up); u = (u - f * u.dot(f)).normalized(); s = u.cross(f); return Matrix((s, f, u)).transposed()


def turn_between(f0, u0, f1, u1): return (basis(f1, u1) @ basis(f0, u0).transposed()).to_quaternion()


def grips(rake=19.0, inward=22.0, back=6.0):
    """Por mano: dónde queda el mango adentro del puño y hacia dónde apunta un arma agarrada, en reposo."""
    out = {}; c, s_ = math.cos(rad(rake)), math.sin(rad(rake))
    for s, k in (("L", 1), ("R", -1)):
        kn = at_rest(f"fingers1.{s}"); d = (kn - at_rest(f"hand.{s}")).normalized(); a = Vector((0, -1, 0)); a = (a - d * a.dot(d)).normalized(); med = d.cross(a) * k
        if med.x * k > 0: med = -med
        out[s] = dict(c=kn - d * back * S + med * inward * S, d=d, a=a, m=med, fwd=d * c + a * s_, up=a * c - d * s_)
    return out


GRIP = grips(*globals().get("GRIP_AT", (19.0, 22.0, 6.0)))
FIST = globals().get("FIST", (78, 82, 30))


def hold(p, pos, fwd, up=(0, 0, 1), s="R", pole=None, fist=True):
    """Mano que agarra un arma: pos = el mango, fwd = hacia dónde apunta. Devuelve la función que da puntos del arma (adelante, arriba, costado)."""
    g = GRIP[s]; k = 1 if s == "L" else -1; rot = turn_between(g["fwd"], g["up"], fwd, up); pos = Vector(pos)
    p.hands[s] = (pos + rot @ (at_rest(f"hand.{s}") - g["c"]), rot, Vector(pole or (k * .75, .55, -.6)))
    if fist: p.fist(s, *FIST)
    B_ = basis(fwd, up); return lambda f, u=0.0, w=0.0: pos + B_ @ Vector((w, f, u)), B_


def under(p, pos, fwd, up=(0, 0, 1), s="L", pole=None, roll=35.0, fist=None):
    """Mano que sostiene un caño por abajo, con la palma hacia arriba."""
    g = GRIP[s]; k = 1 if s == "L" else -1; f = Vector(fwd).normalized(); B_ = basis(fwd, up); side_, u = B_ @ X, B_ @ Z
    if side_.x * k < 0: side_ = -side_                                   # hacia afuera, del lado de esta mano
    d = (-side_ * math.cos(rad(roll)) + u * math.sin(rad(roll))).normalized(); rot = turn_between(g["a"], g["d"], f, d)
    p.hands[s] = (Vector(pos) + rot @ (at_rest(f"hand.{s}") - g["c"]), rot, Vector(pole or (k * .8, .2, -.9))); p.fist(s, *(fist or (45, 50, 10)))


# ---------------------------------------------------------------- lo que cuelga
def pose_at(fn, t, length, loop): return fn(t % length if loop else max(0.0, min(length, t)))


def yaw_of(q):
    f = q @ Vector((0, -1, 0)); return Quaternion(Z, math.atan2(f.x, -f.y))


def tail_frames(fn, length, loop, Ms):
    """Cola: cuelga de la cadera, la sigue con retraso y ondula. p.tail = (levantada, vaivén al costado, onda, giro)."""
    q0 = RQ["hips"].inverted(); lag = [.02 + .030 * j for j in range(TAIL_N)]; share_ = np.interp(np.linspace(0, 6, TAIL_N), range(7), (.55, .85, 1.0, .95, .75, .5, .25)); keep_ = np.interp(np.linspace(0, 6, TAIL_N), range(7), (.55, .30, .12, 0, 0, 0, 0))
    for i, M in enumerate(Ms):
        t = i / FPS; ph = 2 * math.pi * t / length; prev = M["hips"]; late = 1 - pose_at(fn, t, length, loop).stiff
        for j in range(TAIL_N):
            b = f"hips_tail_{j + 1}"; pz = pose_at(fn, t - lag[j] * (1 if not loop else .8) * late, length, loop); lift, sway, wave, turn_ = pz.tail
            hq = solve(pz)["hips"].to_quaternion() @ q0; fall = pz.fall; keep = max(keep_[j], fall * .9, pz.stiff)
            base = hq if keep > .999 else yaw_of(hq).slerp(hq, keep); u = j * 7.0 / TAIL_N
            side_ = (sway * .55 * math.sin(ph - .55 * u) * (.35 + .16 * u) + wave * .5 * math.sin(ph - .62 * u - .5) * (u / 7) + turn_ * (.35 + .13 * u)) if loop else turn_ * (.35 + .13 * u)
            bob = 2.5 * math.sin(2 * ph - .7 * u) * (1 if fn is not globals().get("idle") else .4) if loop else 0.0
            q = Quaternion(Z, rad(side_)) @ base @ Quaternion(X, rad((lift + bob) * share_[j])) @ RQ[b]; head_ = (prev @ REL[b]).translation; ln = ad.bones[b].length
            prev_z = (hq @ Z).z                                  # dado vuelta no hay piso que esquivar
            if fall > 0: d_ = q @ Y; q = d_.rotation_difference(Vector((d_.x, d_.y, d_.z * (1 - .92 * fall))).normalized()) @ q
            for _ in range(60):                                  # nunca atraviesa el piso
                if pz.stiff > .5 and prev_z < -.3 or (head_ + q @ Vector((0, ln, 0))).z >= TAIL_R[j + 1] * .95 or fall > .5 and (head_ + q @ Vector((0, ln, 0))).z >= .03: break
                q = Quaternion(yaw_of(hq) @ X, rad(1.5)) @ q
            prev = q.to_matrix().to_4x4(); prev.translation = head_; M[b] = prev


def hang_frames(fn, length, loop, Ms):
    """Tiras, pelo, correas: siguen a su hueso con retraso y caen con su peso; el viento de correr las lleva hacia atrás."""
    for pre, o in HANG.items():
        n = o["n"]; root = BONES[f"{pre}_1"][0]; q0 = RQ[root].inverted()
        for i, M in enumerate(Ms):
            t = i / FPS; ph = 2 * math.pi * t / length; prev = M[root]; late = 1 - pose_at(fn, t, length, loop).stiff
            for j in range(n):
                b = f"{pre}_{j + 1}"; u = (j + 1) / n; pz = pose_at(fn, t - o.get("lag", .10) * u * late, length, loop); rq = solve(pz)[root].to_quaternion() @ q0; w = pz.wind; loose = o.get("loose", .8) * (.5 + .5 * u) * (1 - pz.stiff) * (1 - .8 * pz.fall)
                yq = yaw_of(rq) if loose > 0 else rq; d0 = RQ[b] @ Y; di = (rq @ d0).lerp(yq @ d0, loose)
                back = yq @ Y; right = yq @ X; mv = min(1.0, w); amp = o.get("sway", .12) * u
                di = di + back * (o.get("wind", .5) * w * (.45 + .55 * u)) + right * amp * ((math.sin(ph - 1.1 * u) * mv + .22 * math.sin(ph - .8 * u)) if loop else 0) + back * amp * .8 * (math.sin(2 * ph - 1.5 * u + o.get("ph", 0)) * mv if loop else 0)
                if "away" in o:                                  # no se mete en el cuerpo
                    aw = rq @ Vector(o["away"]); lo = (rq @ d0).dot(aw) - .04; now = di.normalized().dot(aw)
                    if now < lo: di = di.normalized() + aw * (lo - now)
                di.normalize()
                if "max" in o:                                   # tope: tela cosida, no se dobla del todo
                    d1 = (rq @ d0).normalized(); an = d1.angle(di)
                    if an > rad(o["max"]): di = d1.slerp(di, rad(o["max"]) / an) if an < 3.0 else d1
                head_ = (prev @ REL[b]).translation; ln = ad.bones[b].length
                if pz.floor and (head_ + di * ln).z < .03: di = Vector((di.x, di.y, max(di.z, (.03 - head_.z) / ln))).normalized()
                q = rq @ RQ[b]; q = (q @ Y).rotation_difference(di) @ q; prev = q.to_matrix().to_4x4(); prev.translation = head_; M[b] = prev


def smooth_chain(Ms, bones, root, loop, times=2):
    """Alisa en el tiempo los giros de una cadena, sin despegarla de su hueso."""
    for _ in range(times):
        for b in bones:
            qs = [M[b].to_quaternion() for M in Ms]; n = len(qs); new = []
            for i in range(n):
                a, c = (qs[i - 1], qs[(i + 1) % n]) if loop else (qs[max(i - 1, 0)], qs[min(i + 1, n - 1)])
                if a.dot(c) < 0: c = -c
                new.append(qs[i].slerp(a.slerp(c, .5), .45))
            for M, q in zip(Ms, new): t_ = M[b].translation.copy(); M[b] = q.to_matrix().to_4x4(); M[b].translation = t_
    for M in Ms:
        prev = M[root]
        for b in bones: M[b].translation = (prev @ REL[b]).translation; prev = M[b]


def simulate(fn, length, loop):
    n = max(1, round(length * FPS)); count = n if loop else n + 1
    if "coat_frames" in globals(): Ms = coat_frames(fn, length, count, loop)
    else: Ms = [solve(fn(i / FPS)) for i in range(count)]
    if TAIL_N: tail_frames(fn, length, loop, Ms); smooth_chain(Ms, [f"hips_tail_{j + 1}" for j in range(TAIL_N)], "hips", loop)
    hang_frames(fn, length, loop, Ms)
    for pre, o in HANG.items(): smooth_chain(Ms, [f"{pre}_{j + 1}" for j in range(o["n"])], BONES[f"{pre}_1"][0], loop, 1)
    if "after_frames" in globals(): after_frames(fn, length, loop, Ms)
    return Ms + [Ms[0]] if loop else Ms


def bake(name, fn, length, loop):
    frames = simulate(fn, length, loop); act = bpy.data.actions.new(name); act.use_fake_user = True
    arm.animation_data_create(); arm.animation_data.action = act; last = {}; N_ = len(frames); rot = {b: np.zeros((N_, 4)) for b in BN}; loc_ = {b: np.zeros((N_, 3)) for b in MOVES}; worst = (0, "")
    for i, M in enumerate(frames):
        for b in BN:
            par = BONES[b][0]; loc, q, _ = (((M[par] @ REL[b]) if par else REL[b]).inverted() @ M[b]).decompose()
            if b in last:
                if last[b].dot(q) < 0: q.negate()
                j_ = math.degrees(last[b].rotation_difference(q).angle); worst = max(worst, (round(min(j_, 360 - j_)), b))
            last[b] = q.copy(); rot[b][i] = q[:]
            if b in loc_: loc_[b][i] = loc
    if not hasattr(act, "fcurves"):                                          # acciones por capas (Blender 5)
        slot = act.slots.new(id_type="OBJECT", name=arm.name); bag = act.layers.new("Capa").strips.new(type="KEYFRAME").channelbag(slot, ensure=True); arm.animation_data.action_slot = slot; curves = bag.fcurves
    else: curves = act.fcurves
    fr = np.arange(N_, dtype=np.float32)
    def curve_(path, i, vals):
        c = curves.new(path, index=i); c.keyframe_points.add(N_); c.keyframe_points.foreach_set("co", np.stack([fr, vals.astype(np.float32)], 1).ravel()); c.keyframe_points.foreach_set("interpolation", [1] * N_); c.update()
    for b in BN:
        for i in range(4): curve_(f'pose.bones["{b}"].rotation_quaternion', i, rot[b][:, i])
    for b, l_ in loc_.items():
        for i in range(3): curve_(f'pose.bones["{b}"].location', i, l_[:, i])
    print(f"{name}: {N_} cuadros, giro más grande entre cuadros {worst[0]}° ({worst[1]})")


def make_all():
    only = os.environ.get("ANIMS", "").split(",") if os.environ.get("ANIMS") else None
    for name, fn, length, loop in ANIMS:
        if only is None or name in only: bake(name, fn, length, loop)
    scene.frame_set(0)

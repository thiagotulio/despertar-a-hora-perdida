# Gera os lutadores e as arenas do "Despertar: Batalha de Ranks" no Blender.
# Uso: blender --background --python build_assets.py -- <pasta_de_saida>
# Cada parte do corpo vira um objeto com a origem na articulacao (o Godot anima girando os nos).
import bpy, bmesh, math, os, random, sys
from mathutils import Vector, Matrix

OUT = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else os.path.abspath('out')
os.makedirs(os.path.join(OUT, 'models'), exist_ok=True)
os.makedirs(os.path.join(OUT, 'stages'), exist_ok=True)

MATS = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()


def mat(name, color, emit=0.0, emit_color=None, rough=0.7, metal=0.0):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), None) or nt.nodes.new('ShaderNodeOutputMaterial')
        bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
        nt.links.new(bsdf.outputs[0], out.inputs[0])
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Roughness'].default_value = rough
    bsdf.inputs['Metallic'].default_value = metal
    if emit > 0:
        bsdf.inputs['Emission Color'].default_value = (*(emit_color or color), 1)
        bsdf.inputs['Emission Strength'].default_value = emit
    m.diffuse_color = (*color, 1)
    MATS[name] = m
    return m


def rot_to(direction):
    return Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized()).to_matrix().to_4x4()


def scale_m(sx, sy, sz):
    return Matrix.Diagonal((sx, sy, sz, 1))


class Part:
    """Um pedaco do corpo (ou do cenario): varias formas num so mesh, origem no pivo."""

    def __init__(self, name, pivot=(0, 0, 0), parent=None):
        self.name, self.pivot, self.parent = name, Vector(pivot), parent
        self.bm = bmesh.new()
        self.mats = []
        self.obj = None

    def _run(self, m, smooth, fn, **kw):
        n = len(self.bm.faces)
        fn(self.bm, **kw)
        self.bm.faces.ensure_lookup_table()
        if m not in self.mats:
            self.mats.append(m)
        idx = self.mats.index(m)
        for i in range(n, len(self.bm.faces)):
            f = self.bm.faces[i]
            f.material_index = idx
            f.smooth = smooth

    def _T(self, c):
        return Matrix.Translation(Vector(c) - self.pivot)

    def ell(self, c, r, m, rot=None, seg=14, smooth=True):
        M = self._T(c) @ (rot or Matrix.Identity(4)) @ scale_m(*r)
        self._run(m, smooth, bmesh.ops.create_uvsphere, u_segments=seg, v_segments=max(6, seg // 2 + 1), radius=1.0, matrix=M)

    def tube(self, a, b, r1, r2, m, seg=12, squash=(1, 1), smooth=True):
        a, b = Vector(a), Vector(b)
        d = b - a
        M = self._T((a + b) / 2) @ rot_to(d) @ scale_m(squash[0], squash[1], 1)
        self._run(m, smooth, bmesh.ops.create_cone, cap_ends=True, cap_tris=False, segments=seg,
                  radius1=r1, radius2=max(r2, 0.0005), depth=d.length, matrix=M)

    def cone(self, base, tip, r, m, seg=8):
        self.tube(base, tip, r, 0.0005, m, seg=seg)

    def box(self, c, size, m, rot=None, smooth=False):
        M = self._T(c) @ (rot or Matrix.Identity(4)) @ scale_m(*size)
        self._run(m, smooth, bmesh.ops.create_cube, size=1.0, matrix=M)

    def build(self):
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        if self.parent is not None:
            ob.parent = self.parent.obj
            ob.location = self.pivot - self.parent.pivot
        else:
            ob.location = self.pivot
        self.obj = ob
        return ob


class Empty:
    def __init__(self, name):
        self.pivot = Vector()
        self.obj = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(self.obj)


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_apply=True)
    print('EXPORTADO', path)


# ---------------------------------------------------------------- lutadores

def hair(head, s, H):
    style = s['hair']
    head.ell((0, 0.012, 1.705), (0.113, 0.123, 0.112), H)
    # franja: mechas caindo na testa
    for i, x in enumerate((-0.075, -0.04, -0.005, 0.03, 0.065)):
        tip_x = x * 1.15 + (0.01 if i % 2 else -0.01)
        head.cone((x, -0.075, 1.77), (tip_x, -0.118, 1.655 + (i % 2) * 0.02), 0.03, H)
    # costeletas
    for sx in (-1, 1):
        head.cone((sx * 0.1, -0.03, 1.72), (sx * 0.108, -0.05, 1.6), 0.028, H)
    rnd = random.Random(s['seed'])
    if style == 'shadow':  # espetado para tras, estilo "cacador"
        for i in range(11):
            a = -1.1 + i * 0.22
            base = Vector((math.sin(a) * 0.09, 0.05, 1.75 + rnd.uniform(-0.03, 0.02)))
            d = Vector((math.sin(a) * 0.6, 1.0, rnd.uniform(-0.1, 0.45))).normalized()
            head.cone(base, base + d * rnd.uniform(0.13, 0.2), 0.045, H)
        for i in range(5):
            x = -0.06 + i * 0.03
            head.cone((x, -0.02, 1.8), (x * 1.5, -0.05 + rnd.uniform(0, 0.08), 1.92), 0.04, H)
    elif style == 'long':  # longo com rabo de cavalo
        head.ell((0, 0.075, 1.5), (0.11, 0.05, 0.24), H)
        head.ell((0, 0.11, 1.74), (0.05, 0.05, 0.05), s['accent_mat'])  # prendedor
        head.tube((0, 0.13, 1.74), (0, 0.2, 1.3), 0.06, 0.015, H)
        for sx in (-1, 1):
            head.tube((sx * 0.095, -0.045, 1.66), (sx * 0.1, -0.06, 1.42), 0.03, 0.01, H)
    elif style == 'messy':
        for i in range(16):
            a = rnd.uniform(0, math.tau)
            el = rnd.uniform(0.2, 1.1)
            d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el) * 0.8 + 0.25, math.sin(el)))
            base = Vector((0, 0.01, 1.7)) + d * 0.095
            head.cone(base, base + d * rnd.uniform(0.07, 0.12), 0.04, H)
    elif style == 'up':  # topete arrepiado para cima
        for i in range(9):
            x = -0.08 + i * 0.02
            base = Vector((x, -0.04 + (i % 3) * 0.04, 1.78))
            tip = base + Vector((x * 0.6, rnd.uniform(-0.06, 0.05), rnd.uniform(0.14, 0.22)))
            head.cone(base, tip, 0.04, H)
        for sx in (-1, 1):
            head.ell((sx * 0.1, 0.01, 1.66), (0.02, 0.07, 0.06), H)


def weapon(hand, s, x):
    w = s['weapon']
    dark = mat('w_cabo', (0.05, 0.05, 0.07), rough=0.5)
    glow = s['blade_mat']
    if w == 'daggers':
        hand.tube((x, 0, 0.88), (x, 0, 0.77), 0.016, 0.016, dark)
        hand.box((x, 0, 0.765), (0.02, 0.09, 0.018), dark)
        hand.tube((x, 0, 0.76), (x, 0, 0.47), 0.028, 0.001, glow, seg=4, squash=(0.35, 1.0), smooth=False)
    elif w == 'spear':
        gold = mat('lanca_ouro', (0.85, 0.7, 0.3), rough=0.3, metal=0.8)
        hand.tube((x, 0, 1.45), (x, 0, -0.05), 0.017, 0.017, gold)
        hand.ell((x, 0, 1.47), (0.04, 0.04, 0.04), glow)
        hand.tube((x, 0, -0.04), (x, 0, -0.38), 0.045, 0.001, glow, seg=4, squash=(0.3, 1.0), smooth=False)
        hand.ell((x, 0, -0.04), (0.03, 0.03, 0.02), gold)
    elif w == 'sword':
        hand.tube((x, 0, 0.9), (x, 0, 0.76), 0.018, 0.018, dark)
        hand.box((x, 0, 0.755), (0.03, 0.17, 0.025), mat('guarda', (0.75, 0.6, 0.25), rough=0.3, metal=0.9))
        steel = mat('aco', (0.75, 0.78, 0.85), rough=0.2, metal=1.0)
        hand.box((x, 0, 0.43), (0.012, 0.06, 0.62), steel)
        hand.box((x, -0.032, 0.43), (0.006, 0.008, 0.62), glow)  # fio dourado
        hand.tube((x, 0, 0.12), (x, 0, 0.04), 0.045, 0.001, steel, seg=4, squash=(0.25, 1.0), smooth=False)


def fighter(s):
    reset()
    random.seed(s['seed'])
    SK = mat('pele', s['skin'], rough=0.8)
    H = mat('cabelo', s['hair_col'], rough=0.6)
    TOP = mat('roupa', s['top'])
    INNER = mat('camisa', s['inner'])
    PANTS = mat('calca', s['pants'])
    SHOE = mat('sapato', s['shoes'], rough=0.4)
    EYE = mat('olhos', s['eye'], emit=s['eye_glow'])
    ACC = mat('detalhe', s['accent'], emit=s.get('accent_glow', 0.0))
    s['accent_mat'] = ACC
    s['blade_mat'] = mat('lamina', s['blade'], emit=s.get('blade_glow', 2.0), rough=0.2, metal=0.5)
    COAT = mat('casaco', s['coat']) if s.get('coat') else TOP

    root = Empty('Root')
    hips = Part('Hips', (0, 0, 0.95), root)
    hips.ell((0, 0, 0.97), (0.15, 0.105, 0.11), PANTS)
    hips.tube((0, 0, 1.0), (0, 0, 1.05), 0.148, 0.148, ACC if s.get('belt_accent') else mat('cinto', (0.08, 0.07, 0.07)), squash=(1, 0.72))
    if s.get('coat'):  # abas do sobretudo
        hips.box((0, 0.085, 0.72), (0.3, 0.025, 0.5), COAT, rot=Matrix.Rotation(math.radians(-8), 4, 'X'))
        for sx in (-1, 1):
            hips.box((sx * 0.155, 0.02, 0.74), (0.025, 0.14, 0.44), COAT, rot=Matrix.Rotation(math.radians(sx * 6), 4, 'Y'))
    hips.build()

    torso = Part('Torso', (0, 0, 1.03), hips)
    torso.tube((0, 0, 1.03), (0, 0, 1.41), 0.135, 0.185, COAT, squash=(1, 0.62))
    torso.ell((0, -0.02, 1.32), (0.15, 0.1, 0.09), COAT)  # peitoral
    for sx in (-1, 1):
        torso.ell((sx * 0.2, 0, 1.4), (0.075, 0.075, 0.07), COAT)
    torso.tube((0, 0, 1.39), (0, 0, 1.56), 0.048, 0.044, SK)
    if s.get('coat'):
        torso.box((0, -0.098, 1.22), (0.09, 0.03, 0.36), INNER)  # camisa aparecendo
        for sx in (-1, 1):  # gola alta
            torso.box((sx * 0.07, -0.02, 1.47), (0.04, 0.13, 0.12), COAT, rot=Matrix.Rotation(math.radians(sx * 15), 4, 'Y'))
        torso.box((0, 0.05, 1.47), (0.16, 0.04, 0.13), COAT)
    if s.get('hood'):
        torso.ell((0, 0.1, 1.45), (0.13, 0.075, 0.085), COAT)
        for sx in (-1, 1):
            torso.tube((sx * 0.04, -0.1, 1.36), (sx * 0.045, -0.115, 1.18), 0.008, 0.008, INNER)
    if s.get('scarf'):
        torso.tube((0, 0, 1.42), (0, 0, 1.5), 0.075, 0.07, ACC)
        torso.box((0.05, 0.1, 1.3), (0.06, 0.02, 0.28), ACC, rot=Matrix.Rotation(math.radians(-12), 4, 'X'))
    if s.get('emblem'):
        torso.ell((-0.07, -0.105, 1.3), (0.022, 0.01, 0.022), ACC)
    torso.build()

    head = Part('Head', (0, 0, 1.53), torso)
    head.ell((0, -0.005, 1.67), (0.098, 0.108, 0.122), SK)
    head.ell((0, -0.035, 1.6), (0.07, 0.075, 0.065), SK)  # queixo fino
    for sx in (-1, 1):
        head.ell((sx * 0.041, -0.098, 1.672), (0.024, 0.012, 0.011), EYE, rot=Matrix.Rotation(math.radians(sx * -12), 4, 'Y'))
        head.box((sx * 0.043, -0.1, 1.698), (0.045, 0.008, 0.008), H, rot=Matrix.Rotation(math.radians(sx * -14), 4, 'Y'))  # sobrancelha
        head.ell((sx * 0.1, 0.0, 1.66), (0.015, 0.025, 0.035), SK)  # orelha
    if s.get('scar'):
        head.box((0.05, -0.1, 1.64), (0.006, 0.006, 0.05), mat('cicatriz', (0.6, 0.25, 0.25)), rot=Matrix.Rotation(math.radians(20), 4, 'Y'))
    hair(head, s, H)
    head.build()

    long_sleeve = s.get('long_sleeve', True)
    for side, sx in (('L', 1), ('R', -1)):
        x = sx * 0.215
        ua = Part('UpperArm_' + side, (x, 0, 1.41), torso)
        ua.tube((x, 0, 1.43), (x, 0, 1.16), 0.058, 0.046, COAT)
        ua.build()
        la = Part('LowerArm_' + side, (x, 0, 1.15), ua)
        la.ell((x, 0, 1.15), (0.047, 0.047, 0.047), COAT if long_sleeve else SK)
        la.tube((x, 0, 1.15), (x, 0, 0.9), 0.045, 0.034, COAT if long_sleeve else SK)
        if long_sleeve:
            la.tube((x, 0, 0.96), (x, 0, 0.9), 0.05, 0.05, ACC if s.get('cuff_accent') else COAT)
        la.build()
        hd = Part('Hand_' + side, (x, 0, 0.9), la)
        handm = mat('faixa', (0.92, 0.9, 0.85)) if s.get('wraps') else (mat('luva', s['glove']) if s.get('glove') else SK)
        hd.ell((x, -0.008, 0.84), (0.034, 0.045, 0.058), handm)
        hd.ell((x + sx * 0.02, -0.035, 0.86), (0.014, 0.014, 0.03), handm)  # polegar
        if s['weapon'] == 'daggers' or (s['weapon'] in ('spear', 'sword') and side == 'R'):
            weapon(hd, s, x)
        hd.build()

        th = Part('Thigh_' + side, (sx * 0.095, 0, 0.93), hips)
        th.tube((sx * 0.095, 0, 0.95), (sx * 0.095, 0, 0.5), 0.078, 0.056, PANTS)
        th.build()
        sh = Part('Shin_' + side, (sx * 0.095, 0, 0.5), th)
        sh.ell((sx * 0.095, 0, 0.5), (0.057, 0.057, 0.057), PANTS)
        sh.tube((sx * 0.095, 0, 0.5), (sx * 0.095, 0, 0.1), 0.055, 0.042, PANTS)
        if s.get('boots'):
            sh.tube((sx * 0.095, 0, 0.3), (sx * 0.095, 0, 0.08), 0.054, 0.05, SHOE)
        sh.build()
        ft = Part('Foot_' + side, (sx * 0.095, 0, 0.08), sh)
        ft.ell((sx * 0.095, -0.045, 0.045), (0.052, 0.115, 0.048), SHOE)
        ft.box((sx * 0.095, -0.04, 0.008), (0.1, 0.23, 0.016), mat('sola', (0.9, 0.9, 0.9) if s.get('sneakers') else (0.05, 0.05, 0.05)))
        ft.build()

    export(os.path.join(OUT, 'models', s['id'] + '.glb'))


FIGHTERS = [
    dict(id='seo', seed=7, hair='shadow', skin=(0.93, 0.8, 0.72), hair_col=(0.03, 0.03, 0.05),
         top=(0.06, 0.06, 0.09), coat=(0.05, 0.05, 0.08), inner=(0.25, 0.2, 0.35), pants=(0.07, 0.07, 0.1),
         shoes=(0.04, 0.04, 0.05), eye=(0.65, 0.35, 1.0), eye_glow=6.0, accent=(0.5, 0.25, 0.9), accent_glow=2.0,
         blade=(0.6, 0.3, 1.0), blade_glow=4.0, weapon='daggers', boots=True, cuff_accent=True, glove=(0.05, 0.05, 0.06)),
    dict(id='yoon', seed=11, hair='long', skin=(0.95, 0.84, 0.77), hair_col=(0.12, 0.2, 0.45),
         top=(0.88, 0.9, 0.95), inner=(0.2, 0.35, 0.7), pants=(0.15, 0.2, 0.35), shoes=(0.85, 0.85, 0.9),
         eye=(0.3, 0.8, 1.0), eye_glow=5.0, accent=(0.2, 0.7, 1.0), accent_glow=3.0, blade=(0.3, 0.85, 1.0),
         blade_glow=5.0, weapon='spear', belt_accent=True, scarf=True, cuff_accent=True),
    dict(id='do', seed=23, hair='messy', skin=(0.92, 0.8, 0.7), hair_col=(0.22, 0.14, 0.1),
         top=(0.2, 0.22, 0.26), coat=(0.33, 0.3, 0.25), inner=(0.9, 0.9, 0.88), pants=(0.12, 0.13, 0.16),
         shoes=(0.2, 0.12, 0.08), eye=(1.0, 0.8, 0.3), eye_glow=4.0, accent=(1.0, 0.78, 0.3), accent_glow=3.0,
         blade=(1.0, 0.8, 0.3), blade_glow=4.0, weapon='sword', emblem=True, boots=True),
    dict(id='park', seed=31, hair='up', skin=(0.9, 0.76, 0.66), hair_col=(0.95, 0.92, 0.85),
         top=(0.75, 0.08, 0.1), coat=None, inner=(0.95, 0.95, 0.95), pants=(0.1, 0.1, 0.12),
         shoes=(0.95, 0.95, 0.95), eye=(1.0, 0.3, 0.25), eye_glow=3.0, accent=(1.0, 0.25, 0.2), accent_glow=1.5,
         blade=(1.0, 0.3, 0.2), weapon='none', hood=True, wraps=True, scar=True, sneakers=True, long_sleeve=False),
]


# ---------------------------------------------------------------- arenas

def windows(part, x0, x1, y, z0, z1, rnd, lit_mats, dark_m):
    nx = max(1, int((x1 - x0) / 1.6))
    nz = max(1, int((z1 - z0) / 2.2))
    for i in range(nx):
        for j in range(nz):
            if rnd.random() < 0.25:
                continue
            m = rnd.choice(lit_mats) if rnd.random() < 0.45 else dark_m
            cx = x0 + (i + 0.5) * (x1 - x0) / nx
            cz = z0 + (j + 0.5) * (z1 - z0) / nz
            part.box((cx, y, cz), (0.8, 0.1, 1.1), m)


def stage_rooftop():
    reset()
    rnd = random.Random(3)
    concrete = mat('concreto', (0.13, 0.135, 0.16), rough=0.9)
    trim = mat('borda', (0.2, 0.2, 0.24))
    metal = mat('metal', (0.35, 0.37, 0.42), rough=0.4, metal=0.7)
    bld = mat('predio', (0.07, 0.08, 0.12), rough=0.9)
    warm = mat('janela_quente', (1.0, 0.75, 0.4), emit=1.6)
    cool = mat('janela_fria', (0.5, 0.75, 1.0), emit=1.6)
    dark = mat('janela_apagada', (0.1, 0.12, 0.18), rough=0.2)
    neon_p = mat('neon_rosa', (1.0, 0.2, 0.6), emit=2.2)
    neon_c = mat('neon_ciano', (0.2, 0.9, 1.0), emit=2.0)
    gate = mat('portal', (0.25, 0.55, 1.0), emit=12.0)
    gate_in = mat('portal_dentro', (0.05, 0.1, 0.4), emit=2.5)
    moon = mat('lua', (0.85, 0.88, 1.0), emit=4.0)

    floor = Part('Floor')
    floor.box((0, 0, -0.2), (34, 9, 0.4), concrete)
    floor.box((0, 4.4, 0.25), (34, 0.3, 0.5), trim)
    for i in range(-16, 17, 2):  # juntas do piso
        floor.box((i, 0, 0.002), (0.04, 9, 0.01), trim)
    for x in range(-16, 17, 2):  # grade do fundo
        floor.tube((x, 4.3, 0.5), (x, 4.3, 1.5), 0.04, 0.04, metal, seg=6)
    floor.tube((-17, 4.3, 1.5), (17, 4.3, 1.5), 0.05, 0.05, metal, seg=6)
    floor.tube((-17, 4.3, 1.0), (17, 4.3, 1.0), 0.03, 0.03, metal, seg=6)
    # caixa d'agua, ar-condicionado e placa de neon
    floor.tube((-13, 3, 0), (-13, 3, 3.2), 1.2, 1.2, metal, seg=16)
    floor.tube((-13, 3, 3.2), (-13, 3, 3.8), 1.2, 0.3, metal, seg=16)
    for x in (7.5, 9.2):
        floor.box((x, 3.4, 0.6), (1.4, 1.0, 1.2), metal)
        floor.tube((x, 2.88, 0.6), (x, 2.87, 0.6), 0.4, 0.4, trim, seg=12)
    floor.box((9, 6.5, 3.6), (6, 0.15, 1.6), mat('placa', (0.05, 0.05, 0.08)))
    floor.box((9, 6.4, 4.25), (5.6, 0.1, 0.08), neon_p)
    floor.box((9, 6.4, 2.95), (5.6, 0.1, 0.08), neon_p)
    for i in range(6):
        floor.box((6.6 + i * 0.95, 6.4, 3.6), (0.5, 0.1, 0.9 if i % 2 else 0.6), neon_c)
    floor.box((7, 6.55, 1.5), (0.12, 0.12, 3.0), metal)
    floor.box((11, 6.55, 1.5), (0.12, 0.12, 3.0), metal)
    floor.build()

    city = Part('City')
    x = -90.0
    while x < 90:
        w = rnd.uniform(6, 14)
        y = rnd.uniform(16, 40)
        h = rnd.uniform(8, 45) * (1.4 if abs(x) > 30 else 1.0)
        city.box((x + w / 2, y + 4, -40 + h / 2 + 20), (w, 8, h + 40), bld)
        windows(city, x + 0.8, x + w - 0.8, y - 0.02, -10, h - 21, rnd, [warm, cool], dark)
        if rnd.random() < 0.3:
            city.tube((x + w / 2, y + 4, h - 20), (x + w / 2, y + 4, h - 14), 0.15, 0.05, metal, seg=6)
            city.ell((x + w / 2, y + 4, h - 13.9), (0.25, 0.25, 0.25), neon_p)
        x += w + rnd.uniform(0.5, 4)
    city.build()

    sky = Part('Sky')
    rot = Matrix.Rotation(math.radians(90), 4, 'X')
    # o Portal (Gate) azul no ceu
    for k in range(48):
        a0, a1 = k / 48 * math.tau, (k + 1) / 48 * math.tau
        p0 = Vector((math.cos(a0) * 11, 70, 32 + math.sin(a0) * 11))
        p1 = Vector((math.cos(a1) * 11, 70, 32 + math.sin(a1) * 11))
        sky.tube(p0, p1, 0.9, 0.9, gate, seg=8)
    sky.ell((0, 70.5, 32), (10.5, 0.4, 10.5), gate_in, rot=None, seg=32)
    for k in range(14):  # rachaduras saindo do portal
        a = k / 14 * math.tau + rnd.uniform(-0.1, 0.1)
        p0 = Vector((math.cos(a) * 11.5, 70.2, 32 + math.sin(a) * 11.5))
        p1 = p0 + Vector((math.cos(a), 0, math.sin(a))) * rnd.uniform(3, 8)
        sky.tube(p0, p1, 0.25, 0.02, gate, seg=4)
    sky.ell((-60, 120, 55), (7, 7, 7), moon, seg=24)
    sky.build()
    export(os.path.join(OUT, 'stages', 'rooftop.glb'))


def stage_dungeon():
    reset()
    rnd = random.Random(9)
    stone = mat('pedra', (0.22, 0.2, 0.22), rough=0.95)
    stone2 = mat('pedra2', (0.16, 0.14, 0.16), rough=0.95)
    gold = mat('ouro_velho', (0.55, 0.42, 0.2), rough=0.4, metal=0.8)
    fire = mat('fogo', (1.0, 0.5, 0.15), emit=4.0)
    crystal = mat('cristal', (1.0, 0.15, 0.2), emit=2.5)
    gate = mat('portal_vermelho', (1.0, 0.1, 0.15), emit=3.5)
    gate_in = mat('portal_vermelho_dentro', (0.25, 0.0, 0.05), emit=2.0)

    floor = Part('Floor')
    for i in range(-17, 17):
        for j in range(-4, 5):
            m = stone if (i + j) % 2 == 0 else stone2
            floor.box((i + 0.5, j + 0.5, -0.2 + rnd.uniform(-0.015, 0.0)), (0.97, 0.97, 0.4), m)
    floor.box((0, 6.5, 6), (40, 1, 14), stone2)  # parede do fundo
    for x in range(-16, 17, 4):  # pilares
        floor.tube((x, 5, 0), (x, 5, 9), 0.6, 0.55, stone, seg=10)
        floor.box((x, 5, 0.25), (1.6, 1.6, 0.5), stone2)
        floor.box((x, 5, 8.9), (1.6, 1.6, 0.4), stone2)
        floor.tube((x + 0.9, 4.5, 3.2), (x + 0.9, 4.5, 3.6), 0.12, 0.18, gold, seg=8)
        floor.ell((x + 0.9, 4.5, 3.85), (0.16, 0.16, 0.3), fire)
    # portal vermelho na parede
    for k in range(40):
        a0, a1 = k / 40 * math.tau, (k + 1) / 40 * math.tau
        p0 = Vector((math.cos(a0) * 3.6, 5.9, 5.2 + math.sin(a0) * 4.4))
        p1 = Vector((math.cos(a1) * 3.6, 5.9, 5.2 + math.sin(a1) * 4.4))
        floor.tube(p0, p1, 0.3, 0.3, gate, seg=8)
    floor.ell((0, 6.0, 5.2), (3.4, 0.1, 4.2), gate_in, seg=24)
    # trono de pedra e cristais
    floor.box((0, 4.8, 0.5), (3, 1.4, 1.0), stone2)
    for _ in range(26):
        x = rnd.uniform(-16, 16)
        if abs(x) < 2.5:
            continue
        y = rnd.uniform(3.2, 4.4)
        base = Vector((x, y, 0))
        tip = base + Vector((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.3, 0.3), rnd.uniform(0.6, 1.8)))
        floor.cone(base, tip, rnd.uniform(0.12, 0.3), crystal, seg=5)
    for x in range(-17, 18, 3):  # correntes no teto
        floor.tube((x, 3.5, 14), (x + 0.3, 3.5, 9 + rnd.uniform(-1, 1)), 0.05, 0.05, gold, seg=4)
    floor.build()
    export(os.path.join(OUT, 'stages', 'dungeon.glb'))


for spec in FIGHTERS:
    fighter(spec)
stage_rooftop()
stage_dungeon()
print('PRONTO')

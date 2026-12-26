# Gera os lutadores e as arenas do "Despertar: Batalha de Ranks" no Blender.
# Uso: blender --background --python build_assets.py -- <pasta_de_saida> [so=seo,yoon] [revisao=<pasta>] [sem_arenas]
# Lutadores: um corpo só com esqueleto (pose A), pesos automáticos, rosto pintado em textura,
# cabelo em mechas e roupas em camadas. O Godot anima o esqueleto (scripts/rig.gd).
import bpy, bmesh, math, os, random, sys
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = os.path.abspath(ARGS[0]) if ARGS else os.path.abspath('out')
OPT = dict(a.split('=', 1) if '=' in a else (a, '1') for a in ARGS[1:])
SCRIPT_DIR = os.path.dirname(os.path.abspath(sys.argv[sys.argv.index('--python') + 1]))
TEX_DIR = os.path.join(SCRIPT_DIR, 'tex')
for _d in ('models', 'stages'):
    os.makedirs(os.path.join(OUT, _d), exist_ok=True)
os.makedirs(TEX_DIR, exist_ok=True)

MATS = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()


def mat(name, color, emit=0.0, emit_color=None, rough=0.7, metal=0.0, tex=None, emit_tex=None):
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
    if tex is not None:
        it = nt.nodes.new('ShaderNodeTexImage')
        it.image = tex
        nt.links.new(it.outputs['Color'], bsdf.inputs['Base Color'])
        nt.nodes.active = it
    if emit_tex is not None:
        et = nt.nodes.new('ShaderNodeTexImage')
        et.image = emit_tex
        nt.links.new(et.outputs['Color'], bsdf.inputs['Emission Color'])
    if tex is not None:
        nt.nodes.active = it
    m.diffuse_color = (*color, 1)
    MATS[name] = m
    return m


def rot_to(direction):
    return Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized()).to_matrix().to_4x4()


def scale_m(sx, sy, sz):
    return Matrix.Diagonal((sx, sy, sz, 1))


def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


def apply_mods(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)
    return ob


class Part:
    """Um pedaco do cenario: varias formas num so mesh, origem no pivo."""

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


def revolve(g, top, prof, m, seg=32):
    """Superficie de revolucao em torno do eixo z; prof: (altura abaixo de top, raio) do alto para a boca e volta por dentro."""
    if m not in g.mats:
        g.mats.append(m)
    idx = g.mats.index(m)
    rings = [[g.bm.verts.new(top + Vector((math.cos(k / seg * math.tau) * r, math.sin(k / seg * math.tau) * r, -h)))
              for k in range(seg)] for h, r in prof]
    new = []
    for A, B in zip(rings, rings[1:]):
        for k in range(seg):
            new.append(g.bm.faces.new((A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k])))
    new.append(g.bm.faces.new(rings[0]))
    new.append(g.bm.faces.new(rings[-1]))
    for f in new:
        f.material_index = idx
        f.smooth = len(f.verts) == 4
    bmesh.ops.recalc_face_normals(g.bm, faces=new)


def bell(g, top, size, m, trim):
    """Sino de bronze pendurado em top (boca para baixo), altura ~ size."""
    top = Vector(top)
    s = size
    prof = [(0.0, 0.12), (0.03, 0.22), (0.09, 0.3), (0.2, 0.345), (0.45, 0.38), (0.7, 0.44), (0.88, 0.54), (1.0, 0.63),
            (1.0, 0.57), (0.86, 0.47), (0.5, 0.33), (0.15, 0.25)]
    revolve(g, top, [(h * s, r * s) for h, r in prof], m)
    for h, r in ((0.24, 0.352), (0.66, 0.43), (0.95, 0.6)):
        revolve(g, top, [((h - 0.02) * s, (r - 0.02) * s), ((h - 0.015) * s, (r + 0.018) * s),
                         ((h + 0.015) * s, (r + 0.024) * s), ((h + 0.02) * s, (r - 0.02) * s)], trim)
    g.ell(top - Vector((0, 0, 1.0 * s)), (0.13 * s,) * 3, trim, seg=14)
    g.ell(top + Vector((0, 0, 0.03 * s)), (0.1 * s, 0.1 * s, 0.09 * s), trim, seg=12)


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_apply=True)
    print('EXPORTADO', path)


# ================================================================ lutadores

JOINTS = ['Hips', 'Torso', 'Head', 'UpperArm_L', 'LowerArm_L', 'Hand_L', 'UpperArm_R', 'LowerArm_R', 'Hand_R',
          'Thigh_L', 'Shin_L', 'Foot_L', 'Thigh_R', 'Shin_R', 'Foot_R']


class Geo:
    """Malha montada com primitivas em coordenadas do mundo, um material por forma."""

    def __init__(self):
        self.bm = bmesh.new()
        self.mats = []

    def _mat(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def _add(self, m, smooth, fn, **kw):
        n = len(self.bm.faces)
        fn(self.bm, **kw)
        self.bm.faces.ensure_lookup_table()
        idx = self._mat(m)
        for i in range(n, len(self.bm.faces)):
            f = self.bm.faces[i]
            f.material_index = idx
            f.smooth = smooth

    def ell(self, c, r, m=None, rot=None, seg=18, smooth=True):
        M = Matrix.Translation(Vector(c)) @ (rot or Matrix.Identity(4)) @ scale_m(*r)
        self._add(m, smooth, bmesh.ops.create_uvsphere, u_segments=seg, v_segments=max(8, seg // 2 + 2), radius=1.0, matrix=M)

    def tube(self, a, b, r1, r2, m=None, seg=16, squash=(1.0, 1.0), smooth=True):
        a, b = Vector(a), Vector(b)
        d = b - a
        M = Matrix.Translation((a + b) / 2) @ rot_to(d) @ scale_m(squash[0], squash[1], 1.0)
        self._add(m, smooth, bmesh.ops.create_cone, cap_ends=True, cap_tris=False, segments=seg,
                  radius1=max(r1, 0.0004), radius2=max(r2, 0.0004), depth=d.length, matrix=M)

    def cap(self, a, b, r1, r2, m=None, seg=16, squash=(1.0, 1.0), smooth=True):
        a, b = Vector(a), Vector(b)
        self.tube(a, b, r1, r2, m, seg, squash, smooth)
        R = rot_to(b - a) @ scale_m(squash[0], squash[1], 1.0)
        for p, r in ((a, r1), (b, r2)):
            if r > 0.003:
                M = Matrix.Translation(p) @ R @ scale_m(r, r, r)
                self._add(m, smooth, bmesh.ops.create_uvsphere, u_segments=seg, v_segments=max(8, seg // 2 + 2),
                          radius=1.0, matrix=M)

    def box(self, c, size, m=None, rot=None, smooth=False):
        M = Matrix.Translation(Vector(c)) @ (rot or Matrix.Identity(4)) @ scale_m(*size)
        self._add(m, smooth, bmesh.ops.create_cube, size=1.0, matrix=M)

    def loft(self, secs, m=None, smooth=False, tip=None, close_base=True):
        """Une secoes fechadas (listas de pontos com o mesmo tamanho); tip fecha numa ponta."""
        bm = self.bm
        idx = self._mat(m)
        rings = [[bm.verts.new(Vector(p)) for p in s] for s in secs]
        k = len(secs[0])
        new = []
        for i in range(len(rings) - 1):
            for j in range(k):
                new.append(bm.faces.new((rings[i][j], rings[i][(j + 1) % k], rings[i + 1][(j + 1) % k], rings[i + 1][j])))
        if tip is not None:
            tv = bm.verts.new(Vector(tip))
            for j in range(k):
                new.append(bm.faces.new((rings[-1][j], rings[-1][(j + 1) % k], tv)))
        else:
            new.append(bm.faces.new(rings[-1]))
        if close_base:
            new.append(bm.faces.new(list(reversed(rings[0]))))
        for f in new:
            f.material_index = idx
            f.smooth = smooth
        bmesh.ops.recalc_face_normals(bm, faces=new)

    def lock(self, pts, w0, m=None, flat=0.4, taper=0.9, sides=6, center=None):
        """Mecha de cabelo: tubo achatado que afina ate a ponta, seguindo pts (raiz -> ponta)."""
        c0 = center or HEAD_C
        n = len(pts)
        secs = []
        for i in range(n - 1):
            t = i / (n - 1)
            p = pts[i]
            T = (pts[i + 1] - pts[i - 1]) if i > 0 else (pts[1] - pts[0])
            T.normalize()
            N = p - c0
            N = N - T * N.dot(T)
            N = N.normalized() if N.length > 1e-6 else Vector((0, 1, 0))
            Bv = T.cross(N).normalized()
            w = w0 * (1.0 - t) ** taper * (1.0 + 0.25 * math.sin(math.pi * min(1.0, t * 1.6)))
            secs.append([p + Bv * (math.cos(a) * w) + N * (math.sin(a) * w * flat)
                         for a in (2 * math.pi * k / sides for k in range(sides))])
        self.loft(secs, m, smooth=True, tip=pts[-1])

    def obj(self, name):
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            if m is not None:
                me.materials.append(m)
        return link(bpy.data.objects.new(name, me))


def vol_mesh(name, g, voxel, smooth_iter=6, smooth_fac=0.6, m=None):
    """Une volumes que se sobrepoem (remesh por voxel) e suaviza as emendas."""
    ob = g.obj(name)
    rm = ob.modifiers.new('remesh', 'REMESH')
    rm.mode = 'VOXEL'
    rm.voxel_size = voxel
    rm.adaptivity = 0.0
    rm.use_smooth_shade = True
    if smooth_iter:
        sm = ob.modifiers.new('suave', 'SMOOTH')
        sm.factor = smooth_fac
        sm.iterations = smooth_iter
    apply_mods(ob)
    if m is not None:
        ob.data.materials.clear()
        ob.data.materials.append(m)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def solidify(ob, thick, inner_mat_offset=0):
    sol = ob.modifiers.new('espessura', 'SOLIDIFY')
    sol.thickness = thick
    sol.offset = -1.0
    sol.use_even_offset = True
    sol.use_rim = True
    sol.material_offset = inner_mat_offset
    apply_mods(ob)
    return ob


def grid_obj(name, P, closed, mats, axis_pts=None, thick=0.008, inner=False, smooth=True):
    """Superficie entre linhas de pontos (P[linha][coluna]); normais para fora e com espessura."""
    bm = bmesh.new()
    V = [[bm.verts.new(p) for p in row] for row in P]
    nr, nc = len(P), len(P[0])
    cols = nc if closed else nc - 1
    for i in range(nr - 1):
        for j in range(cols):
            j2 = (j + 1) % nc
            f = bm.faces.new((V[i][j], V[i][j2], V[i + 1][j2], V[i + 1][j]))
            f.smooth = smooth
    bm.normal_update()
    score = 0.0
    for i, f in enumerate(bm.faces):
        c = f.calc_center_median()
        ref = axis_pts(c) if axis_pts else Vector((0, 0, c.z))
        score += f.normal.dot(c - ref)
    if score < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    ob = link(bpy.data.objects.new(name, me))
    return solidify(ob, thick, 1 if inner and len(mats) > 1 else 0)


# ---------------------------------------------------------------- pesos

def set_weights(ob, table):
    """table: lista (um por vertice) de dicionarios osso -> peso."""
    groups = {}
    for i, wd in enumerate(table):
        tot = sum(wd.values()) or 1.0
        for b, w in wd.items():
            if w <= 1e-4:
                continue
            g = groups.get(b)
            if g is None:
                g = ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)
                groups[b] = g
            g.add([i], w / tot, 'REPLACE')


def rigid(ob, bone):
    set_weights(ob, [{bone: 1.0}] * len(ob.data.vertices))
    return ob


def by_fn(ob, fn):
    set_weights(ob, [fn(v.co) for v in ob.data.vertices])
    return ob


class BodyWeights:
    """Copia os pesos do corpo para roupas e acessorios (vizinhos mais proximos)."""

    def __init__(self, body):
        names = {g.index: g.name for g in body.vertex_groups}
        me = body.data
        self.W = [{names[g.group]: g.weight for g in v.groups if g.weight > 1e-3} for v in me.vertices]
        self.kd = KDTree(len(me.vertices))
        for v in me.vertices:
            self.kd.insert(v.co, v.index)
        self.kd.balance()

    def at(self, co, k=6):
        acc, tot = {}, 0.0
        for _, idx, dist in self.kd.find_n(co, k):
            wt = 1.0 / (dist + 0.004)
            for b, w in self.W[idx].items():
                acc[b] = acc.get(b, 0.0) + w * wt
            tot += wt
        return {b: w / tot for b, w in acc.items()} if tot > 0 else {'Torso': 1.0}

    def transfer(self, ob):
        return by_fn(ob, self.at)


# ---------------------------------------------------------------- esqueleto e proporcoes

BUILDS = {
    'lean': dict(sx=0.2, L1=0.26, L2=0.25, chest=(0.145, 0.088, 0.155), chest_z=1.29, vlat=(0.045, 0.03), pec=None, bust=None,
                 plate=(0.134, 0.058, 0.2), lat=(0.06, 0.055, 0.12), waist=(0.132, 0.088), pelvis=(0.138, 0.1),
                 delt=(0.058, 0.064, 0.085),
                 glute=(0.07, 0.06, 0.08), back=0.05,
                 arm=(0.05, 0.04), fore=(0.044, 0.029), thigh=(0.088, 0.056), calf=(0.052, 0.034), neck=0.05,
                 trap=0.038, hand=1.0),
    'slim_f': dict(sx=0.178, L1=0.25, L2=0.24, chest=(0.128, 0.088, 0.14), pec=None, bust=(0.055, 0.042, 0.05), plate=None,
                   lat=(0.045, 0.05, 0.1), waist=(0.104, 0.078), pelvis=(0.156, 0.106), delt=(0.047, 0.054, 0.075),
                   glute=(0.076, 0.068, 0.085), back=0.045,
                   arm=(0.042, 0.034), fore=(0.038, 0.026), thigh=(0.09, 0.052), calf=(0.05, 0.031), neck=0.043,
                   trap=0.03, hand=0.92),
    'muscle': dict(sx=0.215, L1=0.26, L2=0.25, chest=(0.16, 0.096, 0.16), chest_z=1.29, vlat=(0.056, 0.034), pec=None, bust=None,
                   plate=(0.15, 0.068, 0.2),
                   lat=(0.075, 0.062, 0.13), waist=(0.137, 0.094), pelvis=(0.146, 0.102), delt=(0.07, 0.074, 0.092),
                   glute=(0.072, 0.062, 0.082), back=0.056,
                   arm=(0.058, 0.046), fore=(0.05, 0.033), thigh=(0.094, 0.06), calf=(0.056, 0.036), neck=0.058,
                   trap=0.05, hand=1.06),
}


def joints_of(B):
    J = {}
    for side, sx in (('L', 1), ('R', -1)):
        d = Vector((sx * math.sqrt(0.5), 0.0, -math.sqrt(0.5)))
        S = Vector((sx * B['sx'], 0.0, 1.415))
        E = S + d * B['L1']
        W = E + d * B['L2']
        J['S' + side], J['E' + side], J['W' + side], J['d' + side] = S, E, W, d
        J['H' + side] = Vector((sx * 0.095, 0.0, 0.93))
        J['K' + side] = Vector((sx * 0.095, 0.0, 0.5))
        J['A' + side] = Vector((sx * 0.095, 0.0, 0.085))
    return J


def rot_a(J, side):
    """Leva algo feito com o braco para baixo (pose I) para a pose A do modelo, girando no ombro."""
    sx = 1 if side == 'L' else -1
    S = J['S' + side]
    return Matrix.Translation(S) @ Matrix.Rotation(math.radians(-45 * sx), 4, 'Y') @ Matrix.Translation(-S)


def make_armature(J):
    ad = bpy.data.armatures.new('Armature')
    arm = link(bpy.data.objects.new('Armature', ad))
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    eb = ad.edit_bones

    def bone(name, head, tail, parent=None):
        b = eb.new(name)
        b.head, b.tail = Vector(head), Vector(tail)
        if parent:
            b.parent = eb[parent]
        return b

    bone('Hips', (0, 0, 0.95), (0, 0, 1.03))
    bone('Torso', (0, 0, 1.03), (0, 0, 1.40), 'Hips')
    bone('Head', (0, 0, 1.53), (0, 0, 1.76), 'Torso')
    for side in ('L', 'R'):
        S, E, W, d = J['S' + side], J['E' + side], J['W' + side], J['d' + side]
        bone('UpperArm_' + side, S, E, 'Torso')
        bone('LowerArm_' + side, E, W, 'UpperArm_' + side)
        bone('Hand_' + side, W, W + d * 0.11, 'LowerArm_' + side)
        H, K, A = J['H' + side], J['K' + side], J['A' + side]
        bone('Thigh_' + side, H, K, 'Hips')
        bone('Shin_' + side, K, A, 'Thigh_' + side)
        bone('Foot_' + side, A, A + Vector((0, -0.12, -0.05)), 'Shin_' + side)
    bpy.ops.object.mode_set(mode='OBJECT')
    return arm


# ---------------------------------------------------------------- corpo

def body_volumes(s, B, J):
    g = Geo()
    pf = s.get('loose', 0.006)  # folga da calca
    ch = B['chest']
    g.ell((0, 0.008, 0.935), (B['pelvis'][0], B['pelvis'][1], 0.105))
    for sx in (-1, 1):
        g.ell((sx * 0.066, 0.045, 0.905), B['glute'])  # gluteos
    g.ell((0, -0.004, 1.02), (B['waist'][0] + 0.012, B['waist'][1] + 0.006, 0.09))
    g.ell((0, 0.0, 1.10), (B['waist'][0], B['waist'][1], 0.10))
    g.ell((0, 0.006, B.get('chest_z', 1.262)), ch)
    if B['plate']:
        g.ell((0, -0.026, 1.235), B['plate'])  # frente do peito mais reta
    for sx in (-1, 1):
        if B['pec']:
            g.ell((sx * 0.066, -0.054, 1.32), B['pec'], rot=Matrix.Rotation(math.radians(sx * 12), 4, 'Y'))
        if B['bust']:
            g.ell((sx * 0.055, -0.052, 1.285), B['bust'])
        if B.get('vlat'):
            g.cap((sx * 0.112, 0.014, 1.37), (sx * 0.092, 0.01, 1.14), *B['vlat'])  # dorsais em V
        else:
            g.ell((sx * 0.1, 0.012, 1.265), B['lat'])
    g.ell((0, 0.026, 1.395), (ch[0] - 0.02, B['back'], 0.062))  # costas altas
    for side, sx in (('L', 1), ('R', -1)):
        S = J['S' + side]
        g.cap((sx * 0.045, 0.018, 1.465), (sx * (B['sx'] - 0.035), 0.01, 1.425), B['trap'], B['trap'] * 0.85)
        g.cap((sx * 0.03, -0.025, 1.425), S + Vector((-sx * 0.01, -0.01, 0)), 0.03, 0.034)  # clavicula
    g.cap((0, 0.014, 1.40), (0, -0.004, 1.615), B['neck'], B['neck'] * 0.9)  # pescoco
    for side in ('L', 'R'):
        S, E, W, d = J['S' + side], J['E' + side], J['W' + side], J['d' + side]
        R = rot_to(d)
        a0, a1 = B['arm']
        g.ell(S + d * 0.035, B['delt'], rot=R)  # deltoide
        g.cap(S, E, a0, a1)
        g.ell(S + d * (B['L1'] * 0.45) + Vector((0, -0.012, 0)), (a0 * 0.9, a0 * 0.92, B['L1'] * 0.32), rot=R)
        g.ell(S + d * (B['L1'] * 0.4) + Vector((0, 0.012, 0)), (a0 * 0.86, a0 * 0.88, B['L1'] * 0.33), rot=R)
        g.ell(E, (a1 * 0.95,) * 3)
        f0, f1 = B['fore']
        g.cap(E, W, f0, f1, squash=(1.0, 0.88))
        g.ell(E + d * (B['L2'] * 0.28), (f0 * 1.04, f0 * 0.95, B['L2'] * 0.3), rot=R)
        g.cap(W, W + d * 0.012, f1 * 0.97, f1 * 0.95)
    for side, sx in (('L', 1), ('R', -1)):
        H, K, A = J['H' + side], J['K' + side], J['A' + side]
        t0, t1 = B['thigh']
        c0, c1 = B['calf']
        g.cap(H + Vector((0, 0, 0.012)), K, t0 + pf, t1 + pf)
        g.ell((sx * 0.1, -0.02, 0.74), (0.068 + pf, 0.064 + pf, 0.17))  # quadriceps
        g.ell((sx * 0.095, 0.028, 0.72), (0.064 + pf, 0.06 + pf, 0.16))  # posterior
        g.ell(K, (c0 + pf * 0.5,) * 3)
        g.cap(K, A + Vector((0, 0, -0.012)), c0 + pf, c1 + pf)
        g.ell((sx * 0.095, 0.022, 0.37), (c0 * 0.95 + pf, c0 * 0.95 + pf, 0.11))  # panturrilha
        if s.get('boots'):
            top = s['boots']
            g.cap((sx * 0.095, 0.004, top + 0.02), (sx * 0.095, 0.004, 0.07), c0 + pf + 0.004, c1 + pf + 0.012)
    return g


def classify(c, s, B, J):
    x, y, z = c.x, c.y, c.z
    ax = abs(x)
    side = 'L' if x > 0 else 'R'
    t = (c - J['S' + side]).dot(J['d' + side])
    if t > 0.05 and ax > B['sx'] + 0.03 and z > 0.98:
        if s.get('sleeve_end') and t > s['sleeve_end']:
            return 'skin'
        return 'top'
    if z > 1.445 and math.hypot(x, y - 0.004) < B['neck'] + 0.016:
        return 'skin'
    if s.get('boots') and z < s['boots']:
        return 'boots'
    if z < 1.0:
        return 'pants'
    of = s.get('open_front')
    if of and y < -0.02 and ax < of[0] + of[1] * (z - 1.0):
        return 'inner'
    if s.get('crop') and z < s['crop']:
        return 'inner'
    return 'top'


BODY_SLOTS = ['skin', 'top', 'inner', 'pants', 'boots']


def make_body(s, B, J, M):
    ob = vol_mesh('Corpo', body_volumes(s, B, J), 0.012, 6, 0.6)
    me = ob.data
    me.materials.clear()
    for k in BODY_SLOTS:
        me.materials.append(M[k])
    # remove ilhas soltas (se algum volume nao encostou no resto)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    seen, islands = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, isl = [v], []
        seen.add(v.index)
        while stack:
            a = stack.pop()
            isl.append(a)
            for e in a.link_edges:
                o = e.other_vert(a)
                if o.index not in seen:
                    seen.add(o.index)
                    stack.append(o)
        islands.append(isl)
    islands.sort(key=len, reverse=True)
    if len(islands) > 1:
        print('  ilhas no corpo:', [len(i) for i in islands[:6]])
        bmesh.ops.delete(bm, geom=[v for isl in islands[1:] for v in isl], context='VERTS')
    for f in bm.faces:
        f.material_index = BODY_SLOTS.index(classify(f.calc_center_median(), s, B, J))
        f.smooth = True
    bm.to_mesh(me)
    bm.free()
    return ob


def bind_body(body, arm):
    bpy.ops.object.select_all(action='DESELECT')
    body.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    me = body.data
    names = {g.index: g.name for g in body.vertex_groups}
    W = [{names[g.group]: g.weight for g in v.groups if g.weight > 1e-3} for v in me.vertices]
    # pescoco: so tronco e cabeca, em degrade
    for v in me.vertices:
        co = v.co
        if co.z > 1.44 and abs(co.x) < 0.075 and abs(co.y) < 0.09:
            h = smoothstep(1.47, 1.585, co.z)
            W[v.index] = {'Torso': 1.0 - h, 'Head': h}
    # vertices sem peso herdam dos vizinhos
    adj = [[] for _ in me.vertices]
    for e in me.edges:
        a, b = e.vertices
        adj[a].append(b)
        adj[b].append(a)
    missing = [i for i, w in enumerate(W) if not w]
    print('  vertices sem peso (bone heat):', len(missing), 'de', len(W))
    for _ in range(60):
        if not missing:
            break
        still = []
        for i in missing:
            got = [W[j] for j in adj[i] if W[j]]
            if not got:
                still.append(i)
                continue
            acc = {}
            for wd in got:
                for b, w in wd.items():
                    acc[b] = acc.get(b, 0.0) + w / len(got)
            W[i] = acc
        missing = still
    for g in list(body.vertex_groups):
        body.vertex_groups.remove(g)
    set_weights(body, [w or {'Torso': 1.0} for w in W])


# ---------------------------------------------------------------- cabeca e rosto

HEAD_C = Vector((0.0, -0.006, 1.664))
HEAD_R = Vector((0.092, 0.106, 0.12))
FACE_X = 0.115
FACE_Z0, FACE_Z1 = 1.535, 1.765


def head_shape(u):
    x, y, z = u.x, u.y, u.z
    if z < 0.0:
        t = -z
        x *= 1.0 - 0.34 * t ** 1.6
        if y > 0.0:
            y *= 1.0 - 0.42 * t ** 1.3
        else:
            y = y * (1.0 - 0.08 * t) - 0.12 * t ** 2.4
        z *= 1.05
    elif y > 0.0:
        y *= 1.0 + 0.05 * z
    if y < -0.5:
        y = -0.5 + (y + 0.5) * 0.6
    p = Vector((x * HEAD_R.x, y * HEAD_R.y, z * HEAD_R.z)) + HEAD_C
    k = 1.0 - (p.x / 0.011) ** 2 - ((p.z - 1.622) / 0.028) ** 2  # nariz pequeno
    if k > 0.0 and p.y < HEAD_C.y:
        p.y -= 0.0065 * k * k
    return p


def head_pt(th, zu, lift=0.0):
    """Ponto na superficie da cabeca: th = azimute (0 = frente, + = esquerda), zu = altura (-1..1)."""
    r = math.sqrt(max(0.0, 1.0 - zu * zu))
    p = head_shape(Vector((math.sin(th) * r, -math.cos(th) * r, zu)))
    n = (p - HEAD_C).normalized()
    return p + n * lift, n


def to_linear(c):
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c)


def srgb(c):
    return tuple((12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055) for x in c)


def bez(p0, c, p2, n=20):
    out = []
    for i in range(n):
        t = i / (n - 1)
        a, b, d = (1 - t) ** 2, 2 * (1 - t) * t, t * t
        out.append((a * p0[0] + b * c[0] + d * p2[0], a * p0[1] + b * c[1] + d * p2[1]))
    return out


def thru(p0, mid, p2):
    """Ponto de controle para a curva quadratica passar por mid no meio."""
    return (2 * mid[0] - (p0[0] + p2[0]) / 2, 2 * mid[1] - (p0[1] + p2[1]) / 2)


class Canvas:
    """Pinta a textura do rosto com formas suavizadas (distancia com sinal, em metros)."""

    def __init__(self, n, bg_lin):
        self.n = n
        ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
        self.X = (xs + 0.5) / n * (2 * FACE_X) - FACE_X
        self.Z = FACE_Z0 + (ys + 0.5) / n * (FACE_Z1 - FACE_Z0)
        self.px = (2 * FACE_X) / n
        self.col = np.empty((n, n, 3), np.float32)
        self.col[:] = srgb(bg_lin)
        self.emi = np.zeros((n, n, 3), np.float32)

    def cov(self, d, soft=1.0):
        return np.clip(0.5 - d / (self.px * soft), 0.0, 1.0)

    def paint(self, a, color, emi=None):
        a3 = np.clip(a, 0.0, 1.0)[..., None]
        self.col = self.col * (1 - a3) + np.asarray(color, np.float32) * a3
        e = np.zeros(3, np.float32) if emi is None else np.asarray(emi, np.float32)
        self.emi = self.emi * (1 - a3) + e * a3

    def ellipse(self, cx, cz, rx, rz):
        k = np.sqrt(((self.X - cx) / rx) ** 2 + ((self.Z - cz) / rz) ** 2)
        return (k - 1.0) * min(rx, rz)

    def circle(self, cx, cz, r):
        return np.sqrt((self.X - cx) ** 2 + (self.Z - cz) ** 2) - r

    def stroke(self, pts, widths):
        X, Z = self.X, self.Z
        if not hasattr(widths, '__len__'):
            widths = [widths] * len(pts)
        d = np.full(X.shape, 1e3, np.float32)
        for i in range(len(pts) - 1):
            (ax, az), (bx, bz) = pts[i], pts[i + 1]
            wa, wb = widths[i], widths[i + 1]
            vx, vz = bx - ax, bz - az
            L2 = vx * vx + vz * vz + 1e-12
            t = np.clip(((X - ax) * vx + (Z - az) * vz) / L2, 0.0, 1.0)
            dist = np.hypot(ax + t * vx - X, az + t * vz - Z) - (wa + (wb - wa) * t)
            d = np.minimum(d, dist)
        return d

    def poly(self, pts):
        X, Z = self.X, self.Z
        inside = np.zeros(X.shape, bool)
        d = np.full(X.shape, 1e3, np.float32)
        n = len(pts)
        for i in range(n):
            ax, az = pts[i]
            bx, bz = pts[(i + 1) % n]
            vx, vz = bx - ax, bz - az
            L2 = vx * vx + vz * vz + 1e-12
            t = np.clip(((X - ax) * vx + (Z - az) * vz) / L2, 0.0, 1.0)
            d = np.minimum(d, np.hypot(ax + t * vx - X, az + t * vz - Z))
            if az != bz:
                cross = ((az > Z) != (bz > Z)) & (X < ax + (Z - az) * vx / (bz - az))
                inside ^= cross
        return np.where(inside, -d, d)

    def save(self, name):
        imgs = []
        for arr, nm in ((self.col, name), (self.emi, name + '_brilho')):
            rgba = np.ones((self.n, self.n, 4), np.float32)
            rgba[..., :3] = np.clip(arr, 0.0, 1.0)
            img = bpy.data.images.new(nm, self.n, self.n, alpha=False)
            img.pixels.foreach_set(rgba.ravel())
            path = os.path.join(TEX_DIR, nm + '.png')
            try:
                img.filepath_raw = path
                img.file_format = 'PNG'
                img.save()
            except Exception as ex:
                print('  aviso: nao salvou', nm, ex)
                img.pack()
            imgs.append(img)
        return imgs


def taper_w(n, a, b, c=None):
    """Larguras ao longo de um traco: de a ate b (e depois ate c, se dado)."""
    if c is None:
        return [a + (b - a) * i / (n - 1) for i in range(n)]
    h = n // 2
    return [a + (b - a) * i / h for i in range(h)] + [b + (c - b) * i / (n - h - 1) for i in range(n - h)]


def paint_face(s):
    F = s['face']
    cv = Canvas(512, s['skin'])
    skin_s = np.array(srgb(s['skin']), np.float32)
    line = np.array(srgb(F.get('line', (0.03, 0.02, 0.03))), np.float32)
    eye_s = np.array(srgb(s['eye']), np.float32)
    brow_col = np.array(srgb(F['brow_col']) if 'brow_col' in F else
                        np.array(srgb(s['hair_col'])) * 0.7 + line * 0.3, np.float32)
    for sx in (1, -1):
        ex, ez, w, h = F['ex'] * sx, F['ez'], F['ew'], F['eh']
        tilt = F.get('tilt', 0.0)
        inner = (ex - sx * w, ez - tilt * 0.5 - h * 0.08)
        outer = (ex + sx * w, ez + tilt * 0.5)
        top = (ex + sx * w * F.get('peak', 0.1), ez + h * 0.62)
        bot = (ex + sx * w * 0.12, ez - h * 0.4)
        upper = bez(inner, thru(inner, top, outer), outer, 26)
        lower = bez(outer, thru(outer, bot, inner), inner, 26)
        a_scl = cv.cov(cv.poly(upper + lower[1:-1]))
        cv.paint(a_scl, (0.97, 0.96, 0.99))
        # iris com degrade (escura em cima), anel, pupila
        ix, iz = ex + sx * F.get('look', 0.0) * w, ez + h * 0.02
        rx, rz = w * F.get('iris', 0.52), h * 0.64
        d_iris = cv.ellipse(ix, iz, rx, rz)
        a_iris = cv.cov(d_iris) * a_scl
        tz = np.clip((cv.Z - (iz - rz)) / (2 * rz), 0, 1)[..., None] ** 0.8
        light = eye_s * 0.82 + 0.18
        dark = eye_s * 0.25
        cv.paint(a_iris, light * (1 - tz) + dark * tz, emi=eye_s * (0.3 + 0.7 * (1 - tz)))
        cv.paint(cv.cov(np.abs(d_iris) - 0.00055) * a_scl * 0.9, dark * 0.6)
        if F.get('slit'):
            a_p = cv.cov(cv.ellipse(ix, iz, rx * 0.16, rz * 0.62)) * a_scl
        else:
            a_p = cv.cov(cv.ellipse(ix, iz + rz * 0.05, rx * F.get('pupil', 0.42), rz * 0.5)) * a_scl
        cv.paint(a_p, dark * 0.3)
        # sombra da palpebra sobre o olho
        a_sh = cv.cov(cv.stroke(upper, 0.0) - h * 0.24) * a_scl
        cv.paint(a_sh * 0.5, (0.5, 0.45, 0.62))
        # brilhos (mesmo lado nos dois olhos)
        cv.paint(cv.cov(cv.circle(ix - rx * 0.38, iz + rz * 0.34, rx * 0.3)) * a_scl, (1, 1, 1), emi=(1, 1, 1))
        cv.paint(cv.cov(cv.circle(ix + rx * 0.34, iz - rz * 0.4, rx * 0.14)) * a_scl, (1, 1, 1), emi=(0.8, 0.8, 0.8))
        # cilios: traco de cima engrossando para fora, com a pontinha
        cv.paint(cv.cov(cv.stroke(upper, taper_w(len(upper), F.get('lash0', 0.0006), F.get('lash1', 0.0019)))), line)
        flick = (outer[0] + sx * w * F.get('flick', 0.3), outer[1] + h * 0.14)
        cv.paint(cv.cov(cv.stroke([outer, flick], [F.get('lash1', 0.0019), 0.0002])), line)
        low = lower[:16]
        cv.paint(cv.cov(cv.stroke(low, taper_w(len(low), 0.00045, 0.0001))) * 0.85, line * 0.55 + skin_s * 0.45)
        if F.get('crease'):
            cr = [(p[0], p[1] + h * 0.34) for p in upper[7:23]]
            cv.paint(cv.cov(cv.stroke(cr, taper_w(len(cr), 0.0001, 0.0003, 0.0001))) * 0.8, skin_s * 0.66)
        # sobrancelha
        bi, bmid, bo, bt = F['brow']
        pin, pm, pout = (sx * 0.012, bi), (sx * 0.036, bmid), (sx * 0.063, bo)
        pts = bez(pin, thru(pin, pm, pout), pout, 22)
        cv.paint(cv.cov(cv.stroke(pts, taper_w(len(pts), bt, bt * 0.8, bt * 0.25))), brow_col)
        if F.get('blush'):
            a = 0.32 * np.exp(-(((cv.X - sx * 0.047) / 0.013) ** 2 + ((cv.Z - 1.628) / 0.0065) ** 2))
            cv.paint(a, (1.0, 0.55, 0.55))
    # nariz: sombrinha de um lado
    npts = bez((0.0045, 1.632), (0.0062, 1.619), (0.003, 1.612), 10)
    cv.paint(cv.cov(cv.stroke(npts, taper_w(10, 0.00015, 0.00055))) * 0.75, skin_s * 0.62)
    # boca
    mz, mw = F.get('mz', 1.584), F.get('mw', 0.0105)
    sm, sk = F.get('smile', 0.0), F.get('smirk', 0.0)
    pl, pr = (-mw, mz + sm - sk * 0.4), (mw, mz + sm + sk)
    pts = bez(pl, thru(pl, (0.0, mz - abs(sm) * 0.5), pr), pr, 18)
    cv.paint(cv.cov(cv.stroke(pts, taper_w(18, 0.0002, 0.0006, 0.0002))), np.array(srgb((0.3, 0.09, 0.09)), np.float32))
    lip = bez((-0.004, mz - 0.0045), (0.0, mz - 0.0058), (0.004, mz - 0.0045), 8)
    cv.paint(cv.cov(cv.stroke(lip, 0.0003)) * 0.5, skin_s * 0.75)
    if F.get('scar'):
        sc = bez((0.028, 1.708), (0.041, 1.69), (0.052, 1.655), 12)
        cv.paint(cv.cov(cv.stroke(sc, taper_w(12, 0.0003, 0.0009, 0.0003))), np.array(srgb((0.62, 0.32, 0.32)), np.float32))
        cv.paint(cv.cov(cv.stroke([(0.034, 1.692), (0.047, 1.688)], 0.00035)) * 0.8, np.array(srgb((0.62, 0.32, 0.32)), np.float32))
    return cv.save('rosto_' + s['id'])


def make_head(s, M):
    tex, emi = paint_face(s)
    face = mat('rosto', (1.0, 1.0, 1.0), emit=s['eye_glow'], emit_color=(1.0, 1.0, 1.0), rough=0.8,
               tex=tex, emit_tex=emi)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=28, radius=1.0)
    for v in bm.verts:
        v.co = head_shape(v.co.normalized())
    uv = bm.loops.layers.uv.new('UVMap')
    for f in bm.faces:
        c = f.calc_center_median()
        f.smooth = True
        f.material_index = 1 if (c.y < HEAD_C.y - 0.03 and FACE_Z0 < c.z < FACE_Z1) else 0
        for lp in f.loops:
            co = lp.vert.co
            lp[uv].uv = (0.5 + co.x / (2 * FACE_X), (co.z - FACE_Z0) / (FACE_Z1 - FACE_Z0))
    # orelhas
    for sx in (-1, 1):
        M4 = Matrix.Translation((sx * 0.089, 0.008, 1.648)) @ Matrix.Rotation(math.radians(-sx * 12), 4, 'Z') \
            @ scale_m(0.013, 0.021, 0.031)
        r = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=1.0, matrix=M4)
        for v in r['verts']:
            for f in v.link_faces:
                f.smooth = True
                f.material_index = 0
    me = bpy.data.meshes.new('Cabeca')
    bm.to_mesh(me)
    bm.free()
    me.materials.append(M['skin'])
    me.materials.append(face)
    return rigid(link(bpy.data.objects.new('Cabeca', me)), 'Head')


# ---------------------------------------------------------------- cabelo

def keep_out(p, margin):
    q = p - HEAD_C
    ry = 0.097 if q.y < 0 else 0.114
    rz = 0.126 if q.z > 0 else 0.135
    k = math.sqrt((q.x / (0.095 + margin)) ** 2 + (q.y / (ry + margin)) ** 2 + (q.z / (rz + margin)) ** 2)
    return HEAD_C + q / k if k < 1.0 else p


def grow(root, d0, length, pull, n=7, margin=0.008):
    pts = [root.copy()]
    d = Vector(d0).normalized()
    p = root.copy()
    step = length / (n - 1)
    for _ in range(1, n):
        d = (d + Vector(pull) / (n - 1)).normalized()
        p = keep_out(p + d * step, margin)
        pts.append(p.copy())
    return pts


def hairline_th(th, style):
    a = abs(math.atan2(math.sin(th), math.cos(th)))
    front = 0.5 if style == 'up' else 0.42
    return front - 0.5 * smoothstep(0.55, 1.35, a) - 0.52 * smoothstep(1.6, 2.7, a)


def cap_patch(bm, ths, zlo, zhi, off, ns, mat_idx, closed, crown=False):
    """Faixa da touca entre zlo(th) e zhi(th) (alturas no circulo unitario), afastada off(zu, th) da cabeca."""
    rows = []
    for j in range(ns):
        s = j / (ns - 1)
        row = []
        for th in ths:
            lo, hi = zlo(th), zhi(th)
            zu = lo + (hi - lo) * s
            r = math.sqrt(max(0.0, 1.0 - zu * zu))
            p = head_shape(Vector((math.sin(th) * r, -math.cos(th) * r, zu)))
            row.append(bm.verts.new(p + (p - HEAD_C).normalized() * off(zu, th)))
        rows.append(row)
    nc = len(ths)
    faces = []
    for j in range(ns - 1):
        for i in range(nc if closed else nc - 1):
            i2 = (i + 1) % nc
            faces.append(bm.faces.new((rows[j][i], rows[j][i2], rows[j + 1][i2], rows[j + 1][i])))
    if crown:
        p = head_shape(Vector((0.0, 0.0, 1.0)))
        tv = bm.verts.new(p + Vector((0, 0, 1)) * off(1.0, 0.0))
        for i in range(nc):
            faces.append(bm.faces.new((rows[-1][i], rows[-1][(i + 1) % nc], tv)))
    bm.normal_update()
    if sum(f.normal.dot(f.calc_center_median() - HEAD_C) for f in faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=faces)
    for f in faces:
        f.material_index = mat_idx
        f.smooth = True


def make_hair(s, M, rnd):
    style = s['hair']
    HM = M['hair']
    SH = mat('cabelo_raspado', s.get('shaved', s['hair_col']), rough=0.8) if style == 'up' else HM
    # touca: casca acima da linha do cabelo (borda lisa), mais alta no topo
    bm = bmesh.new()
    ths = [2 * math.pi * i / 64 - math.pi for i in range(64)]

    def off_main(zu, th):
        h = hairline_th(th, style)
        return 0.0045 + 0.014 * smoothstep(h, h + 0.7, zu)

    if style == 'up':
        cap_patch(bm, ths, lambda th: max(0.42, hairline_th(th, style)), lambda th: 0.975,
                  lambda zu, th: 0.006 + 0.012 * smoothstep(0.42, 0.9, zu), 12, 0, True, crown=True)
        side = [0.8 + (2 * math.pi - 1.6) * i / 47 for i in range(48)]
        cap_patch(bm, side, lambda th: hairline_th(th, style), lambda th: 0.47, lambda zu, th: 0.0032, 6, 1, False)
    else:
        cap_patch(bm, ths, lambda th: hairline_th(th, style), lambda th: 0.975, off_main, 14, 0, True, crown=True)
    me = bpy.data.meshes.new('Touca')
    bm.to_mesh(me)
    bm.free()
    me.materials.append(HM)
    me.materials.append(SH)
    cap = solidify(link(bpy.data.objects.new('Touca', me)), 0.006)
    rigid(cap, 'Head')

    main, tail = Geo(), Geo()

    def F(th):
        return Vector((math.sin(th), -math.cos(th), 0.0))

    U = Vector((0, 0, 1))

    def clump(th, zu, L, w, d, pull, flat=0.34, n=9, lift=0.005, taper=0.85, g=None, m=None):
        root, _ = head_pt(th, zu, lift)
        (g or main).lock(grow(root, d, L, pull, n), w, m or HM, flat=flat, taper=taper)

    def J(a):
        return rnd.uniform(-a, a)

    if style == 'shadow':
        # franja em mechas largas que nascem no alto e caem sobre a testa, abrindo nos olhos
        for th, L, w, sd in ((-0.8, 0.168, 0.036, -0.6), (-0.5, 0.122, 0.037, -0.3), (-0.2, 0.152, 0.039, -0.08),
                             (0.09, 0.16, 0.039, 0.08), (0.38, 0.12, 0.037, 0.3), (0.68, 0.17, 0.036, 0.6)):
            th += J(0.04)
            clump(th, 0.88, L, w, F(th) + U * 0.15, U * -2.8 + F(th) * 0.15 + Vector((sd, 0, 0)), flat=0.32)
        for sx in (-1, 1):
            for k, (zu, L) in enumerate(((0.74, 0.15), (0.62, 0.135))):
                th = sx * (1.05 + 0.33 * k)
                clump(th, zu, L, 0.037, F(th) * 0.4 + U * 0.1, U * -5.0 + F(th) * 0.1 + Vector((0, -0.25, 0)))
        for i in range(10):
            th = (1.6 + (math.pi - 1.6) * (i % 5) / 4) * (1 if i < 5 else -1) + J(0.06)
            clump(th, rnd.uniform(0.7, 0.85), rnd.uniform(0.17, 0.21), rnd.uniform(0.04, 0.046),
                  F(th) * 0.6 + U * 0.3, U * -5.0 + F(th) * 0.6, flat=0.36)
        for th in (2.5, -2.65, math.pi + 0.1):
            clump(th, 0.96, rnd.uniform(0.12, 0.15), 0.04, F(th) + U * 0.6, U * -1.3 + F(th) * 0.9, flat=0.4, n=7)
    elif style == 'long':
        # franja repartida de lado (cai para a direita dela) e mechas longas emoldurando o rosto
        for th, L, w in ((-0.72, 0.15, 0.03), (-0.46, 0.14, 0.034), (-0.2, 0.15, 0.036), (0.06, 0.155, 0.036),
                         (0.32, 0.14, 0.034), (0.58, 0.125, 0.03)):
            clump(th + 0.12, 0.9, L, w, F(th) + U * 0.1 + Vector((-0.45, 0, 0)), U * -2.6 + Vector((-0.55, -0.1, 0)),
                  flat=0.3)
        for sx in (-1, 1):
            for k in range(2):
                th = sx * (1.0 + 0.3 * k)
                clump(th, 0.7, 0.36 + 0.05 * k, 0.03, F(th) * 0.3 + U * 0.1, U * -6.0 + F(th) * 0.05 + Vector((0, -0.12, 0)),
                      flat=0.3, n=12, g=tail)
        for i in range(10):
            th = (1.5 + (math.pi - 1.5) * (i % 5) / 4) * (1 if i < 5 else -1) + J(0.05)
            clump(th, rnd.uniform(0.72, 0.82), rnd.uniform(0.17, 0.2), 0.045, F(th) * 0.35 + U * 0.1,
                  U * -6.0 + F(th) * 0.1, flat=0.35)
        tie = head_pt(math.pi, 0.62, 0.02)[0]
        main.ell(tie, (0.024, 0.02, 0.022), M['accent'])
        main.tube(tie + Vector((0, 0.01, 0.0)), tie + Vector((0, 0.04, -0.008)), 0.016, 0.02, M['accent'], seg=10)
        for i in range(7):
            a = 2 * math.pi * i / 7
            root = tie + Vector((math.cos(a) * 0.014, 0.03, math.sin(a) * 0.012))
            pts = grow(root, Vector((math.cos(a) * 0.3, 1.0, 0.35 + math.sin(a) * 0.3)), rnd.uniform(0.42, 0.5),
                       Vector((math.cos(a) * 0.4, -0.3, -3.2)), n=10, margin=0.03)
            tail.lock(pts, 0.034, HM, flat=0.55, taper=1.0)
    elif style == 'veil':
        # franja reta e cabelo liso muito comprido, caindo pelas costas
        for i in range(8):
            th = -0.84 + 1.68 * i / 7
            clump(th, 0.88, 0.128 + 0.012 * (i % 2), 0.033, F(th) + U * 0.1, U * -3.6 + F(th) * 0.1, flat=0.3, taper=0.45)
        for sx in (-1, 1):
            for k in range(2):
                th = sx * (1.05 + 0.28 * k)
                clump(th, 0.6, 0.36 + 0.12 * k, 0.03, F(th) * 0.1 - U * 0.5, U * -14.0 + Vector((0, -0.06, 0)),
                      flat=0.3, n=12, taper=0.5, g=tail)
        for i in range(13):
            th = 1.62 + (2 * math.pi - 3.24) * i / 12
            clump(th, 0.72, rnd.uniform(0.62, 0.72), 0.046, F(th) * 0.15 - U * 0.2,
                  U * -13.0 + F(math.pi) * 0.5, flat=0.36, n=14, taper=0.5, g=tail)
    elif style == 'messy':
        for i in range(7):
            th = -0.82 + 1.64 * i / 6 + J(0.05)
            L = rnd.uniform(0.12, 0.16) if i % 2 == 0 else rnd.uniform(0.105, 0.125)
            clump(th, rnd.uniform(0.85, 0.92), L, rnd.uniform(0.033, 0.038), F(th) + U * 0.2 + Vector((J(0.3), 0, 0)),
                  U * -2.6 + Vector((J(0.6), -0.1, 0)), flat=0.33)
        for sx in (-1, 1):
            for k, (zu, L) in enumerate(((0.74, 0.16), (0.6, 0.15))):
                th = sx * (1.08 + 0.32 * k)
                clump(th, zu, L, 0.038, F(th) * 0.7 + U * 0.1, U * -4.5 + F(th) * 0.25 + Vector((J(0.3), -0.2, 0)))
        for i in range(10):
            th = (1.6 + (math.pi - 1.6) * (i % 5) / 4) * (1 if i < 5 else -1) + J(0.08)
            clump(th, rnd.uniform(0.7, 0.85), rnd.uniform(0.16, 0.2), rnd.uniform(0.04, 0.046),
                  F(th) * 0.7 + U * 0.3, U * -4.5 + F(th) * 0.6 + Vector((J(0.5), 0, 0)), flat=0.36)
        for i in range(5):
            th = 2 * math.pi * i / 5 + J(0.3)
            clump(th, 0.97, rnd.uniform(0.1, 0.13), 0.038, F(th) + U * 0.7, U * -1.2 + F(th + 1.3) * 0.9, flat=0.4, n=7)
    elif style == 'up':
        # topete: mechas nascem na linha do cabelo, sobem e deitam para tras; laterais raspadas
        for i in range(9):
            th = -0.72 + 1.44 * i / 8 + J(0.04)
            clump(th, 0.52 + 0.06 * (i % 2), rnd.uniform(0.18, 0.21), 0.042, U * 0.55 + F(th) * 0.15 + F(math.pi) * 0.55,
                  F(math.pi) * 4.5 - U * 1.0 + Vector((math.sin(th) * 0.4, 0, 0)), flat=0.3, lift=0.004)
        for i in range(6):
            th = -0.5 + 1.0 * i / 5 + J(0.05)
            clump(th, 0.82, rnd.uniform(0.14, 0.17), 0.04, U * 0.45 + F(math.pi) * 0.8,
                  F(math.pi) * 4.0 - U * 1.2 + Vector((math.sin(th) * 0.5, 0, 0)), flat=0.4)
        for i in range(6):
            th = math.pi + (i - 2.5) * 0.35 + J(0.08)
            clump(th, 0.72, rnd.uniform(0.09, 0.11), 0.038, F(th) + U * 0.3, U * -1.6 + F(th) * 0.8, flat=0.45, n=7)
    if s.get('bun'):
        # coque amarrado no alto da nuca, com pontas soltas
        c = head_pt(math.pi, 0.72, 0.03)[0]
        main.ell(c + Vector((0, 0.022, 0.012)), (0.046, 0.044, 0.044), HM, seg=16)
        main.tube(c - Vector((0, 0.004, 0)), c + Vector((0, 0.008, 0.004)), 0.034, 0.034, M['accent'], seg=14)
        for a in (-1.0, -0.35, 0.35, 1.0):
            root = c + Vector((math.sin(a) * 0.02, 0.045, 0.03))
            main.lock(grow(root, Vector((math.sin(a), 0.6, 0.8)), 0.1, Vector((math.sin(a), 0.5, -1.6)), n=7, margin=0.03),
                      0.018, HM, flat=0.5)
    parts = [cap]
    if main.bm.faces:
        parts.append(rigid(main.obj('Mechas'), 'Head'))
    else:
        main.bm.free()
    if tail.bm.faces:
        ob = tail.obj('Mechas_longas')
        by_fn(ob, lambda co: {'Head': 1.0 - 0.75 * smoothstep(1.62, 1.28, co.z), 'Torso': 0.75 * smoothstep(1.62, 1.28, co.z)})
        parts.append(ob)
    else:
        tail.bm.free()
    return parts


# ---------------------------------------------------------------- maos, sapatos e armas

def wrist_i(B, J, side):
    return J['S' + side] + Vector((0, 0, -(B['L1'] + B['L2'])))


def make_hand(s, B, J, side, M):
    sx = 1 if side == 'L' else -1
    W = wrist_i(B, J, side)
    k = B['hand']

    def P(x, y, z):
        return W + Vector((sx * x, y, z)) * k

    g = Geo()
    g.cap(P(0, 0, 0.012), P(0, 0, -0.02), 0.027 * k, 0.027 * k)
    g.ell(P(0.0, 0.0, -0.05), (0.023 * k, 0.041 * k, 0.047 * k))
    g.cap(P(-0.005, -0.033, -0.09), P(-0.005, 0.031, -0.09), 0.021 * k, 0.018 * k)
    g.cap(P(-0.019, -0.03, -0.072), P(-0.019, 0.027, -0.072), 0.015 * k, 0.013 * k)
    g.cap(P(-0.012, -0.032, -0.028), P(-0.022, -0.042, -0.066), 0.0135 * k, 0.011 * k)
    hand_m = M['hand']
    ob = vol_mesh('Mao_' + side, g, 0.0052, 4, 0.5, m=hand_m)
    parts = [ob]
    if s.get('wraps'):
        wg = Geo()
        for z in (-0.004, -0.03, -0.062):
            wg.tube(P(0, 0, z + 0.006), P(0, 0, z - 0.006), 0.031 * k, 0.031 * k, M['wrap_band'], seg=14,
                    squash=(0.82 if z < -0.01 else 1.0, 1.4 if z < -0.01 else 1.0))
        parts.append(wg.obj('Faixas_' + side))
    for p in parts:
        p.data.transform(rot_a(J, side))
        rigid(p, 'Hand_' + side)
    return parts


def make_shoe(s, J, side, M):
    sx = 1 if side == 'L' else -1
    x = sx * 0.095
    g = Geo()
    g.ell((x, -0.105, 0.04), (0.046, 0.07, 0.034))
    g.ell((x, -0.035, 0.052), (0.05, 0.085, 0.046))
    g.ell((x, 0.045, 0.054), (0.044, 0.048, 0.048))
    g.cap((x, 0.004, 0.06), (x, 0.004, 0.13), 0.05, 0.049)
    up = vol_mesh('Sapato_' + side, g, 0.0065, 4, 0.5, m=M['shoe'])
    sg = Geo()
    sg.ell((x, -0.035, 0.014), (0.056, 0.152, 0.016), M['sole'], seg=24)
    if s.get('sneakers'):
        sg.ell((x, -0.035, 0.03), (0.0545, 0.148, 0.008), M['accent'], seg=24)
        for i in range(3):
            sg.box((x, -0.085 + i * 0.026, 0.093 - i * 0.012), (0.05, 0.008, 0.006), M['lace'],
                   rot=Matrix.Rotation(math.radians(-25), 4, 'X'))
    sole = sg.obj('Sola_' + side)
    for p in (up, sole):
        rigid(p, 'Foot_' + side)
    return [up, sole]


def blade(g, base, tip_pt, w, thick, m, curve=0.0, n=8, front=Vector((0, -1, 0)), back=0.45):
    """Lamina com secao em losango indo de base ate tip_pt; curve empurra o meio para a frente."""
    secs = []
    axis = tip_pt - base
    side = axis.normalized().cross(front).normalized()
    for i in range(n):
        t = i / n
        p = base + axis * t + front * (curve * math.sin(math.pi * t))
        ww = w * (1 - t ** 2.2)
        secs.append([p + front * ww, p + side * thick, p - front * ww * back, p - side * thick])
    g.loft(secs, m, smooth=False, tip=tip_pt + front * curve * 0.0)


def make_weapons(s, B, J, M):
    wpn = s['weapon']
    out = []
    sides = ('L', 'R') if wpn == 'daggers' else (('R',) if wpn in ('spear', 'sword', 'bell') else ())
    for side in sides:
        W = wrist_i(B, J, side)
        G = W + Vector((0, 0, -0.062))
        g = Geo()
        if wpn == 'daggers':
            g.cap(G + Vector((0, 0, 0.055)), G + Vector((0, 0, -0.05)), 0.0125, 0.0125, M['grip'], seg=10)
            g.ell(G + Vector((0, 0, 0.062)), (0.016, 0.016, 0.014), M['metal'], seg=12)
            g.box(G + Vector((0, 0, -0.056)), (0.016, 0.07, 0.012), M['metal'])
            for sy in (-1, 1):
                g.cap(G + Vector((0, sy * 0.035, -0.056)), G + Vector((0, sy * 0.045, -0.038)), 0.006, 0.003, M['metal'], seg=8)
            base, tip = G + Vector((0, 0.0, -0.064)), G + Vector((0, -0.012, -0.33))
            blade(g, base, tip, 0.022, 0.0055, M['dark_blade'], curve=-0.012)
            blade(g, base + Vector((0, 0, -0.004)), tip + Vector((0, -0.003, -0.004)), 0.026, 0.0022, M['blade'], curve=-0.012)
        elif wpn == 'spear':
            top, bot = G + Vector((0, 0, 0.6)), G + Vector((0, 0, -0.88))
            g.tube(top, bot, 0.0155, 0.0155, M['shaft'], seg=12)
            g.ell(top, (0.02, 0.02, 0.02), M['gold'], seg=12)
            for z in (0.45, 0.08, -0.16, -0.6):
                g.tube(G + Vector((0, 0, z + 0.012)), G + Vector((0, 0, z - 0.012)), 0.019, 0.019, M['gold'], seg=12)
            g.tube(bot, bot + Vector((0, 0, -0.06)), 0.019, 0.012, M['gold'], seg=12)
            for sy in (-1, 1):
                g.cap(bot + Vector((0, 0, -0.04)), bot + Vector((0, sy * 0.06, -0.01)), 0.008, 0.003, M['gold'], seg=8)
            blade(g, bot + Vector((0, 0, -0.06)), bot + Vector((0, 0, -0.36)), 0.034, 0.008, M['blade'], n=10, back=1.0)
            for sy in (-1, 1):
                rib = [bot + Vector((0.0, sy * 0.012, -0.05 - 0.05 * i)) + Vector((0.01 * i, 0, 0)) for i in range(6)]
                g.lock(rib, 0.009, M['accent'], flat=0.25, taper=0.6, center=bot + Vector((-0.2, 0, 0)))
        elif wpn == 'bell':
            top, bot = G + Vector((0, 0, 0.42)), G + Vector((0, 0, -0.66))
            g.tube(top, bot, 0.016, 0.016, M['shaft'], seg=12)
            g.ell(top, (0.024, 0.024, 0.03), M['gold'], seg=12)
            for z in (0.3, 0.1, -0.14, -0.4):
                g.tube(G + Vector((0, 0, z + 0.014)), G + Vector((0, 0, z - 0.014)), 0.021, 0.021, M['gold'], seg=12)
            bell(g, bot, 0.3, M['gold'], M['blade'])
        elif wpn == 'sword':
            if s.get('clock_hand'):  # espada em forma de ponteiro de relogio: aro vazado no meio da lamina
                rc = G + Vector((0, 0, -0.34))
                for k in range(20):
                    a0, a1 = 2 * math.pi * k / 20, 2 * math.pi * (k + 1) / 20
                    g.tube(rc + Vector((0, math.cos(a0) * 0.052, math.sin(a0) * 0.052)),
                           rc + Vector((0, math.cos(a1) * 0.052, math.sin(a1) * 0.052)), 0.009, 0.009, M['gold'], seg=8)
            g.cap(G + Vector((0, 0, 0.065)), G + Vector((0, 0, -0.06)), 0.0145, 0.0145, M['grip'], seg=10)
            g.ell(G + Vector((0, 0, 0.075)), (0.019, 0.019, 0.017), M['gold'], seg=12)
            g.box(G + Vector((0, 0, -0.072)), (0.026, 0.15, 0.02), M['gold'])
            for sy in (-1, 1):
                g.ell(G + Vector((0, sy * 0.078, -0.072)), (0.016, 0.014, 0.016), M['gold'], seg=10)
            base, tip = G + Vector((0, 0, -0.082)), G + Vector((0, 0, -0.74))
            blade(g, base, tip, 0.026, 0.0075, M['steel'], n=10, back=1.0)
            blade(g, base + Vector((0, 0, -0.02)), tip + Vector((0, 0, 0.09)), 0.005, 0.0082, M['blade'], n=8, back=1.0)
        ob = g.obj('Arma_' + side)
        ob.data.transform(rot_a(J, side))
        out.append(rigid(ob, 'Hand_' + side))
    return out


# ---------------------------------------------------------------- roupas

def ring_rows(bvh, rows, angles, front=Vector((0, -1, 0))):
    """rows: (centro, eixo, folga, raio_min). Raios saem do eixo e batem no corpo; o ponto fica fora."""
    P = []
    for c, axis, off, rmin in rows:
        axis = axis.normalized()
        e1 = (front - axis * front.dot(axis)).normalized()
        e2 = axis.cross(e1)
        row = []
        for a in angles:
            d = e1 * math.cos(a) + e2 * math.sin(a)
            hit = bvh.ray_cast(c, d, 0.6)
            dist = (hit[0] - c).length if hit[0] is not None else rmin
            row.append(c + d * max(dist + off, rmin))
        P.append(row)
    return P


def band(name, bvh, center, axis, half, off, m, thick=0.008, n=36, bulge=0.003):
    axis = Vector(axis).normalized()
    angs = [2 * math.pi * k / n for k in range(n)]
    rows = [(center - axis * half, axis, off, 0.0), (center, axis, off + bulge, 0.0), (center + axis * half, axis, off, 0.0)]
    P = ring_rows(bvh, rows, angs)
    return grid_obj(name, P, True, [m], axis_pts=lambda c: center + axis * (c - center).dot(axis), thick=thick)


def coat_skirt(s, M):
    sk = s['skirt']
    z0, z1 = 1.03, sk['hem']
    a0 = math.radians(sk['open'])
    rows, cols = 12, 15
    parts = []
    for sgn, nm in ((1, 'L'), (-1, 'R')):
        P = []
        for i in range(rows):
            t = i / (rows - 1)
            z = z0 + (z1 - z0) * t
            ax = 0.155 + sk.get('w', 0.0) + sk.get('flare', 0.11) * t ** 0.5
            ay = 0.113 + sk.get('w', 0.0) + 0.08 * t ** 0.6
            cy = 0.008 + 0.028 * t
            row = []
            for j in range(cols):
                a = sgn * (a0 + (math.pi - a0) * j / (cols - 1))
                row.append(Vector((ax * math.sin(a), cy - ay * math.cos(a), z)))
            P.append(row)
        ob = grid_obj('Saia_' + nm, P, False, [M['top'], M['lining']], axis_pts=lambda c: Vector((0, 0.02, c.z)),
                      thick=0.009, inner=True)

        def wf(co, nm=nm):
            w = smoothstep(1.02, 0.72, co.z) * min(1.0, (abs(co.x) + max(0.0, -co.y) * 0.8) / 0.09)
            return {'Hips': 1.0 - w, 'Thigh_' + nm: w}

        parts.append(by_fn(ob, wf))
    return parts


def collar(s, M, kind):
    a0 = math.radians(28 if kind == 'high' else 34)
    angs = [a0 + (2 * math.pi - 2 * a0) * k / 22 for k in range(23)]
    if kind == 'high':
        zs = [1.425, 1.47, 1.515, 1.56]
        rad = [(0.072, 0.07), (0.076, 0.074), (0.084, 0.081), (0.095, 0.09)]
    else:
        zs = [1.43, 1.46, 1.49, 1.505]
        rad = [(0.075, 0.072), (0.092, 0.088), (0.118, 0.11), (0.14, 0.13)]
    P = []
    for z, (rx, ry) in zip(zs, rad):
        P.append([Vector((rx * math.sin(a), 0.01 - ry * math.cos(a), z)) for a in angs])
    ob = grid_obj('Gola', P, False, [M['top'], M['lining']], axis_pts=lambda c: Vector((0, 0.01, c.z)), thick=0.008, inner=True)
    return rigid(ob, 'Torso')


def front_strips(name, bvh, s, M, m, width, z0, z1, inner_off=0.012, raise_=0.006, thick=0.006):
    """Faixas ao longo da abertura da frente (lapelas, ziper); hw(z) e a meia largura da abertura."""
    w0, k = s['open_front']
    out = []
    for sx in (1, -1):
        P = []
        for i in range(12):
            z = z0 + (z1 - z0) * i / 11
            hw = w0 + k * (z - 1.0)
            row = []
            for j in range(4):
                x = sx * (hw - inner_off + (width + inner_off) * j / 3)
                hit = bvh.ray_cast(Vector((x, -0.4, z)), Vector((0, 1, 0)), 0.6)
                p = hit[0] if hit[0] is not None else Vector((x, -0.1, z))
                nrm = hit[1] if hit[1] is not None else Vector((0, -1, 0))
                row.append(p + nrm * raise_)
            P.append(row)
        out.append(grid_obj(name + ('_L' if sx > 0 else '_R'), P, False, [m, M['lining']],
                            axis_pts=lambda c: Vector((c.x, 0.0, c.z)), thick=thick, inner=True))
    return out


def on_body(bvh, x, z, raise_):
    hit = bvh.ray_cast(Vector((x, -0.4, z)), Vector((0, 1, 0)), 0.6)
    if hit[0] is None:
        return Vector((x, -0.1, z)), Vector((0, -1, 0))
    return hit[0] + hit[1] * raise_, hit[1]


def make_clothes(s, B, J, M, bvh, bw):
    parts = []
    if s.get('skirt'):
        parts += coat_skirt(s, M)
    if s.get('collar'):
        parts.append(collar(s, M, s['collar']))
    if s.get('lapels'):
        for p in front_strips('Lapela', bvh, s, M, M['top'], s['lapels'], 1.02, 1.44):
            parts.append(bw.transfer(p))
    if s.get('zip'):
        for p in front_strips('Ziper', bvh, s, M, M['top'], 0.012, 1.0, 1.43, inner_off=0.006, raise_=0.005):
            parts.append(bw.transfer(p))
    for b in s.get('bands', []):
        kind = b[0]
        if kind == 'waist':
            ob = band('Faixa_cintura', bvh, Vector((0, 0.0, b[1])), (0, 0, 1), b[2], 0.009, M[b[3]], thick=0.01)
            parts.append(bw.transfer(ob))
            if len(b) > 4 and b[4]:
                p, nrm = on_body(bvh, 0.0, b[1], 0.016)
                g = Geo()
                g.box(p, (0.05, 0.012, b[2] * 2.3), M[b[4]])
                g.box(p + Vector((0, -0.006, 0)), (0.03, 0.006, b[2] * 1.3), M['belt'])
                parts.append(bw.transfer(g.obj('Fivela')))
        elif kind == 'neck':
            ob = band('Gola_camiseta', bvh, Vector((0, -0.005, b[1])), (0, 0.15, 1), b[2], 0.004, M[b[3]], thick=0.006)
            parts.append(bw.transfer(ob))
        elif kind in ('wrist', 'sleeve', 'boot'):
            for side in ('L', 'R'):
                if kind == 'boot':
                    c, ax = Vector((J['A' + side].x, 0.004, b[1])), Vector((0, 0, 1))
                else:
                    t = b[1] if kind == 'sleeve' else B['L1'] + B['L2'] - b[1]
                    c, ax = J['S' + side] + J['d' + side] * t, J['d' + side]
                ob = band('Punho_' + kind + side, bvh, c, ax, b[2], 0.008, M[b[3]], thick=0.009, n=28)
                parts.append(bw.transfer(ob))
    if s.get('hood'):
        g = Geo()
        g.ell((0, 0.085, 1.43), (0.13, 0.065, 0.07))
        g.ell((0, 0.11, 1.39), (0.1, 0.05, 0.075))
        for sx in (-1, 1):
            g.cap((sx * 0.09, 0.0, 1.455), (sx * 0.03, 0.115, 1.48), 0.032, 0.03)
        hood = vol_mesh('Capuz', g, 0.007, 5, 0.6, m=M['top'])
        parts.append(rigid(hood, 'Torso'))
        cg = Geo()
        for sx in (-1, 1):
            p0, _ = on_body(bvh, sx * 0.036, 1.43, 0.008)
            p1, _ = on_body(bvh, sx * 0.042, 1.26, 0.012)
            cg.tube(p0, p1, 0.0045, 0.0045, M['inner'], seg=8)
            cg.tube(p1, p1 + Vector((0, 0, -0.03)), 0.0065, 0.0065, M['metal'], seg=8)
        parts.append(bw.transfer(cg.obj('Cordoes')))
    if s.get('scarf'):
        angs = [2 * math.pi * k / 30 for k in range(30)]
        rows = [(Vector((0, 0.0, z)), Vector((0, 0, 1)), off, rm) for z, off, rm in
                ((1.43, 0.02, 0.07), (1.455, 0.034, 0.075), (1.48, 0.032, 0.07), (1.505, 0.018, 0.062))]
        P = ring_rows(bvh, rows, angs)
        sc = grid_obj('Cachecol', P, True, [M['scarf']], axis_pts=lambda c: Vector((0, 0, c.z)), thick=0.012)
        parts.append(rigid(sc, 'Torso'))
        tg = Geo()
        for k, (x0, L) in enumerate(((0.05, 0.3), (0.085, 0.24))):
            pts = [Vector((x0 + 0.01 * i * (1 if k else 0.5), 0.085 + 0.04 * i / 6 + 0.012 * math.sin(i * 0.9), 1.45 - L * i / 6))
                   for i in range(7)]
            tg.lock(pts, 0.03, M['scarf'], flat=0.25, taper=0.25, center=Vector((x0, -0.2, 1.3)))
        parts.append(rigid(tg.obj('Cachecol_ponta'), 'Torso'))
    if s.get('tie'):
        P = []
        for i in range(10):
            z = 1.435 - 0.3 * i / 9
            hw = 0.011 + 0.012 * i / 9
            P.append([on_body(bvh, x, z, 0.007)[0] for x in (-hw, 0.0, hw)])
        P.append([on_body(bvh, x, 1.115, 0.007)[0] for x in (-0.004, 0.0, 0.004)])
        parts.append(bw.transfer(grid_obj('Gravata', P, False, [M['tie']], axis_pts=lambda c: Vector((c.x, 0, c.z)), thick=0.005)))
    if s.get('monocle'):
        g = Geo()
        cx, cz = s['face']['ex'], s['face']['ez']
        yy = min(v.co.y for v in HEAD_OB[0].data.vertices if abs(v.co.x - cx) < 0.012 and abs(v.co.z - cz) < 0.012) - 0.006
        pts = [Vector((cx + math.cos(a) * 0.027, yy + 0.35 * abs(math.cos(a)) * 0.012, cz + math.sin(a) * 0.027))
               for a in (2 * math.pi * k / 24 for k in range(24))]
        for k in range(24):
            g.tube(pts[k], pts[(k + 1) % 24], 0.0024, 0.0024, M['gold'], seg=6)
        g.tube(pts[1], Vector((0.088, 0.0, cz - 0.01)), 0.0014, 0.0014, M['gold'], seg=6)
        parts.append(rigid(g.obj('Monoculo'), 'Head'))
    if s.get('halo'):
        g = Geo()
        c = Vector((0, 0.13, 1.71))
        R = 0.2
        P = [c + Vector((math.sin(a) * R, 0, math.cos(a) * R)) for a in (2 * math.pi * k / 40 for k in range(40))]
        for k in range(40):
            g.tube(P[k], P[(k + 1) % 40], 0.0085, 0.0085, M['gold'], seg=8)
        for k in range(-3, 4):
            a = k * 0.42
            p = c + Vector((math.sin(a) * (R + 0.012), 0, math.cos(a) * (R + 0.012)))
            q = p + Vector((math.sin(a), 0, math.cos(a))) * (0.075 if k % 2 else 0.12)
            g.tube(p, q, 0.009, 0.001, M['gold'], seg=6)
        for a in (-1.75, -1.35, 1.35, 1.75):
            bell(g, c + Vector((math.sin(a) * R, 0, math.cos(a) * R - 0.012)), 0.05, M['gold'], M['accent'])
        parts.append(rigid(g.obj('Coroa_de_sinos'), 'Head'))
    if s.get('emblem'):
        p, nrm = on_body(bvh, 0.075, 1.31, 0.004)
        g = Geo()
        g.tube(p - nrm * 0.004, p + nrm * 0.004, 0.017, 0.017, M['gold'], seg=16)
        g.tube(p + nrm * 0.003, p + nrm * 0.006, 0.009, 0.009, M['accent'], seg=12)
        parts.append(bw.transfer(g.obj('Broche')))
    return parts


# ---------------------------------------------------------------- montagem

HEAD_OB = []


def materials(s):
    M = {}
    M['skin'] = mat('pele', s['skin'], rough=0.8)
    M['top'] = mat('roupa', s['top'])
    M['inner'] = mat('camisa', s['inner'])
    M['pants'] = mat('calca', s['pants'])
    M['boots'] = mat('bota', s.get('boots_col', s['shoe']), rough=0.4)
    M['shoe'] = mat('sapato', s['shoe'], rough=0.4)
    M['sole'] = mat('sola', s.get('sole', (0.03, 0.03, 0.03)))
    M['hair'] = mat('cabelo', s['hair_col'], rough=0.5)
    M['accent'] = mat('detalhe', s['accent'], emit=s.get('accent_glow', 0.0))
    M['blade'] = mat('lamina', s['blade'], emit=s.get('blade_glow', 2.0), rough=0.2, metal=0.5)
    M['dark_blade'] = mat('lamina_escura', (0.05, 0.03, 0.08), rough=0.3, metal=0.8)
    M['hand'] = mat('luva', s['glove']) if s.get('glove') else (mat('faixa', (0.9, 0.88, 0.82)) if s.get('wraps') else M['skin'])
    M['wrap_band'] = mat('faixa_dobra', (0.72, 0.7, 0.66))
    M['lining'] = mat('forro', s.get('lining', s['top']))
    M['belt'] = mat('cinto', s.get('belt', (0.04, 0.035, 0.035)), rough=0.4)
    M['metal'] = mat('metal', (0.55, 0.56, 0.62), rough=0.3, metal=0.9)
    M['gold'] = mat('ouro', (0.85, 0.62, 0.22), rough=0.3, metal=0.9)
    M['grip'] = mat('cabo', (0.06, 0.045, 0.06), rough=0.6)
    M['shaft'] = mat('haste', s.get('shaft', (0.08, 0.1, 0.25)), rough=0.4)
    M['steel'] = mat('aco', (0.7, 0.74, 0.82), rough=0.2, metal=1.0)
    M['scarf'] = mat('cachecol', s.get('scarf_col', s['accent']), emit=s.get('scarf_glow', 0.0))
    M['tie'] = mat('gravata', s.get('tie_col', (0.25, 0.05, 0.06)))
    M['lace'] = mat('cadarco', (0.92, 0.92, 0.95))
    return M


def review(s, arm):
    out = OPT['revisao']
    os.makedirs(out, exist_ok=True)
    scn = bpy.context.scene
    scn.render.engine = 'BLENDER_WORKBENCH'
    sh = scn.display.shading
    sh.light = 'STUDIO'
    sh.color_type = 'TEXTURE'
    sh.show_cavity = True
    scn.view_settings.view_transform = 'Standard'
    cd = bpy.data.cameras.new('cam')
    cd.type = 'ORTHO'
    cam = link(bpy.data.objects.new('cam', cd))
    scn.camera = cam

    def shot(tag, loc, tgt, scale, res=(560, 720)):
        scn.render.resolution_x, scn.render.resolution_y = res
        cam.location = Vector(loc)
        cd.ortho_scale = scale
        cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        scn.render.filepath = os.path.join(out, '%s_%s.png' % (s['id'], tag))
        bpy.ops.render.render(write_still=True)

    shot('frente', (0, -6, 1.0), (0, 0, 1.0), 2.3)
    shot('34', (4.3, -4.3, 1.3), (0, 0, 1.0), 2.3)
    shot('costas', (0, 6, 1.0), (0, 0, 1.0), 2.3)
    shot('rosto', (0, -3, 1.67), (0, 0, 1.67), 0.42, (560, 560))
    a = math.radians(65)
    shot('rosto_jogo', (3 * math.sin(a), -3 * math.cos(a), 1.7), (0, 0, 1.67), 0.42, (560, 560))
    pb = arm.pose.bones
    for name, e in {'UpperArm_L': (-80, 0, 0), 'LowerArm_L': (-70, 0, 0), 'UpperArm_R': (40, 0, 0),
                    'Thigh_L': (-50, 0, 0), 'Shin_L': (70, 0, 0), 'Torso': (15, 0, 0), 'Head': (0, 0, 25)}.items():
        pb[name].rotation_mode = 'XYZ'
        pb[name].rotation_euler = [math.radians(v) for v in e]
    shot('pose', (4.3, -4.3, 1.3), (0, 0, 1.0), 2.3)
    for p in pb:
        p.rotation_euler = (0, 0, 0)


def fighter(s):
    reset()
    s = dict(s)
    s['skin'] = to_linear(s['skin'])  # tons de pele foram escolhidos em sRGB
    rnd = random.Random(s['seed'])
    B = BUILDS[s['build']]
    J = joints_of(B)
    M = materials(s)
    arm = make_armature(J)
    body = make_body(s, B, J, M)
    bvh = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())
    bind_body(body, arm)
    bw = BodyWeights(body)
    parts = [make_head(s, M)]
    HEAD_OB[:] = parts
    parts += make_hair(s, M, rnd)
    for side in ('L', 'R'):
        parts += make_hand(s, B, J, side, M)
        parts += make_shoe(s, J, side, M)
    parts += make_weapons(s, B, J, M)
    parts += make_clothes(s, B, J, M, bvh, bw)
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts:
        p.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = 'Lutador_' + s['id']
    uvl = body.data.uv_layers.get('UVMap')
    if uvl is not None:
        body.data.uv_layers.active = uvl
        uvl.active_render = True
    print('  %s: %d vertices, %d faces, %d materiais' % (s['id'], len(body.data.vertices), len(body.data.polygons),
                                                         len(body.data.materials)))
    path = os.path.join(OUT, 'models', s['id'] + '.glb')
    try:
        bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_apply=False, export_skins=True,
                                  export_animations=False, export_yup=True)
    except TypeError:
        bpy.ops.export_scene.gltf(filepath=path, export_format='GLB')
    print('EXPORTADO', path)
    if 'revisao' in OPT:
        review(s, arm)


FIGHTERS = [
    # mensageiro noturno: jaqueta curta jade, cabelo cobre preso num coque
    dict(id='seo', seed=7, build='lean', hair='shadow', bun=True, skin=(0.9, 0.75, 0.64), hair_col=(0.42, 0.13, 0.045),
         top=(0.03, 0.3, 0.24), inner=(0.86, 0.8, 0.66), pants=(0.3, 0.24, 0.16), boots_col=(0.16, 0.075, 0.04),
         shoe=(0.16, 0.075, 0.04), sole=(0.5, 0.42, 0.3), lining=(0.9, 0.42, 0.1), belt=(0.16, 0.075, 0.04), wraps=True,
         eye=(0.35, 0.95, 0.65), eye_glow=2.5, accent=(0.95, 0.42, 0.08), accent_glow=0.5,
         blade=(0.25, 1.0, 0.7), blade_glow=4.0, weapon='daggers', boots=0.24, sleeve_end=0.33, hood=True, zip=True,
         open_front=(0.035, 0.05),
         bands=[('waist', 1.0, 0.018, 'belt', 'gold'), ('sleeve', 0.33, 0.02, 'accent'), ('boot', 0.24, 0.014, 'boots'),
                ('neck', 1.445, 0.006, 'inner')],
         face=dict(ex=0.037, ez=1.652, ew=0.02, eh=0.019, tilt=0.004, peak=0.1, iris=0.5, lash0=0.0006, lash1=0.002,
                   flick=0.16, brow=(1.679, 1.688, 1.686, 0.0021), mz=1.585, smirk=0.0022)),
    dict(id='yoon', seed=11, build='slim_f', hair='long', skin=(0.94, 0.8, 0.7), hair_col=(0.07, 0.11, 0.33),
         top=(0.6, 0.66, 0.8), inner=(0.16, 0.3, 0.65), pants=(0.09, 0.11, 0.24), boots_col=(0.62, 0.66, 0.78),
         shoe=(0.62, 0.66, 0.78), sole=(0.25, 0.3, 0.45), lining=(0.2, 0.35, 0.7), belt=(0.2, 0.7, 1.0),
         eye=(0.3, 0.8, 1.0), eye_glow=2.6, accent=(0.2, 0.7, 1.0), accent_glow=2.5, blade=(0.3, 0.85, 1.0),
         blade_glow=5.0, weapon='spear', boots=0.42, crop=1.17, scarf=True, scarf_col=(0.35, 0.75, 1.0), scarf_glow=0.4,
         shaft=(0.85, 0.87, 0.95),
         bands=[('waist', 1.0, 0.014, 'accent', None), ('waist', 1.17, 0.012, 'top', None), ('wrist', 0.028, 0.013, 'accent'),
                ('boot', 0.42, 0.014, 'boots')],
         face=dict(ex=0.036, ez=1.651, ew=0.02, eh=0.027, tilt=0.002, peak=0.0, iris=0.56, lash0=0.0007, lash1=0.0022,
                   flick=0.25, crease=True, brow=(1.69, 1.697, 1.692, 0.0011), mz=1.585, mw=0.008, smile=0.0012,
                   blush=True)),
    # relojoeiro: camisa branca, colete vinho, monoculo e espada-ponteiro
    dict(id='do', seed=23, build='lean', hair='messy', skin=(0.92, 0.8, 0.7), hair_col=(0.36, 0.38, 0.43),
         top=(0.88, 0.86, 0.8), inner=(0.2, 0.025, 0.06), crop=2.0, pants=(0.07, 0.06, 0.075), boots_col=(0.09, 0.045, 0.03),
         shoe=(0.09, 0.045, 0.03), lining=(0.75, 0.72, 0.66), belt=(0.09, 0.045, 0.03), tie_col=(0.8, 0.5, 0.12),
         eye=(1.0, 0.7, 0.3), eye_glow=2.2, accent=(1.0, 0.7, 0.25), accent_glow=1.5, blade=(1.0, 0.75, 0.3),
         blade_glow=4.0, weapon='sword', clock_hand=True, monocle=True, boots=0.2, collar='fold', tie=True, emblem=True,
         sleeve_end=0.36,
         bands=[('waist', 1.0, 0.018, 'belt', 'gold'), ('sleeve', 0.36, 0.02, 'top'), ('sleeve', 0.1, 0.026, 'belt'),
                ('boot', 0.2, 0.013, 'boots')],
         face=dict(ex=0.037, ez=1.652, ew=0.019, eh=0.018, tilt=-0.001, peak=-0.1, iris=0.5, lash0=0.0006,
                   lash1=0.0017, flick=0.2, crease=True, brow=(1.684, 1.69, 1.684, 0.0014), mz=1.585, smile=0.0005)),
    dict(id='park', seed=31, build='muscle', hair='up', skin=(0.88, 0.72, 0.6), hair_col=(0.93, 0.91, 0.87),
         shaved=(0.3, 0.29, 0.29), top=(0.68, 0.06, 0.08), inner=(0.95, 0.95, 0.95), pants=(0.06, 0.06, 0.08),
         shoe=(0.95, 0.95, 0.95), sole=(0.9, 0.9, 0.9), eye=(1.0, 0.3, 0.25), eye_glow=1.8, accent=(0.85, 0.1, 0.1),
         accent_glow=0.0, blade=(1.0, 0.3, 0.2), weapon='none', hood=True, wraps=True, sneakers=True,
         sleeve_end=0.33, open_front=(0.04, 0.0), zip=True,
         bands=[('waist', 1.0, 0.02, 'top', None), ('sleeve', 0.33, 0.02, 'top'), ('neck', 1.445, 0.006, 'inner')],
         face=dict(ex=0.037, ez=1.651, ew=0.018, eh=0.016, tilt=0.007, peak=0.25, iris=0.48, slit=False, lash0=0.0006,
                   lash1=0.0019, flick=0.25, brow=(1.672, 1.68, 1.684, 0.0021), brow_col=(0.55, 0.53, 0.52),
                   mz=1.584, smirk=0.0016, scar=True)),
    # chefe: a sineira do Campanario
    dict(id='sori', seed=47, build='slim_f', hair='veil', skin=(0.95, 0.84, 0.78), hair_col=(0.82, 0.8, 0.84),
         top=(0.78, 0.74, 0.66), inner=(0.36, 0.02, 0.05), pants=(0.12, 0.015, 0.03), boots_col=(0.36, 0.02, 0.05),
         shoe=(0.36, 0.02, 0.05), sole=(0.4, 0.28, 0.1), lining=(0.42, 0.02, 0.05), belt=(0.36, 0.02, 0.05),
         eye=(1.0, 0.55, 0.2), eye_glow=3.5, accent=(1.0, 0.5, 0.18), accent_glow=1.5, blade=(1.0, 0.45, 0.12),
         blade_glow=0.8, weapon='bell', shaft=(0.12, 0.02, 0.03), boots=0.4, halo=True, collar='high',
         skirt=dict(hem=0.3, open=16, flare=0.12, w=0.024), open_front=(0.03, 0.07), lapels=0.03,
         bands=[('waist', 1.02, 0.03, 'belt', 'gold'), ('wrist', 0.03, 0.018, 'gold'), ('sleeve', 0.12, 0.012, 'gold'),
                ('boot', 0.4, 0.014, 'gold')],
         face=dict(ex=0.036, ez=1.651, ew=0.021, eh=0.021, tilt=0.005, peak=0.1, iris=0.52, lash0=0.0008, lash1=0.0026,
                   flick=0.3, crease=True, brow=(1.682, 1.69, 1.689, 0.0011), brow_col=(0.45, 0.42, 0.45), mz=1.585,
                   mw=0.009, smirk=0.0008)),
]


# ================================================================ arenas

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


def stage_belfry():
    """Campanario acima das nuvens, ao amanhecer: passarela de marmore, arcos, sino gigante e ilhas flutuantes."""
    reset()
    rnd = random.Random(21)
    marble = mat('marmore', (0.24, 0.22, 0.25), rough=0.6)
    marble2 = mat('marmore2', (0.14, 0.125, 0.17), rough=0.6)
    bronze = mat('bronze', (0.42, 0.25, 0.09), rough=0.35, metal=0.8)
    inlay = mat('filete', (0.9, 0.45, 0.14), emit=0.4)
    glow = mat('sino_luz', (0.9, 0.42, 0.12), emit=0.7)
    cloth = mat('estandarte', (0.36, 0.03, 0.06), rough=0.9)
    rock = mat('rocha', (0.2, 0.17, 0.22), rough=0.95)
    cloud = mat('nuvem', (0.5, 0.3, 0.38), emit=0.12, rough=1.0)
    cloud2 = mat('nuvem2', (0.3, 0.2, 0.36), emit=0.1, rough=1.0)
    sun = mat('sol', (1.0, 0.72, 0.42), emit=3.0)

    floor = Part('Floor')
    for i in range(-9, 9):
        for j in range(-2, 3):
            floor.box((i * 2 + 1, j * 1.8, -0.2), (1.97, 1.77, 0.4), marble if (i + j) % 2 else marble2)
    floor.box((0, 0, -0.75), (36, 8.4, 0.7), marble2)
    for y in (-2.7, 2.7):
        floor.box((0, y, 0.003), (36, 0.08, 0.012), inlay)
    for k in range(48):  # mostrador embutido no piso
        a0, a1 = k / 48 * math.tau, (k + 1) / 48 * math.tau
        for R in (2.1, 2.45):
            floor.tube((math.cos(a0) * R, math.sin(a0) * R, 0.0), (math.cos(a1) * R, math.sin(a1) * R, 0.0), 0.022, 0.022, inlay, seg=6)
    # arcos do fundo
    for x in range(-15, 16, 6):
        floor.box((x, 4.0, 0.3), (1.3, 1.1, 0.6), marble2)
        floor.tube((x, 4.0, 0.6), (x, 4.0, 5.4), 0.42, 0.36, marble, seg=16)
        floor.tube((x, 4.0, 5.3), (x, 4.0, 5.75), 0.38, 0.62, marble2, seg=16)
        floor.tube((x, 4.0, 1.0), (x, 4.0, 1.12), 0.47, 0.47, bronze, seg=16)
        floor.tube((x, 4.0, 4.9), (x, 4.0, 5.02), 0.43, 0.43, bronze, seg=16)
    for x in range(-12, 13, 6):
        if x == 0:
            continue
        for k in range(12):
            a0, a1 = k / 12 * math.pi, (k + 1) / 12 * math.pi
            floor.tube((x + math.cos(a0) * 3, 4.0, 5.9 + math.sin(a0) * 2.0), (x + math.cos(a1) * 3, 4.0, 5.9 + math.sin(a1) * 2.0),
                       0.3, 0.3, marble, seg=10)
        floor.tube((x, 4.0, 7.9), (x, 4.0, 7.0), 0.04, 0.04, bronze, seg=6)
        bell(floor, (x, 4.0, 7.0), 1.1, bronze, glow)
        floor.box((x - 1.9, 4.1, 4.2), (0.8, 0.05, 2.6), cloth)
        floor.box((x - 1.9, 4.05, 4.2), (0.1, 0.05, 2.2), inlay)
    for x in range(-17, 18, 2):  # parapeito
        if abs(x) < 3:
            continue
        floor.tube((x, 4.2, 0.0), (x, 4.2, 0.8), 0.12, 0.09, marble, seg=10)
    for sx in (-1, 1):
        floor.box((sx * 10, 4.2, 0.86), (14.4, 0.32, 0.14), marble2)
    # o Grande Sino
    for sx in (-1, 1):
        floor.box((sx * 5.4, 11, 4.0), (1.4, 1.4, 14), marble2)
        floor.box((sx * 5.4, 10.2, 8.0), (0.5, 0.2, 5.0), inlay)
    floor.box((0, 11, 11.4), (13.4, 1.5, 1.1), marble)
    floor.tube((0, 11, 10.9), (0, 11, 10.0), 0.3, 0.3, bronze, seg=10)
    bell(floor, (0, 11, 10.0), 6.6, bronze, glow)
    floor.build()

    sky = Part('Sky')
    for _ in range(9):  # ilhas com torres
        x, y, z = rnd.uniform(-60, 60), rnd.uniform(30, 65), rnd.uniform(-6, 16)
        r = rnd.uniform(2.5, 5.5)
        sky.ell((x, y, z), (r, r * 0.8, r * 0.28), rock, seg=12, smooth=False)
        sky.cone((x, y, z), (x + rnd.uniform(-1, 1), y, z - r * 1.7), r * 0.85, rock, seg=9)
        for _k in range(3):
            tx, h = x + rnd.uniform(-r, r) * 0.5, rnd.uniform(2, 6)
            sky.tube((tx, y, z), (tx, y, z + h), 0.5, 0.42, marble, seg=10)
            sky.cone((tx, y, z + h), (tx, y, z + h + 1.6), 0.75, bronze, seg=10)
    for _ in range(90):  # mar de nuvens
        x, y = rnd.uniform(-95, 95), rnd.uniform(16, 95)
        r = rnd.uniform(4, 11)
        sky.ell((x, y, -9 + rnd.uniform(-2, 1.5)), (r, r * 0.7, r * 0.33), rnd.choice((cloud, cloud2)), seg=14)
    sky.ell((-26, 130, 17), (9, 1, 9), sun, seg=32)
    sky.build()
    export(os.path.join(OUT, 'stages', 'belfry.glb'))


def prop_bell():
    reset()
    p = Part('Sino')
    bell(p, (0, 0, 1.0), 2.0, mat('ouro', (0.6, 0.36, 0.12), rough=0.3, metal=0.9), mat('lamina', (1.0, 0.45, 0.12), emit=0.8))
    p.build()
    export(os.path.join(OUT, 'models', 'sino.glb'))


only = OPT.get('so')
for spec in FIGHTERS:
    if only and spec['id'] not in only.split(','):
        continue
    fighter(spec)
if 'sem_arenas' not in OPT:
    stage_rooftop()
    stage_dungeon()
    stage_belfry()
    prop_bell()
print('PRONTO')

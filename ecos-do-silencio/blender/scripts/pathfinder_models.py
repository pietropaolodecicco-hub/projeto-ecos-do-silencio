"""Modelos do local Mars Pathfinder (Ares Vallis, 1997):
- Estação base Pathfinder com pétalas abertas, airbags desinflados, rampas e mastro.
- Rover Sojourner (dimensões reais: ~65 x 48 x 30 cm, 6 rodas).
Exporta 2 GLB.
"""
import os
import sys
import math
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common as C  # noqa


def orient_z(obj, direction):
    d = Vector(direction).normalized()
    obj.rotation_euler = Vector((0, 0, 1)).rotation_difference(d).to_euler()
    return obj


def strut_between(name, p1, p2, r, material, verts=10):
    p1, p2 = Vector(p1), Vector(p2)
    d = p2 - p1
    L = d.length
    o = C.cyl(name, r, r, L, verts=verts, loc=tuple((p1 + p2) / 2), material=material)
    orient_z(o, d)
    return o


def build_pathfinder():
    C.reset_scene()
    WHITE = C.mat_simple("pf_white", (0.88, 0.88, 0.9), metallic=0.35, roughness=0.5)
    SOLAR = C.mat_simple("pf_solar", (0.04, 0.07, 0.22), metallic=0.45, roughness=0.25)
    DARK = C.mat_simple("pf_dark", (0.08, 0.08, 0.09), roughness=0.6)
    SILV = C.mat_simple("pf_silver", (0.8, 0.8, 0.83), metallic=0.9, roughness=0.3)
    BAG = C.mat_simple("pf_bag", (0.72, 0.72, 0.74), metallic=0.0, roughness=0.95)
    GOLD = C.mat_simple("pf_gold", (0.82, 0.6, 0.22), metallic=0.85, roughness=0.4)

    root = C.make_root("PathfinderBase")
    parts = []

    # --- corpo central hexagonal (a base da espaçonave)
    base_r = 0.55
    base_h = 0.42
    base_z = 0.52   # altura da base sobre o solo (sobre os airbags)
    import bpy
    n = 6
    lo, hi, faces = [], [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        lo.append((base_r * math.cos(a), base_r * math.sin(a), base_z))
        hi.append((base_r * math.cos(a), base_r * math.sin(a), base_z + base_h))
    verts = lo + hi
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    faces.append(tuple(range(n - 1, -1, -1)))
    faces.append(tuple(range(n, 2 * n)))
    mesh = bpy.data.meshes.new("pf_base")
    mesh.from_pydata(verts, [], faces)
    b = bpy.data.objects.new("pf_base", mesh)
    b.data.materials.append(WHITE)
    C._link(b)
    parts.append(b)

    # topo: painel solar central (pétala central com células)
    parts.append(C.cyl("top_panel", base_r * 0.92, base_r * 0.92, 0.03, verts=6,
                       loc=(0, 0, base_z + base_h + 0.015), rot=(0, 0, 0), material=SOLAR))

    # --- 3 pétalas abertas (triângulos achatados com células solares)
    for i in range(3):
        ang = i * 2 * math.pi / 3 + math.pi / 6
        d = Vector((math.cos(ang), math.sin(ang), 0))
        petal_len = 1.15
        petal = C.box(f"petal{i}", (petal_len, 1.55, 0.035),
                      loc=(math.cos(ang) * (base_r + petal_len / 2 + 0.05),
                           math.sin(ang) * (base_r + petal_len / 2 + 0.05),
                           base_z + 0.02),
                      rot=(0, 0, ang + math.pi / 2), material=SOLAR)
        parts.append(petal)
        # estrutura perimetral branca da pétala
        frame = C.box(f"petal_frame{i}", (petal_len + 0.06, 1.61, 0.02),
                      loc=(math.cos(ang) * (base_r + petal_len / 2 + 0.05),
                           math.sin(ang) * (base_r + petal_len / 2 + 0.05),
                           base_z - 0.005),
                      rot=(0, 0, ang + math.pi / 2), material=WHITE)
        parts.append(frame)
        # dobradiças
        parts.append(C.box(f"hinge{i}", (0.12, 0.3, 0.06),
                           loc=(math.cos(ang) * (base_r + 0.03), math.sin(ang) * (base_r + 0.03), base_z),
                           rot=(0, 0, ang), material=SILV))

    # --- rampas (2) descendo da pétala sul para o solo
    for i, ang in enumerate([math.pi / 2 + 0.9, math.pi / 2 - 0.9]):
        d = Vector((math.cos(ang), math.sin(ang), 0))
        ramp_len = 1.3
        p0 = d * (base_r + 1.0) + Vector((0, 0, base_z - 0.02))
        p1 = d * (base_r + 1.0 + ramp_len) + Vector((0, 0, 0.03))
        mid = (p0 + p1) / 2
        L = (p1 - p0).length
        ang_ramp = math.atan2(p1.z - p0.z, math.hypot(p1.x - p0.x, p1.y - p0.y))
        ramp = C.box(f"ramp{i}", (L, 0.45, 0.03), loc=(mid.x, mid.y, mid.z), material=SILV)
        # inclina em torno do eixo Y local: sobe da borda da pétala até o solo
        pitch = math.atan2(p0.z - p1.z, math.hypot(p1.x - p0.x, p1.y - p0.y))
        ramp.rotation_euler = (0, pitch, ang)
        parts.append(ramp)

    # --- airbags desinflados (lóbos achatados ao redor)
    rng = np.random.default_rng(9)
    for i in range(14):
        ang = i * 2 * math.pi / 14 + rng.random() * 0.2
        rr = base_r + 0.75 + rng.random() * 0.35
        s = 0.55 + rng.random() * 0.5
        bag = C.icosphere(f"bag{i}", s, subdiv=1, distort=0.35, seed=i + 20, material=BAG)
        bag.location = (math.cos(ang) * rr, math.sin(ang) * rr, 0.10)
        bag.scale = (1.35, 0.8, 0.42)
        bag.rotation_euler = (0, 0, ang + 1.3)
        parts.append(bag)

    # --- mastro (IMP) com câmera estéreo +.sock de vento
    parts.append(C.cyl("mast", 0.02, 0.025, 1.05, verts=8, loc=(-0.1, -0.32, base_z + base_h + 0.5), material=SILV))
    parts.append(C.box("imager", (0.16, 0.08, 0.10), loc=(-0.1, -0.32, base_z + base_h + 1.06), material=DARK))
    parts.append(C.cyl("imager_lens", 0.03, 0.03, 0.04, verts=8, loc=(-0.1, -0.26, base_z + base_h + 1.06), rot=(math.pi / 2, 0, 0), material=DARK))
    # sock de vento (3 boias em mastro curto)
    parts.append(C.cyl("met_mast", 0.008, 0.008, 0.42, verts=6, loc=(0.15, -0.35, base_z + base_h + 0.95), material=SILV))
    for k, zoff in enumerate([0.0, 0.14, 0.28]):
        parts.append(C.box(f"sock{k}", (0.05, 0.012, 0.10), loc=(0.15 + 0.04, -0.35, base_z + base_h + 0.82 + zoff), material=WHITE))

    # --- antenas
    parts.append(strut_between("uhf_ant", (0.42, 0.42, base_z + base_h), (0.5, 0.55, base_z + base_h + 0.5), 0.01, SILV))
    # HGA na pétala oposta (disco apontando ~45°)
    hga = C.cyl("hga", 0.18, 0.18, 0.05, verts=16, loc=(-0.75, 0.75, base_z + 0.10), rot=(math.radians(45), 0, math.radians(45)), material=WHITE)
    parts.append(hga)

    # --- APXS e detalhes na pétala traseira
    parts.append(C.box("telemetry", (0.2, 0.15, 0.08), loc=(0.35, -0.4, base_z + base_h + 0.04), material=DARK))

    C.parent_to(root, parts)
    C.export_glb(root, "pathfinder_base.glb")


def build_sojourner():
    C.reset_scene()
    GRAY = C.mat_simple("sj_gray", (0.55, 0.55, 0.58), metallic=0.3, roughness=0.55)
    DARK = C.mat_simple("sj_dark", (0.05, 0.05, 0.06), roughness=0.6)
    SOLAR = C.mat_simple("sj_solar", (0.03, 0.06, 0.18), metallic=0.5, roughness=0.25)
    WHITE = C.mat_simple("sj_white", (0.85, 0.85, 0.87), roughness=0.6)
    SILV = C.mat_simple("sj_silver", (0.8, 0.8, 0.82), metallic=0.9, roughness=0.3)

    root = C.make_root("Sojourner")
    parts = []
    L, W, H = 0.65, 0.48, 0.30   # dimensões históricas aproximadas (cm→m)

    # chassi
    chassis = C.box("chassis", (L, W, 0.13), loc=(0, 0, 0.185), material=GRAY)
    parts.append(chassis)
    # painel solar superior
    parts.append(C.box("solar_top", (L - 0.06, W - 0.06, 0.015), loc=(0, 0, 0.258), material=SOLAR))
    # frente: mastro baixo com 2 câmeras frontal
    parts.append(C.cyl("mast", 0.012, 0.012, 0.14, verts=6, loc=(L / 2 - 0.05, 0, 0.33), material=SILV))
    parts.append(C.box("cam_head", (0.05, 0.16, 0.05), loc=(L / 2 - 0.03, 0, 0.40), material=DARK))
    parts.append(C.box("laserstripe", (0.01, 0.12, 0.02), loc=(L / 2 + 0.005, 0, 0.355), material=DARK))
    # traseira: APXS (espectrômetro)
    parts.append(C.box("apxs", (0.06, 0.10, 0.06), loc=(-L / 2 - 0.02, 0.1, 0.16), material=WHITE))
    # antena
    parts.append(C.cyl("ant", 0.006, 0.006, 0.10, verts=6, loc=(-L / 2 + 0.06, -0.15, 0.33), material=SILV))

    # 6 rodas com travas (cleats) — 3 pares
    wheel_r = 0.065
    for i, (wx, side) in enumerate([(L / 2 - 0.08, 1), (L / 2 - 0.08, -1), (0.0, 1), (0.0, -1), (-L / 2 + 0.08, 1), (-L / 2 + 0.08, -1)]):
        wy = side * (W / 2 + 0.012)
        w = C.cyl(f"wheel{i}", wheel_r, wheel_r, 0.045, verts=14, loc=(wx, wy, wheel_r), rot=(0, math.pi / 2, 0), material=DARK)
        parts.append(w)
        # cleats
        for c in range(8):
            a = 2 * math.pi * c / 8
            cx = wx + wheel_r * math.cos(a)
            cz = wheel_r + wheel_r * math.sin(a)
            cleat = C.box(f"cleat{i}_{c}", (0.012, 0.052, 0.014), loc=(cx, wy, cz), rot=(a, 0, 0), material=DARK)
            parts.append(cleat)
        # suspensão visível
        parts.append(strut_between(f"bogie{i}", (wx * 0.7, side * W / 2 * 0.7, 0.16), (wx, wy * 0.9, wheel_r), 0.008, GRAY))

    C.parent_to(root, parts)
    C.export_glb(root, "sojourner.glb")


if __name__ == "__main__":
    build_pathfinder()
    build_sojourner()
    C.log("MODELOS PATHFINDER CONCLUÍDOS")

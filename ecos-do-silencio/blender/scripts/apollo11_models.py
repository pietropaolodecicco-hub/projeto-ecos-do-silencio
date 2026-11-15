"""Modelos do local Apollo 11 (Mare Tranquillitatis):
- Estágio de DESCIDA do módulo lunar Eagle (o estágio de subida partiu em 21/07/1969).
- Bandeira estadunidense com haste horizontal (sem atmosfera, mantém forma esticada).
- Câmera de TV em tripé.
- PSEP (sismômetro do EASEP).
- LRRR (retrorrefletor a laser do EASEP).
Cada item é exportado como GLB separado.
"""
import os
import sys
import math
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common as C  # noqa


def orient_z(obj, direction, spin=0.0):
    """Aponta o +Z local do objeto para `direction` (Vector)."""
    d = Vector(direction).normalized()
    q = Vector((0, 0, 1)).rotation_difference(d)
    e = q.to_euler()
    obj.rotation_euler = e
    if spin:
        obj.rotation_euler.rotate_axis("Z", spin)
    return obj


def strut_between(name, p1, p2, r, material, verts=10):
    p1, p2 = Vector(p1), Vector(p2)
    d = p2 - p1
    L = d.length
    o = C.cyl(name, r, r, L, verts=verts, loc=tuple((p1 + p2) / 2), material=material)
    orient_z(o, d)
    return o


# ================================================================ LM Eagle
def build_lm_descent():
    C.reset_scene()
    GOLD = C.mat_simple("gold_kapton", (0.78, 0.55, 0.16), metallic=0.85, roughness=0.38)
    DARK = C.mat_simple("lm_dark", (0.05, 0.05, 0.055), metallic=0.25, roughness=0.6)
    GRAY = C.mat_simple("lm_gray", (0.42, 0.42, 0.44), metallic=0.7, roughness=0.45)
    SILV = C.mat_simple("lm_silver", (0.75, 0.75, 0.78), metallic=0.95, roughness=0.3)

    root = C.make_root("LM_DescentStage")
    parts = []

    # --- corpo octogonal do estágio de descida
    body_r = 2.05      # raio (distância centro→face) ~4,2 m de largura total
    body_h = 1.6
    body_z = 2.1       # base do corpo acima do solo (pés em z=0)
    oct_n = 8
    lo, hi, faces = [], [], []
    for i in range(oct_n):
        a = math.pi / oct_n + 2 * math.pi * i / oct_n
        lo.append((body_r * math.cos(a), body_r * math.sin(a), body_z))
        hi.append((body_r * math.cos(a), body_r * math.sin(a), body_z + body_h))
    verts = lo + hi
    for i in range(oct_n):
        j = (i + 1) % oct_n
        faces.append((i, j, oct_n + j, oct_n + i))
    faces.append(tuple(range(oct_n - 1, -1, -1)))
    faces.append(tuple(range(oct_n, 2 * oct_n)))
    import bpy
    mesh = bpy.data.meshes.new("LMBody")
    mesh.from_pydata(verts, [], faces)
    body = bpy.data.objects.new("LMBody", mesh)
    body.data.materials.append(GOLD)
    C._link(body)
    parts.append(body)

    # faixa superior escura (interface com o estágio de subida)
    ring = C.cyl("ascent_ring", body_r * 1.02, body_r * 1.02, 0.22,
                 verts=8, loc=(0, 0, body_z + body_h + 0.09), rot=(0, 0, math.pi / oct_n), material=DARK)
    parts.append(ring)
    # topo aberto: disco escuro rebaixado (sem estágio de subida)
    cap = C.cyl("open_top", body_r * 0.94, body_r * 0.94, 0.06,
                verts=8, loc=(0, 0, body_z + body_h - 0.02), rot=(0, 0, math.pi / oct_n), material=DARK)
    parts.append(cap)

    # painéis escuros no corpo
    for k, ang in enumerate([0.0, math.pi / 2, math.pi, 3 * math.pi / 2]):
        px = body_r * math.cos(ang + math.pi / oct_n) * 1.002
        py = body_r * math.sin(ang + math.pi / oct_n) * 1.002
        p = C.box(f"darkpanel{k}", (0.72, 0.08, 1.1),
                  loc=(px, py, body_z + body_h * 0.45),
                  rot=(0, 0, ang), material=DARK)
        parts.append(p)

    # --- sino do motor de descida ((TRW LM descent engine)
    throat = C.cyl("engine_throat", 0.30, 0.42, 0.35, verts=16, loc=(0, 0, body_z - 0.12), material=SILV)
    parts.append(throat)
    bell = C.cyl("engine_bell", 0.42, 1.02, 0.78, verts=20, loc=(0, 0, body_z - 0.62), material=DARK)
    parts.append(bell)
    skirt = C.cyl("engine_skirt", 1.02, 1.04, 0.10, verts=20, loc=(0, 0, body_z - 1.05), material=GRAY)
    parts.append(skirt)

    # --- pernas de pouso (4) + degrau frontal
    leg_dirs = [math.pi / 4, 3 * math.pi / 4, 5 * math.pi / 4, 7 * math.pi / 4]  # diagonais
    ladder_dir = 3 * math.pi / 2   # ladder na perna frontal (-Y)
    for i, ang in enumerate(leg_dirs):
        dx, dy = math.cos(ang), math.sin(ang)
        top = Vector((dx * body_r * 0.92, dy * body_r * 0.92, body_z + 0.25))
        pad = Vector((dx * 4.55, dy * 4.55, 0.06))
        main = strut_between(f"leg_main{i}", top, pad, 0.09, GRAY)
        parts.append(main)
        # estruturas secundárias
        sec_a_top = Vector((dx * body_r * 0.60, dy * body_r * 0.60, body_z + 0.05))
        mid = top * 0.45 + pad * 0.55
        s1 = strut_between(f"leg_secA{i}", sec_a_top, mid, 0.05, GRAY)
        s2 = strut_between(f"leg_secB{i}", Vector((dx * body_r * 0.60, dy * body_r * 0.60, body_z + 0.75)), mid, 0.05, GRAY)
        parts += [s1, s2]
        # desnaselha (downlock) cilindro
        parts.append(strut_between(f"leg_lock{i}", Vector((dx * body_r * 0.95, dy * body_r * 0.95, body_z - 0.35)), mid, 0.06, SILV))
        # pé (footpad)
        pad_obj = C.cyl(f"footpad{i}", 0.48, 0.42, 0.14, verts=16, loc=(pad.x, pad.y, 0.07), material=GOLD)
        parts.append(pad_obj)
        # sonda de contato
        parts.append(strut_between(f"probe{i}", (pad.x, pad.y, 0.02), (pad.x * 1.08, pad.y * 1.08, -0.02), 0.02, SILV))
        # perna frontal: escada
        if abs(ang - ladder_dir) < 0.01:
            for r_i in range(9):
                t = 0.16 + r_i * 0.30
                p = top.lerp(pad, t / (top - pad).length * 0) + (pad - top) * min(t / (top - pad).length, 0.97)
                rung = C.box(f"rung{r_i}", (0.46, 0.05, 0.05), loc=(p.x, p.y - 0.16, p.z), rot=(0, 0, ang + math.pi / 2), material=SILV)
                parts.append(rung)
            # trilhos
            for s_i in (-1, 1):
                a_pt = Vector((top.x + s_i * 0.24, top.y - 0.10, top.z + 0.1))
                b_pt = Vector((pad.x + s_i * 0.22, pad.y - 0.10, pad.z + 0.12))
                parts.append(strut_between(f"rail{s_i}", a_pt, b_pt, 0.035, SILV))

    # --- porch + MESA (compartimento de equipamentos) na frente
    porch = C.box("porch", (1.3, 0.5, 0.08), loc=(0, -body_r * 0.98, body_z + body_h + 0.12), material=GRAY)
    parts.append(porch)
    mesa = C.box("mesa", (0.9, 0.35, 0.8), loc=(0, -body_r * 0.9, body_z + 0.45), material=SILV)
    parts.append(mesa)
    mesa_door = C.box("mesa_door", (0.85, 0.06, 0.75), loc=(0, -body_r * 1.08, body_z + 0.45), rot=(0.15, 0, 0), material=DARK)
    parts.append(mesa_door)
    # calços de transporte da MESA (mala de ferramentas)
    toolbox = C.box("toolbox", (0.5, 0.3, 0.25), loc=(0.8, -body_r * 1.5, 0.13), rot=(0, 0, 0.4), material=GRAY)
    parts.append(toolbox)

    # detalhes: tanques nas laterais inferiores
    for k, ang in enumerate([math.pi / oct_n * 3, math.pi / oct_n * 5, -math.pi / oct_n]):
        px = body_r * 0.75 * math.cos(ang)
        py = body_r * 0.75 * math.sin(ang)
        parts.append(C.cyl(f"tank{k}", 0.28, 0.28, 0.9, verts=12, loc=(px, py, body_z - 0.3), material=SILV))

    C.parent_to(root, parts)
    C.export_glb(root, "apollo11_lm.glb")


# ================================================================ Bandeira
def build_flag():
    C.reset_scene()
    root = C.make_root("USFlag")
    parts = []
    POLE = C.mat_simple("flag_pole", (0.85, 0.85, 0.87), metallic=0.9, roughness=0.35)
    RED = C.mat_simple("flag_red", (0.75, 0.08, 0.10), roughness=0.8)
    WHITE = C.mat_simple("flag_white", (0.92, 0.92, 0.92), roughness=0.8)
    BLUE = C.mat_simple("flag_blue", (0.05, 0.10, 0.35), roughness=0.8)
    BASE = C.mat_simple("flag_base", (0.25, 0.25, 0.25), metallic=0.6, roughness=0.5)

    import bpy
    # base no solo
    parts.append(C.cyl("base", 0.14, 0.16, 0.25, verts=12, loc=(0, 0, 0.12), material=BASE))
    # haste vertical (3 seções telescópicas)
    parts.append(C.cyl("pole1", 0.022, 0.022, 1.15, verts=8, loc=(0, 0, 0.85), material=POLE))
    parts.append(C.cyl("pole2", 0.018, 0.018, 1.05, verts=8, loc=(0, 0, 1.95), material=POLE))
    parts.append(C.cyl("pole3", 0.015, 0.015, 0.6, verts=8, loc=(0, 0, 2.75), material=POLE))
    # haste horizontal no topo (segura a bandeira esticada)
    parts.append(strut_between("crossbar", (-0.47, 0, 3.0), (0.47, 0, 3.0), 0.014, POLE))
    parts.append(C.box("crossbar_joint", (0.05, 0.05, 0.05), loc=(0, 0, 3.0), material=POLE))

    # tecido ondulado (ondas congeladas da instalação)
    n_x, n_z = 12, 6
    verts, faces = [], []
    w = 0.94
    h = 0.58
    for ix in range(n_x + 1):
        u = ix / n_x
        x = -w / 2 + u * w
        wave = 0.045 * math.sin(u * math.pi * 2.2) + 0.02 * math.sin(u * math.pi * 4.5)
        for iz in range(n_z + 1):
            v = iz / n_z
            z = 3.0 - v * h
            amp = 1.0 - abs(v - 0.35) * 0.9
            y = wave * max(amp, 0.15)
            verts.append((x, y, z))
    for ix in range(n_x):
        for iz in range(n_z):
            a = ix * (n_z + 1) + iz
            b = (ix + 1) * (n_z + 1) + iz
            faces.append((a, b, b + 1, a + 1))
    mesh = bpy.data.meshes.new("flagcloth")
    mesh.from_pydata(verts, [], faces)
    for p in mesh.polygons:
        p.use_smooth = True
    cloth = bpy.data.objects.new("flagcloth", mesh)
    C._link(cloth)
    parts.append(cloth)

    # canton azul + faixas (aplicadas como "pintura" por material de faces)
    for f in mesh.polygons:
        c = f.center
        u = (c[0] + w / 2) / w
        v_top = (3.0 - c[2]) / h
        if u < 0.4 and v_top < 0.55:
            f.material_index = 2  # azul
        else:
            f.material_index = 0 if (int(v_top * 13) % 2 == 0) else 1
    mesh.materials.append(RED)
    mesh.materials.append(WHITE)
    mesh.materials.append(BLUE)

    C.parent_to(root, parts)
    C.export_glb(root, "apollo11_flag.glb")


# ================================================================ Câmera de TV
def build_tv_camera():
    C.reset_scene()
    root = C.make_root("Apollo11TVCamera")
    parts = []
    GRAY = C.mat_simple("cam_gray", (0.55, 0.55, 0.58), metallic=0.4, roughness=0.5)
    DARK = C.mat_simple("cam_dark", (0.06, 0.06, 0.06), roughness=0.7)
    SILV = C.mat_simple("cam_silver", (0.8, 0.8, 0.82), metallic=0.9, roughness=0.3)

    # tripé
    for i, ang in enumerate([math.pi / 2, math.pi / 2 + 2.1, math.pi / 2 + 4.2]):
        parts.append(strut_between(f"tripod{i}", (math.cos(ang) * 0.06, math.sin(ang) * 0.06, 1.05),
                                   (math.cos(ang) * 0.45, math.sin(ang) * 0.45, 0.02), 0.02, SILV))
    parts.append(C.cyl("mount", 0.05, 0.05, 0.35, verts=10, loc=(0, 0, 1.2), material=SILV))
    # corpo da câmera (Westinghouse)
    body = C.box("body", (0.26, 0.17, 0.22), loc=(0, 0, 1.45), material=GRAY)
    parts.append(body)
    lens = C.cyl("lens", 0.06, 0.075, 0.14, verts=12, loc=(0, 0.14, 1.45), rot=(math.pi / 2, 0, 0), material=DARK)
    parts.append(lens)
    # antena de fio
    parts.append(strut_between("antenna", (0, -0.05, 1.56), (0.0, -0.5, 2.05), 0.006, SILV))

    C.parent_to(root, parts)
    C.export_glb(root, "apollo11_camera.glb")


# ================================================================ PSEP (sismômetro EASEP)
def build_psep():
    C.reset_scene()
    root = C.make_root("Apollo11PSEP")
    parts = []
    GRAY = C.mat_simple("psep_gray", (0.62, 0.62, 0.64), metallic=0.3, roughness=0.55)
    DARK = C.mat_simple("psep_dark", (0.07, 0.07, 0.08), roughness=0.6)
    SOLAR = C.mat_simple("psep_solar", (0.03, 0.05, 0.16), metallic=0.5, roughness=0.3)
    GOLD = C.mat_simple("psep_gold", (0.8, 0.58, 0.2), metallic=0.85, roughness=0.4)

    # corpo central
    parts.append(C.cyl("body", 0.28, 0.30, 0.62, verts=10, loc=(0, 0, 0.35), material=GRAY))
    parts.append(C.cyl("top_cap", 0.30, 0.24, 0.10, verts=10, loc=(0, 0, 0.70), material=DARK))
    # 4 painéis solares inclinados
    for i, ang in enumerate([0, math.pi / 2, math.pi, 3 * math.pi / 2]):
        px, py = math.cos(ang) * 0.55, math.sin(ang) * 0.55
        pnl = C.box(f"solar{i}", (0.62, 0.42, 0.02), loc=(px, py, 0.72),
                    rot=(math.radians(12) * math.sin(ang), math.radians(12) * math.cos(ang) * -1, ang), material=SOLAR)
        parts.append(pnl)
        parts.append(strut_between(f"solar_strut{i}", (math.cos(ang) * 0.22, math.sin(ang) * 0.22, 0.62),
                                   (px * 0.75, py * 0.75, 0.70), 0.015, GRAY))
    # antena em fita (ribbon antenna) para DSN
    parts.append(strut_between("ant_mast", (0, 0, 0.75), (0, 0, 1.5), 0.012, GRAY))
    for k in range(3):
        a = k * 2.1
        parts.append(strut_between(f"ant_rib{k}", (0, 0, 1.48), (math.cos(a) * 0.35, math.sin(a) * 0.35, 1.36), 0.006, GOLD))
    C.parent_to(root, parts)
    C.export_glb(root, "apollo11_psep.glb")


# ================================================================ LRRR (retrorrefletor)
def build_lrrr():
    C.reset_scene()
    root = C.make_root("Apollo11LRRR")
    parts = []
    SILV = C.mat_simple("lrrr_silver", (0.85, 0.85, 0.87), metallic=0.9, roughness=0.35)
    DARK = C.mat_simple("lrrr_dark", (0.10, 0.10, 0.12), roughness=0.6)
    GLASS = C.mat_simple("lrrr_glass", (0.55, 0.6, 0.7), metallic=0.2, roughness=0.1)

    # painel inclinado ~15° apontando para a Terra (aprox. +Z inclinado)
    tilt = math.radians(15)
    panel = C.box("panel", (0.46, 0.46, 0.04), loc=(0, 0, 0.35), rot=(-tilt, 0, 0), material=SILV)
    parts.append(panel)
    # grade de cubos de canto (4x4 visíveis de cada lado)
    for gx in range(4):
        for gy in range(4):
            for gz in (0, 1):
                x = -0.165 + gx * 0.11
                z = 0.35 - 0.02 + gz * 0.05 - 0.025
                y = -0.165 + gy * 0.11
                cube = C.box(f"cuberet{gx}{gy}{gz}", (0.095, 0.095, 0.045),
                             loc=(x, y, z + abs(y) * tilt * 0.0 + 0.0), rot=(-tilt, 0, 0),
                             material=GLASS if gz == 1 else DARK)
                parts.append(cube)
    # pernas de nivelamento
    for i, ang in enumerate([math.pi / 4, 5 * math.pi / 4, 3 * math.pi / 2]):
        parts.append(strut_between(f"leg{i}", (math.cos(ang) * 0.18, math.sin(ang) * 0.18, 0.28),
                                   (math.cos(ang) * 0.30, math.sin(ang) * 0.30, 0.0), 0.02, SILV))

    C.parent_to(root, parts)
    C.export_glb(root, "apollo11_lrrr.glb")


if __name__ == "__main__":
    build_lm_descent()
    build_flag()
    build_tv_camera()
    build_psep()
    build_lrrr()
    C.log("MODELOS APOLLO 11 CONCLUÍDOS")

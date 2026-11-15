"""Centro de Operações (hub) — ambiente ficcional de conexão.
Módulo de comando octogonal com consoles, telas emissivas e mesa holográfica central.
Exporta: hub.glb
"""
import os
import sys
import math
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common as C  # noqa

C.reset_scene()
C.log("Construindo Centro de Operações...")

R = 6.0          # raio do módulo
H = 3.4          # altura do piso ao teto

WALL = C.mat_simple("hub_wall", (0.10, 0.12, 0.16), metallic=0.4, roughness=0.5)
PANEL_W = C.mat_simple("hub_panel", (0.06, 0.08, 0.11), metallic=0.6, roughness=0.35)
FLOOR = C.mat_simple("hub_floor", (0.085, 0.095, 0.125), metallic=0.3, roughness=0.6)
DESK = C.mat_simple("hub_desk", (0.16, 0.20, 0.26), metallic=0.5, roughness=0.4)
ACCENT = C.mat_simple("hub_accent", (0.15, 0.55, 0.75), metallic=0.3, roughness=0.3, emit=(0.2, 0.65, 0.9), emit_strength=0.5)
SCREEN_MOON = C.mat_simple("screen_moon", (0.55, 0.56, 0.6), roughness=0.2, emit=(0.75, 0.78, 0.85), emit_strength=0.4)
SCREEN_MARS = C.mat_simple("screen_mars", (0.8, 0.45, 0.25), roughness=0.2, emit=(0.95, 0.45, 0.2), emit_strength=0.4)
SCREEN_CYAN = C.mat_simple("screen_cyan", (0.2, 0.6, 0.8), roughness=0.2, emit=(0.25, 0.7, 0.95), emit_strength=0.6)
GLOW_RING = C.mat_simple("glow_ring", (0.3, 0.7, 1.0), roughness=0.2, emit=(0.3, 0.75, 1.0), emit_strength=0.9)
HOLO_MOON = C.mat_simple("holo_moon", (0.6, 0.65, 0.75), roughness=0.3, emit=(0.65, 0.7, 0.85), emit_strength=0.6)
HOLO_MARS = C.mat_simple("holo_mars", (0.85, 0.4, 0.2), roughness=0.3, emit=(0.9, 0.42, 0.18), emit_strength=0.6)

# ------------------------------------------------ texturas de vídeo das telas murais
import bpy
import numpy as np


def _moon_screen_img(size=512):
    h, w = size // 2, size
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = xs / w, ys / h
    rng = np.random.default_rng(3)
    img = np.zeros((h, w, 4), dtype=np.float32)
    img[..., 0] = 0.012
    img[..., 1] = 0.015
    img[..., 2] = 0.03
    img[..., 3] = 1.0
    # estrelas
    stars = (rng.random((h, w)) > 0.9985).astype(np.float32)
    sb = 0.5 + rng.random((h, w)) * 0.5
    for c in range(3):
        img[..., c] = np.clip(img[..., c] + stars * sb, 0, 1)
    # Lua (disco com terminador)
    mx, my, mr = 0.42, 0.52, 0.30
    d = np.sqrt(((u - mx) * (w / h)) ** 2 + (v - my) ** 2)
    in_moon = d < mr
    sh = np.clip(1.0 - (u - (mx - mr * 0.4)) / (mr * 2.1), 0, 1)
    crater_n = C.value_noise_2d(seed=5, cells=24, octaves=3, extent=10)(u * 10, v * 10)
    tone = (0.52 + 0.25 * sh + (crater_n - 0.5) * 0.22) * in_moon
    for c, k in ((0, 1.0), (1, 0.99), (2, 0.95)):
        img[..., c] = np.clip(np.where(in_moon, tone * k, img[..., c]), 0, 1)
    # Terra pequena azul
    ex, ey, er = 0.78, 0.75, 0.075
    de = np.sqrt(((u - ex) * (w / h)) ** 2 + (v - ey) ** 2)
    in_e = de < er
    for c, k in ((0, 0.25), (1, 0.45), (2, 0.85)):
        img[..., c] = np.clip(np.where(in_e, k * (0.75 + 0.25 * (1 - de / er)), img[..., c]), 0, 1)
    return img


def _mars_screen_img(size=512):
    h, w = size // 2, size
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = ys / h, xs / w
    img = np.zeros((h, w, 4), dtype=np.float32)
    grad = np.clip(0.10 + v * 0.18, 0, 1)
    img[..., 0] = grad * 1.6
    img[..., 1] = grad * 0.75
    img[..., 2] = grad * 0.42
    # Marte (disco)
    mx, my, mr = 0.5, 0.42, 0.26
    d = np.sqrt(((u - mx)) ** 2 + (v - my) ** 2)
    in_m = d < mr
    sh = np.clip(1.0 - (u - (mx - mr * 0.35)) / (mr * 1.9), 0, 1)
    tone = (0.55 + 0.35 * sh) * in_m
    for c, k in ((0, 1.0), (1, 0.52), (2, 0.28)):
        img[..., c] = np.clip(np.where(in_m, tone * k, img[..., c]), 0, 1)
    # horizonte escuro embaixo
    img[..., :3] = img[..., :3] * np.clip(1.2 - v * 1.15, 0.15, 1)[..., None]
    return img


img_moon = bpy.data.images.new("screen_moon_img", width=512, height=256, alpha=True)
img_moon.pixels.foreach_set(_moon_screen_img(512)[::-1].ravel())
img_mars = bpy.data.images.new("screen_mars_img", width=512, height=256, alpha=True)
img_mars.pixels.foreach_set(_mars_screen_img(512)[::-1].ravel())
SCREEN_MOON = C.mat_emissive_tex("screen_moon_tex", img_moon, strength=1.15)
SCREEN_MARS = C.mat_emissive_tex("screen_mars_tex", img_mars, strength=1.15)

import bpy
root = C.make_root("Hub")
parts = []

# ---------------- piso octogonal
n = 8
verts, faces = [], []
lo, hi = [], []
for i in range(n):
    a = 2 * math.pi * i / n + math.pi / n
    lo.append((R * math.cos(a), R * math.sin(a), 0))
    hi.append((R * math.cos(a), R * math.sin(a), H))
verts = lo + hi
for i in range(n):
    j = (i + 1) % n
    faces.append((i, j, n + j, n + i))
faces.append(tuple(range(n - 1, -1, -1)))
faces.append(tuple(range(n, 2 * n)))
mesh = bpy.data.meshes.new("hub_shell")
mesh.from_pydata(verts, [], faces)
shell = bpy.data.objects.new("hub_shell", mesh)
shell.data.materials.append(WALL)
C._link(shell)
parts.append(shell)

# anel de piso (piso separado para textura)
floor = C.cyl("hub_floor", R * 0.98, R * 0.98, 0.1, verts=n, loc=(0, 0, -0.05), material=FLOOR)
parts.append(floor)
# anel luminoso embutido no piso
parts.append(C.torus("floor_ring", R * 0.72, 0.05, loc=(0, 0, 0.012), material=ACCENT))

# pilares de suporte
for i in range(n):
    a = 2 * math.pi * i / n + math.pi / n
    px, py = math.cos(a) * (R - 0.35), math.sin(a) * (R - 0.35)
    parts.append(C.box(f"pillar{i}", (0.35, 0.35, H - 0.5), loc=(px, py, H / 2 - 0.1), rot=(0, 0, a), material=PANEL_W))
    parts.append(C.box(f"pillar_glow{i}", (0.08, 0.08, H - 0.7), loc=(px * 0.93, py * 0.93, H / 2 - 0.1), rot=(0, 0, a), material=ACCENT))

# faixa de teto
parts.append(C.cyl("ceiling_ring", R * 0.6, R * 0.6, 0.12, verts=32, loc=(0, 0, H - 0.12), material=PANEL_W))
parts.append(C.torus("ceiling_glow", R * 0.42, 0.10, loc=(0, 0, H - 0.22), material=ACCENT))

# ---------------- telas murais (Lua à esquerda, Marte à direita)
# Lua: parede a ~135°; Marte: ~45°
for (ang, mat, w_scr) in [(2.36, SCREEN_MOON, 2.6), (0.78, SCREEN_MARS, 2.6)]:
    cx, cy = math.cos(ang) * (R - 0.38), math.sin(ang) * (R - 0.38)
    frame = C.box("screenframe", (0.08, w_scr, 1.5), loc=(cx, cy, 1.85), rot=(0, 0, ang + math.pi), material=PANEL_W)
    parts.append(frame)
    scr = C.box("screensurf", (0.05, w_scr - 0.14, 1.34), loc=(math.cos(ang) * (R - 0.46), math.sin(ang) * (R - 0.46), 1.85), rot=(0, 0, ang + math.pi), material=mat)
    parts.append(scr)

# ---------------- mesa holográfica central
parts.append(C.cyl("holo_pedestal", 1.05, 0.75, 0.75, verts=24, loc=(0, 0, 0.375), material=DESK))
parts.append(C.cyl("holo_top", 1.1, 1.1, 0.06, verts=24, loc=(0, 0, 0.78), material=PANEL_W))
parts.append(C.cyl("holo_glow", 0.9, 0.9, 0.02, verts=24, loc=(0, 0, 0.815), material=ACCENT))
# hologramas: esferas Lua e Marte flutuando
moon_h = C.icosphere("holo_moon", 0.28, loc=(-0.55, 0, 1.65), subdiv=2, material=HOLO_MOON)
parts.append(moon_h)
mars_h = C.icosphere("holo_mars", 0.24, loc=(0.55, 0, 1.55), subdiv=2, material=HOLO_MARS)
parts.append(mars_h)
# anel holográfico
parts.append(C.cyl("holo_arena", 0.85, 0.85, 0.01, verts=24, loc=(0, 0, 1.2), material=GLOW_RING))

# ---------------- consoles periféricos (6)
for i in range(6):
    a = 2 * math.pi * i / 6 + math.pi / 2
    r_c = R - 1.35
    cx, cy = math.cos(a) * r_c, math.sin(a) * r_c
    desk = C.box(f"desk{i}", (1.7, 0.72, 0.06), loc=(cx, cy, 0.95), rot=(0, 0, a + math.pi / 2), material=DESK)
    parts.append(desk)
    for sx in (-0.6, 0.0, 0.6):
        lx = cx + math.cos(a + math.pi / 2) * sx
        ly = cy + math.sin(a + math.pi / 2) * sx
        parts.append(C.cyl(f"deskleg{i}{sx}", 0.05, 0.05, 0.93, verts=8, loc=(lx, ly, 0.47), material=PANEL_W))
    # telas inclinadas sobre a mesa
    scrx = cx - math.cos(a) * 0.28
    scry = cy - math.sin(a) * 0.28
    parts.append(C.box(f"consolescr{i}", (1.5, 0.05, 0.55), loc=(scrx, scry, 1.28), rot=(0.4 * math.cos(a), -0.4 * math.sin(a), a + math.pi / 2), material=SCREEN_CYAN if i % 2 else ACCENT))

# dois consoles de expedição destacados (interfaces de seleção no Godot)
for (tag, ang, mat) in [("moon", 2.36, SCREEN_MOON), ("mars", 0.78, SCREEN_MARS)]:
    r_c = R - 2.4
    cx, cy = math.cos(ang) * r_c, math.sin(ang) * r_c
    ped = C.box(f"exp_{tag}_ped", (0.9, 0.55, 1.0), loc=(cx, cy, 0.5), rot=(0, 0, ang + math.pi / 2), material=PANEL_W)
    parts.append(ped)
    top = C.box(f"exp_{tag}_top", (1.0, 0.62, 0.08), loc=(cx, cy, 1.04), rot=(0, 0, ang + math.pi / 2), material=DESK)
    parts.append(top)
    scr = C.box(f"exp_{tag}_scr", (0.8, 0.04, 0.5), loc=(cx - math.cos(ang) * 0.2, cy - math.sin(ang) * 0.2, 1.45), rot=(0.45 * math.cos(ang), -0.45 * math.sin(ang), ang + math.pi / 2), material=mat)
    parts.append(scr)
    parts.append(C.box(f"exp_{tag}_glow", (0.55, 0.35, 0.01), loc=(cx, cy, 1.085), rot=(0, 0, ang + math.pi / 2), material=GLOW_RING))

# ---------------- porta de serviço ao fundo
a_door = math.pi
dx, dy = math.cos(a_door) * (R - 0.2), math.sin(a_door) * (R - 0.2)
parts.append(C.box("doorframe", (0.25, 1.7, 2.6), loc=(dx, dy, 1.3), rot=(0, 0, a_door + math.pi / 2), material=PANEL_W))
parts.append(C.box("door_glow", (0.1, 1.5, 2.3), loc=(math.cos(a_door) * (R - 0.1), math.sin(a_door) * (R - 0.1), 1.15), rot=(0, 0, a_door + math.pi / 2), material=ACCENT))

C.parent_to(root, parts)
C.export_glb(root, "hub.glb")
C.log("HUB CONCLUÍDO")

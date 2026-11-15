"""Gera o terreno lunar do local Apollo 11 (Mare Tranquillitatis) e exporta GLB.
Executar: blender --background --python moon_terrain.py
"""
import os
import sys
import math
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common as C  # noqa

C.reset_scene()
C.log("Gerando terreno lunar...")

SIZE = 300.0      # metros
RES = 220         # subdivisões
SEED = int(os.environ.get("ECOS_SEED", "11"))
SUF = os.environ.get("ECOS_SUF", "")                # sufixo de saída p/ variantes
STYLE_B = os.environ.get("ECOS_STYLE", "a") == "b"  # "b": terras altas, relevo mais acidentado
AMP = 1.35 if STYLE_B else 1.0

noise_big = C.value_noise_2d(seed=SEED, cells=8, octaves=4, persistence=0.45, extent=200)
noise_mid = C.value_noise_2d(seed=SEED + 1, cells=14, octaves=4, extent=200)
noise_fine = C.value_noise_2d(seed=SEED + 2, cells=40, octaves=5, extent=200)

craters = C.Craters()
# crateras do terreno: (x, y, raio)
craters.add(42.0, 30.0, 22.0)        # cratera grande a leste
craters.add(38.0, 52.0, 7.0)
craters.add(60.0, 18.0, 4.5)
craters.add(-30.0, 45.0, 12.0)
craters.add(-52.0, 22.0, 5.0)
craters.add(-18.0, -40.0, 9.0)
craters.add(25.0, -55.0, 16.0)
craters.add(48.0, -35.0, 5.5)
craters.add(-45.0, -25.0, 3.5)
craters.add(12.0, 62.0, 6.0)
craters.add(-62.0, -8.0, 8.0)
craters.add(70.0, 60.0, 13.0)
craters.add(-70.0, 65.0, 10.0)
craters.add(8.0, -14.0, 2.2)         # pequena cratera perto da zona de pouso
craters.add(-12.0, 16.0, 1.8)

flat_bowl = 26.0  # suaviza terreno sob a zona de pouso (0,0)
flat_r = 26.0


def height(X, Y):
    d0 = np.sqrt(X * X + Y * Y)
    flat = np.clip(1.0 - d0 / flat_r, 0.0, 1.0)
    h = (
        noise_big(X, Y) * 3.2 * AMP
        + noise_mid(X, Y) * 0.8 * AMP
        + noise_fine(X, Y) * 0.18 * AMP
        + craters.height_delta(X, Y)
    )
    # montanhas distantes no horizonte (margens do mapa)
    edge = np.clip((d0 - 95.0) / 60.0, 0.0, 1.0)
    h = h + edge * edge * (18.0 + noise_big(X + 500, Y) * 14.0)
    # plataforma suave no local de pouso
    h = h * (1.0 - 0.85 * flat * flat)
    return h


# ------------------------------------------------ textura do regolito
tex_size = 1024
half = SIZE / 2
xs = np.linspace(-half, half, tex_size, dtype=np.float32)
TX, TY = np.meshgrid(xs, xs)
TZ = np.asarray(height(TX, TY), dtype=np.float32)
dzdx, dzdy = np.gradient(TZ, half * 2 / tex_size)
slope = np.sqrt(dzdx * dzdx + dzdy * dzdy)

rng = np.random.default_rng(4)
speckle = rng.normal(0, 0.040, (tex_size, tex_size)).astype(np.float32)
grain = np.asarray(C.value_noise_2d(seed=77, cells=90, octaves=4, extent=200)(TX, TY), dtype=np.float32)
patch = np.asarray(C.value_noise_2d(seed=71, cells=10, octaves=3, extent=200)(TX, TY), dtype=np.float32)

zn = (TZ - TZ.min()) / (TZ.max() - TZ.min())
base = 0.20
light = 0.20 + zn * 0.11 + grain * 0.05 + patch * 0.06 - slope * 0.30 + speckle * 0.6
tone = np.clip(base + light * 0.62, 0.08, 0.42)
warm = 1.0 + grain * 0.05
col = np.stack([tone * warm, tone * warm * 0.985, tone * warm * 0.95, np.ones_like(tone)], axis=-1)

img = C.make_texture_image("moon_regolith", tex_size, lambda px, py: col)
mat_terrain = C.mat_textured("mat_regolith", img, roughness=1.0)

C.log("Construindo malha do terreno...")
terrain = C.make_terrain("MoonTerrain", SIZE, RES, height, texture_image=img)
terrain.data.materials.append(mat_terrain)
C.compute_normals(terrain)

root_t = C.make_root("MoonTerrainRoot")
terrain.parent = root_t
C.export_glb(root_t, f"moon{SUF}_terrain.glb")

# ------------------------------------------------ rochas lunares
C.log("Gerando rochas...")
rng_r = np.random.default_rng(SEED + 9)
rock_mat = C.mat_simple("mat_lunar_rock", (0.20, 0.195, 0.185), metallic=0.0, roughness=1.0)
n_rocks = 340 if STYLE_B else 260
rocks = []
for i in range(n_rocks):
    a = rng_r.random() * 2 * math.pi
    rr = 8.0 + rng_r.random() ** 0.7 * 132.0
    x, y = math.cos(a) * rr, math.sin(a) * rr
    s = 0.12 + rng_r.random() ** 2.2 * 1.5
    r = C.icosphere(f"rock{i}", s, loc=(x, y, 0), subdiv=2 if s > 0.7 else 1, distort=0.26, seed=i + 1, material=rock_mat)
    r.rotation_euler = (rng_r.random() * 0.5, rng_r.random() * 0.5, rng_r.random() * 2 * math.pi)
    # assenta no terreno
    z = float(height(np.array([[x]], dtype=np.float32), np.array([[y]], dtype=np.float32))[0][0])
    r.location.z = z - s * 0.35
    rocks.append(r)

# campo de rochas extra perto da cratera grande (42,30)
for i in range(60):
    x = 42.0 + rng_r.normal(0, 14.0)
    y = 30.0 + rng_r.normal(0, 14.0)
    s = 0.15 + rng_r.random() ** 2.0 * 1.1
    r = C.icosphere(f"rockc{i}", s, loc=(x, y, 0), subdiv=2 if s > 0.7 else 1, distort=0.28, seed=100 + i, material=rock_mat)
    r.rotation_euler = (rng_r.random() * 0.5, rng_r.random() * 0.5, rng_r.random() * 2 * math.pi)
    z = float(height(np.array([[x]], dtype=np.float32), np.array([[y]], dtype=np.float32))[0][0])
    r.location.z = z - s * 0.35
    rocks.append(r)

joined = C.join_objects(rocks, "MoonRocks")
C.shade_smooth_obj(joined)
root_r = C.make_root("MoonRocksRoot")
joined.parent = root_r
C.export_glb(root_r, f"moon{SUF}_rocks.glb")

C.log("TERRENO LUNAR CONCLUÍDO")

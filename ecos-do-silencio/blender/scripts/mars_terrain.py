"""Gera o terreno marciano (Ares Vallis — local Pathfinder/Sojourner) e exporta GLB."""
import os
import sys
import math
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common as C  # noqa

C.reset_scene()
C.log("Gerando terreno marciano...")

SIZE = 300.0
RES = 220
SEED = int(os.environ.get("ECOS_SEED", "42"))
SUF = os.environ.get("ECOS_SUF", "")                # sufixo de saída p/ variantes
STYLE = os.environ.get("ECOS_STYLE", "a")           # "b": planície lisa (Utopia) | "c": dunas

noise_big = C.value_noise_2d(seed=SEED, cells=7, octaves=4, persistence=0.5, extent=200)
noise_mid = C.value_noise_2d(seed=SEED + 1, cells=16, octaves=4, extent=200)
noise_fine = C.value_noise_2d(seed=SEED + 2, cells=48, octaves=5, extent=200)
noise_dune = C.value_noise_2d(seed=SEED + 3, cells=4, octaves=2, extent=200)

craters = C.Craters()
craters.add(35.0, -48.0, 18.0)
craters.add(-42.0, 38.0, 10.0)
craters.add(55.0, 42.0, 6.0)
craters.add(-20.0, -20.0, 4.0)
craters.add(70.0, -20.0, 8.0)
craters.add(-60.0, -45.0, 12.0)
craters.add(15.0, 55.0, 5.0)

flat_r = 25.0


def height(X, Y):
    d0 = np.sqrt(X * X + Y * Y)
    flat = np.clip(1.0 - d0 / flat_r, 0.0, 1.0)
    dune_amp = 1.8 if STYLE == "c" else (0.45 if STYLE == "b" else 1.0)
    big_amp = 0.55 if STYLE == "b" else 1.0
    dunes = (0.22 * dune_amp) * np.sin(X * 0.18 + noise_dune(X, Y) * 5.0) * np.cos(Y * 0.13)
    h = (
        noise_big(X, Y) * 4.0 * big_amp
        + noise_mid(X, Y) * (1.5 if STYLE == "c" else 1.1)
        + noise_fine(X, Y) * 0.22
        + dunes
        + craters.height_delta(X, Y)
    )
    edge = np.clip((d0 - 90.0) / 70.0, 0.0, 1.0)
    h = h + edge * edge * (16.0 + noise_big(X - 300, Y + 300) * 18.0)
    h = h * (1.0 - 0.8 * flat * flat)
    return h


# ------------------------------------------------ textura do solo marciano
tex_size = 1024
half = SIZE / 2
xs = np.linspace(-half, half, tex_size, dtype=np.float32)
TX, TY = np.meshgrid(xs, xs)
TZ = np.asarray(height(TX, TY), dtype=np.float32)
dzdx, dzdy = np.gradient(TZ, half * 2 / tex_size)
slope = np.sqrt(dzdx * dzdx + dzdy * dzdy)

rng = np.random.default_rng(7)
speckle = rng.normal(0, 0.040, (tex_size, tex_size)).astype(np.float32)
grain = np.asarray(C.value_noise_2d(seed=31, cells=80, octaves=4, extent=200)(TX, TY), dtype=np.float32)
patch = np.asarray(C.value_noise_2d(seed=33, cells=9, octaves=2, extent=200)(TX, TY), dtype=np.float32)

zn = (TZ - TZ.min()) / (TZ.max() - TZ.min())
v = (0.30 if STYLE == "c" else 0.28) + zn * 0.09 + grain * 0.07 + patch * 0.08 - slope * 0.25 + speckle * 0.6
r_ch = np.clip(v * 1.55, 0.18, 0.72)
g_ch = np.clip(v * 0.80 + patch * 0.03, 0.10, 0.42)
b_ch = np.clip(v * 0.52, 0.06, 0.30)
col = np.stack([r_ch, g_ch, b_ch, np.ones_like(r_ch)], axis=-1)

img = C.make_texture_image("mars_regolith", tex_size, lambda px, py: col)
mat_terrain = C.mat_textured("mat_mars_soil", img, roughness=1.0)

C.log("Construindo malha do terreno...")
terrain = C.make_terrain("MarsTerrain", SIZE, RES, height, texture_image=img)
terrain.data.materials.append(mat_terrain)
C.compute_normals(terrain)

root_t = C.make_root("MarsTerrainRoot")
terrain.parent = root_t
C.export_glb(root_t, f"mars{SUF}_terrain.glb")

# ------------------------------------------------ rochas marcianas
C.log("Gerando rochas marcianas...")
rng_r = np.random.default_rng(SEED + 9)
rock_mat = C.mat_simple("mat_mars_rock", (0.35, 0.19, 0.12), metallic=0.0, roughness=1.0)
rock_mat2 = C.mat_simple("mat_mars_rock2", (0.30, 0.24, 0.18), metallic=0.0, roughness=1.0)
rocks = []
for i in range(240):
    a = rng_r.random() * 2 * math.pi
    rr = 9.0 + rng_r.random() ** 0.7 * 125.0
    x, y = math.cos(a) * rr, math.sin(a) * rr
    s = 0.12 + rng_r.random() ** 2.2 * 1.4
    m = rock_mat if rng_r.random() < 0.7 else rock_mat2
    r = C.icosphere(f"rock{i}", s, loc=(x, y, 0), subdiv=2 if s > 0.7 else 1, distort=0.26, seed=i + 1, material=m)
    r.rotation_euler = (rng_r.random() * 0.5, rng_r.random() * 0.5, rng_r.random() * 2 * math.pi)
    z = float(height(np.array([[x]], dtype=np.float32), np.array([[y]], dtype=np.float32))[0][0])
    r.location.z = z - s * 0.35
    rocks.append(r)

# rochas notáveis perto do pouso (inspiradas em Barnacle Bill / Yogi — formas genéricas)
big = C.icosphere("bigrock1", 1.9, loc=(6.5, 4.2, 0), subdiv=2, distort=0.25, seed=55, material=rock_mat2)
big.rotation_euler = (0.1, 0.2, 0.7)
z = float(height(np.array([[6.5]], dtype=np.float32), np.array([[4.2]], dtype=np.float32))[0][0])
big.location.z = z - 0.5
rocks.append(big)
big2 = C.icosphere("bigrock2", 2.6, loc=(-8.0, 6.5, 0), subdiv=2, distort=0.22, seed=56, material=rock_mat)
big2.rotation_euler = (0.05, 0.1, 2.0)
z = float(height(np.array([[-8.0]], dtype=np.float32), np.array([[6.5]], dtype=np.float32))[0][0])
big2.location.z = z - 0.7
rocks.append(big2)

joined = C.join_objects(rocks, "MarsRocks")
C.shade_smooth_obj(joined)
root_r = C.make_root("MarsRocksRoot")
joined.parent = root_r
C.export_glb(root_r, f"mars{SUF}_rocks.glb")

C.log("TERRENO MARCIANO CONCLUÍDO")

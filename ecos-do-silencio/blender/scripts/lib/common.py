"""Biblioteca comum para geração procedural dos ambientes e modelos (Blender headless).

Convenções:
- 1 unidade Blender = 1 metro. Eixo Z para cima (glTF converte para Y-up na exportação).
- Todos os modelos são criados dentro de um Empty raiz e exportados como .glb.
- RNG sempre com seed fixa para resultados reproduzíveis.
"""
import bpy
import math
import random
import os
import numpy as np
from mathutils import Vector, Euler, Matrix

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MODELS_DIR = os.path.join(PROJECT_ROOT, "godot", "assets", "models")

# ---------------------------------------------------------------- cena
def reset_scene():
    """Remove todos os objetos, malhas, materiais e imagens da cena."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for attr in ("meshes", "materials", "images", "curves", "lights", "cameras"):
        coll = getattr(bpy.data, attr)
        for item in list(coll):
            try:
                coll.remove(item)
            except Exception:
                pass


def clean_name(obj, name):
    obj.name = name
    if obj.data is not None:
        obj.data.name = name


# ---------------------------------------------------------------- materiais
def mat_simple(name, color, metallic=0.0, roughness=0.85, emit=None, emit_strength=1.0):
    """Material PBR simples; `color` em RGB 0-1 (ou RGBA)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit is not None:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    return m


def make_texture_image(name, size, rgba_fn, save_png=True):
    """Cria imagem via numpy; rgba_fn(xs, ys) -> array HxWx4 float 0-1.
    xs/ys em coordenadas de pixel (float)."""
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
    arr = np.clip(rgba_fn(xs, ys), 0.0, 1.0).astype(np.float32)
    img = bpy.data.images.new(name, width=size, height=size, alpha=True)
    # origem da imagem Blender é o canto inferior esquerdo
    img.pixels.foreach_set(arr[::-1].ravel())
    if save_png:
        out = os.path.join(MODELS_DIR, "..", "textures", name + ".png")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.filepath_raw = out
        img.file_format = "PNG"
        img.save()
    return img


def mat_textured(name, image, roughness=1.0, metallic=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    tex = m.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.extension = "EXTEND"
    m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return m


def torus(name, R, tube, loc=(0, 0, 0), rot=(0, 0, 0), material=None, seg_major=40, seg_minor=10):
    """Torus no plano XY."""
    verts, faces = [], []
    for i in range(seg_major):
        a = 2 * math.pi * i / seg_major
        cx, cy = R * math.cos(a), R * math.sin(a)
        for j in range(seg_minor):
            b = 2 * math.pi * j / seg_minor
            r_off = tube * math.cos(b)
            z_off = tube * math.sin(b)
            verts.append((cx + r_off * math.cos(a), cy + r_off * math.sin(a), z_off))
    for i in range(seg_major):
        for j in range(seg_minor):
            a0 = i * seg_minor + j
            a1 = i * seg_minor + (j + 1) % seg_minor
            b0 = ((i + 1) % seg_major) * seg_minor + j
            b1 = ((i + 1) % seg_major) * seg_minor + (j + 1) % seg_minor
            faces.append((a0, a1, b1, b0))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if material:
        obj.data.materials.append(material)
    _link(obj)
    return obj


def mat_emissive_tex(name, image, strength=1.0):
    """Material com emissão por textura (telas de vídeo)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    tex = m.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.extension = "EXTEND"
    m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = strength
    bsdf.inputs["Base Color"].default_value = (0.02, 0.02, 0.03, 1.0)
    return m


# ---------------------------------------------------------------- ruído
def value_noise_2d(seed=0, cells=16, octaves=4, persistence=0.5, lacunarity=2.0, extent=100.0):
    """Retorna f(xs, ys) -> float 0..1, suave e determinística.
    Domínio: [-extent, extent] em ambas as dimensões; fora do domínio é fixado na borda."""
    rng = np.random.default_rng(seed)
    octaves_data = []
    amp = 1.0
    norm = 0.0
    for k in range(octaves):
        res = max(2, int(cells * (lacunarity ** k)))
        g = rng.random((res + 1, res + 1)).astype(np.float32)
        octaves_data.append((g, amp))
        norm += amp
        amp *= persistence

    def sample(xs, ys):
        total = np.zeros_like(np.asarray(xs, dtype=np.float32), dtype=np.float32)
        for (g, a) in octaves_data:
            res = g.shape[0] - 1
            u = (np.asarray(xs, dtype=np.float32) + extent) / (2.0 * extent) * res
            v = (np.asarray(ys, dtype=np.float32) + extent) / (2.0 * extent) * res
            xi = np.clip(np.floor(u).astype(np.int32), 0, res - 1)
            yi = np.clip(np.floor(v).astype(np.int32), 0, res - 1)
            fx = np.clip(u - xi, 0.0, 1.0)
            fy = np.clip(v - yi, 0.0, 1.0)
            fx = fx * fx * (3 - 2 * fx)
            fy = fy * fy * (3 - 2 * fy)
            a00 = g[yi, xi]
            a10 = g[yi, xi + 1]
            a01 = g[yi + 1, xi]
            a11 = g[yi + 1, xi + 1]
            total = total + a * ((a00 * (1 - fx) + a10 * fx) * (1 - fy) + (a01 * (1 - fx) + a11 * fx) * fy)
        return total / norm

    return sample


# ---------------------------------------------------------------- terreno
def make_terrain(name, size, res, height_fn, texture_image=None, uv_span=1.0):
    """Cria terreno heightfield quadrado centrado na origem.
    height_fn(x, y) -> altura z (aceita arrays numpy)."""
    n = res + 1
    xs = np.linspace(-size / 2, size / 2, n, dtype=np.float32)
    ys = np.linspace(-size / 2, size / 2, n, dtype=np.float32)
    X, Y = np.meshgrid(xs, ys)
    Z = np.asarray(height_fn(X, Y), dtype=np.float32)

    verts = np.stack([X.ravel(), Y.ravel(), Z.ravel()], axis=1)
    faces = []
    for j in range(res):
        for i in range(res):
            a = j * n + i
            faces.append((a, a + 1, a + n + 1, a + n))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts.tolist(), [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)

    # normais suaves
    me = obj.data
    for p in me.polygons:
        p.use_smooth = True

    # UV simples
    if texture_image is not None:
        uv = mesh.uv_layers.new(name="UVMap")
        u = np.linspace(0, uv_span, n, dtype=np.float32)
        uu, vv = np.meshgrid(u, u)
        flat_u = np.tile(uu.ravel(), res)
        flat_v = np.repeat(vv.ravel(), res)
        uv.data.foreach_set("uv", np.stack([flat_u, flat_v], axis=1).ravel())

    return obj


def compute_normals(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.shade_smooth()


def shade_smooth_obj(obj):
    """Sombreamento suave para um objeto já linkado (rochas, etc.)."""
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.shade_smooth()


def orient_z(obj, direction):
    """Aponta o +Z local do objeto para `direction` (Vector/tupla)."""
    d = Vector(direction).normalized()
    obj.rotation_euler = Vector((0, 0, 1)).rotation_difference(d).to_euler()
    return obj


def strut_between(name, p1, p2, r, material, verts=10):
    """Cilindro (haste) entre dois pontos quaisquer."""
    p1, p2 = Vector(p1), Vector(p2)
    d = p2 - p1
    o = cyl(name, r, r, d.length, verts=verts, loc=tuple((p1 + p2) / 2), material=material)
    orient_z(o, d)
    return o


# ---------------------------------------------------------------- crateras
class Craters:
    """Conjunto de crateras analíticas: bowl + borda elevada."""

    def __init__(self):
        self.list = []

    def add(self, x, y, r, depth=None, rim=0.18):
        if depth is None:
            depth = r * 0.22
        self.list.append((x, y, r, depth, rim))

    def height_delta(self, X, Y):
        delta = np.zeros_like(X, dtype=np.float32)
        for (cx, cy, r, depth, rim) in self.list:
            d = np.sqrt((X - cx) ** 2 + (Y - cy) ** 2)
            u = d / r
            bowl = -depth * np.clip(1.0 - u * u, 0.0, 1.0) ** 1.6
            rim_h = depth * rim * np.exp(-((u - 1.0) ** 2) / 0.045)
            rim_h = rim_h * np.clip(u, 0, 1.15) / 1.15
            delta += bowl + rim_h
        return delta


# ---------------------------------------------------------------- primitivas
def _link(obj):
    bpy.context.collection.objects.link(obj)
    return obj


def box(name, size, loc=(0, 0, 0), rot=(0, 0, 0), material=None, parent=None):
    w, d, h = size
    mesh = bpy.data.meshes.new(name)
    v = [(x, y, z) for x in (-w / 2, w / 2) for y in (-d / 2, d / 2) for z in (-h / 2, h / 2)]
    idx = lambda x, y, z: x * 4 + y * 2 + z
    quads = [
        (0, 1, 3, 2), (4, 6, 7, 5),          # baixo / cima (z- / z+)
        (0, 4, 5, 1), (2, 3, 7, 6),          # y- / y+
        (0, 2, 6, 4), (1, 5, 7, 3),          # x- / x+
    ]
    mesh.from_pydata(v, [], quads)
    # UVs por face — ordem real das faces: [x-, x+, y-, y+, z-, z+]
    uv = mesh.uv_layers.new(name="UVMap")
    axes = [(1, 2), (1, 2), (0, 2), (0, 2), (0, 1), (0, 1)]
    halfs = [(d / 2, h / 2), (d / 2, h / 2), (w / 2, h / 2), (w / 2, h / 2), (w / 2, d / 2), (w / 2, d / 2)]
    for fi, poly in enumerate(mesh.polygons):
        au, av = axes[fi]
        hu, hv = halfs[fi]
        for li, vi in enumerate(poly.vertices):
            co = v[vi]
            u = (co[au] + hu) / (2 * hu)
            vt = (co[av] + hv) / (2 * hv)
            uv.data[fi * 4 + li].uv = (u, vt)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if material:
        obj.data.materials.append(material)
    _link(obj)
    if parent:
        obj.parent = parent
        obj.matrix_parent_inverse = parent.matrix_world.inverted()
    return obj


def cyl(name, r1, r2, h, verts=24, loc=(0, 0, 0), rot=(0, 0, 0), material=None, parent=None, capped=True):
    """Cone/tronco cilíndrico ao longo de +Z (r1 embaixo, r2 em cima)."""
    mesh = bpy.data.meshes.new(name)
    ring_lo, ring_hi, faces = [], [], []
    for i in range(verts):
        a = 2 * math.pi * i / verts
        ring_lo.append((r1 * math.cos(a), r1 * math.sin(a), -h / 2))
        ring_hi.append((r2 * math.cos(a), r2 * math.sin(a), h / 2))
    vv = ring_lo + ring_hi
    for i in range(verts):
        j = (i + 1) % verts
        faces.append((i, j, verts + j, verts + i))
    if capped:
        faces.append(tuple(range(verts - 1, -1, -1)))
        faces.append(tuple(range(verts, 2 * verts)))
    mesh.from_pydata(vv, [], faces)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if material:
        obj.data.materials.append(material)
    _link(obj)
    if parent:
        obj.parent = parent
        obj.matrix_parent_inverse = parent.matrix_world.inverted()
    return obj


def icosphere(name, r, loc=(0, 0, 0), subdiv=2, material=None, parent=None, distort=0.0, seed=1):
    mesh = bpy.data.meshes.new(name)
    bm = bpy.data.meshes.get(name)  # noqa
    bmesh_data = __import__("bmesh").new()
    __import__("bmesh").ops.create_icosphere(bmesh_data, subdivisions=subdiv, radius=r)
    bmesh_data.to_mesh(mesh)
    bmesh_data.free()
    if distort > 0:
        rng = np.random.default_rng(seed)
        base = np.array([v.co[:] for v in mesh.vertices], dtype=np.float32)
        n = np.linalg.norm(base, axis=1, keepdims=True)
        dirs = base / n
        wobble = rng.normal(0.0, distort, (len(base), 1)).astype(np.float32)
        scales = 1.0 + wobble
        scaled = dirs * (n * scales)
        for k, v in enumerate(mesh.vertices):
            v.co = scaled[k]
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    if material:
        obj.data.materials.append(material)
    _link(obj)
    if parent:
        obj.parent = parent
        obj.matrix_parent_inverse = parent.matrix_world.inverted()
    return obj


def join_objects(objs, name):
    """Junta objetos em uma única malha (mantém materiais)."""
    if not objs:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    result = bpy.context.view_layer.objects.active
    result.name = name
    return result


def parent_to(root, objs):
    """Parenta preservando a posição mundial (root em origem/identidade => local == world)."""
    bpy.context.view_layer.update()
    for o in objs:
        mw = o.matrix_world.copy()
        o.parent = root
        o.matrix_parent_inverse = Matrix.Identity(4)
        o.matrix_basis = mw
    bpy.context.view_layer.update()


def make_root(name, loc=(0, 0, 0)):
    root = bpy.data.objects.new(name, None)
    root.empty_display_size = 0.5
    root.location = loc
    _link(root)
    return root


# ---------------------------------------------------------------- exportação
def export_glb(root, filename):
    """Exporta `root` (e filhos) como GLB em godot/assets/models/."""
    os.makedirs(MODELS_DIR, exist_ok=True)
    filepath = os.path.join(MODELS_DIR, filename)
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for o in bpy.data.objects:
        o.select_set(o == root or _is_descendant(o, root))
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
    )
    size = os.path.getsize(filepath)
    print(f"EXPORT_OK {filename} ({size / 1024:.0f} KB)")
    return filepath


def _is_descendant(o, root):
    p = o.parent
    while p:
        if p == root:
            return True
        p = p.parent
    return False


def log(msg):
    print("ECOS:", msg)

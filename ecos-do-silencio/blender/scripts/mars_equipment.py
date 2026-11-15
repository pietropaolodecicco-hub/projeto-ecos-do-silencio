"""Equipamentos marcianos das expansões:
- Viking lander (1976) — reutilizado para os locais Viking 1 e Viking 2.
- Rover MER (2004) — modelo base de Spirit e Opportunity.
- Phoenix (2008) — com braço robótico e pá, escavando.
- InSight (2018) — com SEIS (domo sismômetro) e HP3 no solo.
- Ingenuity (2021–2024) — hélice estacionária com lâmina danificada no pouso final (18/01/2024).
Exporta: viking_lander.glb, mer_rover.glb, phoenix.glb, insight.glb, ingenuity.glb
"""
import os
import sys
import math

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common as C  # noqa


# ================================================================ Viking lander
def build_viking():
    C.reset_scene()
    WHITE = C.mat_simple("vk_white", (0.86, 0.86, 0.88), metallic=0.3, roughness=0.55)
    GOLD = C.mat_simple("vk_gold", (0.78, 0.6, 0.22), metallic=0.8, roughness=0.45)
    DARK = C.mat_simple("vk_dark", (0.07, 0.07, 0.08), roughness=0.6)
    SILV = C.mat_simple("vk_silver", (0.78, 0.78, 0.82), metallic=0.9, roughness=0.35)
    GRAY = C.mat_simple("vk_gray", (0.5, 0.5, 0.53), metallic=0.5, roughness=0.5)

    root = C.make_root("VikingLander")
    parts = []
    body_z = 0.62
    body_h = 0.55
    body_r = 0.75

    # corpo (base biônica hexagonal)
    parts.append(C.cyl("body", body_r * 0.8, body_r, body_h, verts=6,
                       loc=(0, 0, body_z + body_h / 2), material=WHITE))
    parts.append(C.cyl("body_top", body_r, body_r * 0.8, 0.05, verts=6,
                       loc=(0, 0, body_z + body_h + 0.02), material=GOLD))
    # manta térmica dourada na lateral
    parts.append(C.cyl("thermal", body_r * 0.82, body_r * 0.96, body_h * 0.5, verts=6,
                       loc=(0, 0, body_z + body_h * 0.3), material=GOLD))

    # 2 asas solares planas descendo para o solo
    for s in (-1, 1):
        wing = C.box(f"wing{s}", (1.25, 1.05, 0.03), loc=(s * 1.35, 0, body_z - 0.10),
                     rot=(0, -s * math.radians(14), 0), material=DARK)
        parts.append(wing)
        parts.append(C.box(f"wing_frame{s}", (1.31, 1.11, 0.025), loc=(s * 1.35, 0, body_z - 0.115),
                           rot=(0, -s * math.radians(14), 0), material=GRAY))
        parts.append(C.strut_between(f"wing_strut{s}", (s * body_r * 0.9, 0, body_z + 0.1),
                                     (s * 0.9, 0, body_z + 0.02), 0.03, SILV))

    # 3 pernas de pouso + pés
    for i in range(3):
        a = math.pi / 6 + i * 2 * math.pi / 3
        dx, dy = math.cos(a), math.sin(a)
        parts.append(C.strut_between(f"leg{i}", (dx * body_r * 0.6, dy * body_r * 0.6, body_z + 0.05),
                                     (dx * 1.45, dy * 1.45, 0.10), 0.04, GRAY))
        parts.append(C.strut_between(f"leg2_{i}", (dx * body_r * 0.25, dy * body_r * 0.25, body_z - 0.05),
                                     (dx * 1.1, dy * 1.1, 0.28), 0.03, GRAY))
        parts.append(C.cyl(f"pad{i}", 0.30, 0.34, 0.14, verts=12, loc=(dx * 1.45, dy * 1.45, 0.07), material=GOLD))

    # antena de alto ganho (prato S-band) em mastro
    ax, ay = 0.5, 0.62
    parts.append(C.strut_between("hga_mast", (ax * 0.5, ay * 0.5, body_z + body_h), (ax, ay, body_z + body_h + 0.85), 0.02, SILV))
    parts.append(C.cyl("hga", 0.26, 0.03, 0.14, verts=14, loc=(ax, ay, body_z + body_h + 0.92),
                       rot=(math.radians(32), 0, 0), material=SILV, capped=False))

    # 2 câmeras (cilindros em mastros curtos, cantos opostos)
    for (cx, cy, rotz) in [(-0.55, 0.5, 0.6), (0.55, -0.5, -2.4)]:
        parts.append(C.strut_between(f"cam_mast{cx}", (cx * 0.4, cy * 0.4, body_z + body_h), (cx, cy, body_z + body_h + 0.42), 0.016, GRAY))
        parts.append(C.cyl(f"cam{cx}", 0.085, 0.085, 0.28, verts=10, loc=(cx, cy, body_z + body_h + 0.55),
                           rot=(math.radians(18), 0, rotz), material=WHITE))
        parts.append(C.cyl(f"cam_lens{cx}", 0.05, 0.05, 0.03, verts=10, loc=(cx * 1.03, cy * 1.03, body_z + body_h + 0.55),
                           rot=(math.radians(18), 0, rotz), material=DARK))

    # braço coletor de amostras estendido para frente/direita
    parts.append(C.strut_between("arm_a", (0.4, -0.55, body_z + 0.15), (0.95, -1.0, body_z - 0.05), 0.025, GRAY))
    parts.append(C.strut_between("arm_b", (0.95, -1.0, body_z - 0.05), (1.35, -1.35, 0.28), 0.025, GRAY))
    parts.append(C.box("collector", (0.18, 0.18, 0.12), loc=(1.38, -1.38, 0.22), material=DARK))

    # capôs dos instrumentos (biologia/GCMS) no topo
    for i, (bx, by) in enumerate([(-0.35, -0.35), (0.0, 0.35), (-0.45, 0.15)]):
        parts.append(C.box(f"instr{i}", (0.28, 0.28, 0.14), loc=(bx, by, body_z + body_h + 0.07), material=GRAY))

    # motores de descida (sinos sob o corpo, entre as pernas)
    for i in range(3):
        a = math.pi / 6 + i * 2 * math.pi / 3
        dx, dy = math.cos(a), math.sin(a)
        parts.append(C.cyl(f"thruster{i}", 0.10, 0.14, 0.12, verts=8, loc=(dx * 0.45, dy * 0.45, body_z - 0.16), material=DARK))

    C.parent_to(root, parts)
    C.export_glb(root, "viking_lander.glb")


# ================================================================ MER (Spirit/Opportunity)
def build_mer():
    C.reset_scene()
    WHITE = C.mat_simple("mer_white", (0.85, 0.85, 0.87), metallic=0.3, roughness=0.55)
    SOLAR = C.mat_simple("mer_solar", (0.05, 0.08, 0.20), metallic=0.5, roughness=0.28)
    DARK = C.mat_simple("mer_dark", (0.07, 0.07, 0.08), roughness=0.6)
    SILV = C.mat_simple("mer_silver", (0.75, 0.75, 0.78), metallic=0.9, roughness=0.35)
    GOLD = C.mat_simple("mer_gold", (0.78, 0.6, 0.22), metallic=0.8, roughness=0.45)
    GRAY = C.mat_simple("mer_gray", (0.48, 0.48, 0.5), metallic=0.5, roughness=0.5)

    root = C.make_root("MER_Rover")
    parts = []
    body = (0.95, 0.72, 0.30)
    body_z = 0.42

    # corpo principal
    parts.append(C.box("body", body, loc=(0, 0, body_z + body[2] / 2), material=WHITE))
    parts.append(C.box("body_top", (0.98, 0.75, 0.02), loc=(0, 0, body_z + body[2] + 0.01), material=GOLD))
    # mantas térmicas nas laterais
    for s in (-1, 1):
        parts.append(C.box(f"thermal{s}", (0.90, 0.02, 0.26), loc=(0, s * 0.37, body_z + body[2] * 0.45), material=GOLD))

    # painéis solares: topo + asas laterais em L
    parts.append(C.box("solar_top", (0.94, 0.70, 0.015), loc=(0, 0, body_z + body[2] + 0.03), material=SOLAR))
    for s in (-1, 1):
        parts.append(C.box(f"solar_wing{s}", (0.55, 0.62, 0.015), loc=(0, s * 0.68, body_z + body[2] + 0.01),
                           rot=(s * math.radians(6), 0, 0), material=SOLAR))
        parts.append(C.box(f"solar_rear{s}", (0.42, 0.50, 0.015), loc=(-0.70, s * 0.30, body_z + body[2] + 0.0),
                           rot=(0, math.radians(4), 0), material=SOLAR))
        parts.append(C.strut_between(f"wing_brace{s}", (0, s * 0.36, body_z + body[2]), (0, s * 0.60, body_z + body[2] + 0.005), 0.02, GRAY))

    # mastro do Pancam (alto, com 2 olhos + Mini-TES)
    mx = 0.30
    parts.append(C.strut_between("mast_a", (mx, 0, body_z + body[2]), (mx, 0, body_z + body[2] + 0.55), 0.022, SILV))
    parts.append(C.strut_between("mast_b", (mx, 0, body_z + body[2] + 0.55), (mx, 0, body_z + body[2] + 1.00), 0.018, SILV))
    parts.append(C.box("pancam_head", (0.10, 0.30, 0.12), loc=(mx, 0, body_z + body[2] + 1.06), material=GRAY))
    for s in (-1, 1):
        parts.append(C.cyl(f"pancam_eye{s}", 0.035, 0.035, 0.03, verts=8, loc=(mx + 0.05, s * 0.115, body_z + body[2] + 1.06),
                           rot=(0, math.pi / 2, 0), material=DARK))
    parts.append(C.box("minites", (0.09, 0.10, 0.09), loc=(mx, 0, body_z + body[2] + 0.92), material=GOLD))

    # antena HGA (prato pequeno) atrás + LGA
    parts.append(C.strut_between("hga_mast", (-0.30, 0.28, body_z + body[2]), (-0.30, 0.28, body_z + body[2] + 0.35), 0.014, SILV))
    parts.append(C.cyl("hga", 0.13, 0.015, 0.07, verts=12, loc=(-0.30, 0.28, body_z + body[2] + 0.40),
                       rot=(math.radians(35), 0, 0), material=SILV, capped=False))
    parts.append(C.strut_between("lga", (-0.30, -0.28, body_z + body[2]), (-0.30, -0.28, body_z + body[2] + 0.18), 0.008, SILV))

    # braço IDD com torre de instrumentos
    parts.append(C.strut_between("arm_sh", (0.30, -0.40, body_z + 0.05), (0.55, -0.55, 0.35), 0.02, GRAY))
    parts.append(C.strut_between("arm_mid", (0.55, -0.55, 0.35), (0.80, -0.62, 0.18), 0.02, GRAY))
    parts.append(C.strut_between("arm_low", (0.80, -0.62, 0.18), (0.95, -0.60, 0.10), 0.02, GRAY))
    turret = C.cyl("turret", 0.09, 0.09, 0.14, verts=8, loc=(0.97, -0.60, 0.08), rot=(math.pi / 2, 0, 0), material=GRAY)
    parts.append(turret)
    parts.append(C.box("turret_tools", (0.05, 0.16, 0.12), loc=(1.04, -0.60, 0.08), material=GOLD))

    # 6 rodas com suspensão rocker-bogie
    wr = 0.13
    wy = 0.40
    for side in (-1, 1):
        parts.append(C.strut_between(f"rocker{side}", (0.15, side * 0.30, body_z), (0.45, side * wy, wr), 0.02, GRAY))
        parts.append(C.strut_between(f"bogie{side}", (0.15, side * 0.30, body_z), (-0.35, side * 0.36, body_z - 0.05), 0.02, GRAY))
        parts.append(C.strut_between(f"bogie2{side}", (-0.35, side * 0.36, body_z - 0.05), (-0.42, side * wy, wr), 0.02, GRAY))
        for i, wx in enumerate([0.45, -0.02, -0.45]):
            parts.append(C.cyl(f"wheel{side}_{i}", wr, wr, 0.15, verts=14, loc=(wx, side * wy, wr), rot=(0, math.pi / 2, 0), material=GRAY))
            parts.append(C.cyl(f"wheelhub{side}_{i}", 0.05, 0.05, 0.16, verts=8, loc=(wx, side * wy, wr), rot=(0, math.pi / 2, 0), material=SILV))

    C.parent_to(root, parts)
    C.export_glb(root, "mer_rover.glb")


# ================================================================ Phoenix
def build_phoenix():
    C.reset_scene()
    WHITE = C.mat_simple("ph_white", (0.85, 0.85, 0.88), metallic=0.3, roughness=0.55)
    SOLAR = C.mat_simple("ph_solar", (0.05, 0.07, 0.17), metallic=0.5, roughness=0.28)
    DARK = C.mat_simple("ph_dark", (0.07, 0.07, 0.08), roughness=0.6)
    SILV = C.mat_simple("ph_silver", (0.76, 0.76, 0.8), metallic=0.9, roughness=0.35)
    GOLD = C.mat_simple("ph_gold", (0.76, 0.58, 0.2), metallic=0.8, roughness=0.45)
    GRAY = C.mat_simple("ph_gray", (0.48, 0.48, 0.5), metallic=0.5, roughness=0.5)

    root = C.make_root("Phoenix")
    parts = []
    deck_z = 0.95
    deck = (1.5, 1.4, 0.22)

    # plataforma principal
    parts.append(C.box("deck", deck, loc=(0, 0, deck_z + deck[2] / 2), material=GOLD))
    parts.append(C.box("deck_top", (1.55, 1.45, 0.02), loc=(0, 0, deck_z + deck[2] + 0.01), material=WHITE))
    # corpo interno (caixa elevada)
    parts.append(C.box("body", (1.0, 0.9, 0.35), loc=(0, 0.1, deck_z + deck[2] + 0.18), material=WHITE))

    # 3 pernas de pouso
    for i, (a) in enumerate([math.pi / 2, math.pi / 2 + 2.2, math.pi / 2 + 4.4]):
        dx, dy = math.cos(a), math.sin(a)
        parts.append(C.strut_between(f"leg{i}", (dx * 0.55, dy * 0.55, deck_z + 0.05), (dx * 1.35, dy * 1.35, 0.08), 0.03, GRAY))
        parts.append(C.strut_between(f"leg_b{i}", (dx * 0.3, dy * 0.3, deck_z - 0.1), (dx * 0.95, dy * 0.95, 0.35), 0.022, GRAY))
        parts.append(C.cyl(f"pad{i}", 0.22, 0.26, 0.12, verts=10, loc=(dx * 1.35, dy * 1.35, 0.06), material=GOLD))

    # 2 grandes painéis solares horizontais
    for s in (-1, 1):
        pnl = C.box(f"solar{s}", (1.35, 1.55, 0.02), loc=(s * 1.45, 0, deck_z - 0.06),
                    rot=(0, -s * math.radians(3), 0), material=SOLAR)
        parts.append(pnl)
        parts.append(C.box(f"solar_frame{s}", (1.41, 1.61, 0.015), loc=(s * 1.45, 0, deck_z - 0.075),
                           rot=(0, -s * math.radians(3), 0), material=SILV))
        parts.append(C.strut_between(f"solar_arm{s}", (s * 0.72, 0, deck_z + 0.05), (s * 0.85, 0, deck_z - 0.04), 0.03, SILV))

    # braço robótico estendido com PÁ tocando o solo (pose de escavação)
    ax, ay = -0.6, 1.0
    parts.append(C.strut_between("arm_a", (ax, ay, deck_z + 0.1), (ax - 0.45, ay + 0.45, 0.62), 0.03, GRAY))
    parts.append(C.strut_between("arm_b", (ax - 0.45, ay + 0.45, 0.62), (ax - 0.75, ay + 0.85, 0.30), 0.03, GRAY))
    parts.append(C.strut_between("arm_c", (ax - 0.75, ay + 0.85, 0.30), (ax - 0.95, ay + 1.05, 0.10), 0.025, GRAY))
    # pá (open scoop)
    parts.append(C.box("scoop", (0.22, 0.28, 0.10), loc=(ax - 1.0, ay + 1.12, 0.06),
                       rot=(0, 0, math.atan2(1.12, -1.0)), material=SILV))
    parts.append(C.cyl("arm_shoulder", 0.09, 0.09, 0.08, verts=10, loc=(ax, ay, deck_z + 0.12), material=SILV))

    # mastro meteorológico alto + câmera estéreo
    parts.append(C.strut_between("met_mast", (0.62, 0.55, deck_z + deck[2]), (0.62, 0.55, deck_z + deck[2] + 1.15), 0.02, SILV))
    parts.append(C.box("stereo_cam", (0.10, 0.24, 0.09), loc=(0.62, 0.55, deck_z + deck[2] + 1.20), material=DARK))
    parts.append(C.strut_between("met_boom", (0.62, 0.55, deck_z + deck[2] + 0.9), (0.62, 0.95, deck_z + deck[2] + 1.0), 0.012, GRAY))
    for k in range(3):
        parts.append(C.box(f"met_sensor{k}", (0.05, 0.05, 0.08), loc=(0.62, 0.72 + k * 0.1, deck_z + deck[2] + 0.9 + 0.02 * k), material=DARK))

    # TEGA (fornos de análise) — fileira de capôs na frente
    for i in range(4):
        parts.append(C.box(f"tega{i}", (0.16, 0.22, 0.10), loc=(-0.5 + i * 0.28, -0.62, deck_z + deck[2] + 0.06), material=DARK))

    C.parent_to(root, parts)
    C.export_glb(root, "phoenix.glb")


# ================================================================ InSight
def build_insight():
    C.reset_scene()
    WHITE = C.mat_simple("in_white", (0.86, 0.86, 0.88), metallic=0.3, roughness=0.5)
    SOLAR = C.mat_simple("in_solar", (0.05, 0.07, 0.18), metallic=0.5, roughness=0.28)
    DARK = C.mat_simple("in_dark", (0.07, 0.07, 0.08), roughness=0.6)
    SILV = C.mat_simple("in_silver", (0.76, 0.76, 0.8), metallic=0.9, roughness=0.35)
    GOLD = C.mat_simple("in_gold", (0.76, 0.58, 0.2), metallic=0.8, roughness=0.45)
    GRAY = C.mat_simple("in_gray", (0.46, 0.46, 0.48), metallic=0.5, roughness=0.5)

    root = C.make_root("InSight")
    parts = []
    deck_z = 0.80
    deck = (0.65, 0.60, 0.18)

    # plataforma
    parts.append(C.box("deck", deck, loc=(0, 0, deck_z + deck[2] / 2), material=GOLD))
    parts.append(C.box("deck_top", (0.70, 0.65, 0.02), loc=(0, 0, deck_z + deck[2] + 0.01), material=WHITE))
    parts.append(C.box("body", (0.45, 0.4, 0.25), loc=(0, 0.05, deck_z + deck[2] + 0.13), material=WHITE))

    # pernas curtas
    for i in range(3):
        a = math.pi / 2 + i * 2 * math.pi / 3
        dx, dy = math.cos(a), math.sin(a)
        parts.append(C.strut_between(f"leg{i}", (dx * 0.28, dy * 0.28, deck_z), (dx * 0.75, dy * 0.75, 0.06), 0.025, GRAY))
        parts.append(C.cyl(f"pad{i}", 0.16, 0.19, 0.09, verts=10, loc=(dx * 0.75, dy * 0.75, 0.05), material=SILV))

    # 2 painéis solares CIRCULARES grandes
    for s in (-1, 1):
        pnl = C.cyl(f"solar{s}", 1.05, 1.05, 0.02, verts=24, loc=(s * 1.15, 0, deck_z - 0.03), rot=(0, 0, 0), material=SOLAR)
        parts.append(pnl)
        parts.append(C.strut_between(f"solar_arm{s}", (s * 0.34, 0, deck_z + 0.02), (s * 0.55, 0, deck_z - 0.02), 0.03, SILV))

    # braço robótico (IDA) estendido ao solo, pós-implantação (garra vazia)
    parts.append(C.strut_between("arm_a", (0.28, -0.5, deck_z + 0.05), (0.6, -0.85, 0.42), 0.025, GRAY))
    parts.append(C.strut_between("arm_b", (0.6, -0.85, 0.42), (0.85, -1.05, 0.14), 0.022, GRAY))
    parts.append(C.box("grapple", (0.14, 0.14, 0.08), loc=(0.88, -1.08, 0.08), material=SILV))
    parts.append(C.box("idc_cam", (0.06, 0.09, 0.05), loc=(0.72, -0.90, 0.44), material=DARK))

    # SEIS: domo do sismômetro no solo + escudo de vento + cabo plano
    sx, sy = -0.75, -0.65
    dome = C.icosphere("seis_dome", 0.13, loc=(sx, sy, 0.05), subdiv=2, material=WHITE)
    parts.append(dome)
    shield = C.icosphere("seis_shield", 0.30, loc=(sx, sy, 0.02), subdiv=2, material=SILV)
    shield.scale = (1, 1, 0.55)
    parts.append(shield)
    parts.append(C.box("seis_tether", (1.05, 0.06, 0.01), loc=(sx / 2 - 0.1, sy / 2 + 0.12, 0.008), rot=(0, 0, math.atan2(sy, sx)), material=DARK))

    # HP³: caixa no solo do outro lado
    hx, hy = -0.4, 0.85
    parts.append(C.box("hp3", (0.30, 0.20, 0.10), loc=(hx, hy, 0.06), rot=(0, 0, 0.5), material=GRAY))
    parts.append(C.box("hp3_tether", (0.75, 0.05, 0.01), loc=(hx / 2 + 0.15, hy / 2 - 0.05, 0.008), rot=(0, 0, math.atan2(hy, hx)), material=DARK))

    # câmeras no deck
    parts.append(C.box("icc", (0.06, 0.06, 0.07), loc=(0.25, -0.28, deck_z + deck[2] + 0.05), material=DARK))

    C.parent_to(root, parts)
    C.export_glb(root, "insight.glb")


# ================================================================ Ingenuity
def build_ingenuity():
    C.reset_scene()
    WHITE = C.mat_simple("ig_white", (0.85, 0.85, 0.88), metallic=0.2, roughness=0.5)
    DARK = C.mat_simple("ig_dark", (0.08, 0.08, 0.09), roughness=0.6)
    SILV = C.mat_simple("ig_silver", (0.78, 0.78, 0.82), metallic=0.9, roughness=0.35)
    SOLAR = C.mat_simple("ig_solar", (0.06, 0.10, 0.24), metallic=0.5, roughness=0.28)
    BLADE = C.mat_simple("ig_blade", (0.15, 0.15, 0.16), roughness=0.5)

    root = C.make_root("Ingenuity")
    parts = []
    body_z = 0.24  # corpo a ~24cm do solo (pernas)
    body = (0.15, 0.15, 0.20)

    # corpo central
    parts.append(C.box("body", body, loc=(0, 0, body_z + body[2] / 2), material=WHITE))
    parts.append(C.box("body_dark", (0.16, 0.16, 0.04), loc=(0, 0, body_z + body[2] + 0.02), material=DARK))
    # antena pendurada embaixo
    parts.append(C.cyl("antenna", 0.012, 0.012, 0.10, verts=6, loc=(0.03, -0.03, body_z - 0.05), material=DARK))

    # 4 pernas finas
    for (lx, ly) in [(1, 1), (1, -1), (-1, 1), (-1, -1)]:
        parts.append(C.strut_between(f"leg{lx}{ly}", (lx * 0.06, ly * 0.06, body_z + 0.02), (lx * 0.13, ly * 0.13, 0.0), 0.006, SILV))

    # 2 rotores contrarrotativos (cruz de lâminas finas)
    for k, (rz, blades_ok) in enumerate([(body_z + body[2] + 0.10, True), (body_z + body[2] + 0.16, False)]):
        parts.append(C.cyl(f"rotor_hub{k}", 0.025, 0.02, 0.05, verts=8, loc=(0, 0, rz - 0.02), material=DARK))
        # lâminas: no rotor de baixo, uma lâmina DANIFICADA (ponta quebrada + caída)
        for i in range(4):
            damaged = (k == 0 and i == 2)
            span = 0.56 if not damaged else 0.44   # ponta quebrada
            ang = i * math.pi / 2
            blade = C.box(f"blade{k}_{i}", (span, 0.028, 0.006),
                          loc=(math.cos(ang) * span / 2, math.sin(ang) * span / 2, rz),
                          rot=(0, 0, ang), material=BLADE)
            if damaged:
                # segmento final dobrado para baixo (dano do pouso final)
                tip = C.box(f"blade_tip{k}_{i}", (0.10, 0.028, 0.006),
                            loc=(math.cos(ang) * (span + 0.05), math.sin(ang) * (span + 0.05), rz - 0.03),
                            rot=(math.radians(28), 0, ang), material=BLADE)
                parts.append(tip)
            parts.append(blade)

    # painel solar acima dos rotores
    parts.append(C.strut_between("solar_mast", (0, 0, body_z + body[2] + 0.18), (0, 0, body_z + body[2] + 0.30), 0.008, SILV))
    parts.append(C.box("solar", (0.20, 0.20, 0.008), loc=(0, 0, body_z + body[2] + 0.32), material=SOLAR))

    C.parent_to(root, parts)
    C.export_glb(root, "ingenuity.glb")


if __name__ == "__main__":
    build_viking()
    build_mer()
    build_phoenix()
    build_insight()
    build_ingenuity()
    C.log("EQUIPAMENTOS MARCIANOS CONCLUÍDOS")

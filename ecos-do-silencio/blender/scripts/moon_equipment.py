"""Equipamentos lunares das expansões:
- Surveyor 3 (1967) — SEM a câmera de TV e SEM a pá de amostragem: removidos pela tripulação
  da Apollo 12 em novembro de 1969 e trazidos de volta à Terra.
- Apollo LRV — Lunar Roving Vehicle (Apollo 15/16/17), abandonado onde estacionou.
- Estação ALSEP (Apollo 12–17) — desligada em 30/09/1977.
Exporta: surveyor3.glb, apollo_lrv.glb, alsep_station.glb
"""
import os
import sys
import math

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common as C  # noqa


# ================================================================ Surveyor 3
def build_surveyor3():
    C.reset_scene()
    WHITE = C.mat_simple("sv_white", (0.85, 0.85, 0.87), metallic=0.25, roughness=0.55)
    DARK = C.mat_simple("sv_dark", (0.08, 0.08, 0.09), roughness=0.6)
    SILV = C.mat_simple("sv_silver", (0.78, 0.78, 0.82), metallic=0.9, roughness=0.35)
    GOLD = C.mat_simple("sv_gold", (0.8, 0.6, 0.22), metallic=0.8, roughness=0.45)
    SOLAR = C.mat_simple("sv_solar", (0.05, 0.08, 0.20), metallic=0.5, roughness=0.3)

    root = C.make_root("Surveyor3")
    parts = []
    body_r = 0.68
    body_z = 1.05          # altura da base do corpo
    body_h = 0.85

    # corpo (tronco quadrado truncado — estrutura de alumínio com honeycomb)
    parts.append(C.cyl("body", body_r * 0.78, body_r, body_h, verts=4,
                       loc=(0, 0, body_z + body_h / 2), rot=(0, 0, math.pi / 4), material=WHITE))
    parts.append(C.cyl("body_top", body_r, body_r, 0.06, verts=4,
                       loc=(0, 0, body_z + body_h + 0.03), rot=(0, 0, math.pi / 4), material=SILV))
    # raios de energia + eletrônica (caixas externas)
    parts.append(C.box("electronics", (0.55, 0.35, 0.3), loc=(0, 0.25, body_z + body_h * 0.55), material=GOLD))
    parts.append(C.box("battery", (0.4, 0.3, 0.25), loc=(0, -0.3, body_z + 0.2), material=SILV))

    # 3 pernas + pés (o Surveyor pousou inclinado numa cratera; aqui em pose estável)
    for i in range(3):
        a = math.pi / 2 + i * 2 * math.pi / 3
        dx, dy = math.cos(a), math.sin(a)
        top = (dx * body_r * 0.55, dy * body_r * 0.55, body_z + 0.15)
        pad = (dx * 2.05, dy * 2.05, 0.10)
        parts.append(C.strut_between(f"leg_main{i}", top, pad, 0.045, WHITE))
        mid = ((top[0] + pad[0]) / 2, (top[1] + pad[1]) / 2, (top[2] + pad[2]) / 2)
        parts.append(C.strut_between(f"leg_sec{i}", (dx * body_r * 0.30, dy * body_r * 0.30, body_z + 0.02), mid, 0.03, WHITE))
        parts.append(C.cyl(f"pad{i}", 0.34, 0.38, 0.16, verts=12, loc=(pad[0], pad[1], 0.08), material=GOLD))

    # 2 painéis solares em "asas" abertas para cima
    for s in (-1, 1):
        pnl = C.box(f"solar{s}", (0.02, 0.95, 0.62), loc=(s * 0.95, 0, body_z + body_h * 0.62),
                    rot=(0, -s * math.radians(38), 0), material=SOLAR)
        parts.append(pnl)
        parts.append(C.strut_between(f"solar_strut{s}", (s * body_r * 0.75, 0, body_z + 0.25),
                                     (s * 0.85, 0, body_z + body_h * 0.62), 0.03, WHITE))

    # antena planar (planar array) no topo
    parts.append(C.box("planar_ant", (0.42, 0.06, 0.5), loc=(0.35, 0, body_z + body_h + 0.38),
                       rot=(0, math.radians(-12), 0), material=SILV))
    parts.append(C.strut_between("planar_mast", (0.1, 0, body_z + body_h + 0.02), (0.33, 0, body_z + body_h + 0.28), 0.02, WHITE))

    # mastro central — CÂMERA DE TV REMOVIDA PELA APOLLO 12: só resta a base de fixação
    parts.append(C.strut_between("tv_mast", (0.02, 0.15, body_z + body_h + 0.05), (0.02, 0.15, body_z + body_h + 0.62), 0.022, WHITE))
    parts.append(C.cyl("tv_mount_empty", 0.09, 0.11, 0.06, verts=10,
                       loc=(0.02, 0.15, body_z + body_h + 0.65), material=DARK))
    # cabo ainda conectado (o conector permaneceu)
    parts.append(C.strut_between("tv_cable", (0.02, 0.15, body_z + body_h + 0.60), (0.30, 0.30, body_z + body_h + 0.20), 0.008, DARK))

    # braço de amostragem — PÁ REMOVIDA PELA APOLLO 12: só o suporte de ombro
    parts.append(C.box("arm_shoulder", (0.16, 0.12, 0.10), loc=(-body_r * 0.95, 0.18, body_z + body_h - 0.05), material=SILV))
    parts.append(C.strut_between("arm_stub", (-body_r * 0.95, 0.18, body_z + body_h - 0.05),
                                 (-body_r * 1.15, 0.18, body_z + body_h + 0.08), 0.02, SILV))

    C.parent_to(root, parts)
    C.export_glb(root, "surveyor3.glb")


# ================================================================ LRV
def build_lrv():
    C.reset_scene()
    GOLDTAPE = C.mat_simple("lrv_gold", (0.72, 0.55, 0.20), metallic=0.7, roughness=0.45)
    SILV = C.mat_simple("lrv_silver", (0.78, 0.78, 0.82), metallic=0.9, roughness=0.35)
    MESH = C.mat_simple("lrv_mesh", (0.10, 0.10, 0.11), roughness=0.85)
    GRAY = C.mat_simple("lrv_gray", (0.45, 0.45, 0.48), metallic=0.5, roughness=0.5)
    DARK = C.mat_simple("lrv_dark", (0.06, 0.06, 0.07), roughness=0.6)

    root = C.make_root("ApolloLRV")
    parts = []
    wb_x = 1.12          # semieixo da batalha (distância centro->roda dianteira/traseira)
    wb_y = 0.80          # semilargura
    wr = 0.41            # raio da roda
    floor_z = 0.36

    # piso (deck de malha)
    parts.append(C.box("deck", (2.6, 1.55, 0.035), loc=(0, 0, floor_z), material=GRAY))
    # estruturas do chassi
    for s in (-1, 1):
        parts.append(C.box(f"frame_side{s}", (2.4, 0.07, 0.07), loc=(0, s * wb_y, floor_z + 0.03), material=GOLDTAPE))
        # suspensão (braços em diagonal até as rodas)
        parts.append(C.strut_between(f"susp_f{s}", (wb_x - 0.3, s * 0.25, floor_z), (wb_x, s * wb_y, wr), 0.035, SILV))
        parts.append(C.strut_between(f"susp_r{s}", (-wb_x + 0.3, s * 0.25, floor_z), (-wb_x, s * wb_y, wr), 0.035, SILV))
    parts.append(C.box("frame_cross_f", (0.07, 1.5, 0.07), loc=(wb_x - 0.35, 0, floor_z + 0.03), material=GOLDTAPE))
    parts.append(C.box("frame_cross_r", (0.07, 1.5, 0.07), loc=(-wb_x + 0.35, 0, floor_z + 0.03), material=GOLDTAPE))

    # 4 rodas: pneu de malha + hub prateado + chevrons
    for i, (wx, sy) in enumerate([(wb_x, 1), (wb_x, -1), (-wb_x, 1), (-wb_x, -1)]):
        wy = sy * wb_y
        parts.append(C.cyl(f"tire{i}", wr, wr, 0.23, verts=18, loc=(wx, wy, wr), rot=(0, math.pi / 2, 0), material=MESH))
        parts.append(C.cyl(f"hub{i}", 0.16, 0.16, 0.24, verts=12, loc=(wx, wy, wr), rot=(0, math.pi / 2, 0), material=SILV))
        for c in range(14):
            a = 2 * math.pi * c / 14
            parts.append(C.box(f"chev{i}_{c}", (0.05, 0.035, 0.235),
                               loc=(wx + wr * 0.86 * math.cos(a), wy, wr + wr * 0.86 * math.sin(a)),
                               rot=(0, -a, 0), material=MESH))

    # para-lamas (frontal/traseiro e laterais)
    for s in (-1, 1):
        parts.append(C.box(f"fender_f{s}", (0.55, 0.05, 0.18), loc=(wb_x + 0.05, s * wb_y, wr + 0.50),
                           rot=(0, 0, 0), material=SILV))
        parts.append(C.box(f"fender_r{s}", (0.55, 0.05, 0.18), loc=(-wb_x - 0.05, s * wb_y, wr + 0.50), material=SILV))
    parts.append(C.box("fender_front", (0.10, 1.75, 0.18), loc=(wb_x + 0.05, 0, wr + 0.50), material=SILV))
    parts.append(C.box("fender_rear", (0.10, 1.75, 0.18), loc=(-wb_x - 0.05, 0, wr + 0.50), material=SILV))

    # 2 assentos lado a lado (tubos + tecido)
    for s in (-1, 1):
        parts.append(C.box(f"seat_base{s}", (0.42, 0.40, 0.05), loc=(0, s * 0.28, floor_z + 0.26), material=DARK))
        parts.append(C.box(f"seat_back{s}", (0.05, 0.40, 0.45), loc=(-0.22, s * 0.28, floor_z + 0.47),
                           rot=(0, math.radians(8), 0), material=DARK))
        parts.append(C.strut_between(f"seat_arm{s}a", (0.18, s * 0.28, floor_z + 0.02), (0.10, s * 0.46, floor_z + 0.42), 0.015, SILV))
        parts.append(C.strut_between(f"seat_arm{s}b", (-0.30, s * 0.28, floor_z + 0.02), (-0.28, s * 0.46, floor_z + 0.42), 0.015, SILV))

    # T-handle de direção (controle T central dianteiro)
    parts.append(C.strut_between("t_handle_rod", (0.42, 0, floor_z + 0.03), (0.52, 0, floor_z + 0.30), 0.016, SILV))
    parts.append(C.box("t_handle_bar", (0.03, 0.34, 0.03), loc=(0.53, 0, floor_z + 0.32), material=DARK))

    # antena de ganho baixo (chicote) traseira direita
    parts.append(C.strut_between("lga", (-wb_x - 0.2, wb_y * 0.8, floor_z + 0.02), (-wb_x - 0.35, wb_y * 0.85, floor_z + 0.85), 0.008, SILV))
    # antena de ganho alto "guarda-chuva" traseira esquerda (prato)
    dish = C.cyl("hga_dish", 0.30, 0.02, 0.16, verts=14, loc=(-wb_x - 0.25, -wb_y * 0.8, floor_z + 0.80),
                 rot=(math.radians(40), 0, 0), material=SILV, capped=False)
    parts.append(dish)
    parts.append(C.strut_between("hga_mast", (-wb_x - 0.1, -wb_y * 0.8, floor_z + 0.02), (-wb_x - 0.25, -wb_y * 0.8, floor_z + 0.72), 0.02, SILV))
    parts.append(C.strut_between("hga_feed", (-wb_x - 0.25, -wb_y * 0.8, floor_z + 0.80), (-wb_x - 0.32, -wb_y * 0.85, floor_z + 0.98), 0.006, DARK))

    # câmera de TV comandada da Terra (GCTA) no para-lama dianteiro esquerdo
    parts.append(C.box("gcta", (0.14, 0.12, 0.12), loc=(wb_x + 0.05, -wb_y * 0.55, wr + 0.72), rot=(0, math.radians(-30), 0), material=DARK))
    parts.append(C.strut_between("gcta_mast", (wb_x + 0.05, -wb_y * 0.55, wr + 0.56), (wb_x + 0.05, -wb_y * 0.55, wr + 0.66), 0.012, SILV))

    # console de navegação dianteiro
    parts.append(C.box("nav_console", (0.30, 0.5, 0.20), loc=(0.62, 0, floor_z + 0.16), material=GRAY))
    parts.append(C.box("nav_screen", (0.02, 0.42, 0.12), loc=(0.78, 0, floor_z + 0.20), rot=(0, math.radians(-14), 0), material=DARK))

    # palete traseiro de equipamentos + porta-ferramentas
    parts.append(C.box("rear_pallet", (0.55, 1.5, 0.30), loc=(-wb_x - 0.45, 0, floor_z + 0.20), material=GOLDTAPE))
    parts.append(C.box("tool_gate", (0.10, 1.3, 0.42), loc=(-wb_x - 0.72, 0, floor_z + 0.26), material=GRAY))

    C.parent_to(root, parts)
    C.export_glb(root, "apollo_lrv.glb")


# ================================================================ ALSEP
def build_alsep():
    C.reset_scene()
    WHITE = C.mat_simple("al_white", (0.82, 0.82, 0.85), metallic=0.3, roughness=0.55)
    DARK = C.mat_simple("al_dark", (0.07, 0.07, 0.08), roughness=0.6)
    SILV = C.mat_simple("al_silver", (0.78, 0.78, 0.82), metallic=0.9, roughness=0.35)
    GOLD = C.mat_simple("al_gold", (0.78, 0.58, 0.2), metallic=0.8, roughness=0.45)

    root = C.make_root("ALSEP")
    parts = []

    # estação central (caixa com cortinas térmicas)
    parts.append(C.box("station", (0.78, 0.55, 0.30), loc=(0, 0, 0.35), material=WHITE))
    parts.append(C.box("station_top", (0.80, 0.58, 0.04), loc=(0, 0, 0.52), material=SILV))
    for s in (-1, 1):
        parts.append(C.box(f"curtain{s}", (0.84, 0.03, 0.34), loc=(0, s * 0.30, 0.33),
                           rot=(math.radians(-s * 28), 0, 0), material=GOLD))
        parts.append(C.box(f"curtain_x{s}", (0.03, 0.60, 0.34), loc=(s * 0.42, 0, 0.33),
                           rot=(0, math.radians(s * 28), 0), material=GOLD))
    # pequena antena da estação
    parts.append(C.strut_between("st_ant", (0.2, 0, 0.54), (0.2, 0, 0.78), 0.012, SILV))

    # HGA — antena guarda-chuva de alto ganho (mastros 3 pés + prato)
    hx, hy = 1.05, 0.55
    for i in range(3):
        a = i * 2 * math.pi / 3
        parts.append(C.strut_between(f"hga_leg{i}", (hx + math.cos(a) * 0.12, hy + math.sin(a) * 0.12, 0.02),
                                     (hx, hy, 0.95), 0.014, SILV))
    dish = C.cyl("hga", 0.36, 0.03, 0.18, verts=14, loc=(hx, hy, 1.06), rot=(math.radians(24), 0, 0), material=SILV, capped=False)
    parts.append(dish)
    parts.append(C.strut_between("hga_feed", (hx, hy, 1.06), (hx, hy + 0.10, 1.26), 0.008, DARK))

    # RTG (SNAP-27) em suporte próprio
    rx, ry = -0.9, 0.75
    parts.append(C.cyl("rtg", 0.21, 0.21, 0.62, verts=12, loc=(rx, ry, 0.45), material=GOLD))
    for f in range(6):
        a = f * 2 * math.pi / 6
        parts.append(C.box(f"rtg_fin{f}", (0.02, 0.10, 0.55),
                           loc=(rx + 0.24 * math.cos(a), ry + 0.24 * math.sin(a), 0.45),
                           rot=(0, 0, a), material=GOLD))
    parts.append(C.cyl("rtg_base", 0.30, 0.26, 0.14, verts=12, loc=(rx, ry, 0.07), material=SILV))
    # cabo da RTG para a estação
    parts.append(C.box("cable_rtg", (1.25, 0.05, 0.012), loc=(rx / 2 + 0.12, ry / 2 + 0.06, 0.015), material=DARK))

    # sismômetro (PSE) — cilindro com 4 "orelhas"
    sx, sy = 0.75, -0.95
    parts.append(C.cyl("pse", 0.30, 0.32, 0.40, verts=10, loc=(sx, sy, 0.25), material=WHITE))
    parts.append(C.cyl("pse_cap", 0.32, 0.24, 0.10, verts=10, loc=(sx, sy, 0.50), material=DARK))

    # magnetômetro — mastro com sensores em haste
    mx, my = -0.75, -0.9
    parts.append(C.strut_between("mag_boom", (mx, my, 0.02), (mx, my, 1.25), 0.018, SILV))
    parts.append(C.box("mag_head", (0.16, 0.16, 0.14), loc=(mx, my, 1.32), material=GOLD))
    parts.append(C.box("mag_body", (0.22, 0.22, 0.20), loc=(mx, my, 0.14), material=WHITE))

    # experimento de partículas (placas planas)
    px, py = 1.7, -0.35
    parts.append(C.box("suppi_base", (0.34, 0.34, 0.10), loc=(px, py, 0.07), material=SILV))
    parts.append(C.box("suppi_plate", (0.44, 0.44, 0.02), loc=(px, py, 0.16), rot=(math.radians(10), 0, 0), material=DARK))

    # cabos planos ligando os conjuntos
    parts.append(C.box("cable1", (1.6, 0.05, 0.012), loc=(sx / 2, sy / 2, 0.015), rot=(0, 0, math.atan2(sy, sx)), material=DARK))
    parts.append(C.box("cable2", (1.8, 0.05, 0.012), loc=(mx / 2, my / 2, 0.015), rot=(0, 0, math.atan2(my, mx)), material=DARK))
    parts.append(C.box("cable3", (1.35, 0.05, 0.012), loc=(px / 2, py / 2, 0.015), rot=(0, 0, math.atan2(py, px)), material=DARK))

    C.parent_to(root, parts)
    C.export_glb(root, "alsep_station.glb")


if __name__ == "__main__":
    build_surveyor3()
    build_lrv()
    build_alsep()
    C.log("EQUIPAMENTOS LUNARES CONCLUÍDOS")

"""Carro espacial tripulável ('space_rover.glb') — projeto próprio do jogo.
Convenção: Blender Z para cima; frente do veículo em +Y (vira -Z no Godot).
Eixos das rodas separados: Wheel_FL, Wheel_FR, Wheel_RL, Wheel_RR (origem no centro).
Assento do motorista: x=-0.38, y=0.05 (olhando para +Y).
"""
import os
import sys
import math

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common as C  # noqa
import bpy


def glass_mat():
    m = C.mat_simple("rv_glass", (0.45, 0.62, 0.72), metallic=0.10, roughness=0.05)
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Alpha"].default_value = 0.09
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    try:
        m.blend_method = "BLEND"
    except Exception:
        pass
    return m


def build_space_rover():
    C.reset_scene()
    PEARL = C.mat_simple("rv_pearl", (0.88, 0.90, 0.92), metallic=0.35, roughness=0.30)
    ORANGE = C.mat_simple("rv_orange", (0.95, 0.36, 0.07), metallic=0.25, roughness=0.38)
    GRAPHITE = C.mat_simple("rv_graphite", (0.085, 0.095, 0.115), metallic=0.55, roughness=0.45)
    RUBBER = C.mat_simple("rv_rubber", (0.035, 0.035, 0.042), roughness=0.95)
    SILV = C.mat_simple("rv_silver", (0.76, 0.79, 0.84), metallic=0.9, roughness=0.26)
    GOLD = C.mat_simple("rv_gold", (0.82, 0.62, 0.24), metallic=0.8, roughness=0.38)
    SEAT = C.mat_simple("rv_seat", (0.055, 0.075, 0.115), roughness=0.92)
    SCREEN_C = C.mat_simple("rv_screen_cyan", (0.01, 0.07, 0.13), roughness=0.22, emit=(0.08, 0.60, 1.0), emit_strength=1.15)
    SCREEN_A = C.mat_simple("rv_screen_amber", (0.10, 0.045, 0.01), roughness=0.22, emit=(1.0, 0.48, 0.08), emit_strength=1.0)
    HEADLIGHT = C.mat_simple("rv_headlight", (0.95, 0.93, 0.85), roughness=0.2, emit=(1.0, 0.95, 0.82), emit_strength=4.5)
    REDLIGHT = C.mat_simple("rv_rearlight", (0.4, 0.03, 0.02), roughness=0.3, emit=(1.0, 0.12, 0.06), emit_strength=2.8)
    SOLAR = C.mat_simple("rv_solar", (0.035, 0.075, 0.20), metallic=0.5, roughness=0.22)
    GLASS = glass_mat()
    CYAN_STRIP = C.mat_simple("rv_cyan", (0.02, 0.10, 0.15), roughness=0.3, emit=(0.15, 0.7, 1.0), emit_strength=1.1)

    root = C.make_root("SpaceRover")
    parts = []

    # ------------------------------------------------------------ chassi
    parts.append(C.box("skid", (1.40, 2.72, 0.10), loc=(0, -0.05, 0.565), material=GRAPHITE))
    parts.append(C.box("hull_lower", (1.58, 2.86, 0.20), loc=(0, -0.04, 0.68), material=PEARL))
    parts.append(C.box("hull_upper", (1.46, 2.50, 0.16), loc=(0, -0.08, 0.84), material=PEARL))
    # bico e para-choque dianteiro
    parts.append(C.box("nose", (1.34, 0.64, 0.22), loc=(0, 1.42, 0.745), rot=(-0.17, 0, 0), material=PEARL))
    parts.append(C.box("nose_stripe", (1.02, 0.50, 0.022), loc=(0, 1.415, 0.865), rot=(-0.17, 0, 0), material=ORANGE))
    parts.append(C.box("bumper_f", (1.58, 0.14, 0.16), loc=(0, 1.76, 0.625), material=GRAPHITE))
    for sx in (-1, 1):
        parts.append(C.box(f"tow_hook{sx}", (0.10, 0.06, 0.10), loc=(sx * 0.46, 1.83, 0.62), material=ORANGE))
    # traseira
    parts.append(C.box("tail", (1.44, 0.40, 0.30), loc=(0, -1.50, 0.755), material=GRAPHITE))
    parts.append(C.box("bumper_r", (1.52, 0.12, 0.12), loc=(0, -1.73, 0.575), material=SILV))
    for sx in (-1, 1):
        parts.append(C.box(f"tail_light{sx}", (0.30, 0.025, 0.065), loc=(sx * 0.52, -1.705, 0.80), material=REDLIGHT))

    # laterais (pods) com faixa laranja e luz de soleira
    for sx in (-1, 1):
        parts.append(C.box(f"pod{sx}", (0.22, 2.04, 0.28), loc=(sx * 0.86, -0.04, 0.72), material=PEARL))
        parts.append(C.box(f"pod_stripe{sx}", (0.012, 1.58, 0.075), loc=(sx * 0.975, -0.02, 0.785), material=ORANGE))
        parts.append(C.box(f"pod_cyan{sx}", (0.012, 0.62, 0.028), loc=(sx * 0.975, -0.22, 0.655), material=CYAN_STRIP))
        # estribo entre as rodas
        parts.append(C.box(f"step{sx}", (0.16, 0.72, 0.04), loc=(sx * 0.985, -0.02, 0.565), material=GRAPHITE))
        parts.append(C.box(f"step_grip{sx}", (0.12, 0.58, 0.015), loc=(sx * 0.985, -0.02, 0.592), material=SILV))

    # para-lamas laranja sobre as quatro rodas
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(C.box(f"fender_{sx}_{sy}", (0.36, 1.04, 0.085), loc=(sx * 0.95, sy * 1.04, 0.935), material=ORANGE))
            parts.append(C.box(f"fender_top_{sx}_{sy}", (0.30, 0.72, 0.02), loc=(sx * 0.95, sy * 1.04, 0.988), material=GRAPHITE))

    # suspensão e eixos
    for sx in (-1, 1):
        for sy in (-1, 1):
            wy = sy * 1.04
            parts.append(C.strut_between(f"susp_a_{sx}_{sy}", (sx * 0.68, wy - 0.18, 0.52), (sx * 0.90, wy, 0.44), 0.048, GRAPHITE))
            parts.append(C.strut_between(f"susp_b_{sx}_{sy}", (sx * 0.68, wy + 0.18, 0.52), (sx * 0.90, wy, 0.44), 0.048, GRAPHITE))
            parts.append(C.cyl(f"axle_{sx}_{sy}", 0.075, 0.075, 0.26, verts=10, loc=(sx * 0.80, wy, 0.44), rot=(0, math.pi / 2, 0), material=SILV))

    # quebra-mato dianteiro (tubos)
    for sx in (-1, 1):
        parts.append(C.strut_between(f"bull_v{sx}", (sx * 0.36, 1.82, 0.56), (sx * 0.34, 1.75, 0.99), 0.035, SILV))
    parts.append(C.strut_between("bull_top", (-0.34, 1.75, 0.965), (0.34, 1.75, 0.965), 0.035, SILV))
    parts.append(C.strut_between("bull_mid", (-0.35, 1.785, 0.77), (0.35, 1.785, 0.77), 0.03, SILV))

    # faróis redondos
    for sx in (-1, 1):
        parts.append(C.cyl(f"head_ring{sx}", 0.135, 0.135, 0.06, verts=20, loc=(sx * 0.47, 1.685, 0.795), rot=(math.pi / 2, 0, 0), material=GRAPHITE))
        parts.append(C.cyl(f"head_lamp{sx}", 0.105, 0.105, 0.072, verts=20, loc=(sx * 0.47, 1.70, 0.795), rot=(math.pi / 2, 0, 0), material=HEADLIGHT))

    # ------------------------------------------------------------ piso e cabine
    parts.append(C.box("floor", (1.30, 1.66, 0.06), loc=(0, 0.02, 0.895), material=GRAPHITE))
    parts.append(C.box("floor_mat", (1.10, 0.95, 0.02), loc=(0, 0.10, 0.93), material=RUBBER))
    # túnel central / console
    parts.append(C.box("console", (0.24, 1.02, 0.26), loc=(0, 0.08, 1.02), material=GRAPHITE))
    parts.append(C.box("console_trim", (0.22, 0.56, 0.018), loc=(0, 0.15, 1.158), material=ORANGE))
    parts.append(C.cyl("gear_lever", 0.022, 0.022, 0.22, verts=10, loc=(0.0, 0.20, 1.25), rot=(-0.18, 0, 0), material=SILV))
    parts.append(C.icosphere("gear_knob", 0.048, loc=(0.0, 0.22, 1.36), subdiv=2, material=ORANGE))
    for i, mat_b in enumerate((SCREEN_C, SCREEN_A, HEADLIGHT)):
        parts.append(C.box(f"console_btn{i}", (0.045, 0.05, 0.022), loc=(-0.06 + i * 0.06, -0.14, 1.163), material=mat_b))
    parts.append(C.box("cup_holder", (0.12, 0.14, 0.025), loc=(0.0, 0.46, 1.14), material=SILV))

    # bancos dianteiros esportivos
    for idx, sx in enumerate((-0.38, 0.38)):
        x = sx
        parts.append(C.box(f"seat_base{idx}", (0.42, 0.44, 0.10), loc=(x, 0.03, 0.955), material=SILV))
        parts.append(C.box(f"seat_cushion{idx}", (0.50, 0.52, 0.13), loc=(x, 0.06, 1.005), material=SEAT))
        for b in (-1, 1):
            parts.append(C.box(f"seat_bolster{idx}_{b}", (0.06, 0.50, 0.11), loc=(x + b * 0.245, 0.06, 1.035), material=ORANGE))
        parts.append(C.box(f"seat_back{idx}", (0.48, 0.13, 0.62), loc=(x, -0.245, 1.335), rot=(0.15, 0, 0), material=SEAT))
        for b in (-1, 1):
            parts.append(C.box(f"seat_back_bolster{idx}_{b}", (0.06, 0.15, 0.54), loc=(x + b * 0.245, -0.228, 1.33), rot=(0.15, 0, 0), material=ORANGE))
        parts.append(C.box(f"seat_harness{idx}_a", (0.055, 0.02, 0.44), loc=(x - 0.085, -0.168, 1.34), rot=(0.15, 0, 0), material=ORANGE))
        parts.append(C.box(f"seat_harness{idx}_b", (0.055, 0.02, 0.44), loc=(x + 0.085, -0.168, 1.34), rot=(0.15, 0, 0), material=ORANGE))
        parts.append(C.box(f"headrest{idx}", (0.30, 0.11, 0.17), loc=(x, -0.355, 1.705), rot=(0.12, 0, 0), material=SEAT))
        for b in (-1, 1):
            parts.append(C.strut_between(f"headpost{idx}_{b}", (x + b * 0.09, -0.345, 1.62), (x + b * 0.09, -0.35, 1.68), 0.014, SILV))

    # painel / dashboard
    parts.append(C.box("dash_main", (1.36, 0.30, 0.18), loc=(0, 0.56, 1.195), material=GRAPHITE))
    parts.append(C.box("dash_top", (1.39, 0.22, 0.055), loc=(0, 0.64, 1.305), material=PEARL))
    parts.append(C.box("dash_lower", (1.30, 0.09, 0.36), loc=(0, 0.745, 1.11), material=GRAPHITE))
    parts.append(C.box("dash_trim", (1.24, 0.02, 0.035), loc=(0, 0.398, 1.14), material=ORANGE))
    # cluster do motorista
    parts.append(C.box("cluster_bezel", (0.46, 0.04, 0.24), loc=(-0.38, 0.435, 1.20), rot=(-0.30, 0, 0), material=GRAPHITE))
    parts.append(C.box("cluster_screen", (0.41, 0.025, 0.19), loc=(-0.38, 0.405, 1.202), rot=(-0.30, 0, 0), material=SCREEN_C))
    # tela central e do passageiro
    parts.append(C.box("center_bezel", (0.38, 0.04, 0.26), loc=(0.03, 0.43, 1.215), rot=(-0.26, 0, 0), material=GRAPHITE))
    parts.append(C.box("center_screen", (0.33, 0.025, 0.21), loc=(0.03, 0.403, 1.217), rot=(-0.26, 0, 0), material=SCREEN_A))
    parts.append(C.box("pass_bezel", (0.30, 0.04, 0.20), loc=(0.39, 0.435, 1.20), rot=(-0.30, 0, 0), material=GRAPHITE))
    parts.append(C.box("pass_screen", (0.255, 0.025, 0.155), loc=(0.39, 0.407, 1.202), rot=(-0.30, 0, 0), material=SCREEN_C))
    # fileira de interruptores no painel inferior
    for i in range(6):
        mat_b = ORANGE if i == 4 else (SCREEN_C if i % 2 == 0 else SILV)
        parts.append(C.box(f"dash_switch{i}", (0.035, 0.03, 0.035), loc=(-0.25 + i * 0.10, 0.695, 1.145), material=mat_b))
    # alavanca de freio de mão
    parts.append(C.cyl("hand_brake", 0.02, 0.02, 0.20, verts=8, loc=(0.30, 0.22, 1.26), rot=(-0.55, 0, 0), material=SILV))
    parts.append(C.icosphere("hand_brake_knob", 0.035, loc=(0.30, 0.275, 1.35), subdiv=2, material=ORANGE))
    # pedais (visíveis na cabine)
    for sx in (-0.51, -0.40, -0.27):
        parts.append(C.box(f"pedal{sx}", (0.085, 0.025, 0.16), loc=(sx, 0.77, 1.005), rot=(0.35, 0, 0), material=SILV))

    # volante (aro + cubo + raios)
    wx, wy, wz = -0.38, 0.385, 1.29
    tilt = math.pi / 2 - 0.30
    parts.append(C.torus("steering_wheel", 0.158, 0.028, loc=(wx, wy, wz), rot=(tilt, 0, 0), material=GRAPHITE, seg_major=32, seg_minor=10))
    parts.append(C.cyl("steering_hub", 0.055, 0.055, 0.055, verts=16, loc=(wx, wy, wz), rot=(tilt, 0, 0), material=SILV))
    parts.append(C.cyl("steering_badge", 0.032, 0.032, 0.062, verts=16, loc=(wx, wy, wz), rot=(tilt, 0, 0), material=ORANGE))
    parts.append(C.strut_between("steering_column", (wx, 0.56, 1.16), (wx, wy + 0.04, wz - 0.02), 0.034, GRAPHITE))

    # para-brisa com moldura e vidro translúcido
    parts.append(C.strut_between("wind_a_l", (-0.74, 0.66, 1.18), (-0.68, 0.385, 1.84), 0.042, SILV))
    parts.append(C.strut_between("wind_a_r", (0.74, 0.66, 1.18), (0.68, 0.385, 1.84), 0.042, SILV))
    parts.append(C.strut_between("wind_top", (-0.68, 0.385, 1.84), (0.68, 0.385, 1.84), 0.036, SILV))
    parts.append(C.box("windshield", (1.30, 0.018, 0.72), loc=(0, 0.525, 1.505), rot=(0.345, 0, 0), material=GLASS))
    # defletores laterais de vidro
    for sx in (-1, 1):
        parts.append(C.box(f"side_glass{sx}", (0.016, 0.42, 0.42), loc=(sx * 0.745, 0.30, 1.58), rot=(0.20, sx * 0.20, 0), material=GLASS))

    # gaiola de proteção (roll cage)
    for sx in (-1, 1):
        x = sx * 0.725
        parts.append(C.strut_between(f"cage_b{sx}", (x, -0.34, 0.95), (x, -0.36, 1.92), 0.042, SILV))
        parts.append(C.strut_between(f"cage_c{sx}", (x, -1.18, 0.93), (x, -1.04, 1.94), 0.044, SILV))
        parts.append(C.strut_between(f"cage_top1{sx}", (sx * 0.68, 0.385, 1.84), (x, -0.36, 1.92), 0.038, SILV))
        parts.append(C.strut_between(f"cage_top2{sx}", (x, -0.36, 1.92), (x, -1.04, 1.94), 0.038, SILV))
        parts.append(C.strut_between(f"cage_diag{sx}", (x, -1.16, 0.98), (x, -0.42, 1.90), 0.028, GRAPHITE))
    parts.append(C.strut_between("cage_rear_top", (-0.725, -1.04, 1.94), (0.725, -1.04, 1.94), 0.04, SILV))
    parts.append(C.strut_between("cage_rear_mid", (-0.725, -1.12, 1.42), (0.725, -1.12, 1.42), 0.032, SILV))
    # barra de luzes no topo dianteiro da gaiola
    parts.append(C.box("light_bar", (0.96, 0.10, 0.075), loc=(0, 0.36, 1.895), material=GRAPHITE))
    for i in range(4):
        parts.append(C.box(f"light_pod{i}", (0.14, 0.03, 0.055), loc=(-0.30 + i * 0.20, 0.415, 1.895), material=HEADLIGHT))

    # retrovisores
    for sx in (-1, 1):
        parts.append(C.strut_between(f"mirror_arm{sx}", (sx * 0.72, 0.56, 1.36), (sx * 0.94, 0.64, 1.44), 0.022, SILV))
        parts.append(C.box(f"mirror_housing{sx}", (0.15, 0.045, 0.10), loc=(sx * 0.985, 0.655, 1.455), material=GRAPHITE))
        parts.append(C.box(f"mirror_glass{sx}", (0.12, 0.012, 0.07), loc=(sx * 0.985, 0.628, 1.455), material=CYAN_STRIP))

    # ------------------------------------------------------------ bagageiro traseiro (manta dourada + painel solar)
    parts.append(C.box("cargo", (1.20, 0.72, 0.36), loc=(0, -1.42, 1.055), material=GOLD))
    parts.append(C.box("solar_panel", (1.12, 0.64, 0.03), loc=(0, -1.42, 1.25), material=SOLAR))
    for yy in (-1.62, -1.42, -1.22):
        parts.append(C.box(f"solar_grid_y{yy}", (1.06, 0.018, 0.012), loc=(0, yy, 1.268), material=SILV))
    parts.append(C.box("solar_grid_x", (0.018, 0.60, 0.012), loc=(0, -1.42, 1.268), material=SILV))
    for sx in (-1, 1):
        parts.append(C.box(f"cargo_strap{sx}", (0.055, 0.75, 0.39), loc=(sx * 0.36, -1.42, 1.06), material=ORANGE))
    # suportes do bagageiro
    for sx in (-1, 1):
        parts.append(C.strut_between(f"cargo_leg{sx}", (sx * 0.50, -1.42, 0.90), (sx * 0.50, -1.42, 1.24), 0.03, GRAPHITE))

    # antena, baliza e pratinho de comunicação
    parts.append(C.strut_between("antenna", (0.62, -1.50, 1.24), (0.68, -1.58, 2.32), 0.016, SILV))
    parts.append(C.icosphere("beacon", 0.04, loc=(0.68, -1.58, 2.35), subdiv=2, material=REDLIGHT))
    parts.append(C.cyl("dish_mast", 0.025, 0.025, 0.22, verts=8, loc=(-0.52, -1.52, 1.40), rot=(0.18, 0, 0), material=SILV))
    parts.append(C.cyl("dish", 0.19, 0.06, 0.09, verts=18, loc=(-0.52, -1.55, 1.54), rot=(-0.75, 0, 0.35), material=PEARL))

    # faixa lateral inferior iluminada
    for sx in (-1, 1):
        parts.append(C.box(f"sill_glow{sx}", (0.02, 0.80, 0.035), loc=(sx * 0.79, 0.0, 0.605), material=CYAN_STRIP))

    C.parent_to(root, parts)

    # ------------------------------------------------------------ rodas (nós separados)
    wheel_centers = {
        "Wheel_FL": (-0.95, 1.04, 0.43),
        "Wheel_FR": (0.95, 1.04, 0.43),
        "Wheel_RL": (-0.95, -1.04, 0.43),
        "Wheel_RR": (0.95, -1.04, 0.43),
    }
    for wname, wc in wheel_centers.items():
        wp = []
        wp.append(C.cyl(wname + "_tire", 0.43, 0.43, 0.30, verts=26, loc=(0, 0, 0), rot=(0, math.pi / 2, 0), material=RUBBER))
        n_blocks = 18
        for i in range(n_blocks):
            a = TAU * i / n_blocks
            r = 0.425
            wp.append(C.box(wname + f"_tread{i}", (0.33, 0.085, 0.05), loc=(0, r * math.cos(a), r * math.sin(a)), rot=(a - math.pi / 2, 0, 0), material=RUBBER))
        wp.append(C.cyl(wname + "_rim", 0.255, 0.255, 0.325, verts=22, loc=(0, 0, 0), rot=(0, math.pi / 2, 0), material=SILV))
        wp.append(C.torus(wname + "_ring", 0.285, 0.024, loc=(0, 0, 0), rot=(0, math.pi / 2, 0), material=ORANGE, seg_major=28, seg_minor=8))
        wp.append(C.cyl(wname + "_hub", 0.145, 0.145, 0.34, verts=18, loc=(0, 0, 0), rot=(0, math.pi / 2, 0), material=GRAPHITE))
        wp.append(C.cyl(wname + "_cap", 0.07, 0.07, 0.36, verts=14, loc=(0, 0, 0), rot=(0, math.pi / 2, 0), material=GOLD))
        for k in range(6):
            a = TAU * k / 6
            wp.append(C.cyl(wname + f"_bolt{k}", 0.022, 0.022, 0.365, verts=6, loc=(0, 0.195 * math.cos(a), 0.195 * math.sin(a)), rot=(0, math.pi / 2, 0), material=GRAPHITE))
        wobj = C.join_objects(wp, wname)
        wobj.location = wc
        C.parent_to(root, [wobj])

    C.export_glb(root, "space_rover.glb")


TAU = math.tau

if __name__ == "__main__":
    build_space_rover()
    C.log("CARRO ESPACIAL EXPORTADO")

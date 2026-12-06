"""Bangun box.glb: box styrofoam + sensor + pendingin (mockup v4).

Koordinat desain (mm): x kanan, y ke depan, z ke atas. Box 260 x 260 x 170.
Dikonversi ke glTF (meter, Y atas, depan = +Z), titik tengah box di X=Z=0.
"""
import json
import numpy as np
import trimesh
from trimesh import creation, transformations as tf
from trimesh.visual.material import PBRMaterial
from trimesh.visual import TextureVisuals

W = D = 260.0
H = 170.0
T = 16.0           # tebal dinding
S = 0.001          # mm -> m


def hexrgb(h, a=1.0):
    h = h.lstrip('#')
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [a]


def mat(name, hexc, metal=0.0, rough=0.7, alpha=1.0):
    return PBRMaterial(name=name, baseColorFactor=hexrgb(hexc, alpha), metallicFactor=metal,
                       roughnessFactor=rough, alphaMode='BLEND' if alpha < 1 else 'OPAQUE',
                       doubleSided=alpha < 1)


M = {
    'styro': mat('styrofoam', '#E6E1D5', 0, 1.0),
    'black': mat('plastik_hitam', '#15191D', 0, .55),
    'black2': mat('plastik_hitam_panel', '#2B3138', 0, .5),
    'terminal': mat('terminal', '#8F99A3', .4, .5),
    'steel': mat('baja', '#C9CED3', 1.0, .28),
    'alu': mat('aluminium', '#D5DBE0', .9, .35),
    'alu_dark': mat('aluminium_gelap', '#8D99A5', .8, .45),
    'hs_cold': mat('heatsink_dingin', '#B4CCE0', .9, .4),
    'hs_hot': mat('heatsink_panas', '#E2BFB4', .9, .4),
    'fan': mat('kipas', '#2D3946', 0, .5),
    'blade': mat('bilah_kipas', '#7DD3FC', 0, .4),
    'blue': mat('pcb_biru', '#1F4FA3', 0, .45),
    'pot': mat('potensiometer', '#2B7FD9', 0, .5),
    'gold': mat('pin_emas', '#D4AF37', 1.0, .3),
    'can': mat('kap_logam', '#B3BAC1', 1.0, .3),
    'mesh': mat('jaring', '#808890', .9, .5),
    'led_g': mat('led_hijau', '#22C55E', 0, .3),
    'led_r': mat('led_merah', '#EF4444', 0, .3),
    'acrylic': mat('alas_akrilik', '#CBD5DF', 0, .15, alpha=.42),
    'cable': mat('kabel', '#15191D', 0, .6),
    'w_red': mat('kabel_merah', '#E11D48', 0, .6),
    'w_blk': mat('kabel_hitam', '#111827', 0, .6),
    'w_grn': mat('kabel_hijau', '#16A34A', 0, .6),
    'w_wht': mat('kabel_putih', '#F8FAFC', 0, .6),
    'hole': mat('lubang', '#38424C', 0, .6),
}

parts = []   # (name, mesh)


def add(name, mesh, m):
    mesh.visual = TextureVisuals(material=M[m])
    parts.append((name, mesh))


def B(name, x0, y0, z0, x1, y1, z1, m):
    ext = [x1 - x0, y1 - y0, z1 - z0]
    ctr = [(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]
    add(name, creation.box(extents=ext, transform=tf.translation_matrix(ctr)), m)


def cyl_mesh(p0, p1, r, sections=32):
    p0, p1 = np.array(p0, float), np.array(p1, float)
    v = p1 - p0
    L = np.linalg.norm(v)
    R = trimesh.geometry.align_vectors([0, 0, 1], v / L)
    Tm = np.eye(4)
    Tm[:3, :3] = R[:3, :3]
    Tm[:3, 3] = (p0 + p1) / 2
    return creation.cylinder(radius=r, height=L, sections=sections, transform=Tm)


def CYL(name, p0, p1, r, m, sections=32):
    add(name, cyl_mesh(p0, p1, r, sections), m)


cable_segs = {}


def CABLE(name, pts, r, m):
    cable_segs[name] = (list(pts), r)
    ms = []
    for a, b in zip(pts[:-1], pts[1:]):
        ms.append(cyl_mesh(a, b, r, 12))
    for p in pts[1:-1]:
        ms.append(creation.icosphere(subdivisions=1, radius=r, ))
        ms[-1].apply_translation(p)
    add(name, trimesh.util.concatenate(ms), m)


# ------------------------------------------------------------------ box styrofoam
B('box_dasar', 0, 0, -14, W, D, 0, 'styro')
B('dinding_kiri', 0, 0, 0, T, D, H, 'styro')
B('dinding_kanan', W - T, 0, 0, W, D, H, 'styro')
B('dinding_belakang', T, 0, 0, W - T, T, H, 'styro')
B('dinding_depan', T, D - T, 0, W - T, D, H, 'styro')

# ------------------------------------------------------------------ pendingin
# heatsink sisi dalam (dingin), menempel di dinding belakang bagian dalam
B('heatsink_dalam_dasar', 102, T, 44, 158, T + 6, 100, 'hs_cold')
for i in range(7):
    x = 104 + i * 8
    B(f'heatsink_dalam_sirip_{i}', x, T + 6, 44, x + 3.5, T + 30, 100, 'hs_cold')
# heatsink sisi luar (panas) + kipas, di muka luar dinding belakang (y < 0)
B('heatsink_luar_dasar', 100, -4, 44, 160, 0, 100, 'hs_hot')
for i in range(8):
    x = 102 + i * 7.4
    B(f'heatsink_luar_sirip_{i}', x, -30, 46, x + 3.5, -4, 98, 'hs_hot')
# kipas (frame 52x52, tebal 20)
B('kipas_frame_kiri', 104, -50, 46, 109, -30, 98, 'fan')
B('kipas_frame_kanan', 151, -50, 46, 156, -30, 98, 'fan')
B('kipas_frame_atas', 109, -50, 93, 151, -30, 98, 'fan')
B('kipas_frame_bawah', 109, -50, 46, 151, -30, 51, 'fan')
CYL('kipas_hub', (130, -48, 72), (130, -32, 72), 6, 'fan')
fan_c = np.array([130, -40, 72.0])
for i in range(7):
    a = i / 7 * 2 * np.pi
    blade = creation.box(extents=[17, 1.2, 7])
    blade.apply_transform(tf.rotation_matrix(0.5, [1, 0, 0]))
    blade.apply_translation([11.5, 0, 0])
    blade.apply_transform(tf.rotation_matrix(a, [0, 1, 0]))
    blade.apply_translation(fan_c)
    add(f'kipas_bilah_{i}', blade, 'blade')

# PCB pendingin: kotak hitam di luar dinding belakang
B('pcb_pendingin_kotak', 176, -26, 40, 238, 0, 86, 'black')
B('pcb_pendingin_panel', 180, -27.5, 44, 234, -26, 82, 'black2')
B('pcb_pendingin_led_hijau', 184, -29, 70, 190, -27.5, 76, 'led_g')
B('pcb_pendingin_led_merah', 196, -29, 70, 202, -27.5, 76, 'led_r')
for i in range(4):
    B(f'pcb_pendingin_terminal_{i}', 238, -22 + i * 5, 50, 239.5, -18 + i * 5, 70, 'terminal')
CABLE('kabel_pcb_pendingin_ke_kipas_merah', [(176, -13, 62), (166, -24, 62), (156, -40, 62)], 1.1, 'w_red')
CABLE('kabel_pcb_pendingin_ke_kipas_hitam', [(176, -13, 56), (166, -24, 56), (156, -40, 56)], 1.1, 'w_blk')

# ------------------------------------------------------------------ PCB sensor (kotak hitam, di dalam)
B('pcb_sensor_kotak', 26, 26, 0, 80, 72, 30, 'black')
B('pcb_sensor_panel', 30, 30, 30, 76, 68, 31.5, 'black2')
B('pcb_sensor_led', 34, 34, 31.5, 40, 40, 33.5, 'led_g')
for i in range(5):
    B(f'pcb_sensor_terminal_x_{i}', 80, 32 + i * 8, 10, 82, 37 + i * 8, 20, 'terminal')
    B(f'pcb_sensor_terminal_y_{i}', 30 + i * 9, 72, 10, 36 + i * 9, 74, 20, 'terminal')

# ------------------------------------------------------------------ probe suhu DS18B20 (rebah di dinding)
o = 4.5
probes = {
    'belakang': ((224, T + o, 72), (184, T + o, 72)),
    'kiri': ((T + o, 150, 88), (T + o, 112, 88)),
    'kanan': ((W - T - o, 150, 88), (W - T - o, 112, 88)),
    'depan': ((150, D - T - o, 88), (112, D - T - o, 88)),
}
for nm, (p0, p1) in probes.items():
    p0, p1 = np.array(p0, float), np.array(p1, float)
    u = (p1 - p0) / np.linalg.norm(p1 - p0)
    mid = p0 + u * 13
    CYL(f'probe_{nm}_selongsong', p0, mid, 4.3, 'black')
    CYL(f'probe_{nm}_baja', mid, p1, 3.6, 'steel')

z0 = 1.8   # kabel di lantai
CABLE('kabel_probe_belakang', [(224, T + o, 72), (234, T + o, 72), (234, T + 2, z0), (100, 38, z0), (82, 38, 8)], 1.6, 'cable')
CABLE('kabel_probe_kiri', [(T + o, 150, 88), (T + o, 160, 88), (T + 2, 160, z0), (30, 120, z0), (30, 73, 8)], 1.6, 'cable')
CABLE('kabel_probe_kanan', [(W - T - o, 150, 88), (W - T - o, 160, 88), (W - T - 2, 160, z0), (W - T - 2, 60, z0), (82, 60, 8)], 1.6, 'cable')
CABLE('kabel_probe_depan', [(150, D - T - o, 88), (160, D - T - o, 88), (160, D - T - 2, z0), (40, D - T - 2, z0), (40, 73, 8)], 1.6, 'cable')

# ------------------------------------------------------------------ MQ-135 di dinding kiri
gy, gz = 190.0, 135.0
B('mq135_pcb', T, gy - 24, gz - 19, T + 3, gy + 24, gz + 19, 'blue')
B('mq135_potensiometer', T + 3, gy + 8, gz - 17, T + 9, gy + 20, gz - 8, 'pot')
B('mq135_ic', T + 3, gy - 22, gz - 12, T + 5, gy - 17, gz - 8, 'black')
B('mq135_led', T + 3, gy - 22, gz - 6, T + 4.5, gy - 19, gz - 4, 'led_r')
for i in range(4):
    B(f'mq135_pin_{i}', T + 1, gy - 12 + i * 8, gz - 25, T + 3, gy - 10 + i * 8, gz - 19, 'gold')
for k, dy in enumerate((-19, 19)):
    CYL(f'mq135_baut_{k}', (T + 3, gy + dy, gz + 15), (T + 3.2, gy + dy, gz + 15), 2.4, 'hole', 16)
CYL('mq135_cincin', (T + 3, gy, gz + 2), (T + 8, gy, gz + 2), 13, 'can')
CYL('mq135_kap', (T + 8, gy, gz + 2), (T + 20, gy, gz + 2), 11, 'can')
dome = creation.icosphere(subdivisions=3, radius=10.5)
dome.apply_scale([0.55, 1, 1])
dome.apply_translation([T + 20, gy, gz + 2])
add('mq135_jaring', dome, 'mesh')
CABLE('kabel_mq135', [(T + 3, 214, 118), (T + 3, 214, z0), (30, 170, z0), (46, 100, z0), (46, 74, 8)], 1.6, 'cable')

# ------------------------------------------------------------------ load cell + alas penimbang
B('loadcell_spacer_bawah', 70, 172, 0, 100, 192, 6, 'alu_dark')
B('loadcell_bar', 70, 172, 6, 205, 192, 19, 'alu')
B('loadcell_spacer_atas', 175, 172, 19, 205, 192, 25, 'alu_dark')
for k, x in enumerate((118, 145)):
    CYL(f'loadcell_lubang_{k}', (x, 172, 12.5), (x, 192.3, 12.5), 4.5, 'hole', 24)
B('alas_penimbang', 50, 80, 25, 230, 236, 29, 'acrylic')
for nm, c, dy in (('merah', 'w_red', 0), ('hitam', 'w_blk', 3), ('hijau', 'w_grn', 6), ('putih', 'w_wht', 9)):
    CABLE(f'loadcell_kabel_{nm}',
          [(70, 177 + dy * .8, 12), (62, 172 + dy * .8, z0 + 2), (56 + dy / 3, 140, z0), (55 + dy / 3, 100, z0 + 1), (56 + dy / 3, 73, 12)],
          .9, c)

# ------------------------------------------------------------------ konversi ke glTF
def to_gltf(p):
    x, y, z = p
    return [(x - 130) * S, z * S, (y - 130) * S]


Mx = np.array([[S, 0, 0, -130 * S],
               [0, 0, S, 0],
               [0, S, 0, -130 * S],
               [0, 0, 0, 1]], float)

scene = trimesh.Scene()
for name, mesh in parts:
    mesh = mesh.copy()
    mesh.apply_transform(Mx)
    if mesh.is_watertight and mesh.volume < 0:   # konversi punya det < 0 -> sisi terbalik
        mesh.invert()
    elif not mesh.is_watertight:
        mesh.fix_normals()
    scene.add_geometry(mesh, node_name=name, geom_name=name)

scene.export('box.glb')

# ---- kotak batas (AABB) tiap bagian, dalam koordinat glTF (meter), untuk deteksi ketukan ----
def g(p):
    return [(p[0] - 130) * S, p[2] * S, (p[1] - 130) * S]


boxes = []
for name, mesh in parts:
    if name in cable_segs:
        pts, r = cable_segs[name]
        for a, b in zip(pts[:-1], pts[1:]):
            ga, gb = g(a), g(b)
            lo = [min(ga[i], gb[i]) - r * S for i in range(3)]
            hi = [max(ga[i], gb[i]) + r * S for i in range(3)]
            boxes.append([name] + [round(v, 4) for v in lo + hi])
    else:
        bm = mesh.copy()
        bm.apply_transform(Mx)
        lo, hi = bm.bounds
        boxes.append([name] + [round(float(v), 4) for v in list(lo) + list(hi)])
json.dump(boxes, open('box_parts.json', 'w'))

hot = {
    'suhu_belakang': (184, T + o, 72),
    'suhu_kiri': (T + o, 112, 88),
    'suhu_kanan': (W - T - o, 112, 88),
    'suhu_depan': (112, D - T - o, 88),
    'gas_mq135': (T + 30, gy, gz + 2),
    'berat_loadcell': (190, 182, 19),
    'kipas': (130, -50, 72),
    'heatsink_dalam': (130, T + 30, 100),
    'pcb_sensor': (53, 49, 32),
    'pcb_pendingin': (207, -27.5, 86),
}
json.dump({k: [round(v, 4) for v in to_gltf(p)] for k, p in hot.items()},
          open('box_hotspots.json', 'w'), indent=2)
print(len(parts), 'bagian')

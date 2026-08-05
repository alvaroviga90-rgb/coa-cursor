#!/usr/bin/env python3
"""
Genera las texturas del addon COA_Cursor en TGA 32-bit sin comprimir.

Formato copiado byte a byte del que ya usan los addons instalados en el cliente
de Alvaro (medido en AtlasLoot/Images/*.tga):
    tipo de imagen 2 (true-color sin comprimir), 32 bpp, descriptor 0x20 (origen
    arriba-izquierda), sin mapa de color.

Las texturas se guardan con RGB PREMULTIPLICADO por el alfa (negro donde es
transparente). Motivo: si el cliente ignorase el canal alfa -que el descriptor
0x20 declara con 0 bits-, con modo de mezcla ADD el negro sigue siendo invisible
y la forma se ve correcta igualmente. Es la opcion que sobrevive a ese fallo.
"""
import numpy as np
import os

SIZE = 128        # potencia de 2, obligatorio para texturas de WoW
SS = 4            # supersampling para antialiasing
HI = SIZE * SS
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "COA_Cursor", "media")


def grid():
    """Coordenadas normalizadas [-1, 1] centradas, a resolucion alta."""
    lin = (np.arange(HI) + 0.5) / HI * 2.0 - 1.0
    x, y = np.meshgrid(lin, lin)
    return x, y


def downsample(a):
    """Promedia SS x SS -> antialiasing."""
    return a.reshape(SIZE, SS, SIZE, SS).mean(axis=(1, 3))


def write_tga(name, alpha):
    """alpha: array (SIZE, SIZE) float 0..1"""
    a = np.clip(alpha, 0.0, 1.0)
    a8 = (a * 255.0 + 0.5).astype(np.uint8)
    # RGB premultiplicado: blanco * alfa
    rgb = a8
    # TGA guarda BGRA
    buf = np.empty((SIZE, SIZE, 4), dtype=np.uint8)
    buf[..., 0] = rgb   # B
    buf[..., 1] = rgb   # G
    buf[..., 2] = rgb   # R
    buf[..., 3] = a8    # A

    header = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    header += SIZE.to_bytes(2, "little") + SIZE.to_bytes(2, "little")
    header += bytes([32, 32])   # 32 bpp, descriptor 0x20 = origen arriba-izquierda

    path = os.path.join(OUT, name + ".tga")
    with open(path, "wb") as fh:
        fh.write(header)
        fh.write(buf.tobytes())
    return path, 18 + SIZE * SIZE * 4


def ring(r_out, r_in):
    """Anillo duro (el antialiasing lo da el downsample)."""
    x, y = grid()
    d = np.sqrt(x * x + y * y)
    return ((d <= r_out) & (d >= r_in)).astype(np.float64)


def disc(r):
    x, y = grid()
    d = np.sqrt(x * x + y * y)
    return (d <= r).astype(np.float64)


def radial_falloff(r_max, power):
    """Degradado radial suave: 1 en el centro, 0 en r_max."""
    x, y = grid()
    d = np.sqrt(x * x + y * y) / r_max
    a = np.clip(1.0 - d, 0.0, 1.0) ** power
    return a


def donut_falloff(r_center, width, power):
    """Degradado en forma de rosquilla, pico en r_center."""
    x, y = grid()
    d = np.sqrt(x * x + y * y)
    a = np.clip(1.0 - np.abs(d - r_center) / width, 0.0, 1.0) ** power
    return a


def cross(arm, thick, r_gap):
    x, y = grid()
    d = np.sqrt(x * x + y * y)
    horiz = (np.abs(y) <= thick) & (np.abs(x) <= arm) & (d >= r_gap)
    vert = (np.abs(x) <= thick) & (np.abs(y) <= arm) & (d >= r_gap)
    return (horiz | vert).astype(np.float64)


def main():
    os.makedirs(OUT, exist_ok=True)
    made = []

    # --- anillos de grosor creciente (radio exterior 0.92 para dejar margen) ---
    made.append(write_tga("ring_thin", downsample(ring(0.92, 0.86))))
    made.append(write_tga("ring_med", downsample(ring(0.92, 0.76))))
    made.append(write_tga("ring_thick", downsample(ring(0.92, 0.58))))

    # --- anillo con resplandor: anillo neto + rosquilla difusa ---
    r = downsample(ring(0.86, 0.74))
    g = downsample(donut_falloff(0.80, 0.34, 2.2)) * 0.55
    made.append(write_tga("ring_glow", np.clip(r + g, 0, 1)))

    # --- punto solido con borde suave ---
    d = downsample(disc(0.62))
    soft = downsample(radial_falloff(0.86, 2.0)) * 0.45
    made.append(write_tga("dot", np.clip(d + soft, 0, 1)))

    # --- resplandor difuso (el halo pegado al puntero) ---
    made.append(write_tga("glow", downsample(radial_falloff(1.0, 2.6))))

    # --- resplandor mas concentrado ---
    made.append(write_tga("glow_tight", downsample(radial_falloff(1.0, 5.0))))

    # --- rosquilla suave, aura sin borde duro ---
    made.append(write_tga("halo", downsample(donut_falloff(0.62, 0.38, 1.8))))

    # --- cruz de puntería con hueco central ---
    c = downsample(cross(0.95, 0.045, 0.28))
    made.append(write_tga("crosshair", c))

    # --- cruz + anillo ---
    made.append(write_tga("crosshair_ring",
                          np.clip(c + downsample(ring(0.30, 0.24)), 0, 1)))

    for path, size in made:
        print(f"{os.path.basename(path):22s} {size:6d} bytes")


if __name__ == "__main__":
    main()

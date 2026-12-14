#!/usr/bin/env python3
"""Write minimal valid colored GLB files (simple box/cylinder meshes as binary glTF)."""

from __future__ import annotations

import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "assets" / "games" / "models"

# Palette (linear-ish sRGB floats)
TEAL = (0.05, 0.55, 0.58, 1.0)
GOLD = (0.83, 0.69, 0.22, 1.0)
NAVY = (0.05, 0.10, 0.22, 1.0)
CREAM = (0.92, 0.88, 0.80, 1.0)
WOOD = (0.35, 0.22, 0.10, 1.0)


def _pack_f32(values: list[float]) -> bytes:
    return struct.pack(f"<{len(values)}f", *values)


def _pack_u16(values: list[int]) -> bytes:
    return struct.pack(f"<{len(values)}H", *values)


def _box_mesh(
    sx: float,
    sy: float,
    sz: float,
    color: tuple[float, float, float, float],
    *,
    ox: float = 0.0,
    oy: float = 0.0,
    oz: float = 0.0,
) -> tuple[bytes, bytes, dict, tuple[float, float, float, float]]:
    """Axis-aligned box centered at (ox,oy,oz) with size sx,sy,sz."""
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    positions = [
        ox - hx, oy - hy, oz - hz,
        ox + hx, oy - hy, oz - hz,
        ox + hx, oy + hy, oz - hz,
        ox - hx, oy + hy, oz - hz,
        ox - hx, oy - hy, oz + hz,
        ox + hx, oy - hy, oz + hz,
        ox + hx, oy + hy, oz + hz,
        ox - hx, oy + hy, oz + hz,
    ]
    indices = [
        0, 1, 2, 0, 2, 3,
        4, 6, 5, 4, 7, 6,
        0, 4, 5, 0, 5, 1,
        2, 6, 7, 2, 7, 3,
        0, 3, 7, 0, 7, 4,
        1, 5, 6, 1, 6, 2,
    ]
    pos_bin = _pack_f32(positions)
    idx_bin = _pack_u16(indices)
    mins = [ox - hx, oy - hy, oz - hz]
    maxs = [ox + hx, oy + hy, oz + hz]
    return pos_bin, idx_bin, {"min": mins, "max": maxs}, color


def _cylinder_mesh(
    radius: float,
    height: float,
    color: tuple[float, float, float, float],
    *,
    ox: float = 0.0,
    oy: float = 0.0,
    oz: float = 0.0,
    segments: int = 16,
) -> tuple[bytes, bytes, dict, tuple[float, float, float, float]]:
    """Cylinder along Y axis, centered at (ox,oy,oz)."""
    import math

    positions: list[float] = []
    indices: list[int] = []
    top_c = 0
    bot_c = 1
    positions.extend([ox, oy + height / 2, oz])
    positions.extend([ox, oy - height / 2, oz])
    for i in range(segments):
        a = 2 * math.pi * i / segments
        x = ox + radius * math.cos(a)
        z = oz + radius * math.sin(a)
        positions.extend([x, oy + height / 2, z])
        positions.extend([x, oy - height / 2, z])
    for i in range(segments):
        t0 = 2 + 2 * i
        t1 = 2 + 2 * ((i + 1) % segments)
        b0 = t0 + 1
        b1 = t1 + 1
        indices.extend([top_c, t1, t0])
        indices.extend([bot_c, b0, b1])
        indices.extend([t0, t1, b1, t0, b1, b0])
    pos_bin = _pack_f32(positions)
    idx_bin = _pack_u16(indices)
    mins = [ox - radius, oy - height / 2, oz - radius]
    maxs = [ox + radius, oy + height / 2, oz + radius]
    return pos_bin, idx_bin, {"min": mins, "max": maxs}, color


def _build_glb_clean(parts: list[tuple]) -> bytes:
    bin_data = bytearray()
    buffer_views: list[dict] = []
    accessors: list[dict] = []
    materials: list[dict] = []
    meshes: list[dict] = []
    nodes: list[dict] = []

    for pi, (pos_bin, idx_bin, bounds, color) in enumerate(parts):
        pos_count = len(pos_bin) // 12
        idx_count = len(idx_bin) // 2

        # POSITION
        while len(bin_data) % 4:
            bin_data.append(0)
        bv_pos = len(buffer_views)
        buffer_views.append(
            {
                "buffer": 0,
                "byteOffset": len(bin_data),
                "byteLength": len(pos_bin),
                "target": 34962,
            }
        )
        bin_data.extend(pos_bin)

        # INDICES — componentType UNSIGNED_SHORT needs byteOffset multiple of 2;
        # glTF also wants bufferView alignment; pad to 4 for buffer.
        while len(bin_data) % 4:
            bin_data.append(0)
        bv_idx = len(buffer_views)
        buffer_views.append(
            {
                "buffer": 0,
                "byteOffset": len(bin_data),
                "byteLength": len(idx_bin),
                "target": 34963,
            }
        )
        bin_data.extend(idx_bin)

        acc_pos = len(accessors)
        accessors.append(
            {
                "bufferView": bv_pos,
                "componentType": 5126,
                "count": pos_count,
                "type": "VEC3",
                "min": bounds["min"],
                "max": bounds["max"],
            }
        )
        acc_idx = len(accessors)
        accessors.append(
            {
                "bufferView": bv_idx,
                "componentType": 5123,
                "count": idx_count,
                "type": "SCALAR",
            }
        )

        mat_i = len(materials)
        materials.append(
            {
                "name": f"mat_{pi}",
                "pbrMetallicRoughness": {
                    "baseColorFactor": list(color),
                    "metallicFactor": 0.35,
                    "roughnessFactor": 0.45,
                },
            }
        )
        mesh_i = len(meshes)
        meshes.append(
            {
                "name": f"mesh_{pi}",
                "primitives": [
                    {
                        "attributes": {"POSITION": acc_pos},
                        "indices": acc_idx,
                        "material": mat_i,
                    }
                ],
            }
        )
        nodes.append({"mesh": mesh_i, "name": f"node_{pi}"})

    while len(bin_data) % 4:
        bin_data.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "make_game_glbs.py"},
        "buffers": [{"byteLength": len(bin_data)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
        "materials": materials,
        "meshes": meshes,
        "nodes": nodes,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "scene": 0,
    }

    json_bytes = _align4(json.dumps(gltf, separators=(",", ":")).encode("utf-8"))
    # JSON chunk must be padded with spaces (0x20), not nulls
    pad = (4 - (len(json.dumps(gltf, separators=(",", ":")).encode("utf-8")) % 4)) % 4
    json_raw = json.dumps(gltf, separators=(",", ":")).encode("utf-8") + (b" " * pad)

    bin_chunk = bytes(bin_data)
    total_len = 12 + 8 + len(json_raw) + 8 + len(bin_chunk)

    out = bytearray()
    out.extend(struct.pack("<4sII", b"glTF", 2, total_len))
    out.extend(struct.pack("<I4s", len(json_raw), b"JSON"))
    out.extend(json_raw)
    out.extend(struct.pack("<I4s", len(bin_chunk), b"BIN\x00"))
    out.extend(bin_chunk)
    return bytes(out)


def make_slot_machine() -> bytes:
    # Chassis body + top bar + three empty reel window slabs
    parts = [
        _box_mesh(1.2, 1.4, 0.5, NAVY),
        _box_mesh(1.3, 0.15, 0.55, GOLD, oy=0.75),
        _box_mesh(0.28, 0.45, 0.12, TEAL, ox=-0.35, oy=0.15, oz=0.22),
        _box_mesh(0.28, 0.45, 0.12, TEAL, ox=0.0, oy=0.15, oz=0.22),
        _box_mesh(0.28, 0.45, 0.12, TEAL, ox=0.35, oy=0.15, oz=0.22),
        _box_mesh(0.9, 0.12, 0.4, GOLD, oy=-0.55),
    ]
    return _build_glb_clean(parts)


def make_treasure_chest() -> bytes:
    parts = [
        _box_mesh(1.0, 0.55, 0.65, WOOD, oy=-0.1),
        _box_mesh(1.05, 0.12, 0.7, GOLD, oy=0.2),
        _box_mesh(0.12, 0.45, 0.68, GOLD, ox=-0.35, oy=-0.1),
        _box_mesh(0.12, 0.45, 0.68, GOLD, ox=0.35, oy=-0.1),
        _box_mesh(0.2, 0.1, 0.15, TEAL, oz=0.35, oy=0.05),
    ]
    return _build_glb_clean(parts)


def make_playing_card() -> bytes:
    parts = [
        _box_mesh(0.63, 0.88, 0.02, CREAM),
        _box_mesh(0.55, 0.80, 0.025, TEAL),
        _box_mesh(0.2, 0.2, 0.03, GOLD),
    ]
    return _build_glb_clean(parts)


def make_dice() -> bytes:
    parts = [
        _box_mesh(0.7, 0.7, 0.7, CREAM),
        # pip accents as tiny teal cubes on faces
        _box_mesh(0.08, 0.08, 0.02, TEAL, oz=0.36),
        _box_mesh(0.08, 0.08, 0.02, GOLD, oz=-0.36),
        _box_mesh(0.08, 0.02, 0.08, TEAL, oy=0.36),
        _box_mesh(0.02, 0.08, 0.08, GOLD, ox=0.36),
    ]
    return _build_glb_clean(parts)


def make_lucky_wheel() -> bytes:
    # Flat wheel disk (short cylinder) + hub + stand
    parts = [
        _cylinder_mesh(1.0, 0.08, GOLD, oy=0.5, segments=20),
        _cylinder_mesh(0.22, 0.12, TEAL, oy=0.55, segments=16),
        _box_mesh(0.12, 0.9, 0.12, NAVY, oy=0.0),
        _box_mesh(0.6, 0.08, 0.35, GOLD, oy=-0.45),
    ]
    return _build_glb_clean(parts)


MODELS = {
    "slot_machine.glb": make_slot_machine,
    "treasure_chest.glb": make_treasure_chest,
    "playing_card.glb": make_playing_card,
    "dice.glb": make_dice,
    "lucky_wheel.glb": make_lucky_wheel,
}


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for name, factory in MODELS.items():
        path = OUT_DIR / name
        data = factory()
        path.write_bytes(data)
        print(f"Wrote {path} ({len(data)} bytes)")


if __name__ == "__main__":
    main()

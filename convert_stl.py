#!/usr/bin/env python3
"""
Convert binary STL to OBJ with normals.
Qt3D's geometryloaders plugin handles OBJ directly without assimp.

Usage:
    python3 convert_stl.py DroneFull.stl DroneFull.obj
"""

import struct
import sys
import os

def convert(stl_path, obj_path):
    with open(stl_path, 'rb') as f:
        header = f.read(80)
        # Check if ASCII STL
        if header.startswith(b'solid') and b'\n' in header:
            print("Detected ASCII STL — converting...")
            f.seek(0)
            convert_ascii(f.read().decode('utf-8', errors='ignore'), obj_path)
            return

        count = struct.unpack('<I', f.read(4))[0]
        print(f"Binary STL: {count} triangles")

        normals = []
        verts   = []
        faces   = []

        for i in range(count):
            nx, ny, nz = struct.unpack('<fff', f.read(12))
            v_indices = []
            for _ in range(3):
                x, y, z = struct.unpack('<fff', f.read(12))
                verts.append((x, y, z))
                v_indices.append(len(verts))
            normals.append((nx, ny, nz))
            faces.append(v_indices)
            f.read(2)  # attribute byte count

    # Write OBJ
    with open(obj_path, 'w') as f:
        f.write(f"# Converted from {os.path.basename(stl_path)}\n")
        f.write(f"# {count} triangles\n\n")

        # Vertices
        for v in verts:
            f.write(f"v {v[0]:.6f} {v[1]:.6f} {v[2]:.6f}\n")

        f.write("\n")

        # Normals (one per triangle, repeated for each vertex)
        for n in normals:
            for _ in range(3):
                f.write(f"vn {n[0]:.6f} {n[1]:.6f} {n[2]:.6f}\n")

        f.write("\n")

        # Faces with normal indices: f v1//vn1 v2//vn2 v3//vn3
        for i, face in enumerate(faces):
            vn_base = i * 3 + 1
            f.write(f"f {face[0]}//{vn_base} "
                    f"{face[1]}//{vn_base+1} "
                    f"{face[2]}//{vn_base+2}\n")

    size = os.path.getsize(obj_path) / 1024 / 1024
    print(f"Written: {obj_path} ({size:.1f} MB)")
    print(f"Vertices: {len(verts)}")


def convert_ascii(content, obj_path):
    """Handle ASCII STL format."""
    lines = content.strip().splitlines()
    verts, normals, faces = [], [], []
    current_normal = (0, 0, 0)

    for line in lines:
        line = line.strip()
        if line.startswith('facet normal'):
            parts = line.split()
            current_normal = (float(parts[2]), float(parts[3]), float(parts[4]))
        elif line.startswith('vertex'):
            parts = line.split()
            verts.append((float(parts[1]), float(parts[2]), float(parts[3])))
        elif line.startswith('endfacet'):
            n = len(verts)
            faces.append(([n-2, n-1, n], current_normal))

    with open(obj_path, 'w') as f:
        for v in verts:
            f.write(f"v {v[0]:.6f} {v[1]:.6f} {v[2]:.6f}\n")
        for _, (_, n) in enumerate(faces):
            for _ in range(3):
                f.write(f"vn {n[0]:.6f} {n[1]:.6f} {n[2]:.6f}\n")
        for i, (face, _) in enumerate(faces):
            vn = i * 3 + 1
            f.write(f"f {face[0]}//{vn} {face[1]}//{vn+1} {face[2]}//{vn+2}\n")

    print(f"Written: {obj_path}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} input.stl output.obj")
        sys.exit(1)
    convert(sys.argv[1], sys.argv[2])

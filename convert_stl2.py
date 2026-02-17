import struct
def stl_to_obj(stl_path, obj_path):
    with open(stl_path, 'rb') as f:
        f.read(80)
        count = struct.unpack('<I', f.read(4))[0]
        verts, faces = [], []
        for i in range(count):
            f.read(12)
            tri = []
            for _ in range(3):
                verts.append(struct.unpack('<fff', f.read(12)))
                tri.append(len(verts))
            faces.append(tri)
            f.read(2)
    with open(obj_path, 'w') as f:
        for v in verts: f.write(f'v {v[0]} {v[1]} {v[2]}\n')
        for face in faces: f.write(f'f {face[0]} {face[1]} {face[2]}\n')
    print(f'Done: {count} triangles')
stl_to_obj('/home/ubuntu/Qt6Rpi3DTest/DroneFull.stl', '/home/ubuntu/Qt6Rpi3DTest/DroneFull.obj')
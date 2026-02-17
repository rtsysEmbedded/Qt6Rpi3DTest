import struct, sys

with open('/home/ubuntu/Qt6Rpi3DTest/DroneFull.stl', 'rb') as f:
    f.read(80)  # header
    count = struct.unpack('<I', f.read(4))[0]
    print(f'Triangle count: {count}')
    xs, ys, zs = [], [], []
    for _ in range(min(count, 10000)):
        f.read(12)  # normal
        for _ in range(3):
            x, y, z = struct.unpack('<fff', f.read(12))
            xs.append(x); ys.append(y); zs.append(z)
        f.read(2)  # attr
    print(f'X range: {min(xs):.2f} to {max(xs):.2f}')
    print(f'Y range: {min(ys):.2f} to {max(ys):.2f}')
    print(f'Z range: {min(zs):.2f} to {max(zs):.2f}')
    size = max(max(xs)-min(xs), max(ys)-min(ys), max(zs)-min(zs))
    print(f'Largest dimension: {size:.2f} units')
    print(f'Suggested camera Z: {size * 2.5:.1f}')
    print(f'Suggested scale: {100/size:.4f} (to normalize to ~100 units)')
#!/usr/bin/env python3
"""
Simulate ArduPilot MAVLink ATTITUDE (#30) packets over UDP.
Run this on your RPi or dev machine to test the Qt app without a real FC.

Usage:
    python3 simulate_mavlink.py              # sends to localhost:14550
    python3 simulate_mavlink.py 192.168.1.5  # sends to remote host
"""

import socket
import struct
import math
import time
import sys

HOST = sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1"
PORT = 14550

def mavlink_v1_attitude(seq, roll_rad, pitch_rad, yaw_rad):
    """
    Build a minimal MAVLink v1 ATTITUDE message (ID=30).
    No CRC validation — Qt app doesn't check CRC for this demo.
    """
    time_boot_ms = int(time.monotonic() * 1000) & 0xFFFFFFFF
    payload = struct.pack('<Iffffff',
        time_boot_ms,
        roll_rad,
        pitch_rad,
        yaw_rad,
        0.0,   # rollspeed
        0.0,   # pitchspeed
        0.0    # yawspeed
    )
    # len=28, seq, sysid=1, compid=1, msgid=30
    header = struct.pack('BBBBBB', 0xFE, len(payload), seq & 0xFF, 1, 1, 30)
    # CRC placeholder (2 bytes) — real MAVLink needs CRC_EXTRA, but app ignores it
    crc = struct.pack('<H', 0x0000)
    return header + payload + crc

def main():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    print(f"Sending MAVLink ATTITUDE to {HOST}:{PORT}")
    print("Ctrl+C to stop\n")

    seq = 0
    t = 0.0

    try:
        while True:
            # Sweep roll, pitch, yaw sinusoidally
            roll  = math.radians(30  * math.sin(t * 0.7))
            pitch = math.radians(20  * math.sin(t * 0.5))
            yaw   = math.radians(180 * math.sin(t * 0.2))

            pkt = mavlink_v1_attitude(seq, roll, pitch, yaw)
            sock.sendto(pkt, (HOST, PORT))

            print(f"\r  roll={math.degrees(roll):+7.2f}°  "
                  f"pitch={math.degrees(pitch):+7.2f}°  "
                  f"yaw={math.degrees(yaw):+7.2f}°   ", end="", flush=True)

            seq += 1
            t   += 0.05
            time.sleep(0.05)   # 20 Hz

    except KeyboardInterrupt:
        print("\nStopped.")
    finally:
        sock.close()

if __name__ == "__main__":
    main()

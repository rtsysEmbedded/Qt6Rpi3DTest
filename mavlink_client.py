import time
import math
import socket
import numpy as np
from pymavlink import mavutil

# -------------------------------------------------------
# Configuration
# -------------------------------------------------------

UDP_IP = "127.0.0.1"      # Change to your ground station IP if needed
UDP_PORT = 14550          # Default port for QGroundControl / MAVProxy
SEND_HZ = 100             # IMU rate (100Hz typical for flight controllers)

SYSTEM_ID = 1
COMPONENT_ID = 1

# -------------------------------------------------------
# Create MAVLink UDP connection
# -------------------------------------------------------

mav = mavutil.mavlink_connection(
    f'udpout:{UDP_IP}:{UDP_PORT}',
    source_system=SYSTEM_ID,
    source_component=COMPONENT_ID
)

print("MAVLink Gyroscope Simulator Started")
print(f"Sending HIGHRES_IMU to {UDP_IP}:{UDP_PORT}")

start_time = time.time()

# -------------------------------------------------------
# Gyro Simulation Loop
# -------------------------------------------------------

while True:
    now = time.time()
    t = now - start_time

    # ---- Simulated angular velocities (rad/s) ----
    # Roll oscillation
    gyro_x = 0.5 * math.sin(t)

    # Pitch oscillation
    gyro_y = 0.3 * math.cos(t * 0.5)

    # Yaw slow rotation
    gyro_z = 0.2

    # ---- Simulated accelerometer (m/s^2) ----
    accel_x = 0.0
    accel_y = 0.0
    accel_z = -9.81  # Gravity

    # ---- Magnetometer (optional dummy values) ----
    mag_x = 0.3
    mag_y = 0.0
    mag_z = 0.5

    # ---- Barometer ----
    abs_pressure = 1013.25
    diff_pressure = 0.0
    pressure_alt = 100.0
    temperature = 25.0

    # Timestamp in microseconds
    time_usec = int(now * 1e6)

    # Send HIGHRES_IMU message
    mav.mav.highres_imu_send(
        time_usec,
        accel_x,
        accel_y,
        accel_z,
        gyro_x,
        gyro_y,
        gyro_z,
        mag_x,
        mag_y,
        mag_z,
        abs_pressure,
        diff_pressure,
        pressure_alt,
        temperature,
        0xFFFF  # Fields updated
    )

    time.sleep(1.0 / SEND_HZ)

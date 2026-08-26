"""Independent Python reference for the 25-input/18-output avionics interface."""

from __future__ import annotations

import math
import numpy as np


def clamp(value, lower, upper):
    return np.minimum(np.maximum(value, lower), upper)


def normalise_quaternion(q: np.ndarray) -> np.ndarray:
    q = np.asarray(q, dtype=float).copy()
    magnitude = np.linalg.norm(q)
    if magnitude < 1.0e-12 or not np.isfinite(magnitude):
        q[:] = (1.0, 0.0, 0.0, 0.0)
    else:
        q /= magnitude
    if q[0] < 0:
        q = -q
    return q


def quaternion_multiply(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    return np.array(
        [
            a[0] * b[0] - np.dot(a[1:], b[1:]),
            a[0] * b[1] + b[0] * a[1] + a[2] * b[3] - a[3] * b[2],
            a[0] * b[2] + b[0] * a[2] + a[3] * b[1] - a[1] * b[3],
            a[0] * b[3] + b[0] * a[3] + a[1] * b[2] - a[2] * b[1],
        ],
        dtype=float,
    )


def euler_to_quaternion(euler: np.ndarray) -> np.ndarray:
    roll, pitch, yaw = np.asarray(euler, dtype=float) / 2.0
    cr, sr = math.cos(roll), math.sin(roll)
    cp, sp = math.cos(pitch), math.sin(pitch)
    cy, sy = math.cos(yaw), math.sin(yaw)
    return normalise_quaternion(
        np.array(
            [
                cr * cp * cy + sr * sp * sy,
                sr * cp * cy - cr * sp * sy,
                cr * sp * cy + sr * cp * sy,
                cr * cp * sy - sr * sp * cy,
            ]
        )
    )


def avionics_step(vector: np.ndarray) -> np.ndarray:
    u = np.asarray(vector, dtype=float).reshape(25)
    position = u[0:3]
    velocity = u[3:6]
    q = normalise_quaternion(u[6:10])
    body_rate = u[10:13]
    target = u[13:16]
    mode_code = int(math.floor(u[16] + 0.5))
    effectiveness = clamp(u[17:21], 0.55, 1.15)
    previous = np.maximum(u[21:25], 0.0)

    position_error = target - position
    velocity_command = np.array([0.30, 0.30, 0.45]) * position_error
    horizontal_limit, vertical_limit = 18.0, 4.2
    horizontal_acceleration_limit, vertical_acceleration_limit = 4.8, 3.4
    if mode_code in (3, 4):
        horizontal_limit, vertical_limit = 9.5, 2.8
        horizontal_acceleration_limit, vertical_acceleration_limit = 2.8, 2.7
    elif mode_code in (5, 6):
        horizontal_limit, vertical_limit = 6.5, 2.0

    horizontal_speed = np.linalg.norm(velocity_command[:2])
    if horizontal_speed > horizontal_limit:
        velocity_command[:2] *= horizontal_limit / horizontal_speed
    velocity_command[2] = float(clamp(velocity_command[2], -vertical_limit, vertical_limit))

    acceleration_command = np.array([1.18, 1.18, 1.52]) * (velocity_command - velocity)
    acceleration_command[:2] = clamp(
        acceleration_command[:2], -horizontal_acceleration_limit, horizontal_acceleration_limit
    )
    acceleration_command[2] = float(
        clamp(acceleration_command[2], -vertical_acceleration_limit, vertical_acceleration_limit)
    )

    horizontal_error = np.linalg.norm(position_error[:2])
    if horizontal_error > 1.0:
        desired_yaw = math.atan2(position_error[1], position_error[0])
    else:
        desired_yaw = math.atan2(
            2.0 * (q[0] * q[3] + q[1] * q[2]),
            1.0 - 2.0 * (q[2] ** 2 + q[3] ** 2),
        )

    gravity = 9.80665
    maximum_tilt = math.radians(27.0)
    desired_roll = float(clamp(-acceleration_command[1] / gravity, -maximum_tilt, maximum_tilt))
    desired_pitch = float(clamp(acceleration_command[0] / gravity, -maximum_tilt, maximum_tilt))
    desired_q = euler_to_quaternion(np.array([desired_roll, desired_pitch, desired_yaw]))
    q_error = quaternion_multiply(np.array([q[0], -q[1], -q[2], -q[3]]), desired_q)
    if q_error[0] < 0:
        q_error = -q_error
    attitude_error = 2.0 * q_error[1:]
    roll = math.atan2(2.0 * (q[0] * q[1] + q[2] * q[3]), 1.0 - 2.0 * (q[1] ** 2 + q[2] ** 2))
    pitch = math.asin(float(clamp(2.0 * (q[0] * q[2] - q[3] * q[1]), -1.0, 1.0)))
    tilt_compensation = max(0.55, math.cos(roll) * math.cos(pitch))
    total_thrust = 6.5 * (gravity + acceleration_command[2]) / tilt_compensation
    requested_wrench = np.concatenate(
        (
            [float(clamp(total_thrust, 0.0, 136.0))],
            np.array([4.7, 4.7, 2.6]) * attitude_error
            - np.array([1.02, 1.02, 0.70]) * body_rate,
        )
    )

    arm = 0.34 / math.sqrt(2.0)
    c = 0.026
    b_matrix = np.array(
        [[1, 1, 1, 1], [arm, arm, -arm, -arm], [-arm, arm, arm, -arm], [c, -c, c, -c]],
        dtype=float,
    )
    a_matrix = b_matrix @ np.diag(effectiveness)
    weight = np.diag([4.0, 3.0, 3.0, 0.7])
    regularisation = 0.02
    raw = np.linalg.solve(
        a_matrix.T @ weight @ a_matrix + regularisation * np.eye(4),
        a_matrix.T @ weight @ requested_wrench + regularisation * previous,
    )
    thrust = clamp(raw, 0.0, 34.0)
    motor_speed = np.sqrt(thrust / (34.0 / 900.0**2))
    residual = requested_wrench - a_matrix @ thrust
    return np.concatenate((velocity_command, acceleration_command, requested_wrench, motor_speed, residual))


def qualification_vectors(count: int, seed: int = 22062026) -> np.ndarray:
    rng = np.random.default_rng(seed)
    values = np.zeros((count, 25), dtype=np.float32)
    hover = 6.5 * 9.80665 / 4.0
    for index in range(count):
        values[index, 0:3] = [500 * rng.random(), 240 * (rng.random() - 0.5), 5 + 70 * rng.random()]
        values[index, 3:6] = 12 * rng.standard_normal(3)
        values[index, 6:10] = euler_to_quaternion(np.radians([18, 18, 180]) * (2 * rng.random(3) - 1))
        values[index, 10:13] = np.radians(20) * rng.standard_normal(3)
        values[index, 13:16] = values[index, 0:3] + [100 * rng.standard_normal(), 100 * rng.standard_normal(), 25 * rng.standard_normal()]
        values[index, 16] = rng.integers(1, 7)
        values[index, 17:21] = 0.62 + 0.53 * rng.random(4)
        values[index, 21:25] = hover * (0.45 + 1.10 * rng.random(4))
    if count >= 8:
        values[0, 6:10] = [-1, 0, 0, 0]
        values[1, 6:10] = [0, 0, 0, 0]
        values[2, 17:21] = [0.2, 1, 1, 1]
        values[3, 17:21] = [1.4, 1, 1, 1]
        values[4, 21:25] = [-5, -2, 0, 3]
        values[5, 13:16] = values[5, 0:3]
        values[6, 13:16] = [300, 300, 300]
        values[7, 10:13] = np.radians([180, -180, 180])
    return values

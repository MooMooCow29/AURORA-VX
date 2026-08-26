#include "aurora_avionics.h"

#include <math.h>
#include <stddef.h>
#include <string.h>

#define AURORA_PI_F 3.14159265358979323846f

static float clampf_local(float value, float lower, float upper) {
    if (value < lower) {
        return lower;
    }
    if (value > upper) {
        return upper;
    }
    return value;
}

static void quaternion_normalise(float q[4]) {
    float norm_value = sqrtf(q[0] * q[0] + q[1] * q[1]
        + q[2] * q[2] + q[3] * q[3]);
    size_t index;
    if (norm_value < 1.0e-12f || !isfinite(norm_value)) {
        q[0] = 1.0f;
        q[1] = 0.0f;
        q[2] = 0.0f;
        q[3] = 0.0f;
        return;
    }
    for (index = 0u; index < 4u; ++index) {
        q[index] /= norm_value;
    }
    if (q[0] < 0.0f) {
        for (index = 0u; index < 4u; ++index) {
            q[index] = -q[index];
        }
    }
}

static void quaternion_multiply(
    const float a[4],
    const float b[4],
    float product[4]) {
    product[0] = a[0] * b[0] - a[1] * b[1]
        - a[2] * b[2] - a[3] * b[3];
    product[1] = a[0] * b[1] + b[0] * a[1]
        + a[2] * b[3] - a[3] * b[2];
    product[2] = a[0] * b[2] + b[0] * a[2]
        + a[3] * b[1] - a[1] * b[3];
    product[3] = a[0] * b[3] + b[0] * a[3]
        + a[1] * b[2] - a[2] * b[1];
}

static void euler_to_quaternion(
    float roll,
    float pitch,
    float yaw,
    float q[4]) {
    float cr = cosf(roll * 0.5f);
    float sr = sinf(roll * 0.5f);
    float cp = cosf(pitch * 0.5f);
    float sp = sinf(pitch * 0.5f);
    float cy = cosf(yaw * 0.5f);
    float sy = sinf(yaw * 0.5f);
    q[0] = cr * cp * cy + sr * sp * sy;
    q[1] = sr * cp * cy - cr * sp * sy;
    q[2] = cr * sp * cy + sr * cp * sy;
    q[3] = cr * cp * sy - sr * sp * cy;
    quaternion_normalise(q);
}

static bool solve_4x4(float matrix[4][4], float vector[4], float solution[4]) {
    size_t column;
    for (column = 0u; column < 4u; ++column) {
        size_t pivot_row = column;
        size_t row;
        float pivot_magnitude = fabsf(matrix[column][column]);
        for (row = column + 1u; row < 4u; ++row) {
            float candidate = fabsf(matrix[row][column]);
            if (candidate > pivot_magnitude) {
                pivot_magnitude = candidate;
                pivot_row = row;
            }
        }
        if (pivot_magnitude < 1.0e-9f || !isfinite(pivot_magnitude)) {
            return false;
        }
        if (pivot_row != column) {
            size_t k;
            float temporary;
            for (k = column; k < 4u; ++k) {
                temporary = matrix[column][k];
                matrix[column][k] = matrix[pivot_row][k];
                matrix[pivot_row][k] = temporary;
            }
            temporary = vector[column];
            vector[column] = vector[pivot_row];
            vector[pivot_row] = temporary;
        }
        {
            float pivot = matrix[column][column];
            size_t k;
            for (k = column; k < 4u; ++k) {
                matrix[column][k] /= pivot;
            }
            vector[column] /= pivot;
        }
        for (row = 0u; row < 4u; ++row) {
            if (row != column) {
                float factor = matrix[row][column];
                size_t k;
                for (k = column; k < 4u; ++k) {
                    matrix[row][k] -= factor * matrix[column][k];
                }
                vector[row] -= factor * vector[column];
            }
        }
    }
    for (column = 0u; column < 4u; ++column) {
        solution[column] = vector[column];
    }
    return true;
}

void aurora_avionics_reset(aurora_avionics_diagnostics_t *diagnostics) {
    if (diagnostics != NULL) {
        memset(diagnostics, 0, sizeof(*diagnostics));
    }
}

bool aurora_avionics_step(
    const float input[AURORA_AVIONICS_INPUT_COUNT],
    float output[AURORA_AVIONICS_OUTPUT_COUNT],
    aurora_avionics_diagnostics_t *diagnostics) {
    const float position_gain[3] = {0.30f, 0.30f, 0.45f};
    const float velocity_gain[3] = {1.18f, 1.18f, 1.52f};
    const float attitude_gain[3] = {4.7f, 4.7f, 2.6f};
    const float rate_gain[3] = {1.02f, 1.02f, 0.70f};
    const float wrench_weight[4] = {4.0f, 3.0f, 3.0f, 0.7f};
    const float gravity = 9.80665f;
    const float mass = 6.5f;
    const float maximum_tilt = 27.0f * AURORA_PI_F / 180.0f;
    const float arm = 0.34f / 1.4142135623730951f;
    const float yaw_coefficient = 0.026f;
    const float regularisation = 0.02f;
    const float thrust_coefficient = 34.0f / (900.0f * 900.0f);
    float position_error[3];
    float velocity_command[3];
    float acceleration_command[3];
    float q[4];
    float desired_q[4];
    float q_conjugate[4];
    float q_error[4];
    float attitude_error[3];
    float requested_wrench[4];
    float effectiveness[4];
    float previous_thrust[4];
    float b_matrix[4][4] = {
        {1.0f, 1.0f, 1.0f, 1.0f},
        {arm, arm, -arm, -arm},
        {-arm, arm, arm, -arm},
        {yaw_coefficient, -yaw_coefficient,
            yaw_coefficient, -yaw_coefficient}
    };
    float a_matrix[4][4];
    float lhs[4][4] = {{0.0f}};
    float rhs[4] = {0.0f};
    float raw_thrust[4] = {0.0f};
    float thrust[4];
    float residual[4];
    float horizontal_limit = 18.0f;
    float vertical_limit = 4.2f;
    float horizontal_acceleration_limit = 4.8f;
    float vertical_acceleration_limit = 3.4f;
    float horizontal_speed;
    float horizontal_error;
    float desired_yaw;
    float desired_roll;
    float desired_pitch;
    float roll;
    float pitch;
    float tilt_compensation;
    float total_thrust;
    float maximum_residual = 0.0f;
    int mode_code = (int)floorf(input[16] + 0.5f);
    size_t row;
    size_t column;
    size_t k;
    bool solved;

    if (input == NULL || output == NULL) {
        return false;
    }

    if (mode_code == 3 || mode_code == 4) {
        horizontal_limit = 9.5f;
        vertical_limit = 2.8f;
        horizontal_acceleration_limit = 2.8f;
        vertical_acceleration_limit = 2.7f;
    } else if (mode_code == 5 || mode_code == 6) {
        horizontal_limit = 6.5f;
        vertical_limit = 2.0f;
    }

    for (row = 0u; row < 3u; ++row) {
        position_error[row] = input[13u + row] - input[row];
        velocity_command[row] = position_gain[row] * position_error[row];
    }
    horizontal_speed = sqrtf(velocity_command[0] * velocity_command[0]
        + velocity_command[1] * velocity_command[1]);
    if (horizontal_speed > horizontal_limit) {
        float scale = horizontal_limit / horizontal_speed;
        velocity_command[0] *= scale;
        velocity_command[1] *= scale;
    }
    velocity_command[2] = clampf_local(
        velocity_command[2], -vertical_limit, vertical_limit);

    for (row = 0u; row < 3u; ++row) {
        acceleration_command[row] = velocity_gain[row]
            * (velocity_command[row] - input[3u + row]);
    }
    acceleration_command[0] = clampf_local(acceleration_command[0],
        -horizontal_acceleration_limit, horizontal_acceleration_limit);
    acceleration_command[1] = clampf_local(acceleration_command[1],
        -horizontal_acceleration_limit, horizontal_acceleration_limit);
    acceleration_command[2] = clampf_local(acceleration_command[2],
        -vertical_acceleration_limit, vertical_acceleration_limit);

    q[0] = input[6];
    q[1] = input[7];
    q[2] = input[8];
    q[3] = input[9];
    quaternion_normalise(q);
    horizontal_error = sqrtf(position_error[0] * position_error[0]
        + position_error[1] * position_error[1]);
    if (horizontal_error > 1.0f) {
        desired_yaw = atan2f(position_error[1], position_error[0]);
    } else {
        desired_yaw = atan2f(
            2.0f * (q[0] * q[3] + q[1] * q[2]),
            1.0f - 2.0f * (q[2] * q[2] + q[3] * q[3]));
    }

    desired_roll = clampf_local(
        -acceleration_command[1] / gravity, -maximum_tilt, maximum_tilt);
    desired_pitch = clampf_local(
        acceleration_command[0] / gravity, -maximum_tilt, maximum_tilt);
    euler_to_quaternion(desired_roll, desired_pitch, desired_yaw, desired_q);
    q_conjugate[0] = q[0];
    q_conjugate[1] = -q[1];
    q_conjugate[2] = -q[2];
    q_conjugate[3] = -q[3];
    quaternion_multiply(q_conjugate, desired_q, q_error);
    if (q_error[0] < 0.0f) {
        for (row = 0u; row < 4u; ++row) {
            q_error[row] = -q_error[row];
        }
    }
    for (row = 0u; row < 3u; ++row) {
        attitude_error[row] = 2.0f * q_error[1u + row];
    }
    roll = atan2f(
        2.0f * (q[0] * q[1] + q[2] * q[3]),
        1.0f - 2.0f * (q[1] * q[1] + q[2] * q[2]));
    pitch = asinf(clampf_local(
        2.0f * (q[0] * q[2] - q[3] * q[1]), -1.0f, 1.0f));
    tilt_compensation = fmaxf(0.55f, cosf(roll) * cosf(pitch));
    total_thrust = mass * (gravity + acceleration_command[2])
        / tilt_compensation;
    requested_wrench[0] = clampf_local(total_thrust, 0.0f, 136.0f);
    for (row = 0u; row < 3u; ++row) {
        requested_wrench[1u + row] = attitude_gain[row]
            * attitude_error[row] - rate_gain[row] * input[10u + row];
    }

    for (column = 0u; column < 4u; ++column) {
        effectiveness[column] = clampf_local(input[17u + column], 0.55f, 1.15f);
        previous_thrust[column] = fmaxf(input[21u + column], 0.0f);
        for (row = 0u; row < 4u; ++row) {
            a_matrix[row][column] = b_matrix[row][column]
                * effectiveness[column];
        }
    }

    for (row = 0u; row < 4u; ++row) {
        for (column = 0u; column < 4u; ++column) {
            float sum = 0.0f;
            for (k = 0u; k < 4u; ++k) {
                sum += a_matrix[k][row] * wrench_weight[k]
                    * a_matrix[k][column];
            }
            lhs[row][column] = sum;
            if (row == column) {
                lhs[row][column] += regularisation;
            }
        }
        rhs[row] = regularisation * previous_thrust[row];
        for (k = 0u; k < 4u; ++k) {
            rhs[row] += a_matrix[k][row] * wrench_weight[k]
                * requested_wrench[k];
        }
    }

    solved = solve_4x4(lhs, rhs, raw_thrust);
    if (!solved) {
        memset(output, 0, sizeof(float) * AURORA_AVIONICS_OUTPUT_COUNT);
        if (diagnostics != NULL) {
            diagnostics->calls += 1u;
            diagnostics->solver_failures += 1u;
        }
        return false;
    }

    for (column = 0u; column < 4u; ++column) {
        thrust[column] = clampf_local(raw_thrust[column], 0.0f, 34.0f);
        output[10u + column] = sqrtf(thrust[column] / thrust_coefficient);
    }
    for (row = 0u; row < 4u; ++row) {
        float achieved = 0.0f;
        for (column = 0u; column < 4u; ++column) {
            achieved += a_matrix[row][column] * thrust[column];
        }
        residual[row] = requested_wrench[row] - achieved;
        if (fabsf(residual[row]) > maximum_residual) {
            maximum_residual = fabsf(residual[row]);
        }
    }

    for (row = 0u; row < 3u; ++row) {
        output[row] = velocity_command[row];
        output[3u + row] = acceleration_command[row];
    }
    for (row = 0u; row < 4u; ++row) {
        output[6u + row] = requested_wrench[row];
        output[14u + row] = residual[row];
    }

    if (diagnostics != NULL) {
        diagnostics->calls += 1u;
        if (maximum_residual > diagnostics->maximum_wrench_residual) {
            diagnostics->maximum_wrench_residual = maximum_residual;
        }
    }
    return true;
}

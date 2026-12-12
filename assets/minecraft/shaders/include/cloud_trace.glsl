#ifndef CLOUD_TRACE_GLSL
#define CLOUD_TRACE_GLSL

#include <minecraft:globals.glsl>
#include <minecraft:cloud_layers.glsl>

const float LAYER_BOTTOM[LAYER_COUNT] = float[](320.0, 448.0);
const float LAYER_ALPHA[LAYER_COUNT] = float[](0.5, 0.25);

const vec3 CELL_SIZE = vec3(12.0, 10.0, 12.0);
const float STORY_ALPHA = 0.8;
const float STORY_FADE_TOP = 0.8;

const float PATTERN_BLOCKS = float(MASK_HEIGHT) * CELL_SIZE.z;
const int MAX_STEPS = 160;
const float FADE_START = 200;
const float FADE_END = 1500.0;

float face_alpha(int layer, float h, float t) {
    float height = max(0.0, STORY_FADE_TOP - h / CELL_SIZE.y);
    return LAYER_ALPHA[layer] * STORY_ALPHA * height * (1.0 - smoothstep(FADE_START, FADE_END, t));
}

float trace_layer(int layer, vec3 rd) {
    float bottom = LAYER_BOTTOM[layer];
    float camY = float(CameraBlockPos.y) - CameraOffset.y;
    if (rd.y <= 0.0 || camY >= bottom) return 0.0;
    float tEnter = (bottom - camY) / rd.y;
    if (tEnter > FADE_END) return 0.0;
    float tExit = min((bottom + CELL_SIZE.y * STORY_FADE_TOP - camY) / rd.y, FADE_END);

    vec2 dir = rd.xz / CELL_SIZE.xz;
    if (abs(dir.x) < 1e-6) dir.x = 1e-6;
    if (abs(dir.y) < 1e-6) dir.y = 1e-6;
    float width = float(LAYER_WIDTH[layer]);
    vec2 camXZ = vec2(mod(float(CameraBlockPos.x), width * CELL_SIZE.x), mod(float(CameraBlockPos.z), PATTERN_BLOCKS)) - CameraOffset.xz;
    vec2 origin = camXZ / CELL_SIZE.xz + vec2(width * GameTime, 0.0);
    vec2 p = origin + dir * tEnter;
    ivec2 cell = ivec2(floor(p));
    ivec2 stepDir = ivec2(sign(dir));
    vec2 invDir = 1.0 / dir;
    vec2 tDelta = abs(invDir);
    vec2 tMax = tEnter + (vec2(cell) + max(vec2(stepDir), vec2(0.0)) - p) * invDir;

    float t = tEnter;
    float remaining = 1.0;
    bool inside = false;
    for (int i = 0; i < MAX_STEPS; i++) {
        bool solid = cloud_cell(layer, cell.x, cell.y);
        if (solid && !inside) remaining *= 1.0 - face_alpha(layer, camY + rd.y * t - bottom, t);
        inside = solid;
        if (tMax.x < tMax.y) {
            t = tMax.x;
            tMax.x += tDelta.x;
            cell.x += stepDir.x;
        } else {
            t = tMax.y;
            tMax.y += tDelta.y;
            cell.y += stepDir.y;
        }
        if (t > tExit) break;
    }
    return 1.0 - remaining;
}

float cloud_transmittance(vec3 rd) {
    float remaining = 1.0;
    for (int i = 0; i < LAYER_COUNT; i++) {
        remaining *= 1.0 - trace_layer(i, rd);
    }
    return remaining;
}

#endif

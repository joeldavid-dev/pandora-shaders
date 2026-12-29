// Movimiento de plantas por viento. Requiere glow.glsl (IDs).
vec3 wavingOffset(int id, vec3 wp, bool top) {
    float t = frameTimeCounter;
    float wind = sin(t * 1.6 + wp.x * 0.35 + wp.z * 0.25) * 0.6 + sin(t * 2.7 + wp.x * 0.9 - wp.z * 0.6) * 0.4;
    float gust = 0.6 + 0.4 * sin(t * 0.3 + wp.x * 0.02 + wp.z * 0.015);
    vec2 dv = vec2(wind, sin(t * 1.9 + wp.z * 0.4 + wp.x * 0.2) * 0.5) * gust;
    vec3 off = vec3(0.0);

    if (id == ID_PLANT || id == ID_FLOWER || id == ID_BUSH || id == ID_FIREFLY_BUSH) {
        if (top) off.xz = dv * 0.10;
    } else if (id == ID_TALL_LOWER) {
        if (top) off.xz = dv * 0.06;
    } else if (id == ID_TALL_UPPER) {
        off.xz = dv * (top ? 0.14 : 0.06);
    } else if (id == ID_LEAVES) {
        off = vec3(dv.x, wind * 0.3, dv.y) * 0.035;
    } else if (id == ID_VINE) {
        off.xz = dv * 0.05;
    } else if (id == ID_AQUATIC) {
        off.xz = vec2(sin(t * 1.2 + wp.y * 0.8 + wp.x), cos(t * 1.0 + wp.y * 0.7 + wp.z)) * 0.07;
    }
    return off * WAVING_STRENGTH;
}

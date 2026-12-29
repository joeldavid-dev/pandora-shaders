// Materiales: codificación de normales, reflectividad por bloque y superficies mojadas.
// colortex4: rg = normal mundo (octaédrica), b = reflectividad, a = rugosidad*0.5 (+0.5 si es metal)

vec2 encodeNormal(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 e = n.y >= 0.0 ? n.xz : (1.0 - abs(n.zx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.z >= 0.0 ? 1.0 : -1.0);
    return e * 0.5 + 0.5;
}
vec3 decodeNormal(vec2 e) {
    e = e * 2.0 - 1.0;
    vec3 n = vec3(e.x, 1.0 - abs(e.x) - abs(e.y), e.y);
    float t = saturate(-n.y);
    n.x += n.x >= 0.0 ? -t : t;
    n.z += n.z >= 0.0 ? -t : t;
    return normalize(n);
}
vec4 encodeMaterial(vec3 n, float refl, float rough, bool metal) {
    return vec4(encodeNormal(n), saturate(refl), saturate(rough) * 0.49 + (metal ? 0.5 : 0.0));
}

#ifndef ID_TRANSLUCENT
#define ID_TRANSLUCENT 10031
#endif
#define ID_GLASS     10032
#define ID_STAINED_GLASS 10033
#define ID_METAL     10050
#define ID_POLISHED  10051

// Propiedades base: x = reflectividad, y = rugosidad, z = metal (0/1)
vec3 materialProps(int id) {
    #ifdef GLASS_REFL
    if (id == ID_GLASS || id == ID_STAINED_GLASS || id == ID_TRANSLUCENT) return vec3(0.9, 0.02, 0.0);
    #endif
    #ifdef METAL_REFL
    if (id == ID_METAL) return vec3(0.75, 0.18, 1.0);
    #endif
    #ifdef POLISHED_REFL
    if (id == ID_POLISHED) return vec3(0.55, 0.12, 0.0);
    #endif
    return vec3(0.0, 1.0, 0.0);
}

// Humedad por lluvia: solo bajo cielo abierto, más en caras superiores y en "charcos".
float wetAmount(vec3 wp, vec3 N, float skyLight) {
    #if defined RAIN_REFL && !defined DIM_NETHER && !defined DIM_END
    float w = wetness * smoothstep(0.86, 0.96, skyLight);
    if (w <= 0.001) return 0.0;
    w *= mix(0.30, 1.0, smoothstep(0.3, 0.8, N.y));
    float puddle = smoothstep(0.30, 0.70, fbm2(wp.xz * 0.22, 3));
    return w * mix(0.45, 1.0, puddle) * WET_STRENGTH;
    #else
    return 0.0;
    #endif
}

// Ondas de gotas de lluvia en superficies horizontales mojadas (perturba la normal)
vec3 rainRipples(vec3 wp, vec3 N, float wet) {
    if (wet < 0.05 || N.y < 0.7 || rainStrength < 0.05) return N;
    vec2 grad = vec2(0.0);
    for (int k = 0; k < 2; k++) {
        vec2 p = wp.xz * 1.6 + float(k) * 0.37;
        vec2 cell = floor(p);
        vec2 h = hash22(cell + float(k) * 17.0);
        float t = fract(frameTimeCounter * 0.9 + h.x);
        vec2 d = fract(p) - 0.2 - 0.6 * h;
        float r = length(d);
        float ring = sin((r - t * 0.55) * 40.0) * exp(-r * 6.0) * (1.0 - t) * smoothstep(0.0, 0.05, t * 0.55 - r + 0.05);
        grad += normalize(d + 1e-4) * ring;
    }
    vec3 n = N + vec3(grad.x, 0.0, grad.y) * 0.35 * wet * rainStrength;
    return normalize(n);
}

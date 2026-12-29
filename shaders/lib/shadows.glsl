// Sombras: PCF en disco de Vogel, penumbra variable y sombras de color.
// Solo usa comparaciones por hardware (sampler2DShadow), sin leer la profundidad cruda.
#if defined SHADOWS && !defined DIM_NETHER && !defined DIM_END
uniform sampler2DShadow shadowtex0;   // opacos + translúcidos
uniform sampler2DShadow shadowtex1;   // solo opacos
uniform sampler2D shadowcolor0;       // color de los translúcidos
#endif

vec2 vogelDisk(int i, int n, float phi) {
    float r = sqrt((float(i) + 0.5) / float(n));
    float a = float(i) * 2.39996323 + phi;
    return vec2(cos(a), sin(a)) * r;
}

// Devuelve la luz que llega (rgb) teniendo en cuenta sombras y vidrio tintado.
vec3 getShadow(vec3 clip, float ndl) {
    #if defined SHADOWS && !defined DIM_NETHER && !defined DIM_END
    if (ndl <= 0.0) return vec3(0.0);
    vec3 p = clip;
    p.xy = distortShadow(p.xy);
    p = p * 0.5 + 0.5;
    if (p.x <= 0.0 || p.x >= 1.0 || p.y <= 0.0 || p.y >= 1.0 || p.z >= 1.0) return vec3(1.0);
    p.z -= 0.00025;

    vec2 texel = 1.0 / vec2(textureSize(shadowtex0, 0));
    float phi = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * TAU;
    const float BLOCK = 1.0 / 256.0;   // ~1 bloque en profundidad de sombra

    // Distancia aproximada al bloqueador: el menor desfase con el que el punto queda iluminado
    float radius = 1.0;
    #ifdef SHADOW_PENUMBRA
    float blocker = 24.0;
    if (texture(shadowtex1, vec3(p.xy, p.z - 16.0 * BLOCK)) > 0.5) blocker = 16.0;
    if (texture(shadowtex1, vec3(p.xy, p.z -  6.0 * BLOCK)) > 0.5) blocker = 6.0;
    if (texture(shadowtex1, vec3(p.xy, p.z -  2.0 * BLOCK)) > 0.5) blocker = 2.0;
    if (texture(shadowtex1, vec3(p.xy, p.z -  0.5 * BLOCK)) > 0.5) blocker = 0.5;
    radius = clamp(0.8 + blocker * 0.30, 0.8, 7.0);
    #endif
    radius *= SHADOW_SOFTNESS;

    float sAll = 0.0, sOpaque = 0.0;
    for (int i = 0; i < SHADOW_SAMPLES; i++) {
        vec2 off = vogelDisk(i, SHADOW_SAMPLES, phi) * radius * texel;
        sAll += texture(shadowtex0, vec3(p.xy + off, p.z));
        #ifdef COLORED_SHADOWS
        sOpaque += texture(shadowtex1, vec3(p.xy + off, p.z));
        #endif
    }
    sAll /= float(SHADOW_SAMPLES);

    #ifdef COLORED_SHADOWS
    sOpaque /= float(SHADOW_SAMPLES);
    vec4 sc = texture(shadowcolor0, p.xy);
    vec3 tint = mix(vec3(1.0), toLinear(sc.rgb) * 1.2, saturate(sc.a * 1.3));
    return vec3(sAll) + max(sOpaque - sAll, 0.0) * tint;
    #else
    return vec3(sAll);
    #endif
    #else
    return vec3(1.0);
    #endif
}

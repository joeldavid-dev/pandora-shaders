#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"
#include "/lib/glow.glsl"

// =====================================================================
#ifdef VSH
// =====================================================================
in vec4 mc_Entity;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 playerPos;
out vec3 normalW;
out vec3 shadowClip;
flat out int blockId;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord  = clamp(lmcoord * 33.05 / 32.0 - 1.05 / 32.0, 0.0, 1.0);
    glcolor  = gl_Color;
    blockId  = int(mc_Entity.x + 0.5);

    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    playerPos = (gbufferModelViewInverse * viewPos).xyz;
    normalW = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    gl_Position = gl_ProjectionMatrix * viewPos;

    vec3 sp = playerPos + normalW * (0.03 + length(playerPos) * 0.0016);
    shadowClip = (shadowProjection * (shadowModelView * vec4(sp, 1.0))).xyz;
}
#endif

// =====================================================================
#ifdef FSH
// =====================================================================
uniform sampler2D gtexture;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 playerPos;
in vec3 normalW;
in vec3 shadowClip;
flat in int blockId;

uniform sampler2D colortex7;   // estado del jugador (rapidez, chapuzón), escrito en composite

#include "/lib/lighting.glsl"
#include "/lib/shadows.glsl"
#include "/lib/sky.glsl"
#include "/lib/material.glsl"

/* RENDERTARGETS: 0,1,2,4 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outData;
layout(location = 2) out vec4 outPos;
layout(location = 3) out vec4 outMat;

float waveHeight(vec2 p, float t) {
    float h = 0.0;
    h += vnoise2(p * 0.45 + vec2(t * 0.35, t * 0.20)) * 0.50;
    h += vnoise2(p * 1.10 - vec2(t * 0.45, -t * 0.30)) * 0.28;
    h += vnoise2(rot2(0.8) * p * 2.60 + vec2(t * 0.80, 0.0)) * 0.14;
    h += vnoise2(p * 5.50 + vec2(0.0, t * 1.1)) * 0.06;
    return h;
}

// Olas circulares alrededor del jugador al entrar y moverse en el agua.
// Devuelve xy = gradiente de altura (xz), z = cresta (0..1), w = altura con signo.
vec4 playerRipples(vec3 wp, float t) {
    #ifdef DIM_NETHER
    return vec4(0.0);
    #endif
    if (WATER_RIPPLES <= 0.0) return vec4(0.0);
    vec4 st = texelFetch(colortex7, ivec2(TRAIL_RES + 1, 0), 0);
    if (st.a < 0.5) return vec4(0.0);
    float energy = saturate(smoothstep(0.3, 3.5, st.r) + st.g);
    if (energy < 0.01) return vec4(0.0);
    // Solo si la superficie está a la altura del cuerpo del jugador
    float bodyY = eyePosition.y - 1.0;
    float nearY = 1.0 - smoothstep(1.2, 2.2, abs(wp.y - bodyY));
    vec2 rel = wp.xz - eyePosition.xz;
    float d = length(rel);
    float A = energy * nearY * WATER_RIPPLES * exp(-d * 0.35) * smoothstep(9.0, 5.0, d);
    if (A < 0.001) return vec4(0.0);
    float k = 3.6, w = 6.0;
    float ph = k * d - w * t;
    float env = smoothstep(0.0, 0.6, d);                 // sin pico justo bajo el jugador
    float amp = A * env;
    // Onda algo picuda (crestas estrechas, valles anchos) como el agua real
    float sw = sin(ph);
    float hgt = amp * (sw + 0.35 * sw * sw);
    float dh = amp * cos(ph) * (1.0 + 0.7 * sw) * k * 0.16;
    vec2 grad = rel / max(d, 1e-3) * dh;
    float crest = amp * smoothstep(0.6, 1.0, sw);
    return vec4(grad, crest, hgt);
}

// Relieve del vidrio rugoso: lomas suaves + grano pixelado de 1/16 de bloque.
vec3 roughGlassNormal(vec3 N, vec3 wp) {
    vec3 an = abs(N);
    vec2 f = an.y > 0.5 ? wp.xz : (an.x > 0.5 ? wp.zy : wp.xy);
    vec3 T = an.y > 0.5 ? vec3(1.0, 0.0, 0.0) : (an.x > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
    vec3 B = an.y > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
    vec2 px = floor(f * 16.0) / 16.0;
    vec2 lump = vec2(vnoise2(px * 3.0), vnoise2(px * 3.0 + 17.3)) - 0.5;
    vec2 grain = hash22(floor(f * 16.0)) - 0.5;
    vec2 o = (lump * 0.55 + grain * 0.25) * GLASS_ROUGH_STRENGTH;
    return normalize(N + T * o.x + B * o.y);
}

void main() {
    vec4 tex = texture(gtexture, texcoord);
    vec4 albedo = tex * glcolor;
    outPos = vec4(playerPos, 1.0);
    vec3 wp = playerPos + cameraPosition;
    vec3 N = normalize(normalW);
    vec3 sunDirW = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    vec3 lightDirW = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    #if defined DIM_NETHER || defined DIM_END
    float night = 1.0;
    #else
    float night = nightFactor(sunDirW);
    #endif
    float day = dayFactor(sunDirW);

    if (blockId == ID_WATER) {
        float t = frameTimeCounter;
        // Normal de olas procedural
        vec3 Nw = N;
        float ripCrest = 0.0;
        float ripShade = 0.0;
        if (N.y > 0.5) {
            float e = 0.08;
            float h0 = waveHeight(wp.xz, t);
            float hx = waveHeight(wp.xz + vec2(e, 0.0), t);
            float hz = waveHeight(wp.xz + vec2(0.0, e), t);
            float k = 0.9 * WATER_WAVES;
            Nw = normalize(vec3(-(hx - h0) / e * k, 1.0, -(hz - h0) / e * k));
            Nw = rainRipples(wp, Nw, rainStrength);
            vec4 pr = playerRipples(wp, t);
            Nw = normalize(Nw + vec3(-pr.x, 0.0, -pr.y) * WATER_RIPPLES);
            ripCrest = pr.z;
            // Lado de la ola que mira a la luz más claro, el opuesto más oscuro
            vec2 lxz = normalize(lightDirW.xz + vec2(1e-4));
            ripShade = dot(-pr.xy, lxz) * 1.6 + pr.w * 0.25;
        }
        vec3 V = normalize(playerPos);
        float ndv = saturate(dot(Nw, -V));
        float F = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);
        if (isEyeInWater == 1) F *= 0.3;

        vec3 R = reflect(V, Nw);
        R.y = abs(R.y);
        vec3 shadow = getShadow(shadowClip, dot(N, lightDirW));
        vec3 refl = skyBase(R, sunDirW) * (0.15 + 0.85 * lmcoord.y * lmcoord.y);
        refl += lightColorAt(sunDirW) * pow(saturate(dot(R, lightDirW)), 400.0) * 25.0 * shadow;

        // Color del agua: turquesa profundo, teñido por el bioma
        vec3 biome = toLinear(glcolor.rgb);
        vec3 deep = mix(vec3(0.006, 0.060, 0.085), biome * 0.08, 0.35);
        vec3 lit = computeLighting(vec3(1.0), N, lmcoord, shadow, false, sunDirW, playerPos);
        vec3 body = deep * lit * 1.1 * max(1.0 + ripShade, 0.25);

        // Plancton bioluminiscente pixelado: píxeles sueltos de 1/16 de bloque que
        // derivan a saltos, agrupados en bancos que aparecen y desaparecen.
        vec2 drift = vec2(t * 0.06, t * 0.035);
        vec2 pc = floor((wp.xz + drift) * 16.0);
        float ph = hash12(pc);
        float school = smoothstep(0.55, 0.80, vnoise2(pc / 16.0 * 0.30 + t * 0.015));
        float tw = 0.5 + 0.5 * sin(t * (1.0 + 2.0 * fract(ph * 31.0)) + ph * 50.0);
        float speck = step(0.988, ph) * school * tw;
        float veil = smoothstep(0.50, 0.80, fbm2(pc / 16.0 * 0.15 + t * 0.03, 3));
        vec3 plankton = vec3(0.08, 0.70, 1.00) * speck * 1.1 + vec3(0.00, 0.20, 0.30) * veil * 0.12;
        plankton *= max(night, (1.0 - lmcoord.y) * 0.6) * WATER_PLANKTON;
        // Las crestas de las olas del jugador se iluminan un poco de noche
        plankton += vec3(0.10, 0.85, 0.90) * ripCrest * 0.10 * night;

        float a = WATER_ALPHA;
        float alpha = mix(a, 1.0, F);
        vec3 col = (body * a * (1.0 - F) + refl * F + plankton) / max(alpha, 0.01);
        // Espuma clara en las crestas de las olas del jugador (visible de día)
        vec3 foam = (ambientColorAt(sunDirW) * 1.2 + lightColorAt(sunDirW) * shadow * 0.35) * (0.15 + 0.85 * lmcoord.y);
        float fa = saturate(ripCrest * 0.55);
        col = mix(col, foam, fa);
        alpha = mix(alpha, 1.0, fa * 0.8);
        outColor = vec4(col, alpha);
        outData = vec4(lmcoord.y, saturate(luma(plankton)), float(MAT_WATER) / 255.0, 1.0);
        outMat = encodeMaterial(Nw, 1.0, 0.0, false);
    } else {
        // Vidrio (transparente y tintado), hielo, slime, miel, etc.
        bool isGlass = blockId == ID_GLASS || blockId == ID_STAINED_GLASS;
        #ifdef GLASS_ROUGH
        if (blockId == ID_GLASS && albedo.a < 0.1) {
            // El centro del vidrio transparente es invisible: se le da una superficie
            // esmerilada tenue para que se vean el relieve y la distorsión.
            albedo = vec4(0.86, 0.93, 0.96, 0.14);
        }
        #endif
        if (albedo.a < 0.02) discard;
        vec3 alb = toLinear(albedo.rgb);
        vec3 shadow = getShadow(shadowClip, dot(N, lightDirW));
        #ifdef GLASS_ROUGH
        if (isGlass) N = roughGlassNormal(N, wp);
        #endif
        vec3 col = computeLighting(alb, N, lmcoord, shadow, false, sunDirW, playerPos);
        vec3 V = normalize(playerPos);
        vec3 props = materialProps(blockId);
        col += specularHighlight(N, V, shadow, props.y, props.x, sunDirW);
        #ifndef REFLECTIONS
        float F = 0.04 + 0.96 * pow(1.0 - saturate(dot(N, -V)), 5.0);
        col += skyBase(reflect(V, N), sunDirW) * F * lmcoord.y * 0.5;
        #endif
        outColor = vec4(col, albedo.a);
        #ifdef GLASS_ROUGH
        int gmat = isGlass ? MAT_GLASS : MAT_NONE;
        #else
        int gmat = MAT_NONE;
        #endif
        outData = vec4(lmcoord.y, 0.0, float(gmat) / 255.0, 1.0);
        outMat = encodeMaterial(N, props.x * REFL_STRENGTH, props.y, false);
    }
}
#endif

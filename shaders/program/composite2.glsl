// Rastro fluorescente (agua / pasto), niebla, esporas bioluminiscentes y efectos bajo el agua.
#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"

#ifdef VSH
out vec2 uv;
void main() {
    gl_Position = ftransform();
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
}
#endif

#ifdef FSH
uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex7;
in vec2 uv;

#include "/lib/sky.glsl"

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

// Intensidad del rastro en una posición del mundo (bilineal manual sobre el anillo)
float trailAt(vec3 wp) {
    vec2 g = wp.xz * TRAIL_SCALE - 0.5;
    vec2 f = fract(g);
    ivec2 i0 = ivec2(floor(g));
    float s = 0.0;
    for (int k = 0; k < 4; k++) {
        ivec2 o = ivec2(k & 1, k >> 1);
        ivec2 c = i0 + o;
        vec4 v = texelFetch(colortex7, c & (TRAIL_RES - 1), 0);
        vec2 w = mod(floor(vec2(c) / float(TRAIL_RES)), 1024.0);
        float ok = (abs(v.b - w.x) < 0.5 && abs(v.a - w.y) < 0.5) ? 1.0 : 0.0;
        ok *= 1.0 - smoothstep(1.8, 2.8, abs(wp.y - v.g));
        float wgt = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
        s += v.r * ok * wgt;
    }
    return s;
}

// Esporas: recorrido DDA por una rejilla 3D, una espora por celda (algunas vacías)
vec3 spores(vec3 rd, float maxDist, float amount, bool water) {
    const float CS = 3.0;
    vec3 ro = cameraPosition / CS;
    rd = normalize(rd + 1e-5);
    vec3 cell = floor(ro);
    vec3 stepv = sign(rd);
    vec3 tDelta = abs(1.0 / rd);
    vec3 tMax = (stepv * (cell - ro) + stepv * 0.5 + 0.5) * tDelta;
    float tCur = 0.0;
    float t = frameTimeCounter;
    vec3 acc = vec3(0.0);
    for (int i = 0; i < 22; i++) {
        if (tCur * CS > maxDist) break;
        vec3 h = hash33(cell);
        if (h.x < 0.30 * amount) {
            vec3 drift = 0.16 * vec3(sin(t * 0.37 + h.y * TAU), sin(t * 0.23 + h.z * TAU), cos(t * 0.31 + h.x * TAU));
            vec3 sp = cell + 0.5 + (hash33(cell + 5.1) - 0.5) * 0.55 + drift;
            vec3 toS = sp - ro;
            float tt = dot(toS, rd);
            if (tt > 0.0 && tt * CS < maxDist) {
                float dist = tt * CS;
                float d = length(toS - rd * tt) * CS;
                float r = max(0.05 + 0.03 * h.y, dist * 0.0018);
                float core = exp(-d * d / (r * r));
                float halo = exp(-d * d / (r * r * 20.0)) * 0.12;
                float tw = 0.55 + 0.45 * sin(t * (1.0 + 2.0 * h.z) + h.y * 30.0);
                vec3 c = water ? mix(vec3(0.05, 0.9, 1.0), vec3(0.3, 1.0, 0.6), h.z)
                               : pandoraPalette(h.z * 0.55 + 0.02);
                acc += c * (core * 2.5 + halo) * tw / (1.0 + dist * 0.04);
            }
        }
        if (tMax.x < tMax.y && tMax.x < tMax.z) { cell.x += stepv.x; tCur = tMax.x; tMax.x += tDelta.x; }
        else if (tMax.y < tMax.z)               { cell.y += stepv.y; tCur = tMax.y; tMax.y += tDelta.y; }
        else                                    { cell.z += stepv.z; tCur = tMax.z; tMax.z += tDelta.z; }
    }
    return acc;
}

void main() {
    vec3 col = texture(colortex0, uv).rgb;
    vec4 data = texture(colortex1, uv);
    vec4 posData = texture(colortex2, uv);
    int mat = int(data.b * 255.0 + 0.5);

    // Dirección de visión desde la pantalla (para el cielo) y posición guardada por gbuffers
    vec4 vp = gbufferProjectionInverse * vec4(uv * 2.0 - 1.0, 1.0, 1.0);
    vec3 viewDirW = normalize(mat3(gbufferModelViewInverse) * (vp.xyz / vp.w));
    bool isSky = posData.a < 0.5;
    bool isHand = !isSky && mat == MAT_HAND;
    vec3 pp = isSky ? viewDirW * far * 2.0 : posData.xyz;
    vec3 wp = pp + cameraPosition;
    float dist = length(pp);
    vec3 dir = isSky ? viewDirW : normalize(pp);

    #if defined DIM_NETHER || defined DIM_END
    float night = 1.0;
    vec3 s = vec3(0.0, 1.0, 0.0);
    #else
    vec3 s = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    float night = nightFactor(s);
    #endif
    float eyeSky = float(eyeBrightnessSmooth.y) / 240.0;
    float t = frameTimeCounter;

    // ---------------- Rastro fluorescente ----------------
    if (!isSky && !isHand && TRAIL_GLOW > 0.0) {
        if (mat == MAT_WATER) {
            float v = trailAt(wp);
            if (v > 0.001) {
                float sparkle = 0.55 + 0.9 * smoothstep(0.55, 0.9, vnoise3(vec3(wp.xz * 5.0, t * 1.5)));
                float ripple = 0.75 + 0.25 * sin(length(wp.xz - eyePosition.xz) * 6.0 - t * 5.0);
                vec3 gc = mix(vec3(0.05, 0.55, 1.0), vec3(0.45, 1.0, 1.0), v * v);
                col += gc * v * sparkle * ripple * 2.2 * TRAIL_GLOW * (0.35 + 0.65 * night);
            }
        } else if (mat == MAT_GRASS && STYLE_MODE == 0) {   // el modo terrícola solo conserva el rastro en el agua
            float v = trailAt(wp);
            if (v > 0.001) {
                float spots = 0.5 + smoothstep(0.5, 0.85, vnoise3(wp * 5.0 + t * 0.3));
                vec3 gc = vec3(0.10, 0.95, 0.85);   // turquesa
                col += gc * v * spots * 0.9 * TRAIL_GLOW * night;
            }
        }
    }

    // ---------------- Niebla ----------------
    if (!isSky && !isHand && mat != MAT_CLOUD) {
        #if defined DIM_NETHER
        vec3 fc = toLinear(fogColor) * 0.6;
        float f = 1.0 - exp(-dist * 0.012 * FOG_DENSITY);
        col = mix(col, fc, max(f, smoothstep(far * 0.5, far, dist)));
        #elif defined DIM_END
        float f = smoothstep(far * 0.4, far, dist);
        col = mix(col, vec3(0.015, 0.008, 0.03), f);
        #else
        if (isEyeInWater == 0) {
            vec3 fd = normalize(vec3(dir.x, max(dir.y, 0.03), dir.z));
            vec3 skyF = skyBase(fd, s);
            vec3 caveF = vec3(0.010, 0.012, 0.022);
            vec3 fogC = mix(caveF, skyF, max(eyeSky, data.r * 0.5));
            float hFall = exp(-max(wp.y - 64.0, 0.0) / 90.0);
            float atmos = (1.0 - exp(-dist * 0.0016 * FOG_DENSITY * (1.0 + rainStrength * 4.0))) * hFall;
            float border = smoothstep(far * 0.6, far * 0.98, dist);
            col = mix(col, fogC, saturate(max(atmos * 0.85, border)));

            // Bruma baja nocturna (teñida por la bioluminiscencia)
            float mist = exp(-max(wp.y - 62.0, 0.0) * 0.18) * (1.0 - exp(-dist * 0.02));
            mist *= night * eyeSky * FOG_DENSITY * (0.6 + 0.4 * fbm2(wp.xz * 0.05 + t * 0.02, 3));
            col = mix(col, vec3(0.010, 0.030, 0.045), saturate(mist * 0.7));
        }
        #endif
    }

    // ---------------- Bajo el agua / lava / nieve en polvo ----------------
    if (isEyeInWater == 1) {
        vec3 lightAmb = mix(vec3(0.002, 0.006, 0.010), vec3(0.02, 0.09, 0.12), dayFactor(s)) * (0.3 + 0.7 * eyeSky);
        float f = 1.0 - exp(-min(dist, far) * 0.07);
        col = mix(col * vec3(0.55, 0.85, 1.0), lightAmb, f);

        // Estela volumétrica: el agua alrededor del jugador se ilumina al nadar
        if (TRAIL_GLOW > 0.0) {
            float maxD = min(dist, 10.0);
            vec3 acc = vec3(0.0);
            for (int i = 0; i < 10; i++) {
                float st = (float(i) + 0.5) / 10.0 * maxD;
                vec3 sp = cameraPosition + dir * st;
                float v = trailAt(sp);
                float n = smoothstep(0.45, 0.85, vnoise3(sp * 3.0 + t * 0.6));
                acc += vec3(0.05, 0.65, 1.0) * v * (0.25 + n * 1.5);
            }
            col += acc / 10.0 * maxD * 0.18 * TRAIL_GLOW;
        }
        #ifdef SPORES
        col += spores(dir, min(dist, 24.0), SPORE_AMOUNT * 0.9, true) * (0.4 + 0.6 * night) * WATER_PLANKTON;
        #endif
    } else if (isEyeInWater == 2) {
        col = mix(col, vec3(1.0, 0.25, 0.02) * 1.5, 1.0 - exp(-dist * 0.6));
    } else if (isEyeInWater == 3) {
        col = mix(col, vec3(0.6, 0.75, 0.9), 1.0 - exp(-dist * 0.5));
    } else {
        #ifdef SPORES
        #if defined DIM_NETHER
        float sporeAmt = SPORE_AMOUNT * 0.6;
        #else
        float sporeAmt = SPORE_AMOUNT * night * (1.0 - rainStrength) * (0.25 + 0.75 * smoothstep(0.2, 0.7, eyeSky));
        #endif
        if (sporeAmt > 0.01 && !isHand) col += spores(dir, min(dist, 54.0), sporeAmt, false);
        #endif
    }

    // Ceguera / oscuridad
    float blind = max(blindness, darknessFactor);
    col *= 1.0 - blind * smoothstep(2.0, 10.0, dist);

    outColor = vec4(col, 1.0);
}
#endif

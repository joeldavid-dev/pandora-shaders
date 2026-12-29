// Reflejos en pantalla (SSR) para agua, vidrio, metales, bloques pulidos y superficies mojadas.
// Si el rayo no encuentra nada en pantalla, se usa el cielo como respaldo.
#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"
#include "/lib/glow.glsl"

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
uniform sampler2D colortex4;
in vec2 uv;

#include "/lib/sky.glsl"
#include "/lib/material.glsl"

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

vec3 toView(vec3 pp) { return (gbufferModelView * vec4(pp, 1.0)).xyz; }
vec2 toScreen(vec3 v) { vec4 c = gbufferProjection * vec4(v, 1.0); return c.xy / c.w * 0.5 + 0.5; }
bool onScreen(vec2 p) { return p.x >= 0.0 && p.x <= 1.0 && p.y >= 0.0 && p.y <= 1.0; }

// Profundidad (z de vista) de la escena en un punto de la pantalla; -1e6 si es cielo
float sceneZ(vec2 p) {
    vec4 q = texture(colortex2, p);
    return q.a < 0.5 ? -1e6 : toView(q.xyz).z;
}

// Devuelve rgb del impacto y en .a la confianza (0 = sin impacto)
vec4 traceSSR(vec3 P, vec3 R, float jitter) {
    float stepLen = 0.15 + length(P) * 0.025;
    vec3 S = P + R * stepLen * jitter;
    vec3 prev = P;
    for (int i = 0; i < REFL_QUALITY; i++) {
        prev = S;
        S += R * stepLen;
        stepLen *= 1.18;
        if (S.z > -near) break;
        vec2 suv = toScreen(S);
        if (!onScreen(suv)) break;
        float qz = sceneZ(suv);
        float diff = qz - S.z;                  // > 0: el rayo pasó detrás de una superficie
        if (diff > 0.0 && diff < stepLen * 2.5 + 0.4) {
            // Refinamiento binario
            vec3 a = prev, b = S;
            for (int k = 0; k < 5; k++) {
                vec3 m = (a + b) * 0.5;
                if (sceneZ(toScreen(m)) - m.z > 0.0) b = m; else a = m;
            }
            vec2 huv = toScreen(b);
            vec2 edge = min(huv, 1.0 - huv);
            float fade = smoothstep(0.0, 0.08, min(edge.x, edge.y));
            return vec4(texture(colortex0, huv).rgb, fade);
        }
    }
    return vec4(0.0);
}

void main() {
    vec4 col = texture(colortex0, uv);

    #ifdef GLASS_ROUGH
    // Vidrio rugoso: desplaza lo que se ve a través según el relieve de la normal
    if (int(texture(colortex1, uv).b * 255.0 + 0.5) == MAT_GLASS) {
        float gd = length(texture(colortex2, uv).xyz);
        vec3 Ng = decodeNormal(texture(colortex4, uv).rg);
        vec3 an = abs(Ng);
        vec3 Nf = an.x > an.y && an.x > an.z ? vec3(sign(Ng.x), 0.0, 0.0)
                : an.y > an.z ? vec3(0.0, sign(Ng.y), 0.0) : vec3(0.0, 0.0, sign(Ng.z));
        vec3 dv = mat3(gbufferModelView) * (Ng - Nf);
        vec2 uv2 = uv + dv.xy * 0.035 * vec2(viewHeight / viewWidth, 1.0) / (1.0 + gd * 0.12);
        vec4 q = texture(colortex2, uv2);
        if (onScreen(uv2) && (q.a < 0.5 || length(q.xyz) >= gd - 0.05))
            col.rgb = texture(colortex0, uv2).rgb;
    }
    #endif

    #ifndef REFLECTIONS
    outColor = col; return;
    #else
    vec4 m4 = texture(colortex4, uv);
    vec4 pd = texture(colortex2, uv);
    float strength = m4.b;
    if (pd.a < 0.5 || strength < 0.01 || isEyeInWater == 1) { outColor = col; return; }

    vec4 data = texture(colortex1, uv);
    int mat = int(data.b * 255.0 + 0.5);
    bool metal = m4.a >= 0.5;
    float rough = (m4.a - (metal ? 0.5 : 0.0)) / 0.49;

    vec3 Nw = decodeNormal(m4.rg);
    vec3 Nv = normalize(mat3(gbufferModelView) * Nw);
    vec3 P = toView(pd.xyz);
    vec3 V = normalize(P);

    // Rugosidad: dispersa el rayo con ruido
    float n1 = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    vec3 jit = (hash33(vec3(gl_FragCoord.xy, float(frameCounter % 64))) - 0.5) * rough * 0.35;
    vec3 R = normalize(reflect(V, Nv) + jit);

    float F0 = metal ? 0.9 : (mat == MAT_WATER ? 0.02 : 0.04);
    float F = F0 + (1.0 - F0) * pow(1.0 - saturate(dot(-V, Nv)), 5.0);

    vec4 hit = traceSSR(P, R, n1);

    // Respaldo: cielo (solo bajo cielo abierto)
    vec3 Rw = mat3(gbufferModelViewInverse) * R;
    #if defined DIM_NETHER
    vec3 skyR = toLinear(fogColor) * 0.6;
    #elif defined DIM_END
    vec3 skyR = vec3(0.015, 0.008, 0.03);
    #else
    vec3 s = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    vec3 skyR = skyBase(normalize(vec3(Rw.x, abs(Rw.y), Rw.z)), s);
    #endif
    skyR *= data.r * data.r;
    vec3 refl = mix(skyR, hit.rgb, hit.a);

    if (mat == MAT_WATER) {
        // El agua ya trae el reflejo del cielo: solo se añade lo que el rayo encontró
        col.rgb = mix(col.rgb, hit.rgb, F * hit.a * 0.9);
    } else if (metal) {
        vec3 tint = col.rgb / (max(col.r, max(col.g, col.b)) + 1e-3);
        col.rgb = mix(col.rgb, refl * mix(vec3(1.0), tint, 0.85) * 1.4, strength * mix(0.55, 1.0, F));
    } else {
        col.rgb = mix(col.rgb, refl, saturate(strength * mix(0.08, 1.0, F)));
    }
    outColor = col;
    #endif
}
#endif

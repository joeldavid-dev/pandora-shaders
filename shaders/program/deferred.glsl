// Oclusión ambiental en pantalla (SSAO hemisférico) usando el buffer de posiciones.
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
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex4;
in vec2 uv;

#include "/lib/material.glsl"

/* RENDERTARGETS: 5 */
layout(location = 0) out vec4 outAO;

vec3 toView(vec3 pp) { return (gbufferModelView * vec4(pp, 1.0)).xyz; }
vec2 toScreen(vec3 v) { vec4 c = gbufferProjection * vec4(v, 1.0); return c.xy / c.w * 0.5 + 0.5; }

void main() {
    #ifndef AMBIENT_OCCLUSION
    outAO = vec4(1.0); return;
    #else
    vec4 pd = texture(colortex2, uv);
    int mat = int(texture(colortex1, uv).b * 255.0 + 0.5);
    if (pd.a < 0.5 || mat == MAT_HAND || mat == MAT_CLOUD) { outAO = vec4(1.0); return; }

    vec3 P = toView(pd.xyz);
    vec3 N = normalize(mat3(gbufferModelView) * decodeNormal(texture(colortex4, uv).rg));
    vec3 T = normalize(abs(N.y) < 0.99 ? cross(N, vec3(0.0, 1.0, 0.0)) : cross(N, vec3(1.0, 0.0, 0.0)));
    vec3 B = cross(N, T);

    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    float radius = AO_RADIUS;
    const int SAMPLES = AO_SAMPLES;
    float occ = 0.0;
    for (int i = 0; i < SAMPLES; i++) {
        float fi = (float(i) + noise) / float(SAMPLES);
        float a = float(i) * 2.39996323 + noise * TAU;
        float z = 0.15 + 0.85 * fract(fi * 7.31 + noise);
        float r = sqrt(1.0 - z * z);
        vec3 h = vec3(cos(a) * r, sin(a) * r, z);
        float len = mix(0.15, 1.0, fi * fi) * radius;
        vec3 S = P + (T * h.x + B * h.y + N * h.z) * len;
        vec2 suv = toScreen(S);
        if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) continue;
        vec4 q = texture(colortex2, suv);
        if (q.a < 0.5) continue;
        float qz = toView(q.xyz).z;
        float range = smoothstep(0.0, 1.0, radius / max(abs(P.z - qz), 1e-3));
        occ += step(S.z + 0.02, qz) * range;
    }
    float ao = 1.0 - occ / float(SAMPLES);
    ao = max(pow(ao, AO_STRENGTH * 1.4), 0.25);
    outAO = vec4(ao);
    #endif
}
#endif

// Bloom, exposición, tonemapping, gradación de color y viñeta.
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
const bool colortex3MipmapEnabled = true;

uniform sampler2D colortex0;
uniform sampler2D colortex3;
#if DEBUG_VIEW > 0
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex7;
uniform sampler2D depthtex0;
#endif
in vec2 uv;

layout(location = 0) out vec4 fragColor;

vec3 bloomTap(float lod) {
    #if BLOOM_QUALITY == 0
    return textureLod(colortex3, uv, lod + 0.5).rgb;   // modo económico: una lectura por nivel
    #endif
    vec2 px = exp2(lod) / vec2(viewWidth, viewHeight);
    vec3 s = textureLod(colortex3, uv, lod).rgb * 4.0;
    s += textureLod(colortex3, uv + vec2( px.x, 0.0), lod).rgb * 2.0;
    s += textureLod(colortex3, uv + vec2(-px.x, 0.0), lod).rgb * 2.0;
    s += textureLod(colortex3, uv + vec2(0.0,  px.y), lod).rgb * 2.0;
    s += textureLod(colortex3, uv + vec2(0.0, -px.y), lod).rgb * 2.0;
    s += textureLod(colortex3, uv + px, lod).rgb;
    s += textureLod(colortex3, uv - px, lod).rgb;
    s += textureLod(colortex3, uv + vec2(px.x, -px.y), lod).rgb;
    s += textureLod(colortex3, uv + vec2(-px.x, px.y), lod).rgb;
    return s / 16.0;
}

vec3 acesFitted(vec3 x) {
    return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14));
}

void main() {
    #if DEBUG_VIEW == 1
    // Profundidad: negro = cerca, blanco = lejos/cielo
    float dd = texture(depthtex0, uv).r;
    fragColor = vec4(vec3(pow(dd, 64.0)), 1.0); return;
    #elif DEBUG_VIEW == 2
    // Posición guardada: cuadrícula de bloques; magenta = cielo
    vec4 pd = texture(colortex2, uv);
    fragColor = pd.a < 0.5 ? vec4(1.0, 0.0, 1.0, 1.0) : vec4(fract(pd.xyz + cameraPosition), 1.0); return;
    #elif DEBUG_VIEW == 3
    // Material: azul = agua, verde = pasto, amarillo = plantas, blanco = nubes, rojo = entidades, cian = mano
    int m = int(texture(colortex1, uv).b * 255.0 + 0.5);
    vec3 mc = vec3(0.1);
    if (m == 1) mc = vec3(0.0, 0.3, 1.0); else if (m == 2) mc = vec3(0.0, 1.0, 0.0);
    else if (m == 3) mc = vec3(1.0, 1.0, 0.0); else if (m == 4) mc = vec3(1.0);
    else if (m == 5) mc = vec3(1.0, 0.0, 0.0); else if (m == 6) mc = vec3(0.0, 1.0, 1.0);
    fragColor = vec4(mc, 1.0); return;
    #elif DEBUG_VIEW == 4
    // Mapa del rastro (32x32 bloques alrededor del jugador): debe dibujarse al caminar
    vec4 tr = texelFetch(colortex7, ivec2(uv * float(TRAIL_RES)), 0);
    fragColor = vec4(tr.r, tr.r * 0.5, fract(tr.g), 1.0); return;
    #endif

    vec3 col = texture(colortex0, uv).rgb;

    // Bloom multiescala
    vec3 bloom = vec3(0.0);
    bloom += bloomTap(1.0) * 1.0;
    bloom += bloomTap(2.0) * 0.9;
    bloom += bloomTap(3.0) * 0.8;
    bloom += bloomTap(4.0) * 0.7;
    bloom += bloomTap(5.0) * 0.6;
    bloom += bloomTap(6.0) * 0.5;
    #if STYLE_MODE == 1
    col += bloom * 0.07 * BLOOM_STRENGTH;      // terrícola: bloom más discreto
    #else
    col += bloom * 0.16 * BLOOM_STRENGTH;
    #endif

    // Exposición (algo más alta en cuevas / de noche)
    float eyeSky = float(eyeBrightnessSmooth.y) / 240.0;
    vec3 s = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    #if defined DIM_NETHER || defined DIM_END
    float day = 0.0;
    #else
    float day = dayFactor(s) * eyeSky;
    #endif
    float exposure = EXPOSURE * mix(1.6, 1.0, eyeSky) * mix(1.25, 1.0, day);
    col *= exposure;

    col = acesFitted(col);

    // Gradación: saturación (más intensa de día) + vibrance
    float l = luma(col);
    float satAmt = SATURATION * mix(1.0, DAY_SATURATION, day);
    col = mix(vec3(l), col, satAmt);
    float mx = max(col.r, max(col.g, col.b));
    float mn = min(col.r, min(col.g, col.b));
    float vib = VIBRANCE * (1.0 - (mx - mn));
    col = mix(vec3(luma(col)), col, 1.0 + vib);
    // Tono partido: sombras turquesa, luces cálidas-rosadas
    #if STYLE_MODE == 0
    col += (vec3(-0.010, 0.010, 0.020) * (1.0 - l) + vec3(0.012, 0.0, 0.006) * l) * 0.8;
    #endif
    col = saturate(col);

    col = toGamma(col);

    // Viñeta
    vec2 v = uv - 0.5;
    col *= 1.0 - VIGNETTE * smoothstep(0.25, 0.85, dot(v, v) * 2.2);

    // Dither contra bandas
    col += (hash12(gl_FragCoord.xy + fract(frameTimeCounter) * 61.0) - 0.5) / 255.0;

    fragColor = vec4(col, 1.0);
}
#endif

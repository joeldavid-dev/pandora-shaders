// Cielo procedural + objetos celestes. Se dibuja donde no hay geometría opaca.
#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"

/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA8;
const int colortex2Format = RGBA32F;
const vec4 colortex2ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const int colortex3Format = RGBA16F;
const int colortex4Format = RGBA16;
const vec4 colortex4ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const int colortex5Format = R8;
const int colortex6Format = RGBA16F;
const vec4 colortex6ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const int colortex7Format = RGBA32F;
const bool colortex7Clear = false;
const vec4 colortex1ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
const vec4 colortex7ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
*/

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
uniform sampler2D colortex5;
#if STYLE_MODE == 1
uniform sampler2D colortex6;   // sol y luna de Minecraft
#endif
in vec2 uv;

#include "/lib/sky.glsl"
#include "/lib/objects.glsl"

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

void main() {
    vec4 col = texture(colortex0, uv);
    // Píxel de cielo = ningún programa opaco escribió su posición (no depende de la profundidad)
    if (texture(colortex2, uv).a > 0.5) {
        #ifdef AMBIENT_OCCLUSION
        // Desenfoque 3x3 de la oclusión y aplicación (sin oscurecer lo que emite luz)
        vec2 px = 1.0 / vec2(viewWidth, viewHeight);
        float ao = 0.0;
        for (int y = -1; y <= 1; y++)
        for (int x = -1; x <= 1; x++) ao += texture(colortex5, uv + vec2(x, y) * px * 1.5).r;
        ao /= 9.0;
        float emis = texture(colortex1, uv).g;
        col.rgb *= mix(ao, 1.0, saturate(emis * 3.0));
        #endif
        outColor = col; return;
    }
    #if DEBUG_VIEW == 5
    outColor = vec4(4.0, 0.0, 4.0, 1.0); return;
    #endif

    vec4 ndc = vec4(uv * 2.0 - 1.0, 1.0, 1.0);
    vec4 vp = gbufferProjectionInverse * ndc;
    vec3 viewDir = normalize(vp.xyz / vp.w);
    vec3 d = normalize(mat3(gbufferModelViewInverse) * viewDir);

    #if defined DIM_NETHER
    outColor = vec4(toLinear(fogColor) * 0.8, 1.0);
    #elif defined DIM_END
    outColor = vec4(skyEnd(d), 1.0);
    #else
    vec3 s = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    vec3 sky = skyFull(d, s);
    #if STYLE_MODE == 1
    sky += toLinear(texture(colortex6, uv).rgb) * mix(2.5, 14.0, dayFactor(s));
    #endif
    #ifdef SKY_OBJECTS
    vec4 obj = skyObjects(d, s, 4000.0);
    sky = mix(sky, obj.rgb, obj.a);
    #endif
    // Bajo el agua o ciego: sin detalle de cielo
    sky *= 1.0 - blindness;
    outColor = vec4(sky, 1.0);
    #endif
}
#endif

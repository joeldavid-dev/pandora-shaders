// Extracción de zonas brillantes para el bloom.
#include "/lib/settings.glsl"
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
in vec2 uv;

/* RENDERTARGETS: 3 */
layout(location = 0) out vec4 outBloom;

void main() {
    vec3 c = texture(colortex0, uv).rgb;
    c = min(c, vec3(60.0));
    float l = luma(c);
    float w = saturate((l - 0.55) / 1.6);
    outBloom = vec4(c * w * w, 1.0);
}
#endif

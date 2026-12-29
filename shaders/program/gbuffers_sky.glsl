// Cielo vanilla. skybasic (gradiente y estrellas) siempre se descarta: el cielo se dibuja
// en "deferred1". En el estilo terrícola, skytextured (sol y luna de Minecraft) se
// guarda en colortex6 para sumarlo al cielo procedural.
#include "/lib/settings.glsl"

#ifdef VSH
out vec2 texcoord;
out vec4 glcolor;
void main() {
    gl_Position = ftransform();
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor = gl_Color;
}
#endif

#ifdef FSH
#if defined SKYTEXTURED && STYLE_MODE == 1 && !defined DIM_NETHER && !defined DIM_END
uniform sampler2D gtexture;
in vec2 texcoord;
in vec4 glcolor;
/* RENDERTARGETS: 6 */
layout(location = 0) out vec4 outSky;
void main() {
    vec4 c = texture(gtexture, texcoord) * glcolor;
    if (c.a < 0.01) discard;
    outSky = vec4(c.rgb * c.a, 1.0);
}
#else
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;
void main() {
    discard;
}
#endif
#endif

// Pase del mapa de sombras.
#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"
#include "/lib/glow.glsl"

const int shadowMapResolution = 2048;      // [1024 1536 2048 3072 4096]
const float shadowDistance = 128.0;        // [64.0 96.0 128.0 160.0 192.0 256.0]
const float shadowDistanceRenderMul = 1.0;
const float sunPathRotation = -25.0;       // [-40.0 -30.0 -25.0 -20.0 -10.0 0.0 10.0 20.0 30.0]
const bool shadowHardwareFiltering = true;
const bool shadowtex0Nearest = false;

#ifdef VSH
in vec4 mc_Entity;
in vec4 mc_midTexCoord;
out vec2 texcoord;
out vec4 glcolor;
flat out int blockId;

#include "/lib/lighting.glsl"
#include "/lib/waving.glsl"

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor = gl_Color;
    blockId = int(mc_Entity.x + 0.5);
    vec3 pp = (shadowModelViewInverse * (gl_ModelViewMatrix * gl_Vertex)).xyz;
    #ifdef WAVING_PLANTS
    pp += wavingOffset(blockId, pp + cameraPosition, gl_MultiTexCoord0.t < mc_midTexCoord.t);
    #endif
    vec4 pos = shadowProjection * (shadowModelView * vec4(pp, 1.0));
    pos.xy = distortShadow(pos.xy);
    gl_Position = pos;
}
#endif

#ifdef FSH
uniform sampler2D gtexture;
in vec2 texcoord;
in vec4 glcolor;
flat in int blockId;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

void main() {
    if (blockId == ID_WATER) discard;
    vec4 albedo = texture(gtexture, texcoord) * glcolor;
    if (albedo.a < 0.1) discard;
    outColor = albedo;
}
#endif

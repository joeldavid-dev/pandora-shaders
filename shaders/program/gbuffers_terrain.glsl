#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"
#include "/lib/glow.glsl"

// =====================================================================
#ifdef VSH
// =====================================================================
in vec4 mc_Entity;
in vec4 mc_midTexCoord;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 playerPos;
out vec3 normalW;
out vec3 shadowClip;
flat out int blockId;

#include "/lib/waving.glsl"

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord  = clamp(lmcoord * 33.05 / 32.0 - 1.05 / 32.0, 0.0, 1.0);
    glcolor  = gl_Color;
    blockId  = int(mc_Entity.x + 0.5);

    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    playerPos = (gbufferModelViewInverse * viewPos).xyz;
    normalW = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));

    #ifdef WAVING_PLANTS
    vec3 wave = wavingOffset(blockId, playerPos + cameraPosition, gl_MultiTexCoord0.t < mc_midTexCoord.t);
    if (dot(wave, wave) > 0.0) {
        playerPos += wave;
        viewPos = gbufferModelView * vec4(playerPos, 1.0);
    }
    #endif

    gl_Position = gl_ProjectionMatrix * viewPos;

    // Posición en el mapa de sombras con desplazamiento por normal
    float bias = 0.03 + length(playerPos) * 0.0016;
    vec3 sp = playerPos + (isFoliageId(blockId) ? vec3(0.0) : normalW * bias);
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

#include "/lib/lighting.glsl"
#include "/lib/shadows.glsl"
#include "/lib/material.glsl"

/* RENDERTARGETS: 0,1,2,4 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outData;
layout(location = 2) out vec4 outPos;
layout(location = 3) out vec4 outMat;

void main() {
    vec4 tex = texture(gtexture, texcoord);
    vec4 albedo = tex * glcolor;
    if (albedo.a < 0.1) discard;

    vec3 wp = playerPos + cameraPosition;
    vec3 N = normalize(normalW);
    vec3 V = normalize(playerPos);
    bool foliage = isFoliageId(blockId);
    bool tinted = abs(glcolor.g - glcolor.r) > 0.04 || abs(glcolor.g - glcolor.b) > 0.04;

    vec3 alb = toLinear(albedo.rgb);
    #if STYLE_MODE == 0
    if (foliage || (blockId == ID_GRASS_BLOCK && tinted)) alb = tealShift(alb);
    #endif

    // Material y humedad
    vec3 props = materialProps(blockId);
    float refl = props.x, rough = props.y;
    bool metal = props.z > 0.5;
    float wet = wetAmount(wp, N, lmcoord.y);
    if (foliage) wet *= 0.5;
    if (wet > 0.0) {
        alb *= mix(1.0, metal ? 0.9 : 0.62, wet);            // lo mojado se ve más oscuro
        refl = max(refl, wet * 0.85);
        rough = mix(rough, 0.04, wet);
        N = rainRipples(wp, N, wet);
    }

    vec3 sunDirW = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    #if defined DIM_NETHER || defined DIM_END
    float night = 1.0;
    #else
    float night = nightFactor(sunDirW);
    #endif

    vec3 lightDirW = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    vec3 shadow = getShadow(shadowClip, foliage ? 1.0 : dot(normalize(normalW), lightDirW));

    vec3 color = computeLighting(metal ? alb * 0.55 : alb, N, lmcoord, shadow, foliage, sunDirW, playerPos);
    if (refl > 0.01) color += specularHighlight(N, V, shadow, rough, refl, sunDirW) * (metal ? alb * 2.0 : vec3(1.0));
    vec3 emis = bioGlow(blockId, albedo.rgb, tex.rgb, wp, N, night, lmcoord);
    color += emis;

    int mat = isGroundGrassId(blockId) ? MAT_GRASS : (foliage ? MAT_PLANT : MAT_NONE);
    outColor = vec4(color, albedo.a);
    outData = vec4(lmcoord.y, saturate(luma(emis)), float(mat) / 255.0, 1.0);
    outPos = vec4(playerPos, 1.0);
    outMat = encodeMaterial(N, refl * REFL_STRENGTH, rough, metal);
}
#endif

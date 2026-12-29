// Nubes vanilla teñidas con la luz de Pandora.
#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"

#ifdef VSH
out vec2 texcoord;
out vec4 glcolor;
out vec3 playerPos;
void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor = gl_Color;
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    playerPos = (gbufferModelViewInverse * viewPos).xyz;
    gl_Position = gl_ProjectionMatrix * viewPos;
}
#endif

#ifdef FSH
uniform sampler2D gtexture;
in vec2 texcoord;
in vec4 glcolor;
in vec3 playerPos;

#include "/lib/lighting.glsl"
#include "/lib/sky.glsl"

/* RENDERTARGETS: 0,1,2,4 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outData;
layout(location = 2) out vec4 outPos;
layout(location = 3) out vec4 outMat;

void main() {
    #if !defined VANILLA_CLOUDS && STYLE_MODE == 0   // el estilo terrícola muestra nubes
    discard;
    #endif
    vec4 albedo = texture(gtexture, texcoord) * glcolor;
    if (albedo.a < 0.02) discard;
    vec3 sunDirW = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    vec3 V = normalize(playerPos);
    float day = dayFactor(sunDirW);
    float tw = twilightFactor(sunDirW);
    // Luz: sol + cielo, con dispersión hacia el sol y tono rosado al atardecer
    vec3 light = lightColorAt(sunDirW) * 0.55 + ambientColorAt(sunDirW) * 1.6;
    light += mix(vec3(1.0, 0.8, 0.9), vec3(1.2, 0.45, 0.5), tw) * pow(saturate(dot(V, sunDirW)), 6.0) * day;
    vec3 col = toLinear(albedo.rgb) * light;
    // Mezcla suave con el cielo en la distancia
    float fog = smoothstep(150.0, 900.0, length(playerPos.xz));
    col = mix(col, skyBase(V, sunDirW), fog * 0.8);
    outColor = vec4(col, albedo.a * 0.78);
    outData = vec4(1.0, 0.0, float(MAT_CLOUD) / 255.0, 1.0);
    outPos = vec4(playerPos, 1.0);
    outMat = vec4(0.5, 1.0, 0.0, 0.0);
}
#endif

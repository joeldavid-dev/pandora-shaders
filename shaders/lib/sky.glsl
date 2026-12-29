// Cielo procedural de Pandora.
// Requiere: settings, uniforms y common incluidos antes.

// Dirección fija del gigante gaseoso: Pandora es una luna en rotación síncrona,
// así que su planeta anfitrión nunca se mueve en el cielo (al norte).
const vec3 GG_DIR  = vec3(0.28, 0.42, -0.86);
const vec3 GG_AXIS = vec3(0.32, 0.92, 0.22);

vec3 celestialDir(vec3 d) {
    float a = -sunAngle * TAU;
    float c = cos(a), s = sin(a);
    return vec3(c * d.x - s * d.y, s * d.x + c * d.y, d.z);
}

// ---------------------------------------------------------------
// Gradiente base (sin estrellas ni planetas). Se usa también para niebla y reflejos.
// ---------------------------------------------------------------
vec3 skyBase(vec3 d, vec3 s) {
    float day = dayFactor(s);
    float night = nightFactor(s);
    float tw = twilightFactor(s);
    float up = saturate(d.y);
    float hor = exp(-max(d.y, 0.0) * 7.0);

    #if STYLE_MODE == 1
    // Terrícola: cielo terrestre (azul claro, horizonte blanquecino)
    vec3 dayZen = vec3(0.07, 0.24, 0.70);
    vec3 dayMid = vec3(0.22, 0.45, 0.88);
    vec3 dayHor = vec3(0.62, 0.76, 0.96);
    #else
    // Día: cénit azul profundo, franja turquesa, horizonte lavanda-rosado (irreal)
    vec3 dayZen = vec3(0.015, 0.16, 0.58);
    vec3 dayMid = vec3(0.10, 0.58, 0.80);
    vec3 dayHor = vec3(0.78, 0.55, 0.95);
    #endif
    vec3 dayCol = mix(dayMid, dayZen, pow(up, 0.55));
    dayCol = mix(dayCol, dayHor, hor * 0.65);

    // Atardecer: magenta, coral y violeta
    float towardSun = saturate(dot(normalize(d.xz + 1e-5), normalize(s.xz + 1e-5)) * 0.5 + 0.5);
    #if STYLE_MODE == 1
    vec3 setZen = vec3(0.10, 0.10, 0.30);
    vec3 setHor = mix(vec3(0.75, 0.35, 0.30), vec3(1.10, 0.50, 0.18), towardSun * towardSun);
    #else
    vec3 setZen = vec3(0.10, 0.04, 0.32);
    vec3 setHor = mix(vec3(0.85, 0.18, 0.55), vec3(1.10, 0.42, 0.22), towardSun * towardSun);
    #endif
    vec3 setCol = mix(setHor, setZen, pow(up, 0.4));

    // Noche: índigo profundo con horizonte violáceo
    #if STYLE_MODE == 1
    vec3 nightZen = vec3(0.0025, 0.0035, 0.010);
    vec3 nightHor = vec3(0.010, 0.013, 0.025);
    #else
    vec3 nightZen = vec3(0.0025, 0.0035, 0.014);
    vec3 nightHor = vec3(0.020, 0.012, 0.050);
    #endif
    vec3 nightCol = mix(nightHor, nightZen, pow(up, 0.5)) * NIGHT_BRIGHTNESS;

    vec3 col = mix(nightCol, dayCol, day);
    col = mix(col, setCol, tw * (1.0 - night * 0.6) * 0.85);

    // Dispersión alrededor del sol
    float cosS = dot(d, s);
    float mie = pow(saturate(cosS), 10.0) * 0.45 + pow(saturate(cosS), 80.0) * 1.6;
    vec3 sunGlowCol = mix(vec3(1.0, 0.85, 0.65), vec3(1.2, 0.45, 0.30), tw);
    col += sunGlowCol * mie * smoothstep(-0.15, 0.05, s.y);

    // Bajo el horizonte se oscurece suavemente
    col *= mix(1.0, 0.35, smoothstep(0.0, -0.35, d.y));

    // Lluvia: cielo gris azulado
    col = mix(col, vec3(luma(col)) * vec3(0.75, 0.80, 0.90) * 0.7, rainStrength * 0.8);

    col = max(mix(vec3(luma(col)), col, SKY_SATURATION), 0.0);
    return col;
}

// ---------------------------------------------------------------
// Estrellas
// ---------------------------------------------------------------
vec3 starLayer(vec3 c, float scale, float size, float density, float seed) {
    vec3 p = c * scale;
    vec3 cell = floor(p);
    vec3 h = hash33(cell + seed);
    if (h.x > density) return vec3(0.0);
    vec3 sp = cell + 0.25 + 0.5 * hash33(cell + seed + 17.0);
    float dist = length(p - sp);
    float b = smoothstep(size, 0.0, dist);
    b *= b;
    float tw = 0.55 + 0.45 * sin(frameTimeCounter * (1.5 + h.y * 6.0) + h.z * TAU);
    vec3 col;
    if (h.y < 0.45)      col = mix(vec3(0.55, 0.70, 1.00), vec3(1.0), h.y / 0.45);
    else if (h.y < 0.8)  col = mix(vec3(1.0), vec3(1.0, 0.80, 0.55), (h.y - 0.45) / 0.35);
    else if (h.y < 0.92) col = vec3(0.40, 1.00, 0.95);   // cian exótico
    else                 col = vec3(1.00, 0.45, 0.85);   // magenta exótico
    return col * b * tw * (0.4 + 2.6 * h.z * h.z);
}

// Galaxia / nebulosas. Devuelve color y en .w la "densidad de banda" para más estrellas.
vec4 nebula(vec3 c) {
    vec3 gn = normalize(vec3(0.35, 0.25, 0.90));
    float lat = dot(c, gn);
    float band = exp(-lat * lat * 10.0);
    float n1 = fbm3(c * 2.4, 5);
    float n2 = fbm3(c * 4.8 + 11.0, 4);
    float dust = smoothstep(0.48, 0.72, fbm3(c * 7.5 + 3.0, 4)) * exp(-lat * lat * 45.0);

    vec3 colA = vec3(0.08, 0.45, 0.75);   // turquesa
    vec3 colB = vec3(0.70, 0.10, 0.55);   // magenta
    vec3 colC = vec3(0.35, 0.12, 0.80);   // violeta
    vec3 col = mix(colA, colB, smoothstep(0.35, 0.70, n2));
    col = mix(col, colC, smoothstep(0.50, 0.80, n1));

    float dens = band * (0.20 + n1 * n1 * 1.8);
    dens += 0.22 * smoothstep(0.58, 0.85, n2) * (1.0 - band);   // nebulosas sueltas
    float core = exp(-lat * lat * 40.0) * smoothstep(0.3, 0.9, n1) * 0.8;
    vec3 outc = col * dens * (1.0 - dust * 0.85) + vec3(1.0, 0.85, 0.95) * core * (1.0 - dust);
    return vec4(outc * 0.12 * NEBULA_STRENGTH, band);
}

// ---------------------------------------------------------------
// Auroras
// ---------------------------------------------------------------
vec3 aurora(vec3 d) {
    if (d.y < 0.0) return vec3(0.0);
    vec3 acc = vec3(0.0);
    float t = frameTimeCounter;
    for (int i = 0; i < 10; i++) {
        float fi = float(i) / 10.0;
        float h = 0.8 + fi * 0.35;
        vec2 p = d.xz / (d.y + 0.12) * h * 0.30;
        p = rot2(0.4) * p;
        float w = fbm2(p * vec2(0.9, 0.25) + vec2(t * 0.015, t * 0.006), 3);
        float ribbon = exp(-sq((w - 0.5) * 16.0));
        vec3 col = mix(vec3(0.10, 1.00, 0.65), vec3(0.75, 0.20, 1.00), fi);
        acc += col * ribbon * (1.0 - fi) * 0.09;
    }
    float region = smoothstep(0.35, 0.7, fbm2(d.xz / (d.y + 0.2) * 0.15 + t * 0.004, 3));
    return acc * region * smoothstep(0.0, 0.18, d.y);
}

// ---------------------------------------------------------------
// Cirros altos iridiscentes
// ---------------------------------------------------------------
vec4 cirrus(vec3 d, vec3 s, vec3 skyCol) {
    if (d.y < 0.01) return vec4(0.0);
    vec2 uv = d.xz / (d.y + 0.1);
    uv = rot2(0.6) * uv;
    uv += vec2(frameTimeCounter * 0.004, 0.0);
    float c = fbm2(uv * vec2(0.7, 2.6), 5);
    c = smoothstep(0.48, 0.85, c) * smoothstep(0.0, 0.25, d.y);
    float day = dayFactor(s);
    float tw = twilightFactor(s);
    float cosS = saturate(dot(d, s));
    vec3 lit = mix(vec3(1.0, 0.95, 0.98), vec3(1.1, 0.55, 0.45), tw) * (0.9 + pow(cosS, 6.0));
    vec3 irid = hsv2rgb(vec3(fract(c * 2.5 + cosS * 1.5 + uv.x * 0.05), 0.55, 1.0));
    vec3 col = mix(lit, irid * 1.2, 0.35 + 0.35 * pow(cosS, 3.0));
    col *= max(day, tw * 0.8);
    return vec4(col * 0.9, c * 0.75 * max(day, tw * 0.6) * (1.0 - rainStrength));
}

// ---------------------------------------------------------------
// Cuerpos celestes
// ---------------------------------------------------------------
// Intersección rayo-esfera en espacio de direcciones (centro a distancia 1).
bool bodyHit(vec3 d, vec3 c, float R, out vec3 n, out float t, out float cover) {
    float b = dot(d, c);
    float h = b * b - 1.0 + R * R;
    n = vec3(0.0); t = 0.0; cover = 0.0;
    if (h <= 0.0 || b <= 0.0) return false;
    t = b - sqrt(h);
    n = (d * t - c) / R;
    cover = smoothstep(0.0, R * R * 0.012, h);
    return true;
}

vec3 gasGiantSurface(vec3 n, vec3 d, vec3 s) {
    vec3 axis = normalize(GG_AXIS);
    vec3 X = normalize(cross(axis, vec3(0.0, 0.0, 1.0)));
    vec3 Y = cross(axis, X);
    float lat = dot(n, axis);
    float lon = atan(dot(n, Y), dot(n, X)) + frameTimeCounter * 0.003;
    float cl = sqrt(max(1.0 - lat * lat, 0.0));
    vec3 sph = vec3(cos(lon) * cl, lat, sin(lon) * cl);

    float warp = fbm3(sph * 3.0, 5);
    float b = lat * 8.0 + warp * 1.4 + 0.12 * sin(lon * 3.0 + lat * 18.0);
    float bands = 0.5 + 0.5 * sin(b * 3.3);
    float fine = fbm3(vec3(lat * 38.0, sph.xz * 3.0), 3);

    vec3 deep  = vec3(0.03, 0.10, 0.36);
    vec3 cyan  = vec3(0.14, 0.52, 0.78);
    vec3 pale  = vec3(0.72, 0.86, 0.95);
    vec3 teal  = vec3(0.10, 0.42, 0.45);
    vec3 col = mix(deep, cyan, bands);
    col = mix(col, pale, smoothstep(0.55, 0.85, fine * bands + 0.2 * warp));
    col = mix(col, teal, smoothstep(0.6, 0.9, warp) * 0.5);

    // Gran tormenta ovalada
    vec2 sc = vec2(mod(lon + 1.2, TAU) - PI, lat + 0.28);
    float st = exp(-dot(sc * vec2(2.6, 10.0), sc * vec2(2.6, 10.0)));
    float swirl = 0.5 + 0.5 * sin(length(sc * vec2(2.6, 10.0)) * 9.0 - atan(sc.y, sc.x) * 2.0);
    col = mix(col, mix(vec3(0.85, 0.95, 1.0), vec3(0.25, 0.65, 0.85), swirl), st * 0.85);

    col *= mix(1.0, 0.55, smoothstep(0.65, 0.97, abs(lat)));   // polos más oscuros

    // Iluminación + terminador cálido
    float ndl = dot(n, s);
    float lit = smoothstep(-0.10, 0.40, ndl);
    vec3 term = mix(vec3(1.0, 0.55, 0.45), vec3(1.0), smoothstep(0.0, 0.35, ndl));
    vec3 outc = col * lit * term * 2.2;
    outc += col * 0.010;                                         // lado nocturno

    // Aurora polar en el lado nocturno
    outc += vec3(0.15, 0.9, 0.6) * smoothstep(0.78, 0.95, abs(lat)) * (1.0 - lit) * 0.08;

    // Atmósfera en el borde
    float rim = pow(1.0 - saturate(dot(n, -d)), 4.0);
    outc += vec3(0.30, 0.65, 1.00) * rim * (lit * 1.4 + 0.03);
    return outc;
}

// Devuelve color del anillo y alfa; tr = distancia a lo largo del rayo
vec4 gasGiantRing(vec3 d, vec3 c, float R, vec3 s, out float tr) {
    vec3 axis = normalize(GG_AXIS);
    tr = 0.0;
    float dn = dot(d, axis);
    if (abs(dn) < 1e-4) return vec4(0.0);
    tr = dot(c, axis) / dn;
    if (tr <= 0.0) return vec4(0.0);
    vec3 q = d * tr;
    float rr = length(q - c) / R;
    if (rr < 1.40 || rr > 2.45) return vec4(0.0);
    float rp = (rr - 1.40) / 1.05;
    float dens = 0.30 + 0.70 * smoothstep(0.25, 0.75, vnoise2(vec2(rp * 70.0, 0.5)));
    dens *= 0.6 + 0.4 * vnoise2(vec2(rp * 230.0, 3.1));
    dens *= smoothstep(0.0, 0.03, abs(rp - 0.62));      // división principal
    dens *= smoothstep(0.0, 0.015, abs(rp - 0.85));
    dens *= smoothstep(0.0, 0.04, rp) * smoothstep(1.0, 0.95, rp);
    vec3 col = mix(vec3(0.80, 0.76, 0.70), vec3(0.55, 0.72, 0.90), rp);

    // Sombra del planeta sobre el anillo
    vec3 oc = q - c;
    float b2 = dot(oc, s);
    float h2 = b2 * b2 - dot(oc, oc) + R * R;
    float shadow = (h2 > 0.0 && -b2 - sqrt(h2) > 0.0) ? 0.06 : 1.0;
    float light = 0.25 + 0.75 * abs(dot(s, axis));
    return vec4(col * light * shadow * 1.8, dens * 0.85);
}

vec3 rockyMoon(vec3 n, vec3 s, float seed) {
    float maria = smoothstep(0.45, 0.70, fbm3(n * 2.3 + seed, 4));
    vec3 col = mix(vec3(0.60, 0.54, 0.50), vec3(0.32, 0.30, 0.34), maria);
    col *= 0.75 + 0.35 * fbm3(n * 9.0 + seed, 3);
    // Cráteres (voronoi simplificado)
    vec3 p = n * 6.0 + seed;
    vec3 ip = floor(p);
    float crater = 0.0;
    for (int z = -1; z <= 1; z++)
    for (int y = -1; y <= 1; y++)
    for (int x = -1; x <= 1; x++) {
        vec3 cc = ip + vec3(x, y, z);
        vec3 h = hash33(cc);
        float r = 0.15 + 0.3 * h.x;
        float dd = length(p - cc - h) / r;
        crater += smoothstep(1.05, 0.85, dd) * (smoothstep(0.6, 1.0, dd) * 0.6 - 0.25);
    }
    col *= 1.0 + crater * 0.6;
    return col * smoothstep(-0.05, 0.25, dot(n, s)) * 2.0 + col * 0.004;
}

vec3 icyMoon(vec3 n, vec3 s) {
    vec3 col = vec3(0.62, 0.82, 0.98);
    float cracks = 1.0 - smoothstep(0.0, 0.035, abs(vnoise3(n * 7.0) - 0.5));
    cracks += 1.0 - smoothstep(0.0, 0.02, abs(vnoise3(n * 16.0 + 4.0) - 0.5));
    col = mix(col, vec3(0.15, 0.40, 0.75), saturate(cracks) * 0.7);
    return col * smoothstep(-0.05, 0.25, dot(n, s)) * 2.2 + col * 0.005;
}

// Estilo pixelado: la dirección se ajusta a una cuadrícula en el plano tangente al
// cuerpo celeste (px = píxeles por radio), así cada "píxel" toma un solo color.
vec3 pixelDir(vec3 d, vec3 c, float R, float px) {
    #ifdef PIXEL_PLANETS
    vec3 cn = normalize(c);
    float dc = dot(d, cn);
    if (dc <= 0.0) return d;
    vec3 U = normalize(cross(abs(cn.y) < 0.99 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), cn));
    vec3 V = cross(cn, U);
    vec2 p = vec2(dot(d, U), dot(d, V)) / dc / R;
    p = (floor(p * px) + 0.5) / px;
    return normalize(cn + (U * p.x + V * p.y) * R);
    #else
    return d;
    #endif
}
float pixelCover(float cover) {
    #ifdef PIXEL_PLANETS
    return step(0.5, cover);
    #else
    return cover;
    #endif
}

vec3 drawBody(vec3 col, vec3 d, vec3 c, float R, int kind, vec3 s, float day, vec3 base) {
    vec3 n; float t; float cover;
    float px = kind == 2 ? 3.0 : max(float(PLANET_PIXELS) * 0.4, 4.0);
    d = pixelDir(d, c, R, px);
    if (!bodyHit(d, c, R, n, t, cover)) return col;
    cover = pixelCover(cover);
    vec3 surf;
    if (kind == 0)      surf = rockyMoon(n, s, 3.7);
    else if (kind == 1) surf = icyMoon(n, s);
    else                surf = rockyMoon(n, s, 9.1) * vec3(1.3, 0.55, 0.40);
    return mix(col, surf + base * 0.55 * day, cover);
}

// ---------------------------------------------------------------
// Cielo completo
// ---------------------------------------------------------------
vec3 skyFull(vec3 d, vec3 s) {
    vec3 base = skyBase(d, s);
    vec3 col = base;
    float day = dayFactor(s);
    float night = nightFactor(s);
    float tw = twilightFactor(s);
    float clearSky = 1.0 - rainStrength;
    float aboveHor = smoothstep(-0.08, 0.06, d.y);
    vec3 c = celestialDir(d);

    // Espacio profundo: estrellas y nebulosas (débil también al atardecer)
    float spaceVis = saturate(night + tw * 0.35 + 0.04) * clearSky * aboveHor;
    #if STYLE_MODE == 1
    // Terrícola: estrellas blancas sencillas, sin galaxia ni nebulosas
    if (spaceVis > 0.001) {
        vec3 stars = starLayer(c, 120.0, 0.16, 0.18 * STAR_DENSITY, 0.0)
                   + starLayer(c, 60.0, 0.13, 0.10 * STAR_DENSITY, 31.0) * 1.4;
        col += vec3(luma(stars)) * 1.2 * STAR_BRIGHTNESS * spaceVis;
    }
    #else
    if (spaceVis > 0.001) {
        vec4 neb = nebula(c);
        float dens = STAR_DENSITY * (0.55 + neb.w * 0.6);
        vec3 stars = starLayer(c, 120.0, 0.16, 0.30 * dens, 0.0)
                   + starLayer(c, 60.0, 0.13, 0.22 * dens, 31.0) * 1.6
                   + starLayer(c, 220.0, 0.26, 0.40 * dens, 71.0) * 0.5;
        col += (stars * 1.4 * STAR_BRIGHTNESS + neb.rgb) * spaceVis;
    }
    #endif

    #ifdef AURORA
    col += aurora(d) * night * clearSky;
    #endif

    // Sol (Alfa Centauri A estilizado) + halo de 22°
    float cosS = dot(d, s);
    #if STYLE_MODE == 1
    float disc = 0.0;       // se usa el sol de Minecraft (gbuffers_skytextured)
    #else
    float disc = smoothstep(0.99955, 0.99970, cosS);
    #endif
    float limb = sqrt(saturate((cosS - 0.99955) / 0.00045));
    col += vec3(1.0, 0.95, 0.88) * disc * (0.4 + 0.6 * limb) * 60.0 * clearSky * smoothstep(-0.03, 0.02, d.y);
    #ifdef SUN_HALO
    float ang = acos(clamp(cosS, -1.0, 1.0));
    float ring = exp(-sq((ang - 0.384) / 0.018));
    vec3 spec = hsv2rgb(vec3(saturate((ang - 0.35) / 0.07) * 0.75, 0.6, 1.0));
    col += spec * ring * 0.18 * day * clearSky;
    #endif

    #ifdef CIRRUS
    vec4 ci = cirrus(d, s, base);
    col = mix(col, ci.rgb * (0.5 + 0.5 * luma(base)) + base * 0.3, ci.a);
    #endif

    // Planeta rojo lejano (fijo en la esfera celeste)
    #if STYLE_MODE == 0
    vec3 redDir = normalize(vec3(-0.55, 0.62, 0.55));
    col = drawBody(col, c, redDir, 0.006, 2, celestialDir(s), day, base);
    #endif

    #ifdef MOONS
    float tdays = float(worldDay % 1000) + float(worldTime) / 24000.0;
    float a1 = tdays * TAU * 1.13 + 1.0;
    vec3 m1 = normalize(vec3(cos(a1), sin(a1) * 0.85, 0.38));
    col = drawBody(col, d, m1, 0.038, 0, s, day, base);
    float a2 = tdays * TAU * 0.71 + 3.0;
    vec3 m2 = normalize(vec3(cos(a2) * 0.9, sin(a2), -0.30));
    col = drawBody(col, d, m2, 0.022, 1, s, day, base);
    #endif

    #ifdef GAS_GIANT
    {
        vec3 gc = normalize(GG_DIR);
        float R = sin(GAS_GIANT_SIZE);
        vec3 n; float tp; float cover;
        vec3 d0 = d;
        d = pixelDir(d, gc, R, float(PLANET_PIXELS));   // el anillo usa la misma cuadrícula
        bool hitP = bodyHit(d, gc, R, n, tp, cover);
        cover = pixelCover(cover);
        float tr;
        vec4 ring = gasGiantRing(d, gc, R, s, tr);
        vec3 pcol = hitP ? gasGiantSurface(n, d, s) + base * 0.55 * day : vec3(0.0);
        ring.rgb += base * 0.4 * day;
        #ifdef PIXEL_PLANETS
        ring.a = floor(ring.a * 4.0 + 0.5) / 4.0;      // pocos niveles de opacidad, estilo textura
        #endif
        float vis = aboveHor;
        if (!hitP || tr < tp) {
            col = mix(col, pcol, cover * vis);
            col = mix(col, ring.rgb, ring.a * vis);
        } else {
            col = mix(col, ring.rgb, ring.a * vis);
            col = mix(col, pcol, cover * vis);
        }
        d = d0;
    }
    #endif

    return col;
}

// Cielo del End: vacío violeta con nebulosas
vec3 skyEnd(vec3 d) {
    vec4 neb = nebula(d);
    vec3 col = vec3(0.012, 0.006, 0.025) + neb.rgb * 2.0;
    col += starLayer(d, 120.0, 0.16, 0.35, 0.0) * 1.2 + starLayer(d, 60.0, 0.13, 0.25, 31.0) * 2.0;
    return col;
}

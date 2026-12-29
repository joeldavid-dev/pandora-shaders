// Objetos celestes simétricos flotantes (fenómeno de Núremberg, 1561).
// Esferas, cruces, tubos, discos, bipirámides y anillos metálicos que flotan
// a gran altura, giran lentamente y tienen vetas luminosas.
// Requiere sky.glsl (para el reflejo del entorno).

#define OBJ_CELL 256.0

float sdBox(vec3 p, vec3 b) {
    vec3 q = abs(p) - b;
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
}
float sdTorus(vec3 p, vec2 t) {
    vec2 q = vec2(length(p.xz) - t.x, p.y);
    return length(q) - t.y;
}
float sdCapsule(vec3 p, float h, float r) {
    p.y -= clamp(p.y, -h, h);
    return length(p) - r;
}
float sdOcta(vec3 p, float s) {
    p = abs(p);
    return (p.x + p.y + p.z - s) * 0.57735027;
}
float smin(float a, float b, float k) {
    float h = saturate(0.5 + 0.5 * (b - a) / k);
    return mix(b, a, h) - k * h * (1.0 - h);
}

// Todas las formas caben en una esfera de radio 1.
float objSDF(vec3 p, int type) {
    if (type == 0) {            // Orbe con anillo ecuatorial y polos
        float d = length(p) - 0.60;
        d = min(d, sdTorus(p, vec2(0.80, 0.06)));
        d = min(d, length(abs(p) - vec3(0.0, 0.78, 0.0)) - 0.09);
        return d;
    }
    if (type == 1) {            // Cruz tridimensional
        float d = sdBox(p, vec3(0.92, 0.13, 0.13));
        d = min(d, sdBox(p, vec3(0.13, 0.92, 0.13)));
        d = min(d, sdBox(p, vec3(0.13, 0.13, 0.92)));
        d = smin(d, length(p) - 0.30, 0.08);
        return d - 0.03;
    }
    if (type == 2) {            // Tubo / cilindro con anillos
        float d = sdCapsule(p, 0.68, 0.22);
        vec3 q = p; q.y = abs(q.y) - 0.42;
        d = min(d, sdTorus(q, vec2(0.30, 0.05)));
        return d;
    }
    if (type == 3) {            // Disco simétrico con cúpulas
        vec3 k = vec3(1.0, 0.20, 1.0);
        float d = (length(p / k) - 0.92) * 0.20;
        d = smin(d, length(vec3(p.x, abs(p.y) - 0.10, p.z)) - 0.32, 0.06);
        return d;
    }
    if (type == 4) {            // Bipirámide con aro
        float d = sdOcta(p * vec3(1.0, 0.62, 1.0), 0.58) * 0.62;
        d = min(d, sdTorus(p, vec2(0.72, 0.04)));
        return d;
    }
    // type 5: anillo con esfera central y radios
    float d = sdTorus(p, vec2(0.74, 0.14));
    d = min(d, length(p) - 0.30);
    vec3 q = vec3(abs(p.x), p.y, abs(p.z));
    d = min(d, sdBox(q - vec3(0.37, 0.0, 0.0), vec3(0.37, 0.04, 0.04)));
    d = min(d, sdBox(q - vec3(0.0, 0.0, 0.37), vec3(0.04, 0.04, 0.37)));
    return d;
}

vec3 objNormal(vec3 p, int type) {
    const vec2 e = vec2(0.002, -0.002);
    return normalize(e.xyy * objSDF(p + e.xyy, type) +
                     e.yyx * objSDF(p + e.yyx, type) +
                     e.yxy * objSDF(p + e.yxy, type) +
                     e.xxx * objSDF(p + e.xxx, type));
}

mat3 objRotation(float spin, float tx, float tz) {
    float cs = cos(spin), ss = sin(spin);
    float cx = cos(tx), sx = sin(tx);
    float cz = cos(tz), sz = sin(tz);
    mat3 ry = mat3(cs, 0.0, -ss, 0.0, 1.0, 0.0, ss, 0.0, cs);
    mat3 rx = mat3(1.0, 0.0, 0.0, 0.0, cx, sx, 0.0, -sx, cx);
    mat3 rz = mat3(cz, sz, 0.0, -sz, cz, 0.0, 0.0, 0.0, 1.0);
    return rz * rx * ry;
}

vec3 metalAlbedo(int m) {
    if (m == 0) return vec3(0.92, 0.93, 0.96);   // cromo
    if (m == 1) return vec3(1.00, 0.74, 0.33);   // oro
    if (m == 2) return vec3(0.88, 0.28, 0.20);   // cobre rojizo (las esferas rojas)
    if (m == 3) return vec3(0.10, 0.10, 0.12);   // acero negro
    return vec3(0.45, 0.62, 0.95);               // titanio azul
}

// d: dirección del rayo (mundo), s: dirección del sol. Devuelve rgb + cobertura.
vec4 skyObjects(vec3 d, vec3 s, float maxDist) {
    float t = frameTimeCounter;
    vec2 baseCell = floor(cameraPosition.xz / OBJ_CELL);
    float bestT = 1e9;
    vec4 result = vec4(0.0);
    float day = dayFactor(s);
    float night = nightFactor(s);

    for (int j = -2; j <= 2; j++)
    for (int i = -2; i <= 2; i++) {
        vec2 cell = baseCell + vec2(i, j);
        vec3 h  = hash33(vec3(cell, 7.7));
        if (h.x > SKY_OBJECT_DENSITY * 0.6) continue;
        vec3 h2 = hash33(vec3(cell, 19.3));
        vec3 h3 = hash33(vec3(cell, 41.9));

        vec2 xz = (cell + 0.2 + 0.6 * h.yz) * OBJ_CELL;
        xz += vec2(sin(t * 0.010 + h2.x * TAU), cos(t * 0.008 + h2.y * TAU)) * 28.0;
        float y = SKY_OBJECT_HEIGHT + (h2.z - 0.5) * 110.0 + sin(t * 0.25 + h.x * 40.0) * 2.5;
        float R = (9.0 + 17.0 * h2.x) * SKY_OBJECT_SIZE;

        // Aparecen de vez en cuando: cada objeto tiene su propia ventana de
        // visibilidad dentro de un ciclo de 6 minutos (3600 / 360 = 10 ciclos exactos,
        // así no hay salto cuando frameTimeCounter vuelve a 0).
        float phase = fract(t / 360.0 + h3.z * 7.13 + h2.x * 3.7);
        float win = SKY_OBJECT_FREQUENCY;
        float vis = 1.0;
        if (win < 0.999) {
            float edge = min(0.05, win * 0.25);
            vis = smoothstep(0.0, edge, phase) * (1.0 - smoothstep(win - edge, win, phase));
            if (phase > win) vis = 0.0;
        }
        if (vis <= 0.0) continue;

        vec3 c = vec3(xz.x, y, xz.y) - cameraPosition;
        float hd = length(c.xz);
        float fade = (1.0 - smoothstep(380.0, 500.0, hd)) * vis;
        if (fade <= 0.0) continue;

        float b = dot(d, c);
        float disc = b * b - dot(c, c) + R * R;
        if (disc < 0.0) continue;
        float sq0 = sqrt(disc);
        float t0 = max(b - sq0, 0.0);
        float t1 = b + sq0;
        if (t1 < 0.0 || t0 > bestT || t0 > maxDist) continue;

        int type = int(h3.x * 6.0);
        int metal = int(h3.y * 5.0);
        mat3 M = objRotation(t * (0.04 + 0.12 * h3.z) + h.y * TAU, (h2.y - 0.5) * 1.2, (h3.z - 0.5) * 0.8);
        mat3 Mi = transpose(M);

        vec3 ro = Mi * (-c) / R;    // cámara en espacio local
        vec3 rd = Mi * d;
        bool hit = false;
        vec3 pl;                    // punto (o centro del vóxel) en espacio local
        vec3 nl;                    // normal local
        float tt;
        float ao = 1.0;
        float plate = 1.0;          // variación de tono por bloque
        float vLight = 0.0;         // vóxeles-luz simétricos

        #ifdef VOXEL_OBJECTS
        // ---- Modelo de vóxeles: recorrido DDA de una cuadrícula NxNxN en [-1,1]^3 ----
        {
            const int NV = SKY_OBJECT_VOXELS;
            float vs = 2.0 / float(NV);
            vec3 rdS = vec3(abs(rd.x) < 1e-5 ? 1e-5 : rd.x, abs(rd.y) < 1e-5 ? 1e-5 : rd.y, abs(rd.z) < 1e-5 ? 1e-5 : rd.z);
            vec3 inv = 1.0 / rdS;
            vec3 tA = (-1.0 - ro) * inv, tB = (1.0 - ro) * inv;
            vec3 tmn = min(tA, tB), tmx = max(tA, tB);
            float tN = max(max(tmn.x, tmn.y), tmn.z);
            float tF = min(min(tmx.x, tmx.y), tmx.z);
            if (tF < max(tN, 0.0)) continue;
            float tc = max(tN, 0.0);
            vec3 p0 = ro + rdS * (tc + 1e-4);
            ivec3 cell = ivec3(clamp(floor((p0 + 1.0) / vs), vec3(0.0), vec3(float(NV - 1))));
            ivec3 stp = ivec3(sign(rdS));
            vec3 tDelta = abs(vs * inv);
            vec3 nextT = ((vec3(cell) + max(vec3(stp), vec3(0.0))) * vs - 1.0 - ro) * inv;
            nl = tN == tmn.x ? vec3(-float(stp.x), 0.0, 0.0) : (tN == tmn.y ? vec3(0.0, -float(stp.y), 0.0) : vec3(0.0, 0.0, -float(stp.z)));
            float thr = vs * 0.35;
            for (int k = 0; k < NV * 3; k++) {
                vec3 cc = (vec3(cell) + 0.5) * vs - 1.0;
                if (objSDF(cc, type) < thr) { hit = true; pl = cc; tt = tc; break; }
                if (nextT.x < nextT.y && nextT.x < nextT.z) { tc = nextT.x; nextT.x += tDelta.x; cell.x += stp.x; nl = vec3(-float(stp.x), 0.0, 0.0); }
                else if (nextT.y < nextT.z)                 { tc = nextT.y; nextT.y += tDelta.y; cell.y += stp.y; nl = vec3(0.0, -float(stp.y), 0.0); }
                else                                        { tc = nextT.z; nextT.z += tDelta.z; cell.z += stp.z; nl = vec3(0.0, 0.0, -float(stp.z)); }
                if (any(lessThan(cell, ivec3(0))) || any(greaterThanEqual(cell, ivec3(NV)))) break;
            }
            if (hit) {
                // Oclusión estilo Minecraft: vecinos sólidos en el plano de la cara
                vec3 ta = abs(nl.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
                vec3 tb = cross(nl, ta);
                vec3 fc = pl + nl * vs;
                float occ = 0.0;
                occ += step(objSDF(fc + ta * vs, type), thr);
                occ += step(objSDF(fc - ta * vs, type), thr);
                occ += step(objSDF(fc + tb * vs, type), thr);
                occ += step(objSDF(fc - tb * vs, type), thr);
                ao = 1.0 - occ * 0.12;
                // Tono por placa y luces simétricas (mismo hash en vóxeles espejados)
                vec3 ic = floor(abs(pl) / vs);
                plate = 0.88 + 0.24 * hash13(floor((pl + 1.0) / vs) + h.x * 91.0);
                vLight = step(0.93, hash13(ic + h.z * 57.0));
            }
        }
        #else
        // ---- Superficie suave (SDF trazado por esferas) ----
        tt = t0 / R;
        float tEnd = t1 / R;
        for (int k = 0; k < SKY_OBJECT_STEPS; k++) {
            pl = ro + rd * tt;
            float sd = objSDF(pl, type);
            if (sd < 0.0015) { hit = true; break; }
            tt += sd;
            if (tt > tEnd) break;
        }
        if (hit) {
            nl = objNormal(pl, type);
            ao = saturate(0.5 + 0.5 * objSDF(pl + nl * 0.08, type) / 0.08);
        }
        #endif
        if (!hit || tt * R > bestT) continue;
        bestT = tt * R;

        vec3 n = M * nl;
        vec3 albedo = metalAlbedo(metal) * plate;
        vec3 r = reflect(d, n);
        vec3 env = skyBase(r, s);
        // Suelo reflejado (selva oscura)
        vec3 ground = vec3(0.02, 0.07, 0.05) * (0.15 + day * 1.2);
        env = mix(env, ground, smoothstep(0.02, -0.25, r.y));
        // Reflejo del gigante gaseoso
        #ifdef GAS_GIANT
        env += vec3(0.15, 0.45, 0.75) * smoothstep(0.93, 0.99, dot(r, normalize(GG_DIR))) * (0.4 + day);
        #endif
        float lightOn = smoothstep(-0.05, 0.05, s.y);
        env += vec3(1.0, 0.92, 0.85) * pow(saturate(dot(r, s)), 300.0) * 60.0 * lightOn;
        float ndv = saturate(dot(n, -d));
        vec3 F = albedo + (1.0 - albedo) * pow(1.0 - ndv, 5.0);
        vec3 col = env * F * (0.55 + 0.45 * ao);
        col += albedo * 0.02 * (saturate(dot(n, s)) * day + 0.1);

        // Vetas luminosas (líneas simétricas pulsantes)
        float lines = abs(sin(pl.y * PI * 5.0)) * abs(sin(atan(pl.z, pl.x) * 4.0));
        #ifdef VOXEL_OBJECTS
        float seam = max(step(lines, 0.12), vLight);
        #else
        float seam = smoothstep(0.06, 0.0, lines);
        #endif
        float pulse = 0.6 + 0.4 * sin(t * 1.3 + h.z * TAU + pl.y * 3.0);
        vec3 glowCol = (metal == 1 || metal == 2) ? vec3(1.0, 0.55, 0.20) : vec3(0.15, 0.85, 1.00);
        col += glowCol * seam * pulse * (0.25 + night * 2.0) * SKY_OBJECT_GLOW;

        // Neblina atmosférica por distancia
        float dist = bestT;
        col = mix(col, skyBase(d, s), saturate(1.0 - exp(-dist / 1800.0)) * 0.6);
        result = vec4(col, fade);
    }
    return result;
}

Shader "Hidden/Exmod/Solid"
{
HLSLINCLUDE

#pragma editor_sync_compilation

#include "EffectCommon.hlsl"

// Keep these in line with the SolidShape enum.
#define SHAPE_SPHERE 1
#define SHAPE_CUBE 2
#define SHAPE_TORUS 3
#define SHAPE_KNOT 4
#define SHAPE_SPHERE_SWARM 5
#define SHAPE_CUBE_SWARM 6

int _Shape;
int _Resolution;
float _CameraZ;
float4x4 _ViewProjection;

float3 RotateAxis(float3 v, float3 axis, float angle)
{
    float s, c;
    sincos(angle, s, c);
    return v * c + cross(axis, v) * s + axis * dot(axis, v) * (1 - c);
}

float3 RandomAxis(float a, float b)
{
    float z = a * 2 - 1;
    return float3(Direction(b * TAU) * sqrt(max(1 - z * z, 0)), z);
}

// Surfaces

float3 CubeSurface(uint face, float2 uv)
{
    float3 v = float3(uv * 2 - 1, face < 3 ? 1 : -1);
    uint axis = face % 3;
    return axis == 0 ? v.zxy : axis == 1 ? v.yzx : v;
}

float3 KnotCurve(float u)
{
    float r = 0.62 + 0.27 * cos(3 * u);
    return float3(r * cos(2 * u), r * sin(2 * u), 0.33 * sin(3 * u));
}

float3 KnotSurface(float u, float v)
{
    float3 p = KnotCurve(u);
    float3 t = normalize(KnotCurve(u + 0.01) - p);
    float3 b = normalize(cross(t, p + float3(0, 0, 2)));
    float3 n = cross(b, t);
    float r = 0.17 + 0.05 * sin(u * 4 - _Beat.y * PI) + 0.12 * Hit(5) * sin(u * 11);
    return p + (n * cos(v) + b * sin(v)) * r;
}

float3 Surface(uint face, float2 uv)
{
    if (_Shape == SHAPE_CUBE || _Shape == SHAPE_CUBE_SWARM) return CubeSurface(face, uv) * 0.66;
    if (_Shape == SHAPE_TORUS)
    {
        float2 r = 1.05 + Direction(uv.y * TAU) * float2(0.2, 0);
        return float3(Direction((face + uv.x) / 6 * TAU) * r.x, sin(uv.y * TAU) * 0.2).xzy;
    }
    if (_Shape == SHAPE_KNOT) return KnotSurface((face + uv.x) / 6 * TAU, uv.y * TAU);
    return normalize(CubeSurface(face, uv));
}

// Strong right after a cut and almost gone by the next beat
float3 Deform(float3 v)
{
    float k = Hit(4.5);
    float t = _Beat.y * PI;
    float mode = RandInt(40, 0, 3);
    if (_Shape == SHAPE_CUBE) mode = 0;
    if (_Shape >= SHAPE_KNOT) return v;
    if (_Shape == SHAPE_TORUS)
    {
        float a = atan2(v.z, v.x);
        v.y += sin(a * 3 + t * 0.5) * (0.06 + 0.7 * k);
        return v;
    }
    if (mode == 0)
        v.xz = Rotate(v.xz, v.y * (4 * k + 0.35 * sin(t * 0.5)));
    else if (mode == 1)
        v.xz *= 1 + sin(v.y * 8 + t) * (0.5 * k + 0.07);
    else if (mode == 2)
        v.x += (smoothstep(0.3, 0.7, frac(v.y * 2.5)) - 0.5 + 0.2 * sin(t * 0.5)) *
               sin(floor(v.y * 2.5) * 2.4 + 1) * 1.6 * k;
    else
        v *= 1 + (sin(v.x * 5 + t) * sin(v.y * 6 + 1) * sin(v.z * 5 + 2)) * (1.1 * k + 0.16);
    return v;
}

// Placement

// A tilted turntable for a single shape
float3 PlaceSingle(float3 v)
{
    float spin = (_Beat.y * 0.35 + Hit(4) * 2) * RandSign(41);
    v = RotateAxis(v, float3(0, 1, 0), spin);
    v = RotateAxis(v, float3(1, 0, 0), RandRange(42, 0.25, 0.7));
    return RotateAxis(v, float3(0, 0, 1), RandRange(43, -0.5, 0.5));
}

// Keeps the shape visible: the torus goes around the body and the other shapes
// take the side of the canvas that the subject leaves open.
float3 SingleOffset()
{
    // Canvas height at the origin. The projection may be upside down for a texture.
    float unit = 2 * _CameraZ / abs(_ViewProjection._m11);
    float2 p = _Shape == SHAPE_TORUS ?
        float2(_Focus.x, clamp(_Focus.y - _Focus.z * 1.6, -0.25, 0.2)) :
        float2(-_Focus.x * 1.2, 0.05);
    return float3(p, 0) * unit;
}

float3 RotatePiece(float3 v, float2 cell)
{
    float3 axis = RandomAxis(CellRand(cell, 0), CellRand(cell, 1));
    float turn = _Beat.y * 0.4 + Hit(4) * 2 + CellRand(cell, 2) * 4;
    return RotateAxis(v, axis, turn * TAU / 4);
}

// The pieces of a swarm pop out from the center, then keep falling or rising.
float3 PlacePiece(float3 v, float2 cell)
{
    float t = _Beat.y;
    float3 p = float3(CellRand(cell, 3), CellRand(cell, 4), CellRand(cell, 5));
    p.y = frac(p.y + t * lerp(0.04, 0.12, CellRand(cell, 6)) * RandSign(44));
    p = (p * 2 - 1) * float3(1.35 * _Canvas.x, 1.7, 1.3);
    p *= lerp(0.2, 1, Rise(6));
    float size = lerp(0.14, 0.5, CellRand(cell, 7) * CellRand(cell, 8)) * Rise(7);

    // Large ones in the front would hide the subject.
    size = p.z > 0 ? min(size, 0.17) : size;
    return RotatePiece(v, cell) * size + p;
}

void VertSolid(uint vertexID : SV_VertexID,
               uint instanceID : SV_InstanceID,
               out float4 outPosition : SV_Position,
               out float3 outWorld : TEXCOORD0,
               out float3 outNormal : TEXCOORD1,
               out float2 outSurface : TEXCOORD2)
{
    // Quad corners of a grid on each of the six faces
    uint quad = vertexID / 6;
    uint corner = vertexID % 6;
    uint face = quad / (_Resolution * _Resolution);
    uint2 cell = uint2(quad % _Resolution, quad / _Resolution % _Resolution);
    cell.x += corner == 1 || corner == 2 || corner == 4;
    cell.y += corner == 2 || corner == 4 || corner == 5;
    float2 uv = (float2)cell / _Resolution;

    const float e = 0.004;
    float3 v = Deform(Surface(face, uv));
    float3 du = Deform(Surface(face, uv + float2(e, 0))) - Deform(Surface(face, uv - float2(e, 0)));
    float3 dv = Deform(Surface(face, uv + float2(0, e))) - Deform(Surface(face, uv - float2(0, e)));

    float3 normal = normalize(cross(du, dv));
    bool swarm = _Shape >= SHAPE_SPHERE_SWARM;
    outWorld = swarm ? PlacePiece(v, float2(instanceID, 0)) : PlaceSingle(v) + SingleOffset();
    outNormal = swarm ? RotatePiece(normal, float2(instanceID, 0)) : PlaceSingle(normal);
    outSurface = float2(face % 3, (face + uv.x) / 6);
    outPosition = mul(_ViewProjection, float4(outWorld, 1));
}

float4 FragSolid(float4 position : SV_Position,
                 float3 world : TEXCOORD0,
                 float3 normal : TEXCOORD1,
                 float2 surface : TEXCOORD2) : SV_Target
{
    // Cubes and the knot output weights of the three key colors.
    if (_Shape == SHAPE_CUBE || _Shape == SHAPE_CUBE_SWARM)
        return float4(round(surface.x) == float3(0, 1, 2), 1);
    if (_Shape == SHAPE_KNOT)
    {
        float x = surface.y * 36 - _Beat.y;
        float w = max(fwidth(x), 1e-4);
        float3 d = abs(frac((x - float3(0.5, 1.5, 2.5)) / 3 + 0.5) - 0.5) * 3;
        return float4(saturate((0.5 - d) / w + 0.5), 1);
    }

    // The others are shaded. The subject stands on the plane of Z = 0, which divides
    // the parts in front of it from those behind.
    float3 view = normalize(float3(0, 0, _CameraZ) - world);
    normal = normalize(normal);
    if (dot(normal, view) < 0) normal = -normal;
    float shade = saturate(dot(normal, normalize(float3(-0.5, 0.75, 0.6))) * 0.62 + 0.38);
    float rim = 1 - saturate(dot(normal, view));
    return float4(shade, saturate(world.z / max(fwidth(world.z), 1e-4) + 0.5), rim, 1);
}

ENDHLSL

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" }
        ZTest LEqual
        ZWrite On
        Cull Off

        Pass
        {
            Name "SolidPass"
            HLSLPROGRAM
            #pragma vertex VertSolid
            #pragma fragment FragSolid
            ENDHLSL
        }
    }
}

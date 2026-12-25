Shader "Hidden/Exmod/DistanceField"
{
    Properties
    {
        _MainTex("Source", 2D) = "black" {}
        _CoverageTex("Coverage", 2D) = "black" {}
    }

HLSLINCLUDE

#pragma editor_sync_compilation

#include "UnityCG.cginc"

sampler2D _MainTex;
float4 _MainTex_TexelSize;
sampler2D _CoverageTex;
float4 _CoverageTex_TexelSize;
float _Step;

void VertBlit(float4 position : POSITION,
              float2 texCoord : TEXCOORD0,
              out float4 outPosition : SV_Position,
              out float2 outTexCoord : TEXCOORD0)
{
    outPosition = UnityObjectToClipPos(position);
    outTexCoord = texCoord;
}

// Coverage value and its gradient per pixel
float3 SampleSlope(sampler2D tex, float2 uv, float2 texel)
{
    float c = tex2Dlod(tex, float4(uv, 0, 0)).r;
    float l = tex2Dlod(tex, float4(uv - float2(texel.x, 0), 0, 0)).r;
    float r = tex2Dlod(tex, float4(uv + float2(texel.x, 0), 0, 0)).r;
    float d = tex2Dlod(tex, float4(uv - float2(0, texel.y), 0, 0)).r;
    float u = tex2Dlod(tex, float4(uv + float2(0, texel.y), 0, 0)).r;
    return float3(c, r - l, u - d) * float3(1, 0.5, 0.5);
}

bool CrossesContour(float2 uv, float center)
{
    float2 t = _MainTex_TexelSize.xy;
    bool inside = center >= 0.5;
    return (tex2Dlod(_MainTex, float4(uv + float2(t.x, 0), 0, 0)).r >= 0.5) != inside ||
           (tex2Dlod(_MainTex, float4(uv - float2(t.x, 0), 0, 0)).r >= 0.5) != inside ||
           (tex2Dlod(_MainTex, float4(uv + float2(0, t.y), 0, 0)).r >= 0.5) != inside ||
           (tex2Dlod(_MainTex, float4(uv - float2(0, t.y), 0, 0)).r >= 0.5) != inside;
}

// Puts a seed on the 50% contour next to every pixel it passes by. The position
// has subpixel precision so that the field doesn't inherit the pixel stairs.
float4 FragSeed(float4 position : SV_Position,
                float2 texCoord : TEXCOORD0) : SV_Target
{
    float3 slope = SampleSlope(_MainTex, texCoord, _MainTex_TexelSize.xy);
    if (!CrossesContour(texCoord, slope.x)) return -1;
    float2 move = (0.5 - slope.x) * slope.yz / max(dot(slope.yz, slope.yz), 1e-4);
    move *= min(1, 1 / max(length(move), 1e-4));
    return float4(texCoord * _MainTex_TexelSize.zw + move, 0, 0);
}

float4 FragFlood(float4 position : SV_Position,
                 float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 pixel = texCoord * _MainTex_TexelSize.zw;
    float2 best = -1;
    float bestDistance = 1e10;
    for (int y = -1; y <= 1; y++)
    {
        for (int x = -1; x <= 1; x++)
        {
            float2 uv = texCoord + float2(x, y) * _Step * _MainTex_TexelSize.xy;
            if (any(uv < 0) || any(uv > 1)) continue;
            float2 seed = tex2Dlod(_MainTex, float4(uv, 0, 0)).xy;
            if (seed.x < 0) continue;
            float2 delta = seed - pixel;
            float d = dot(delta, delta);
            if (d < bestDistance)
            {
                bestDistance = d;
                best = seed;
            }
        }
    }
    return float4(best, 0, 0);
}

float4 FragResolve(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float3 slope = SampleSlope(_CoverageTex, texCoord, _CoverageTex_TexelSize.xy);
    float side = slope.x < 0.5 ? 1 : -1;
    float2 seed = tex2Dlod(_MainTex, float4(texCoord, 0, 0)).xy;

    // An image without any contour is entirely inside or outside.
    if (seed.x < 0) return side * 4;

    // Seeds are points, so distances wobble right next to the contour. The slope
    // of the coverage is more accurate there.
    float far = length(seed - texCoord * _MainTex_TexelSize.zw);
    float near = abs(slope.x - 0.5) / max(length(slope.yz), 0.02);
    float d = lerp(min(near, 2), far, smoothstep(0.75, 2, far));
    return side * d * _MainTex_TexelSize.y;
}

ENDHLSL

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" }
        ZTest Always
        ZWrite Off
        Cull Off

        Pass
        {
            Name "SeedPass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragSeed
            ENDHLSL
        }

        Pass
        {
            Name "FloodPass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragFlood
            ENDHLSL
        }

        Pass
        {
            Name "ResolvePass"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragResolve
            ENDHLSL
        }
    }
}

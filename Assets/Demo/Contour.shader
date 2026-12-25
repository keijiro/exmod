Shader "Hidden/Exmod/Contour"
{
    Properties
    {
        _MainTex("Source", 2D) = "black" {}
        _Picture("Picture", 2D) = "black" {}
    }

HLSLINCLUDE

#include "UnityCG.cginc"

sampler2D _MainTex, _Picture;
float4 _MainTex_TexelSize;
float _Jump;

void VertBlit(float4 position : POSITION,
              float2 texCoord : TEXCOORD0,
              out float4 outPosition : SV_Position,
              out float2 uv : TEXCOORD0)
{
    outPosition = UnityObjectToClipPos(position);
    uv = texCoord;
}

// The field has half the picture resolution. Seed between texels where a
// local plane fitted to confidence crosses the same 0.5 cut as the print.
float4 FragSeed(float2 uv : TEXCOORD0) : SV_Target
{
    float2 s = _MainTex_TexelSize.xy;
    float a = tex2D(_MainTex, uv - s).a;
    float b = tex2D(_MainTex, uv + float2(s.x, -s.y)).a;
    float c = tex2D(_MainTex, uv + float2(-s.x, s.y)).a;
    float d = tex2D(_MainTex, uv + s).a;
    float2 g = float2(b + d - a - c, c + d - a - b);
    float2 delta = g * (2 - a - b - c - d) / max(dot(g, g), 0.00001);
    float2 seed = uv + clamp(delta, -1, 1) * s;
    if (min(min(a, b), min(c, d)) > 0.5 || max(max(a, b), max(c, d)) <= 0.5)
        seed = -2;
    return float4(seed, 0, 1);
}

float2 Nearest(float2 uv)
{
    float2 best = -2;
    float bestD = 1e12;
    [unroll] for (int y = -1; y <= 1; y++)
    [unroll] for (int x = -1; x <= 1; x++)
    {
        float2 offset = float2(x, y) * _MainTex_TexelSize.xy * _Jump;
        float2 seed = tex2D(_MainTex, uv + offset).xy;
        float2 delta = (seed - uv) * _MainTex_TexelSize.zw;
        float d = dot(delta, delta);
        if (d < bestD)
        {
            bestD = d;
            best = seed;
        }
    }
    return best;
}

float4 FragPropagate(float2 uv : TEXCOORD0) : SV_Target
{
    return float4(Nearest(uv), 0, 1);
}

// Interpolate distances, not seed coordinates. On a medial axis two
// equally good seeds may sit on opposite sides of the picture.
float4 FragDistance(float2 uv : TEXCOORD0) : SV_Target
{
    float2 seed = Nearest(uv);
    float2 delta = (seed - uv) * _MainTex_TexelSize.zw;
    float d = seed.x < 0 ? 2 : length(delta) * _MainTex_TexelSize.y;
    return tex2D(_Picture, uv).a < 0.5 ? d : -d;
}

ENDHLSL

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" }
        ZTest Always
        ZWrite Off
        Cull Off

        Pass
        {
            Name "Seed"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragSeed
            ENDHLSL
        }

        Pass
        {
            Name "Propagate"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragPropagate
            ENDHLSL
        }

        Pass
        {
            Name "Distance"
            HLSLPROGRAM
            #pragma vertex VertBlit
            #pragma fragment FragDistance
            ENDHLSL
        }
    }
}

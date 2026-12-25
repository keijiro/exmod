Shader "Hidden/Exmod/Glyph"
{
    Properties
    {
        _MainTex("Font Texture", 2D) = "black" {}
    }

HLSLINCLUDE

#pragma editor_sync_compilation

#include "UnityCG.cginc"

sampler2D _MainTex;

void VertGlyph(float4 position : POSITION,
               float2 texCoord : TEXCOORD0,
               out float4 outPosition : SV_Position,
               out float2 outTexCoord : TEXCOORD0)
{
    outPosition = UnityObjectToClipPos(position);
    outTexCoord = texCoord;
}

float4 FragGlyph(float4 position : SV_Position,
                 float2 texCoord : TEXCOORD0) : SV_Target
{
    return tex2D(_MainTex, texCoord).a;
}

ENDHLSL

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" }
        ZTest Always
        ZWrite Off
        Cull Off

        // Boxes of neighboring letters may overlap. Max keeps their soft edges from
        // adding up.
        Blend One One
        BlendOp Max

        Pass
        {
            Name "GlyphPass"
            HLSLPROGRAM
            #pragma vertex VertGlyph
            #pragma fragment FragGlyph
            ENDHLSL
        }
    }
}

// Every pass is an effect. To add one, write a fragment shader in one of the
// Effect*.hlsl files and add a pass for it. The pass name shows up as the effect
// name, and the pass tags tell what the effect needs:
//
// "Shot"  - Preferred framing: Any, Wide, Medium, Close or Detail
// "Solid" - 3D shape to render into _SolidTex: see the SolidShape enum
//
// Docs/Effects.md has the rules that all of them follow.
//
Shader "Hidden/Exmod/Effects"
{
HLSLINCLUDE

#pragma editor_sync_compilation

#include "EffectCommon.hlsl"
#include "EffectSilhouette.hlsl"
#include "EffectCutout.hlsl"
#include "EffectPrint.hlsl"
#include "EffectPattern.hlsl"
#include "EffectType.hlsl"
#include "EffectSolid.hlsl"
#include "EffectPose.hlsl"

void VertEffect(float4 position : POSITION,
                float2 texCoord : TEXCOORD0,
                out float4 outPosition : SV_Position,
                out float2 outTexCoord : TEXCOORD0)
{
    outPosition = UnityObjectToClipPos(position);
    outTexCoord = texCoord;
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
            Name "SlideShadow"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSlideShadow
            ENDHLSL
        }

        Pass
        {
            Name "SliceWord"
            Tags { "Shot" = "Wide" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSliceWord
            ENDHLSL
        }

        Pass
        {
            Name "LatticeSphere"
            Tags { "Shot" = "Any" "Solid" = "Sphere" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragLatticeSphere
            ENDHLSL
        }

        Pass
        {
            Name "ContourRings"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragContourRings
            ENDHLSL
        }

        Pass
        {
            Name "EchoStack"
            Tags { "Shot" = "Wide" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragEchoStack
            ENDHLSL
        }

        Pass
        {
            Name "ZoomTunnel"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragZoomTunnel
            ENDHLSL
        }

        Pass
        {
            Name "Kaleidoscope"
            Tags { "Shot" = "Wide" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragKaleidoscope
            ENDHLSL
        }

        Pass
        {
            Name "LongShadow"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragLongShadow
            ENDHLSL
        }

        Pass
        {
            Name "Extrude"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragExtrude
            ENDHLSL
        }

        Pass
        {
            Name "TileShuffle"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTileShuffle
            ENDHLSL
        }

        Pass
        {
            Name "Shards"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragShards
            ENDHLSL
        }

        Pass
        {
            Name "DialRings"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragDialRings
            ENDHLSL
        }

        Pass
        {
            Name "Shutters"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragShutters
            ENDHLSL
        }

        Pass
        {
            Name "HexFlip"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragHexFlip
            ENDHLSL
        }

        Pass
        {
            Name "SplitScreen"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSplitScreen
            ENDHLSL
        }

        Pass
        {
            Name "Engraving"
            Tags { "Shot" = "Close" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragEngraving
            ENDHLSL
        }

        Pass
        {
            Name "SpiralEngraving"
            Tags { "Shot" = "Close" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSpiralEngraving
            ENDHLSL
        }

        Pass
        {
            Name "Misprint"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragMisprint
            ENDHLSL
        }

        Pass
        {
            Name "TriadPrint"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTriadPrint
            ENDHLSL
        }

        Pass
        {
            Name "Mosaic"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragMosaic
            ENDHLSL
        }

        Pass
        {
            Name "HalftoneFlood"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragHalftoneFlood
            ENDHLSL
        }

        Pass
        {
            Name "CrossHatch"
            Tags { "Shot" = "Close" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragCrossHatch
            ENDHLSL
        }

        Pass
        {
            Name "Sunburst"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSunburst
            ENDHLSL
        }

        Pass
        {
            Name "PopGrid"
            Tags { "Shot" = "Close" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragPopGrid
            ENDHLSL
        }

        Pass
        {
            Name "BubbleWave"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragBubbleWave
            ENDHLSL
        }

        Pass
        {
            Name "CheckerSwap"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragCheckerSwap
            ENDHLSL
        }

        Pass
        {
            Name "SpotBurst"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSpotBurst
            ENDHLSL
        }

        Pass
        {
            Name "WavePool"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragWavePool
            ENDHLSL
        }

        Pass
        {
            Name "Twirl"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTwirl
            ENDHLSL
        }

        Pass
        {
            Name "Confetti"
            Tags { "Shot" = "Wide" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragConfetti
            ENDHLSL
        }

        Pass
        {
            Name "GradientSteps"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragGradientSteps
            ENDHLSL
        }

        Pass
        {
            Name "FilmStrips"
            Tags { "Shot" = "Close" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragFilmStrips
            ENDHLSL
        }

        Pass
        {
            Name "WordWall"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragWordWall
            ENDHLSL
        }

        Pass
        {
            Name "WordWindow"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragWordWindow
            ENDHLSL
        }

        Pass
        {
            Name "WordRings"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragWordRings
            ENDHLSL
        }

        Pass
        {
            Name "WordStack"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragWordStack
            ENDHLSL
        }

        Pass
        {
            Name "OrbitHoop"
            Tags { "Shot" = "Wide" "Solid" = "Torus" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragOrbitHoop
            ENDHLSL
        }

        Pass
        {
            Name "TwistCube"
            Tags { "Shot" = "Any" "Solid" = "Cube" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTwistCube
            ENDHLSL
        }

        Pass
        {
            Name "CubeStorm"
            Tags { "Shot" = "Any" "Solid" = "CubeSwarm" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragCubeStorm
            ENDHLSL
        }

        Pass
        {
            Name "BallPit"
            Tags { "Shot" = "Any" "Solid" = "SphereSwarm" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragBallPit
            ENDHLSL
        }

        Pass
        {
            Name "CandyKnot"
            Tags { "Shot" = "Any" "Solid" = "Knot" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragCandyKnot
            ENDHLSL
        }

        Pass
        {
            Name "Puppet"
            Tags { "Shot" = "Wide" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragPuppet
            ENDHLSL
        }

        Pass
        {
            Name "JointRipples"
            Tags { "Shot" = "Any" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragJointRipples
            ENDHLSL
        }
    }
}

Shader "Hidden/Exmod/Prints"
{
    Properties
    {
        _MainTex("RVM Picture", 2D) = "black" {}
        _History("Motion History", 2DArray) = "" {}
        _Distance("Signed Distance", 2D) = "black" {}
        _Ink("Ink", Color) = (0, 0, 0, 1)
        _Accent("Accent", Color) = (1, 0, 0, 1)
        _Paper("Paper", Color) = (1, 1, 1, 1)
    }

HLSLINCLUDE

#pragma target 3.5
#include "Prints/Screen.hlsl"
#include "Prints/Contours.hlsl"
#include "Prints/Gestures.hlsl"
#include "Prints/Optics.hlsl"
#include "Prints/Panels.hlsl"
#include "Prints/Posters.hlsl"
#include "Prints/Press.hlsl"
#include "Prints/Signs.hlsl"
#include "Prints/Space.hlsl"
#include "Prints/Time.hlsl"
#include "Prints/Type.hlsl"

ENDHLSL

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" }
        ZTest Always
        ZWrite Off
        Cull Off

        Pass
        {
            Name "Topography"
            Tags { "Contours" = "On" }
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragTopography
            ENDHLSL
        }

        Pass
        {
            Name "DieCut"
            Tags { "Contours" = "On" }
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragDieCut
            ENDHLSL
        }

        Pass
        {
            Name "Inflate"
            Tags { "Contours" = "On" }
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragInflate
            ENDHLSL
        }

        Pass
        {
            Name "Ripple"
            Tags { "Contours" = "On" }
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragRipple
            ENDHLSL
        }

        Pass
        {
            Name "Skeleton"
            Tags { "Contours" = "On" }
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSkeleton
            ENDHLSL
        }

        Pass
        {
            Name "Bassline"
            Tags { "Contours" = "On" }
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragBassline
            ENDHLSL
        }

        Pass
        {
            Name "Solarize"
            Tags { "Contours" = "On" }
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSolarize
            ENDHLSL
        }

        Pass
        {
            Name "Tessera"
            Tags { "Contours" = "On" }
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragTessera
            ENDHLSL
        }

        Pass
        {
            Name "Clap"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragClap
            ENDHLSL
        }

        Pass
        {
            Name "String"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragString
            ENDHLSL
        }

        Pass
        {
            Name "Mobile"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragMobile
            ENDHLSL
        }

        Pass
        {
            Name "Spark"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSpark
            ENDHLSL
        }

        Pass
        {
            Name "Searchlight"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSearchlight
            ENDHLSL
        }

        Pass
        {
            Name "ElasticBand"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragElasticBand
            ENDHLSL
        }

        Pass
        {
            Name "Gravity"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragGravity
            ENDHLSL
        }

        Pass
        {
            Name "Targets"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragTargets
            ENDHLSL
        }

        Pass
        {
            Name "Fresnel"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragFresnel
            ENDHLSL
        }

        Pass
        {
            Name "Checkmate"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragCheckmate
            ENDHLSL
        }

        Pass
        {
            Name "Pinwheel"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragPinwheel
            ENDHLSL
        }

        Pass
        {
            Name "Moire"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragMoire
            ENDHLSL
        }

        Pass
        {
            Name "Vortex"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragVortex
            ENDHLSL
        }

        Pass
        {
            Name "Prism"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragPrism
            ENDHLSL
        }

        Pass
        {
            Name "Slalom"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSlalom
            ENDHLSL
        }

        Pass
        {
            Name "Hourglass"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragHourglass
            ENDHLSL
        }

        Pass
        {
            Name "Triptych"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragTriptych
            ENDHLSL
        }

        Pass
        {
            Name "Contact"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragContact
            ENDHLSL
        }

        Pass
        {
            Name "Twins"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragTwins
            ENDHLSL
        }

        Pass
        {
            Name "Shutters"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragShutters
            ENDHLSL
        }

        Pass
        {
            Name "Loupes"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragLoupes
            ENDHLSL
        }

        Pass
        {
            Name "Filmstrip"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragFilmstrip
            ENDHLSL
        }

        Pass
        {
            Name "Diptych"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragDiptych
            ENDHLSL
        }

        Pass
        {
            Name "Postage"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragPostage
            ENDHLSL
        }

        Pass
        {
            Name "Offset"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragOffset
            ENDHLSL
        }

        Pass
        {
            Name "Kick"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragKick
            ENDHLSL
        }

        Pass
        {
            Name "Elastic"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragElastic
            ENDHLSL
        }

        Pass
        {
            Name "Overprint"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragOverprint
            ENDHLSL
        }

        Pass
        {
            Name "Sunburst"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSunburst
            ENDHLSL
        }

        Pass
        {
            Name "Cutout"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragCutout
            ENDHLSL
        }

        Pass
        {
            Name "Newsprint"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragNewsprint
            ENDHLSL
        }

        Pass
        {
            Name "Duplex"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragDuplex
            ENDHLSL
        }

        Pass
        {
            Name "Intaglio"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragIntaglio
            ENDHLSL
        }

        Pass
        {
            Name "CrossStitch"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragCrossStitch
            ENDHLSL
        }

        Pass
        {
            Name "Facet"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragFacet
            ENDHLSL
        }

        Pass
        {
            Name "Stencil"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragStencil
            ENDHLSL
        }

        Pass
        {
            Name "Stretch"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragStretch
            ENDHLSL
        }

        Pass
        {
            Name "Keyline"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragKeyline
            ENDHLSL
        }

        Pass
        {
            Name "Confetti"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragConfetti
            ENDHLSL
        }

        Pass
        {
            Name "Herringbone"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragHerringbone
            ENDHLSL
        }

        Pass
        {
            Name "Vinyl"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragVinyl
            ENDHLSL
        }

        Pass
        {
            Name "Bolt"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragBolt
            ENDHLSL
        }

        Pass
        {
            Name "Daisy"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragDaisy
            ENDHLSL
        }

        Pass
        {
            Name "Traffic"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragTraffic
            ENDHLSL
        }

        Pass
        {
            Name "Rip"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragRip
            ENDHLSL
        }

        Pass
        {
            Name "Fans"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragFans
            ENDHLSL
        }

        Pass
        {
            Name "Speed"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSpeed
            ENDHLSL
        }

        Pass
        {
            Name "Woven"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragWoven
            ENDHLSL
        }

        Pass
        {
            Name "Saturn"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSaturn
            ENDHLSL
        }

        Pass
        {
            Name "Globe"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragGlobe
            ENDHLSL
        }

        Pass
        {
            Name "Runway"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragRunway
            ENDHLSL
        }

        Pass
        {
            Name "Helix"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragHelix
            ENDHLSL
        }

        Pass
        {
            Name "Cube"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragCube
            ENDHLSL
        }

        Pass
        {
            Name "Orbit"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragOrbit
            ENDHLSL
        }

        Pass
        {
            Name "Subway"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSubway
            ENDHLSL
        }

        Pass
        {
            Name "Portals"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragPortals
            ENDHLSL
        }

        Pass
        {
            Name "Afterimage"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragAfterimage
            ENDHLSL
        }

        Pass
        {
            Name "Chronograph"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragChronograph
            ENDHLSL
        }

        Pass
        {
            Name "Parade"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragParade
            ENDHLSL
        }

        Pass
        {
            Name "Difference"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragDifference
            ENDHLSL
        }

        Pass
        {
            Name "SlitScan"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragSlitScan
            ENDHLSL
        }

        Pass
        {
            Name "EchoChamber"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragEchoChamber
            ENDHLSL
        }

        Pass
        {
            Name "Blink"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragBlink
            ENDHLSL
        }

        Pass
        {
            Name "Undertow"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragUndertow
            ENDHLSL
        }

        Pass
        {
            Name "Move"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragMove
            ENDHLSL
        }

        Pass
        {
            Name "DrumMachine"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragDrumMachine
            ENDHLSL
        }

        Pass
        {
            Name "Tempo"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragTempo
            ENDHLSL
        }

        Pass
        {
            Name "Crossfade"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragCrossfade
            ENDHLSL
        }

        Pass
        {
            Name "Exmod"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragExmod
            ENDHLSL
        }

        Pass
        {
            Name "Marquee"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragMarquee
            ENDHLSL
        }

        Pass
        {
            Name "Knockout"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragKnockout
            ENDHLSL
        }

        Pass
        {
            Name "Exclaim"
            HLSLPROGRAM
            #pragma vertex VertPrint
            #pragma fragment FragExclaim
            ENDHLSL
        }
    }
}

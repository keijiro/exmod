using UnityEngine;
using UnityEngine.Experimental.Rendering;
using UnityEngine.Rendering;

namespace Exmod {

// Bakes block-letter words into distance field slices at startup. Every word is
// stretched to the same 2:1 box, like justified type on a poster.
public sealed class WordAtlas : MonoBehaviour
{
    // The box covers 80% of a slice. The rest is margin for the distance field.
    // WordDistance in EffectCommon.hlsl relies on the ratio and the 2:1 shape. Each
    // word takes 1.6 MB.
    const int SliceWidth = 1280;
    const int SliceHeight = 640;
    const float BoxRatio = 0.8f;
    const int FontSize = 480;
    const int GlyphPass = 0;

    [SerializeField] Font _font = null;
    [SerializeField] string[] _words =
    {
        "KICK", "BEAT", "BASS", "DROP", "MOVE", "JUMP", "LOUD", "BOOM",
        "FUNK", "RAVE", "HYPE", "SNAP", "PUMP", "FLIP", "WILD", "ROCK"
    };
    [SerializeField, HideInInspector] Shader _shader = null;

    internal RenderTexture Texture { get; private set; }
    internal int Count => _words.Length;

    internal void Initialize(DistanceField distanceField)
    {
        Texture = new RenderTexture(SliceWidth, SliceHeight, 0, GraphicsFormat.R16_SFloat)
        {
            name = "Word Atlas",
            dimension = TextureDimension.Tex2DArray,
            volumeDepth = Mathf.Max(1, _words.Length),
            filterMode = FilterMode.Bilinear,
            wrapMode = TextureWrapMode.Clamp
        };
        Texture.Create();

        var material = new Material(_shader);
        var coverage = RenderTexture.GetTemporary(
            SliceWidth, SliceHeight, 0, GraphicsFormat.R8_UNorm
        );
        coverage.wrapMode = TextureWrapMode.Clamp;
        var field = RenderTexture.GetTemporary(
            SliceWidth, SliceHeight, 0, GraphicsFormat.R16_SFloat
        );

        // The font texture may be rebuilt while it grows, so all the characters
        // have to be there before the first word is drawn.
        _font.RequestCharactersInTexture(string.Concat(_words) + "H", FontSize);
        material.mainTexture = _font.material.mainTexture;

        for (var i = 0; i < _words.Length; i++)
        {
            DrawWord(_words[i], coverage, material);
            distanceField.Build(coverage, field);
            Graphics.CopyTexture(field, 0, 0, Texture, i, 0);
        }

        RenderTexture.ReleaseTemporary(coverage);
        RenderTexture.ReleaseTemporary(field);
        Destroy(material);
    }

    internal void Release()
    {
        if (Texture == null) return;
        Texture.Release();
        Destroy(Texture);
        Texture = null;
    }

    void DrawWord(string word, RenderTexture target, Material material)
    {
        _font.GetCharacterInfo('H', out var reference, FontSize);

        // The box fits the ink, not the advance widths. Its height is that of an H, so
        // the words have to be in capitals.
        var (pen, min, max) = (0.0f, float.MaxValue, float.MinValue);
        foreach (var c in word)
        {
            _font.GetCharacterInfo(c, out var info, FontSize);
            min = Mathf.Min(min, pen + info.minX);
            max = Mathf.Max(max, pen + info.maxX);
            pen += info.advance;
        }
        var scale = new Vector2(BoxRatio / (max - min), BoxRatio / reference.maxY);
        var margin = (1 - BoxRatio) / 2;

        var previous = RenderTexture.active;
        RenderTexture.active = target;
        GL.Clear(false, true, Color.clear);
        GL.PushMatrix();
        GL.LoadOrtho();
        material.SetPass(GlyphPass);
        GL.Begin(GL.QUADS);
        pen = -min;
        foreach (var c in word)
        {
            _font.GetCharacterInfo(c, out var info, FontSize);
            var (x1, x2) = (margin + (pen + info.minX) * scale.x, margin + (pen + info.maxX) * scale.x);
            var (y1, y2) = (margin + info.minY * scale.y, margin + info.maxY * scale.y);
            DrawCorner(info.uvBottomLeft, x1, y1);
            DrawCorner(info.uvTopLeft, x1, y2);
            DrawCorner(info.uvTopRight, x2, y2);
            DrawCorner(info.uvBottomRight, x2, y1);
            pen += info.advance;
        }
        GL.End();
        GL.PopMatrix();
        RenderTexture.active = previous;
    }

    static void DrawCorner(Vector2 uv, float x, float y)
    {
        GL.TexCoord2(uv.x, uv.y);
        GL.Vertex3(x, y, 0);
    }
}

} // namespace Exmod

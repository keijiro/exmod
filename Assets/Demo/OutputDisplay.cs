using UnityEngine;

namespace Rvm.Demo {

public sealed class OutputDisplay : MonoBehaviour
{
    static readonly Color BackgroundTint = new(0.1f, 0.55f, 0.85f, 0.65f);

    [SerializeField, HideInInspector] Shader _compositeShader = null;
    [SerializeField, HideInInspector] Shader _preprocessShader = null;

    Material _compositeMaterial;
    Material _preprocessMaterial;
    RenderTexture _colorTexture;
    RenderTexture _compositeTexture;

    internal Texture CompositeTexture => _compositeTexture;

    internal void Initialize()
    {
        _compositeMaterial = new Material(_compositeShader);
        _compositeMaterial.SetColor("_Tint", BackgroundTint);
        _preprocessMaterial = new Material(_preprocessShader);
    }

    // Composites a source frame with the matte inferred from that same frame.
    internal void Present(Texture source, Texture matte)
    {
        var (width, height) = (matte.width, matte.height);
        EnsureTextures(width, height);

        _preprocessMaterial.SetVector(
            "_SourceSize",
            new Vector4(source.width, source.height, 0, 0)
        );
        _preprocessMaterial.SetFloat("_TargetAspect", (float)width / height);
        Graphics.Blit(source, _colorTexture, _preprocessMaterial, 0);

        _compositeMaterial.SetTexture("_ColorTex", _colorTexture);
        Graphics.Blit(matte, _compositeTexture, _compositeMaterial, 0);
    }

    internal void Clear()
    {
        if (_compositeTexture == null) return;
        var previous = RenderTexture.active;
        RenderTexture.active = _compositeTexture;
        GL.Clear(false, true, Color.clear);
        RenderTexture.active = previous;
    }

    internal void Release()
    {
        ReleaseTexture(ref _colorTexture);
        ReleaseTexture(ref _compositeTexture);
        Destroy(_compositeMaterial);
        Destroy(_preprocessMaterial);
        _compositeMaterial = null;
        _preprocessMaterial = null;
    }

    void EnsureTextures(int width, int height)
    {
        if (_compositeTexture != null && _compositeTexture.width == width &&
            _compositeTexture.height == height)
            return;

        ReleaseTexture(ref _colorTexture);
        ReleaseTexture(ref _compositeTexture);
        _colorTexture = CreateTexture(width, height, "RVM Presented Color");
        _compositeTexture = CreateTexture(width, height, "RVM Tinted Composite");
    }

    static RenderTexture CreateTexture(int width, int height, string name)
    {
        var texture = new RenderTexture(
            width,
            height,
            0,
            RenderTextureFormat.ARGB32,
            RenderTextureReadWrite.sRGB
        )
        {
            name = name,
            filterMode = FilterMode.Bilinear,
            wrapMode = TextureWrapMode.Clamp
        };
        texture.Create();
        return texture;
    }

    static void ReleaseTexture(ref RenderTexture texture)
    {
        if (texture == null) return;
        texture.Release();
        Destroy(texture);
        texture = null;
    }
}

} // namespace Rvm.Demo

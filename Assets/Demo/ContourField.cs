using UnityEngine;

namespace Rvm.Demo {

// Jump flooding only runs on the first draw of a new picture that needs
// contours. The signed distance can be shared across crops and beats.
sealed class ContourField
{
    readonly Material _material;
    RenderTexture _distance;
    bool _dirty;

    public ContourField(Shader shader) => _material = new Material(shader);

    public void Invalidate() => _dirty = true;

    public void Release()
    {
        ReleaseDistance();
        Object.Destroy(_material);
    }

    public RenderTexture Get(Texture picture)
    {
        if (!_dirty) return _distance;
        var w = picture.width / 2;
        var h = picture.height / 2;
        if (_distance == null || _distance.width != w || _distance.height != h)
        {
            ReleaseDistance();
            _distance = new RenderTexture(w, h, 0, RenderTextureFormat.RHalf)
            {
                name = "Exmod Signed Distance",
                wrapMode = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear
            };
            _distance.Create();
        }

        var a = RenderTexture.GetTemporary(w, h, 0, RenderTextureFormat.RGHalf);
        var b = RenderTexture.GetTemporary(w, h, 0, RenderTextureFormat.RGHalf);
        a.filterMode = b.filterMode = FilterMode.Point;
        a.wrapMode = b.wrapMode = TextureWrapMode.Clamp;
        Graphics.Blit(picture, a, _material, 0);
        for (var step = Mathf.NextPowerOfTwo(Mathf.Max(w, h)) / 2; step > 0; step /= 2)
        {
            _material.SetFloat("_Jump", step);
            Graphics.Blit(a, b, _material, 1);
            (a, b) = (b, a);
        }
        // One more single-texel step repairs most missed nearest neighbors.
        _material.SetTexture("_Picture", picture);
        Graphics.Blit(a, _distance, _material, 2);
        RenderTexture.ReleaseTemporary(a);
        RenderTexture.ReleaseTemporary(b);
        _dirty = false;
        return _distance;
    }

    void ReleaseDistance()
    {
        if (_distance == null) return;
        _distance.Release();
        Object.Destroy(_distance);
        _distance = null;
    }
}

} // namespace Rvm.Demo

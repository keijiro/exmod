using UnityEngine;
using UnityEngine.Rendering;

namespace Rvm.Demo {

sealed class PictureHistory
{
    // One beat of motion. Index samples by time so the trail stays the same
    // length when switching between a 25 fps clip and a 60 fps camera.
    const int Capacity = 8;
    const double Interval = 0.5 / Capacity;
    RenderTexture _frames;
    double _next;
    int _count;
    int _head;

    public void Clear()
    {
        _count = 0;
        _next = 0;
    }

    public void Record(RenderTexture picture, Material material, double time)
    {
        if (_frames == null || _frames.width != picture.width ||
            _frames.height != picture.height || _frames.graphicsFormat != picture.graphicsFormat)
        {
            Release();
            var desc = picture.descriptor;
            desc.dimension = TextureDimension.Tex2DArray;
            desc.volumeDepth = Capacity;
            _frames = new RenderTexture(desc)
            {
                name = "Exmod Motion History",
                wrapMode = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear
            };
            _frames.Create();
            material.SetTexture("_History", _frames);
        }

        if (time < _next) return;
        _next = time - time % Interval + Interval;
        _head = (_head + 1) % Capacity;
        _count = Mathf.Min(Capacity, _count + 1);
        Graphics.CopyTexture(picture, 0, 0, _frames, _head, 0);
        material.SetVector("_Ring", new Vector4(_head, _count - 1, Capacity, 0));
    }

    public void Release()
    {
        Clear();
        if (_frames == null) return;
        _frames.Release();
        Object.Destroy(_frames);
        _frames = null;
    }
}

} // namespace Rvm.Demo

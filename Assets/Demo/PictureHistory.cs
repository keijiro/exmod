using UnityEngine;
using UnityEngine.Rendering;

namespace Rvm.Demo {

sealed class PictureHistory
{
    // Sample in beats so the trail follows the tempo independently of
    // the camera or video frame rate.
    const int Capacity = 8;
    const double Interval = 1.0 / Capacity;
    RenderTexture _frames;
    double _next;
    int _count;
    int _head;

    public void Clear()
    {
        _count = 0;
        _next = 0;
    }

    public void Record(RenderTexture picture, Material material, double position)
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

        if (position < _next) return;
        _next = position - position % Interval + Interval;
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

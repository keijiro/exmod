using UnityEngine;
using UnityEngine.Experimental.Rendering;
using UnityEngine.Rendering;

namespace Exmod {

// Keep the order in line with the shape constants in Solid.shader.
public enum SolidShape { None, Sphere, Cube, Torus, Knot, SphereSwarm, CubeSwarm }

// Renders procedural 3D shapes into a texture that the effects shade and layer.
public sealed class SolidRenderer : MonoBehaviour
{
    const float FieldOfView = 28;
    const float CameraDistance = 5;

    // Every shape consists of six grids, either the faces of a cube or the segments of
    // a ring, so that one vertex shader can build them all.
    const int FaceCount = 6;

    const int SampleCount = 4;

    static readonly int ShapeID = Shader.PropertyToID("_Shape");
    static readonly int ResolutionID = Shader.PropertyToID("_Resolution");
    static readonly int CameraZID = Shader.PropertyToID("_CameraZ");
    static readonly int ViewProjectionID = Shader.PropertyToID("_ViewProjection");

    [SerializeField, HideInInspector] Shader _shader = null;

    CommandBuffer _commands;
    RenderTexture _target;

    internal Material Material { get; private set; }

    internal void Initialize()
    {
        Material = new Material(_shader);
        _commands = new CommandBuffer { name = "Solid" };
    }

    internal void Release()
    {
        ReleaseTarget();
        _commands.Release();
        Destroy(Material);
        _commands = null;
        Material = null;
    }

    internal Texture Render(SolidShape shape, int width, int height)
    {
        EnsureTarget(width, height);

        // Grid divisions and the number of copies. Swarms trade the former for the latter.
        var (resolution, instances) = shape switch
        {
            SolidShape.SphereSwarm => (12, 28),
            SolidShape.CubeSwarm => (1, 40),
            _ => (64, 1)
        };

        var projection = Matrix4x4.Perspective(
            FieldOfView, (float)width / height, 0.5f, CameraDistance * 2
        );
        var view = Matrix4x4.Translate(Vector3.back * CameraDistance);
        Material.SetInteger(ShapeID, (int)shape);
        Material.SetInteger(ResolutionID, resolution);
        Material.SetFloat(CameraZID, CameraDistance);
        Material.SetMatrix(
            ViewProjectionID, GL.GetGPUProjectionMatrix(projection, true) * view
        );

        _commands.Clear();
        _commands.SetRenderTarget(_target);
        _commands.ClearRenderTarget(true, true, Color.clear);
        _commands.DrawProcedural(
            Matrix4x4.identity, Material, 0, MeshTopology.Triangles,
            FaceCount * resolution * resolution * 6, instances
        );
        Graphics.ExecuteCommandBuffer(_commands);
        return _target;
    }

    void EnsureTarget(int width, int height)
    {
        if (_target != null && _target.width == width && _target.height == height) return;

        ReleaseTarget();
        _target = new RenderTexture(
            width, height, GraphicsFormat.R8G8B8A8_UNorm, GraphicsFormat.D32_SFloat
        )
        {
            name = "Solid",
            antiAliasing = SampleCount,
            filterMode = FilterMode.Bilinear,
            wrapMode = TextureWrapMode.Clamp
        };
        _target.Create();
    }

    void ReleaseTarget()
    {
        if (_target == null) return;
        _target.Release();
        Destroy(_target);
        _target = null;
    }
}

} // namespace Exmod

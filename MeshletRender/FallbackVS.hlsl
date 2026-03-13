struct Constants
{
    float4x4 World;
    float4x4 WorldView;
    float4x4 WorldViewProj;
    uint DrawMeshlets;
    float Time;
    float3 Padding;
};

struct VSInput
{
    float3 Position : POSITION;
    float3 Normal : NORMAL;
    float2 TexCoord : TEXCOORD0;
};

struct VSOutput
{
    float4 PositionHS : SV_Position;
    float3 PositionVS : POSITION0;
    float3 Normal : NORMAL0;
    float2 TexCoord : TEXCOORD0;
    uint MeshletIndex : COLOR0;
};

ConstantBuffer<Constants> Globals : register(b0);

VSOutput main(VSInput input)
{
    float3 pos = input.Position;

    // Keep the same simple animation used by mesh shader mode.
    float frequency = 10.0;
    float amplitude = 0.2;
    float speed = 3.0;
    pos.y += sin(pos.x * frequency + Globals.Time * speed) * amplitude;

    VSOutput output;
    output.PositionVS = mul(float4(pos, 1), Globals.WorldView).xyz;
    output.PositionHS = mul(float4(pos, 1), Globals.WorldViewProj);
    output.Normal = mul(float4(input.Normal, 0), Globals.World).xyz;
    output.TexCoord = input.TexCoord;
    output.MeshletIndex = 0;
    return output;
}

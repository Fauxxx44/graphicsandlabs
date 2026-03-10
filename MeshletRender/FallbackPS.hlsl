struct VertexOut
{
    float4 PositionHS : SV_Position;
    float3 PositionVS : POSITION0;
    float3 Normal : NORMAL0;
    float2 TexCoord : TEXCOORD0;
    uint MeshletIndex : COLOR0;
};

Texture2D gAlbedo : register(t0);
SamplerState gSamp : register(s0);

float4 main(VertexOut input) : SV_TARGET
{
    float ambientIntensity = 0.1;
    float3 lightColor = float3(1, 1, 1);
    float3 lightDir = -normalize(float3(-1, -1, -1));

    float2 uv = input.TexCoord;
    uv.y = 1.0 - uv.y;
    float3 diffuseColor = gAlbedo.Sample(gSamp, uv).rgb;

    float3 normal = normalize(input.Normal);
    float cosAngle = saturate(dot(normal, lightDir));
    float3 viewDir = -normalize(input.PositionVS);
    float3 halfAngle = normalize(lightDir + viewDir);

    float blinnTerm = saturate(dot(normal, halfAngle));
    blinnTerm = cosAngle != 0.0 ? blinnTerm : 0.0;
    blinnTerm = pow(blinnTerm, 64.0);

    float3 finalColor = (cosAngle + blinnTerm + ambientIntensity) * diffuseColor * lightColor;
    return float4(finalColor, 1);
}

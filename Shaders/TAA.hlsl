Texture2D prevFrame : register(t0);
Texture2D currFrame : register(t1);
Texture2D VelocityTexture : register(t2);

SamplerState gsamPointWrap : register(s0);
SamplerState gsamPointClamp : register(s1);
SamplerState gsamLinearWrap : register(s2);
SamplerState gsamLinearClamp : register(s3);
SamplerState gsamAnisotropicWrap : register(s4);
SamplerState gsamAnisotropicClamp : register(s5);
SamplerComparisonState gsamShadow : register(s6);

cbuffer TAAConstants : register(b0)
{
    float blendFactor;
    float jitterScale;
    float clampStrength;
    float sharpenStrength;
    int taaMode;
    float3 padding;
};

struct VSOut
{
    float4 PosH : SV_POSITION;
    float2 TexC : TEXCOORD;
};

struct PSOut
{
    float4 BackBuffer : SV_Target0;
    float4 HistoryTexture : SV_Target1;
};

VSOut VS(uint vid : SV_VertexID)
{
    VSOut output;

    float2 positions[3] =
    {
        float2(-1, -1),
        float2(-1, 3),
        float2(3, -1)
    };

    output.PosH = float4(positions[vid], 0, 1);
    output.TexC = output.PosH.xy * 0.5 + 0.5;
    output.TexC.y = 1.0 - output.TexC.y;
    return output;
}

float4 NeighborhoodMin(float2 uv)
{
    float4 c0 = currFrame.Sample(gsamLinearClamp, uv, int2(-1, -1));
    float4 c1 = currFrame.Sample(gsamLinearClamp, uv, int2(0, -1));
    float4 c2 = currFrame.Sample(gsamLinearClamp, uv, int2(1, -1));
    float4 c3 = currFrame.Sample(gsamLinearClamp, uv, int2(-1, 0));
    float4 c4 = currFrame.Sample(gsamLinearClamp, uv, int2(0, 0));
    float4 c5 = currFrame.Sample(gsamLinearClamp, uv, int2(1, 0));
    float4 c6 = currFrame.Sample(gsamLinearClamp, uv, int2(-1, 1));
    float4 c7 = currFrame.Sample(gsamLinearClamp, uv, int2(0, 1));
    float4 c8 = currFrame.Sample(gsamLinearClamp, uv, int2(1, 1));
    return min(c0, min(c1, min(c2, min(c3, min(c4, min(c5, min(c6, min(c7, c8))))))));
}

float4 NeighborhoodMax(float2 uv)
{
    float4 c0 = currFrame.Sample(gsamLinearClamp, uv, int2(-1, -1));
    float4 c1 = currFrame.Sample(gsamLinearClamp, uv, int2(0, -1));
    float4 c2 = currFrame.Sample(gsamLinearClamp, uv, int2(1, -1));
    float4 c3 = currFrame.Sample(gsamLinearClamp, uv, int2(-1, 0));
    float4 c4 = currFrame.Sample(gsamLinearClamp, uv, int2(0, 0));
    float4 c5 = currFrame.Sample(gsamLinearClamp, uv, int2(1, 0));
    float4 c6 = currFrame.Sample(gsamLinearClamp, uv, int2(-1, 1));
    float4 c7 = currFrame.Sample(gsamLinearClamp, uv, int2(0, 1));
    float4 c8 = currFrame.Sample(gsamLinearClamp, uv, int2(1, 1));
    return max(c0, max(c1, max(c2, max(c3, max(c4, max(c5, max(c6, max(c7, c8))))))));
}

PSOut PS(VSOut pin)
{
    PSOut pout;

    float2 velocity = VelocityTexture.Sample(gsamPointClamp, pin.TexC).xy;
    float2 prevTexC = saturate(pin.TexC - velocity);

    float4 currentColor = currFrame.Sample(gsamPointClamp, pin.TexC);
    float4 historyColor = prevFrame.Sample(gsamLinearClamp, prevTexC);

    float4 minC = NeighborhoodMin(pin.TexC);
    float4 maxC = NeighborhoodMax(pin.TexC);

    float4 clampedHistory = historyColor;
    if (taaMode == 2 || taaMode == 3 || taaMode == 4)
    {
        float4 neighborhoodClamp = clamp(historyColor, minC, maxC);
        clampedHistory = lerp(historyColor, neighborhoodClamp, saturate(clampStrength));
    }

    float motion = length(velocity);
    float motionFactor = saturate(motion * 100.0f);
    float adaptiveBlend = lerp(saturate(blendFactor), 1.0f, motionFactor);

    float4 taaColor = lerp(clampedHistory, currentColor, adaptiveBlend);

    if (taaMode == 4)
    {
        float2 texel = float2(1.0 / 1920.0, 1.0 / 1080.0);
        float4 n0 = currFrame.Sample(gsamLinearClamp, pin.TexC + float2(texel.x, 0));
        float4 n1 = currFrame.Sample(gsamLinearClamp, pin.TexC + float2(-texel.x, 0));
        float4 n2 = currFrame.Sample(gsamLinearClamp, pin.TexC + float2(0, texel.y));
        float4 n3 = currFrame.Sample(gsamLinearClamp, pin.TexC + float2(0, -texel.y));
        float4 blurred = (n0 + n1 + n2 + n3) * 0.25;
        taaColor = taaColor + (taaColor - blurred) * saturate(sharpenStrength);
    }

    float4 outColor = currentColor;
    if (taaMode == 1 || taaMode == 2 || taaMode == 3 || taaMode == 4)
    {
        outColor = taaColor;
    }

    pout.BackBuffer = outColor;
    pout.HistoryTexture = outColor;
    return pout;
}

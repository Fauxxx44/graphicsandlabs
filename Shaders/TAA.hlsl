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
    int taaMode;
    float2 padding;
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

PSOut PS(VSOut pin) : SV_Target
{
    PSOut pout;

    float2 velocity = VelocityTexture.Sample(gsamPointClamp, pin.TexC).xy;
    float2 prevTexC = pin.TexC - velocity;

    float4 currentColor = currFrame.Sample(gsamPointClamp, pin.TexC);
    float4 historyColor = prevFrame.Sample(gsamLinearClamp, prevTexC);

    float4 nearColor0 = currFrame.Sample(gsamLinearWrap, pin.TexC, int2(1, 0));
    float4 nearColor1 = currFrame.Sample(gsamLinearWrap, pin.TexC, int2(0, 1));
    float4 nearColor2 = currFrame.Sample(gsamLinearWrap, pin.TexC, int2(-1, 0));
    float4 nearColor3 = currFrame.Sample(gsamLinearWrap, pin.TexC, int2(0, -1));

    float4 boxMin = min(currentColor, min(nearColor0, min(nearColor1, min(nearColor2, nearColor3))));
    float4 boxMax = max(currentColor, max(nearColor0, max(nearColor1, max(nearColor2, nearColor3))));

    float4 clampedHistory = clamp(historyColor, boxMin, boxMax);
    float motion = length(velocity);
    float motionFactor = saturate(motion * 100.0f);
    float adaptiveBlend = lerp(blendFactor, 1.0f, motionFactor);
    float4 taaColor = lerp(clampedHistory, currentColor, adaptiveBlend);

    float4 outColor = taaColor;

    if (taaMode == 0)
    {
        outColor = currentColor;
    }
    else if (taaMode == 2)
    {
        outColor = currentColor;
    }
    else if (taaMode == 3)
    {
        float2 velVis = velocity * 40.0f + 0.5f;
        outColor = float4(saturate(velVis), 0.5f, 1.0f);
    }
    else if (taaMode == 4)
    {
        outColor = historyColor;
    }
    else if (taaMode == 5)
    {
        outColor = abs(currentColor - historyColor) * 8.0f;
    }

    pout.BackBuffer = outColor;
    pout.HistoryTexture = outColor;
    return pout;
}


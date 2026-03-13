Texture2D frameTex : register(t0);

SamplerState gsamPointWrap : register(s0);
SamplerState gsamPointClamp : register(s1);
SamplerState gsamLinearWrap : register(s2);
SamplerState gsamLinearClamp : register(s3);
SamplerState gsamAnisotropicWrap : register(s4);
SamplerState gsamAnisotropicClamp : register(s5);
SamplerComparisonState gsamShadow : register(s6);

cbuffer cbAtmosphere : register(b0)
{
    float3 sunDirection;
    float atmosphereEnabled;
    float3 sunColor;
    float sunIntensity;
    float3 planetCenter;
    float planetRadius;
    float atmosphereRadius;
    float rayleighStrength;
    float mieStrength;
    float mieG;
    float densityFalloff;
    float exposure;
    float horizonStrength;
    float debugViewMode;
    float skyBlend;
    float sunDiskSize;
    float3 horizonTint;
};

struct VSOut
{
    float4 PosH : SV_POSITION;
    float2 TexC : TEXCOORD;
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

float3 ComputeAtmosphere(float2 uv, out float dayAmount)
{
    const float PI = 3.14159265;

    float2 ndc = uv * 2.0 - 1.0;
    // Flip vertical sky direction so sun path stays in the upper hemisphere on screen.
    float skyY = -ndc.y;
    float3 viewDir = normalize(float3(ndc.x, skyY * 0.85 + 0.15, 1.25));
    float3 sunDir = normalize(sunDirection);
    float3 lightDir = -sunDir;

    float sunElevation = saturate(dot(lightDir, float3(0.0, 1.0, 0.0)));
    dayAmount = smoothstep(0.0, 0.22, sunElevation);

    float vDotL = saturate(dot(viewDir, lightDir));
    float vUp = dot(viewDir, float3(0.0, 1.0, 0.0));
    float zenith = saturate(vUp * 0.5 + 0.5);
    float horizon = pow(saturate(1.0 - abs(vUp)), 1.35) * max(0.05, horizonStrength);

    float phaseR = (3.0 / (16.0 * PI)) * (1.0 + vDotL * vDotL);
    float g = saturate(mieG);
    float denom = max(0.05, 1.0 + g * g - 2.0 * g * vDotL);
    float phaseM = (1.0 - g * g) / (4.0 * PI * pow(denom, 1.5));

    float density = exp(-max(0.0, vUp) * max(0.1, densityFalloff));
    float3 betaR = float3(0.35, 0.62, 1.0) * rayleighStrength;
    float3 betaM = float3(1.0, 0.92, 0.74) * mieStrength;

    float3 baseScatter = (betaR * phaseR + betaM * phaseM) * (0.35 + 0.65 * density);
    float3 dayScatter = baseScatter * (0.3 + 0.7 * dayAmount) * (0.45 + 0.45 * zenith + 0.65 * horizon);

    // Sunset warmth near the horizon.
    float sunsetBand = smoothstep(0.04, 0.35, sunElevation) * (1.0 - smoothstep(0.35, 0.75, sunElevation));
    float3 sunset = horizonTint * horizon * sunsetBand * (0.6 + 0.4 * vDotL);

    // Sun disk + glow.
    float diskSize = max(0.002, sunDiskSize);
    float disk = smoothstep(cos(diskSize), cos(diskSize * 0.35), vDotL);
    float glow = pow(vDotL, 64.0) * 0.22;
    float3 sunDisk = (disk * 1.8 + glow) * sunColor * sunIntensity * dayAmount;

    // Night sky tint so the transition to stars is smooth.
    float nightAmount = 1.0 - dayAmount;
    float3 nightTint = float3(0.01, 0.02, 0.05) * nightAmount * (0.2 + 0.8 * zenith);

    return (dayScatter * sunColor * max(0.0, sunIntensity)) + sunset + sunDisk + nightTint;
}

float4 PS(VSOut pin) : SV_Target
{
    float4 src = frameTex.Sample(gsamLinearClamp, pin.TexC);
    src.rgb = max(src.rgb, 0.0);

    if ((int)debugViewMode == 5)
    {
        float depthLike = saturate(length(src.xyz) * 0.05);
        return float4(depthLike, depthLike, depthLike, 1.0);
    }

    float dayAmount = 1.0;
    float3 atmos = max(ComputeAtmosphere(pin.TexC, dayAmount) * max(0.0, exposure), 0.0);

    if ((int)debugViewMode == 9)
    {
        return float4(atmos, 1.0);
    }

    if (atmosphereEnabled < 0.5)
    {
        return src;
    }

    float2 ndc = pin.TexC * 2.0 - 1.0;
    float skyY = -ndc.y;
    float zenith = saturate(skyY * 0.5 + 0.5);
    float horizon = pow(saturate(1.0 - abs(skyY)), 1.2);

    // During daytime, let atmosphere dominate over the starry cubemap.
    float blend = saturate(skyBlend * (0.25 + 0.55 * dayAmount + 0.20 * horizon));
    float3 skyComposited = lerp(src.rgb, max(src.rgb, atmos), blend);

    return float4(saturate(skyComposited), src.a);
}

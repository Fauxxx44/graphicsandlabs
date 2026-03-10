#pragma once

#include "d3dUtil.h"
#include "MathHelper.h"
#include "UploadBuffer.h"

struct ObjectConstants
{
    DirectX::XMFLOAT4X4 World = MathHelper::Identity4x4();
    DirectX::XMFLOAT4X4 PrevWorld;
    DirectX::XMFLOAT4X4 TexTransform = MathHelper::Identity4x4();
    UINT MaterialIndex;
    UINT IsWallhack = 0;
    UINT ObjPad1;
    UINT ObjPad2;
};

struct PassConstants
{
    DirectX::XMFLOAT4X4 View = MathHelper::Identity4x4();
    DirectX::XMFLOAT4X4 InvView = MathHelper::Identity4x4();
    DirectX::XMFLOAT4X4 Proj = MathHelper::Identity4x4();
    DirectX::XMFLOAT4X4 InvProj = MathHelper::Identity4x4();
    DirectX::XMFLOAT4X4 ViewProj = MathHelper::Identity4x4();
    DirectX::XMFLOAT4X4 InvViewProj = MathHelper::Identity4x4();
    DirectX::XMFLOAT4X4 ShadowTransform = MathHelper::Identity4x4();
    DirectX::XMFLOAT3 EyePosW = { 0.0f, 0.0f, 0.0f };
    float cbPerObjectPad1 = 0.0f;
    DirectX::XMFLOAT2 RenderTargetSize = { 0.0f, 0.0f };
    DirectX::XMFLOAT2 InvRenderTargetSize = { 0.0f, 0.0f };
    float NearZ = 0.0f;
    float FarZ = 0.0f;
    float TotalTime = 0.0f;
    float DeltaTime = 0.0f;

    DirectX::XMFLOAT4 AmbientLight = { 0.0f, 0.0f, 0.0f, 1.0f };
    DirectX::XMFLOAT4X4 JitteredViewProj;
    DirectX::XMFLOAT4X4 PrevViewProj;
};

struct MaterialData
{
    DirectX::XMFLOAT4 DiffuseAlbedo = { 1.0f, 1.0f, 1.0f, 1.0f };
    DirectX::XMFLOAT3 FresnelR0 = { 0.01f, 0.01f, 0.01f };
    float Roughness = 0.5f;

    DirectX::XMFLOAT4X4 MatTransform = MathHelper::Identity4x4();

    UINT DiffuseMapIndex = 0;
    UINT NormalMapIndex = 0;
    UINT MaterialPad1;
    UINT MaterialPad2;
};

struct LightConstants
{
    DirectX::XMFLOAT3 Color;
    float FalloffStart;
    DirectX::XMFLOAT3 Direction;
    float FalloffEnd;
    DirectX::XMFLOAT3 Position;
    float SpotPower;
    int type;
    float Strength;
    int CastsShadows;
    int isDebugOn;
    DirectX::XMFLOAT4X4 gWorld;
    DirectX::XMFLOAT4X4 LightViewProj;
    int enablePCF;
    int pcf_level;
};

struct TAAConstants
{
    float blendFactor = 0.01f;
    float jitterScale = 1.0f;
    float clampStrength = 0.8f;
    float sharpenStrength = 0.1f;
    int mode = 1;
    DirectX::XMFLOAT3 pad = { 0.0f, 0.0f, 0.0f };
};

struct AtmosphereConstants
{
    DirectX::XMFLOAT3 sunDirection = { 0.0f, -1.0f, 0.0f };
    float atmosphereEnabled = 1.0f;
    DirectX::XMFLOAT3 sunColor = { 1.0f, 1.0f, 1.0f };
    float sunIntensity = 1.0f;
    DirectX::XMFLOAT3 planetCenter = { 0.0f, 0.0f, 0.0f };
    float planetRadius = 1.0f;
    float atmosphereRadius = 2.0f;
    float rayleighStrength = 1.0f;
    float mieStrength = 0.5f;
    float mieG = 0.76f;
    float densityFalloff = 3.0f;
    float exposure = 1.0f;
    float horizonStrength = 1.0f;
    float debugViewMode = 0.0f;
    float skyBlend = 0.75f;
    float sunDiskSize = 0.030f;
    DirectX::XMFLOAT3 horizonTint = { 1.0f, 0.65f, 0.35f };
};

struct Vertex
{
    DirectX::XMFLOAT3 Pos;
    DirectX::XMFLOAT3 Normal;
    DirectX::XMFLOAT2 TexC;
    DirectX::XMFLOAT3 TangentU;
};

struct FrameResource
{
public:
    FrameResource(ID3D12Device* device, UINT passCount, UINT objectCount, UINT materialCount, UINT lightcount);
    FrameResource(const FrameResource& rhs) = delete;
    FrameResource& operator=(const FrameResource& rhs) = delete;
    ~FrameResource();

    Microsoft::WRL::ComPtr<ID3D12CommandAllocator> CmdListAlloc;

    std::unique_ptr<UploadBuffer<PassConstants>> PassCB = nullptr;
    std::unique_ptr<UploadBuffer<ObjectConstants>> ObjectCB = nullptr;
    std::unique_ptr<UploadBuffer<LightConstants>> LightCB = nullptr;
    std::unique_ptr<UploadBuffer<ShadowConstants>> ShadowCB = nullptr;
    std::unique_ptr<UploadBuffer<TAAConstants>> TAACB = nullptr;
    std::unique_ptr<UploadBuffer<AtmosphereConstants>> AtmosphereCB = nullptr;
    std::unique_ptr<UploadBuffer<MaterialData>> MaterialBuffer = nullptr;

    UINT64 Fence = 0;
};

Includes = {
    "constants.fxh"
    "standardfuncsgfx.fxh"
    "tiled_pointlights.fxh"
    "pdxmap.fxh"
    "shadow.fxh"
    "fow.fxh"
}

PixelShader =
{
    Samplers =
    {
        TerrainDiffuse =
        {
            Index = 0
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        HeightNormal =
        {
            Index = 1
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        TerrainColorTint =
        {
            Index = 2
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        SnowTexture =
        {
            Index = 3
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        TerrainNormal =
        {
            Index = 4
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        TerrainIDMap =
        {
            Index = 5
            MagFilter = "Point"
            MinFilter = "Point"
            MipFilter = "None"
            AddressU = "Clamp"
            AddressV = "Clamp"
        }
        ProvinceSecondaryColorMap =
        {
            Index = 6
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        SnowMudData =
        {
            Index = 7
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        CityLightsAndSnowNoise =
        {
            Index = 8
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        MudNormalSpec =
        {
            Index = 9
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        LightIndexMap =
        {
            Index = 10
            MagFilter = "Point"
            MinFilter = "Point"
            MipFilter = "Point"
            AddressU = "Clamp"
            AddressV = "Clamp"
        }
        LightDataMap =
        {
            Index = 11
            MagFilter = "Point"
            MinFilter = "Point"
            MipFilter = "Point"
            AddressU = "Clamp"
            AddressV = "Clamp"
        }
        ShadowMap =
        {
            Index = 12
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
            Type = "Shadow"
        }
        MudDiffuseGloss =
        {
            Index = 13
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Wrap"
            AddressV = "Wrap"
        }
        GradientBorderChannel1 =
        {
            Index = 14
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Clamp"
            AddressV = "Clamp"
        }
        GradientBorderChannel2 =
        {
            Index = 15
            MagFilter = "Linear"
            MinFilter = "Linear"
            MipFilter = "Linear"
            AddressU = "Clamp"
            AddressV = "Clamp"
        }
    }
}


VertexStruct VS_INPUT_TERRAIN_NOTEXTURE
{
    int4 position           : POSITION;
    int2 height             : TEXCOORD0;
};

VertexStruct VS_OUTPUT_TERRAIN
{
    float4 position         : PDX_POSITION;
    float2 uv               : TEXCOORD0;
    float2 uv2              : TEXCOORD1;
    float3 prepos           : TEXCOORD2;
    float4 vShadowProj      : TEXCOORD3;
    float4 vScreenCoord     : TEXCOORD4;
};


VertexShader =
{
    MainCode VertexShader
    [[
        VS_OUTPUT_TERRAIN main( const VS_INPUT_TERRAIN_NOTEXTURE VertexIn )
        {
            VS_OUTPUT_TERRAIN VertexOut;
            
            float2 pos = VertexIn.position.xy * QuadOffset_Scale_IsDetail.z + QuadOffset_Scale_IsDetail.xy;
        
            float vSatPosZ = saturate( VertexIn.position.z );
            float vUseAltHeight = vSatPosZ * vSnap[ clamp( int( VertexIn.position.z - 1.0f ), 0, 3 ) ];
        
            pos += vUseAltHeight 
                * float2( 1.0f - VertexIn.position.w, VertexIn.position.w )
                * QuadOffset_Scale_IsDetail.z;
        
            VertexOut.uv = float2( ( pos.x + 0.5f ) / MAP_SIZE_X,  ( pos.y + 0.5f ) / MAP_SIZE_Y );
            VertexOut.uv2.x = ( pos.x + 0.5f ) / MAP_SIZE_X;
            VertexOut.uv2.y = ( pos.y + 0.5f - MAP_SIZE_Y ) / -MAP_SIZE_Y;  
            VertexOut.uv2.xy *= float2( MAP_POW2_X, MAP_POW2_Y );
        
            float vHeight = VertexIn.height.x * ( 1.0f - vUseAltHeight ) + VertexIn.height.y * vUseAltHeight;
            vHeight *= 0.01f;
        
            VertexOut.prepos = float3( pos.x, vHeight, pos.y );
            VertexOut.position = mul( ViewProjectionMatrix, float4( VertexOut.prepos, 1.0f ) );
            
            VertexOut.vShadowProj = mul( ShadowMapTextureMatrix, float4( VertexOut.prepos, 1.0f ) );
            
            VertexOut.vScreenCoord.x = ( VertexOut.position.x * 0.5 + VertexOut.position.w * 0.5 );
            VertexOut.vScreenCoord.y = ( VertexOut.position.w * 0.5 - VertexOut.position.y * 0.5 );
        #ifdef PDX_OPENGL
            VertexOut.vScreenCoord.y = -VertexOut.vScreenCoord.y;
        #endif  
            VertexOut.vScreenCoord.z = VertexOut.position.w;
            VertexOut.vScreenCoord.w = VertexOut.position.w;    
        
            return VertexOut;
        }
    ]]
}

PixelShader =
{   
    MainCode PixelShaderTerrain
    [[      
        float4 main( VS_OUTPUT_TERRAIN Input ) : PDX_COLOR
        {
            float2 vOffsets = float2( -0.5f / MAP_SIZE_X, -0.5f / MAP_SIZE_Y );
            
            float vAllSame;
            float4 IndexU;
            float4 IndexV;
            calculate_map_tex_index( tex2D( TerrainIDMap, Input.uv + vOffsets.xy ), IndexU, IndexV, vAllSame );
                        
            float2 vTileRepeat = Input.uv2 * TERRAIN_TILE_FREQ;
            vTileRepeat.x *= MAP_SIZE_X/MAP_SIZE_Y;
            
            float lod = clamp( mipmapLevel( vTileRepeat ) - 0.85f, 0.0f, 6.0f );
            float vMipTexels = exp2( ATLAS_TEXEL_POW2_EXPONENT - lod );

            float4 vSampleW = sample_terrain( IndexU.w, IndexV.w, vTileRepeat, vMipTexels, lod );
            float4 diffuse = tex2Dlod( TerrainDiffuse, vSampleW ).rgba;
            float vGlossiness = diffuse.a;

            float4 terrain_normalRaw = tex2Dlod( TerrainNormal, vSampleW );

            if ( vAllSame < 1.0f )
            {
                float4 vSampleRD = sample_terrain( IndexU.x, IndexV.x, vTileRepeat, vMipTexels, lod );
                float4 vSampleLU = sample_terrain( IndexU.y, IndexV.y, vTileRepeat, vMipTexels, lod );
                float4 vSampleRU = sample_terrain( IndexU.z, IndexV.z, vTileRepeat, vMipTexels, lod );

                float4 ColorRD = tex2Dlod( TerrainDiffuse, vSampleRD ).rgba;
                float4 ColorLU = tex2Dlod( TerrainDiffuse, vSampleLU ).rgba;
                float4 ColorRU = tex2Dlod( TerrainDiffuse, vSampleRU ).rgba;

                float4 terrain_normalRD = tex2Dlod( TerrainNormal, vSampleRD );
                float4 terrain_normalLU = tex2Dlod( TerrainNormal, vSampleLU );
                float4 terrain_normalRU = tex2Dlod( TerrainNormal, vSampleRU );

                float2 vFrac = frac( float2( Input.uv.x * MAP_SIZE_X - 0.5f, Input.uv.y * MAP_SIZE_Y - 0.5f ) );
                float2 vSmoothFrac = vFrac * vFrac * ( 3.0f - 2.0f * vFrac );

                diffuse = lerp( 
                    lerp( ColorRU, ColorLU, vSmoothFrac.x ),
                    lerp( ColorRD, diffuse, vSmoothFrac.x ), 
                        vSmoothFrac.y );

                terrain_normalRaw = lerp( 
                    lerp( terrain_normalRU, terrain_normalLU, vSmoothFrac.x ),
                    lerp( terrain_normalRD, terrain_normalRaw, vSmoothFrac.x ), 
                        vSmoothFrac.y );
            }

            float3 terrain_normal = terrain_normalRaw.rbg - 0.5f;
            terrain_normal.xy *= 1.15f;
            float vSpec = 0.0f;

            // RotateVectorByVector((0, 1, 0), terrain_normal) == terrain_normal
            float3 normal = SafeNormalize3( terrain_normal, float3( 0.0f, 1.0f, 0.0f ) );

            float4 TerrainColor = tex2D( TerrainColorTint, Input.uv2 );

            float vSnowAlpha = 1.0f;
            diffuse.rgb = GetOverlay( diffuse.rgb, TerrainColor.rgb, COLORMAP_OVERLAY_STRENGTH );

            float4 vMudSnow = GetMudSnowColor( Input.prepos, SnowMudData );
            diffuse.rgb = ApplySnow( diffuse.rgb, Input.prepos, normal, vMudSnow, SnowTexture, CityLightsAndSnowNoise,
                vGlossiness, vSnowAlpha );
            diffuse.rgb = GetMudColor( diffuse.rgb, vMudSnow, Input.prepos, normal, vGlossiness, vSpec, MudDiffuseGloss,
                MudNormalSpec );

            float vBloomAlpha = 0.0f;
            gradient_border_apply( diffuse.rgb, normal, Input.uv2, GradientBorderChannel1, GradientBorderChannel2, 1.0f, vGBCamDistOverride_GBOutlineCutoff.zw, vGBCamDistOverride_GBOutlineCutoff.xy, vBloomAlpha );

            secondary_color_mask( diffuse.rgb, normal, Input.uv2, ProvinceSecondaryColorMap, vBloomAlpha );

            LightingProperties lightingProperties;
            lightingProperties._WorldSpacePos = Input.prepos;
        #if defined(PDX_DEBUG_SUN_LIGHT) || defined(PDX_DEBUG_SUN_LIGHT_WITH_SHADOW)
            lightingProperties._ToCameraDir = SafeNormalize3( vCamPos - Input.prepos, float3( 0.0f, 1.0f, 0.0f ) );
        #else
            lightingProperties._ToCameraDir = vec3(0.0);
        #endif
            lightingProperties._Normal = normal;
            lightingProperties._Diffuse = diffuse.rgb;
            lightingProperties._Glossiness = 0.0f;
            lightingProperties._SpecularColor = vec3(0.0);
            lightingProperties._NonLinearGlossiness = 1.0f;

            float3 diffuseLight = vec3(0.0);
            float4 vShadowFOW = tex2Dproj( ShadowMap, Input.vScreenCoord );
            float vShadowValue = saturate( vShadowFOW.r + ( 1.0f - ShadowFadeFactor ) );
            float fShadowTerm = max( ( 1.0f - SHADOW_WEIGHT_TERRAIN ) + SHADOW_WEIGHT_TERRAIN * vShadowValue, 0.1f );

            float3 vGlobeNormal = CalcGlobeNormal( Input.prepos.xz );
            float vNightFactor = DayNightFactor( vGlobeNormal );

            CalculateSunLightDiffuseCached( lightingProperties, fShadowTerm, vGlobeNormal, vNightFactor, diffuseLight );

            float3 vOut = ComposeLightSnowCached( lightingProperties, diffuseLight, vec3(0.0), vSnowAlpha, vNightFactor );

            vOut = lerp( vOut, diffuse.rgb, BORDER_LIGHT_REMOVAL_FACTOR * ( 1.0f - vBloomAlpha ) );

            float3 vFOW = ApplyFOWSampled( vOut, vShadowFOW );
            if ( BORDER_FOW_REMOVAL_FACTOR > 0.0f )
            {
                vOut = lerp( vFOW, vOut, BORDER_FOW_REMOVAL_FACTOR * ( 1.0f - vBloomAlpha ) );
            }
            else
            {
                vOut = vFOW;
            }

            vOut = DayNightWithBlendCached( vOut, vNightFactor, lerp(BORDER_NIGHT_DESATURATION_MAX, 1.0f, vBloomAlpha) );

            DebugReturn(vOut, lightingProperties, fShadowTerm);

            vOut = saturate( vOut );

            return float4( vOut, vNightFactor * CITY_LIGHTS_BLOOM_FACTOR );
        }       
    ]]

    MainCode PixelShaderUnderwater
    [[
        float4 main( VS_OUTPUT_TERRAIN Input ) : PDX_COLOR
        {
            clip( WATER_HEIGHT - Input.prepos.y + TERRAIN_WATER_CLIP_HEIGHT );

            float3 normal = SafeNormalize3( tex2D( HeightNormal, Input.uv2 ).rbg - 0.5f, float3( 0.0f, 1.0f, 0.0f ) );
            float3 diffuse = tex2D( TerrainDiffuse, Input.uv2 * float2(( MAP_SIZE_X / 32.0f ), ( MAP_SIZE_Y / 32.0f ) ) ).rgb;

            float3 waterColorTint = tex2D( TerrainColorTint, Input.uv2 ).rgb;     
            waterColorTint *= WATER_COLOR_LIGHTNESS;

            float vMin = 5.3f;
            float vMax = 13.0f; 

            float vWaterAlpha = saturate(( Input.prepos.y - vMin ) / ( vMax - vMin ) );

            LightingProperties lightingProperties;
            lightingProperties._WorldSpacePos = Input.prepos;
            lightingProperties._ToCameraDir = vec3(0.0);
            lightingProperties._Normal = normal;
            lightingProperties._Diffuse = diffuse;

            lightingProperties._Glossiness = 0.0f;
            lightingProperties._SpecularColor = vec3(0.0);
            lightingProperties._NonLinearGlossiness = 1.0f;

            float3 diffuseLight = vec3(0.0);
            float fShadowTerm = GetShadowScaled( SHADOW_WEIGHT_TERRAIN, Input.vScreenCoord, ShadowMap );

            float3 vGlobeNormal = CalcGlobeNormal( Input.prepos.xz );
            float vNightFactor = DayNightFactor( vGlobeNormal );

            CalculateSunLightDiffuseCached( lightingProperties, fShadowTerm, vGlobeNormal, vNightFactor, diffuseLight );

            float2 LightIndexUV = GetLightIndexUV( lightingProperties._WorldSpacePos );
            float4 LightIndices = tex2Dlod( LightIndexMap, float4( LightIndexUV, 0, 0 ) );
            for ( int i = 0; i < 4; ++i )
            {
                float LightIndex = LightIndices[i] * 255.0;
                if ( LightIndex >= 255.0 )
                    break;

                float4 LightData1 = tex2Dlod( LightDataMap, float4( ( LightIndex * 2 + 0.5 ) * INV_LIGHT_DATA_TEXTURE_SIZE, 0, 0, 0 ) );
                float4 LightData2 = tex2Dlod( LightDataMap, float4( ( LightIndex * 2 + 1.5 ) * INV_LIGHT_DATA_TEXTURE_SIZE, 0, 0, 0 ) );
                PointLight pointlight = GetPointLight( LightData1, LightData2 );
                CalculatePointLightDiffuse( pointlight, lightingProperties, diffuseLight );
            }

            float3 vOut = ComposeLightCached( lightingProperties, diffuseLight, vec3(0.0), vNightFactor );

            vOut = lerp( waterColorTint, vOut, vWaterAlpha );

            return float4( vOut, 1.0f );
        }
    ]]

    MainCode PixelShaderTerrainUnlit
    [[
        float4 main( VS_OUTPUT_TERRAIN Input ) : PDX_COLOR
        {   
            float fShadowTerm = CalculateShadow( Input.vShadowProj, ShadowMap);
            
            float FogColorFactor = 0.0;
            float FogAlphaFactor = 0.0;
            GetFogFactors( FogColorFactor, FogAlphaFactor, Input.prepos, 0.0, TerrainDiffuse, HeightNormal, TerrainColorTint);
            return float4( fShadowTerm, FogColorFactor, FogAlphaFactor, 1.0f );
        }
    ]]
}


BlendState BlendState
{
    BlendEnable = no
    AlphaTest = no
    WriteMask = "RED|GREEN|BLUE|ALPHA"
}


Effect terrain_low_gfx
{
    VertexShader = "VertexShader"
    PixelShader = "PixelShaderTerrain"
}

Effect terrain
{
    VertexShader = "VertexShader"
    PixelShader = "PixelShaderTerrain"
}

Effect underwater
{
    VertexShader = "VertexShader"
    PixelShader = "PixelShaderUnderwater"
}

Effect terrainunlit
{
    VertexShader = "VertexShader"
    PixelShader = "PixelShaderTerrainUnlit" 
}
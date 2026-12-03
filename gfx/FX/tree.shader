Includes = {
	"constants.fxh"
	"standardfuncsgfx.fxh"
	"shadow.fxh"
	"tiled_pointlights.fxh"
	"fow.fxh"
}

PixelShader =
{
	Samplers =
	{
		DiffuseMap =
		{
			Index = 0
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		NormalMap =
		{
			Index = 1
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		TintMap =
		{
			Index = 2
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		SeasonMap =
		{
			Index = 3
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		ColorMap =
		{
			Index = 4
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		ColorMapSecond =
		{
			Index = 5
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		SnowMudData =
		{
			Index = 6
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		ShadowMap =
		{
			Index = 8
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
			Type = "Shadow"
		}
		EnvironmentMap =
		{
			Index = 9
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
			Type = "Cube"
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
		GradientBorderChannel1 =
		{
			Index = 12
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		GradientBorderChannel2 =
		{
			Index = 13
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		TreeMaskTexture =
		{
			Index = 14
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}		
		ProvinceSecondaryColorMap =
		{
			Index = 15
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}			
	}
}


VertexStruct VS_INPUT_INSTANCE
{
    float3 vPosition	: POSITION;
	float3 vNormal      : TEXCOORD0;
	float4 vTangent		: TEXCOORD1;
	float2 vUV0			: TEXCOORD2;
	float2 vUV1			: TEXCOORD3;
	float4 vPos_YRot   	: TEXCOORD4;
	float3 vSlopes    	: TEXCOORD5;
};

VertexStruct VS_OUTPUT
{
    float4 vPosition		  	: PDX_POSITION;
	float4 vTexCoord0_TintUV  	: TEXCOORD0;
	float3 vNormal          	: TEXCOORD1;
	float3 vPos				  	: TEXCOORD2;
	float4 vShadowProj			: TEXCOORD3;
	float4 vScreenCoord			: TEXCOORD4;
	float3 vTangent          	: TEXCOORD5;
	float3 vBitangent          	: TEXCOORD6;
	float4 vPrePos_vSeasonColumn : TEXCOORD7;
};

VertexStruct VS_OUTPUT_SHADOW
{
    float4 	vPosition  		: PDX_POSITION;
	float2 	fDepth 			: TEXCOORD0;
	float2	vTexCoord0_UV  	: TEXCOORD1;
	float3 	vPos			: TEXCOORD2;
};


ConstantBuffer( 1, 32 )
{
	float4x4 	ShadowMapTextureMatrix;
	float	 	vSeasonLerp;
	float		vSeasonColumn;
	float		vTreeFade;
};


VertexShader =
{
	MainCode VertexShader
	[[
		VS_OUTPUT main( const VS_INPUT_INSTANCE v )
		{
			VS_OUTPUT Out;
		
			float vRandom = v.vPos_YRot.w / 6.28318531f;
			float vSummedRandom = v.vUV1.x + vRandom;
			vSummedRandom = vSummedRandom >= 1.0f ? vSummedRandom - 1.0f : vSummedRandom;
			
			float vHeightScaleFactor = 0.78f + vSummedRandom * 0.44f;
			float vWidthRandom = frac( vSummedRandom * 1.73f + 0.37f );
			float vWidthScaleFactor = 0.90f + vWidthRandom * 0.22f;
			Out.vPosition = float4( v.vPosition.xyz, 1.0 );
			Out.vPosition.xz *= vWidthScaleFactor;
			Out.vPosition.y *= vHeightScaleFactor;
		
			float randSin = sin( v.vPos_YRot.w );
			float randCos = cos( v.vPos_YRot.w );
		
			Out.vPosition.xz = float2( 
				Out.vPosition.x * randCos - Out.vPosition.z * randSin, 
				Out.vPosition.x * randSin + Out.vPosition.z * randCos );
		
			Out.vPosition.y += Out.vPosition.x * v.vSlopes.x + Out.vPosition.z * v.vSlopes.y;
			Out.vPosition.xyz += v.vPos_YRot.xyz;

			float vCrownWeight = saturate( v.vPosition.y / 1.65f );
			vCrownWeight *= vCrownWeight;
			float vWindPhase = v.vPos_YRot.x * 0.21f + v.vPos_YRot.z * 0.17f + v.vPosition.x * 0.45f + v.vPosition.z * 0.38f;
			float vSwayPrimary = sin( vGlobalTime * 0.85f + vWindPhase );
			float vSwayGust = cos( vGlobalTime * 0.45f + vWindPhase * 0.65f );
			Out.vPosition.x += ( vSwayPrimary * 0.032f + vSwayGust * 0.014f ) * vCrownWeight;
			Out.vPosition.z += ( vSwayGust * 0.024f - vSwayPrimary * 0.012f ) * vCrownWeight;
			
			Out.vPos = Out.vPosition.xyz;
		
			Out.vPosition = mul( ViewProjectionMatrix, Out.vPosition );
			
			Out.vTexCoord0_TintUV.xy = v.vUV0;
		
			Out.vNormal = v.vNormal;
			Out.vNormal.xz = float2( 
				Out.vNormal.x * randCos - Out.vNormal.z * randSin, 
				Out.vNormal.x * randSin + Out.vNormal.z * randCos );
			
			Out.vTangent = v.vTangent.xyz;
			Out.vTangent.xz = float2( 
				Out.vTangent.x * randCos - Out.vTangent.z * randSin, 
				Out.vTangent.x * randSin + Out.vTangent.z * randCos );
		
			Out.vBitangent = cross( Out.vTangent, Out.vNormal ) * v.vTangent.w;
			
			Out.vTexCoord0_TintUV.zw = float2( vRandom, 0.0f ) + v.vUV1;
			
			Out.vShadowProj = mul( ShadowMapTextureMatrix, float4( Out.vPos, 1.0f ) );	
			
			Out.vScreenCoord.x = ( Out.vPosition.x * 0.5 + Out.vPosition.w * 0.5 );
			Out.vScreenCoord.y = ( Out.vPosition.w * 0.5 - Out.vPosition.y * 0.5 );
		#ifdef PDX_OPENGL
			Out.vScreenCoord.y = -Out.vScreenCoord.y;
		#endif			
			Out.vScreenCoord.z = Out.vPosition.w;
			Out.vScreenCoord.w = Out.vPosition.w;
			
			Out.vPrePos_vSeasonColumn.xyz = v.vPosition.xyz;
			Out.vPrePos_vSeasonColumn.w = vSeasonColumn / 8.0;
			Out.vPrePos_vSeasonColumn.w += 1.0 / 16.0;
			
			return Out;
		}
		
	]]

	MainCode VertexShaderShadow
	[[
		VS_OUTPUT_SHADOW main( const VS_INPUT_INSTANCE v )
		{
			VS_OUTPUT_SHADOW Out;
		
			float vRandom = v.vPos_YRot.w / 6.28318531f;
			float vSummedRandom = v.vUV1.x + vRandom;
			vSummedRandom = vSummedRandom >= 1.0f ? vSummedRandom - 1.0f : vSummedRandom;
			
			float vHeightScaleFactor = 0.78f + vSummedRandom * 0.44f;
			float vWidthRandom = frac( vSummedRandom * 1.73f + 0.37f );
			float vWidthScaleFactor = 0.90f + vWidthRandom * 0.22f;
			Out.vPosition = float4( v.vPosition.xyz, 1.0f );
			Out.vPosition.xz *= vWidthScaleFactor;
			Out.vPosition.y *= vHeightScaleFactor;
		
			float randSin = sin( v.vPos_YRot.w );
			float randCos = cos( v.vPos_YRot.w );
		
			Out.vPosition.xz = float2( 
				Out.vPosition.x * randCos - Out.vPosition.z * randSin, 
				Out.vPosition.x * randSin + Out.vPosition.z * randCos );
		
			Out.vPosition.y += Out.vPosition.x * v.vSlopes.x + Out.vPosition.z * v.vSlopes.y;
			Out.vPosition.xyz += v.vPos_YRot.xyz;

			float vCrownWeight = saturate( v.vPosition.y / 1.65f );
			vCrownWeight *= vCrownWeight;
			float vWindPhase = v.vPos_YRot.x * 0.21f + v.vPos_YRot.z * 0.17f + v.vPosition.x * 0.45f + v.vPosition.z * 0.38f;
			float vSwayPrimary = sin( vGlobalTime * 0.85f + vWindPhase );
			float vSwayGust = cos( vGlobalTime * 0.45f + vWindPhase * 0.65f );
			Out.vPosition.x += ( vSwayPrimary * 0.032f + vSwayGust * 0.014f ) * vCrownWeight;
			Out.vPosition.z += ( vSwayGust * 0.024f - vSwayPrimary * 0.012f ) * vCrownWeight;
		
			Out.vPos = Out.vPosition.xyz;
		
			Out.vPosition 	= mul( ViewProjectionMatrix, Out.vPosition );
			Out.fDepth 		= Out.vPosition.zw;	
			
			Out.vTexCoord0_UV = v.vUV0;
		
			return Out;
		}
		
	]]
}

PixelShader =
{
	Code
	[[
		float GetTreeMask( in sampler2D TreeMaskTextureSampler, float3 vPos )
		{
			return 0.0f;
		}
	]]

	MainCode PixelShader
	[[	
		float3 ApplySnowTree( float3 vColor, float3 vPos, inout float3 vNormal, float4 vFoWColor, float vCrownHeight, out float vSnowAlpha )
		{
			vNormal = normalize( vNormal );
			float vIsSnow = GetSnow( vFoWColor );
			if ( vIsSnow <= 0.0f )
			{
				vSnowAlpha = 0.0f;
				return vColor;
			}
			float vSnowAmount = saturate( vIsSnow * 1.65f );
			float vNormalUp = saturate( vNormal.y );
			vNormalUp *= sqrt( vNormalUp );
			float vHeightMask = 0.30f + 0.70f * vCrownHeight;
			float vCamSnowFade = lerp( 0.72f, 1.0f, cam_distance( 60.0f, 260.0f ) );
			float vCoverage = saturate( vSnowAmount * ( vNormalUp * 0.78f + 0.22f ) * vHeightMask ) * vCamSnowFade;
			float3 vTreeSnowColor = float3( 0.78f, 0.83f, 0.90f );
			float vSnowBlend = vCoverage * 0.68f;
			vColor = lerp( vColor, vTreeSnowColor, vSnowBlend );
			vNormal = normalize( lerp( vNormal, float3( 0.0f, 1.0f, 0.0f ), vCoverage * 0.35f ) );
			vSnowAlpha = vSnowBlend;
			return vColor;
		}
		
		float4 main( VS_OUTPUT In ) : PDX_COLOR
		{
			float4 vDiffuseColor = tex2D( DiffuseMap, In.vTexCoord0_TintUV.xy );
			if( vCamPos.y < 80.0f )
				clip( vDiffuseColor.a - 0.5f );
			
			
			float2 uv = float2( ( ( In.vPos.x+0.5f ) / MAP_SIZE_X ), ( ( In.vPos.z+0.5f-MAP_SIZE_Y ) / -MAP_SIZE_Y )); 
			float vCrownHeight = saturate( In.vPrePos_vSeasonColumn.y / 1.65f );

			float3 vTintGamma = ToGamma( max( tex2D( TintMap, In.vTexCoord0_TintUV.zw ).rgb, vec3( 0.0001f ) ) );
			vTintGamma = saturate( vTintGamma * float3( 1.32f, 1.46f, 1.18f ) + float3( 0.03f, 0.05f, 0.02f ) );
			float3 vColor = GetOverlay( vDiffuseColor.rgb, ToLinear( vTintGamma ), 0.48f );	
			
			float3 vSeasonColorMap = lerp( tex2D( ColorMap, uv), tex2D( ColorMapSecond, uv), vSeasonLerp ).rgb;	
		
			vColor = GetOverlay( vColor, saturate( vSeasonColorMap * 1.28f ), 0.25f );

			vColor = pow( max( vColor, vec3( 0.0001f ) ), vec3( 0.90f ) ) * float3( 1.04f, 1.18f, 0.96f );
			
			float vSeasonTreeFade = saturate( saturate( (In.vPos.z/MAP_SIZE_Y) - TREE_SEASON_MIN )*TREE_SEASON_FADE_TWEAK );
			float3 vSeasonDelta = tex2D( SeasonMap, float2( In.vPrePos_vSeasonColumn.w, In.vTexCoord0_TintUV.w ) ).rgb - 0.5f;
			vColor *= saturate( vec3( 1.0f ) + vSeasonDelta * float3( 2.0f, 1.5f, 1.4f ) * vSeasonTreeFade );
			vColor += max( vSeasonDelta, vec3( 0.0f ) ) * ( float3( 0.35f, 0.20f, 0.10f ) * vSeasonTreeFade );
			float vAutumnWarmth = saturate( ( vSeasonDelta.r - vSeasonDelta.g ) * 4.5f ) * vSeasonTreeFade;
			vColor = lerp( vColor, vColor * float3( 1.75f, 0.84f, 0.44f ), vAutumnWarmth * 0.65f );

			vColor *= lerp( 0.78f, 1.14f, vCrownHeight );
		
			float3 vNormalSample = normalize( tex2D( NormalMap, In.vTexCoord0_TintUV.xy  ).rgb - 0.5f );
			float3x3 TBN = Create3x3( normalize( In.vTangent ), normalize( In.vBitangent ), normalize( In.vNormal ) );
			float3 vNormal = mul( vNormalSample, TBN );	
			
			float vSnowAlpha = 0;
			float4 vFoWColor = GetMudSnowColor( In.vPos, SnowMudData );
			vColor = ApplySnowTree( vColor, In.vPos, vNormal, vFoWColor, vCrownHeight, vSnowAlpha );

			float vBloomAlpha = 0.0f;
			gradient_border_apply( vColor.rgb, vNormal, uv, GradientBorderChannel1, GradientBorderChannel2, 1.0f, vGBCamDistOverride_GBOutlineCutoff.zw, vGBCamDistOverride_GBOutlineCutoff.xy, vBloomAlpha );

			secondary_color_mask( vColor.rgb, vNormal, uv, ProvinceSecondaryColorMap, vBloomAlpha );			

			float vSpecular 	= lerp( TREE_SPECULAR, 0.22f, vSnowAlpha );
			float vRoughness 	= lerp( TREE_ROUGHNESS, 0.62f, vSnowAlpha );
			float3 vPos = In.vPos.xyz;
		
			float3 vToCamDir = normalize(vCamPos - vPos);
			LightingProperties lightingProperties;
			lightingProperties._WorldSpacePos = vPos;
			lightingProperties._ToCameraDir = vToCamDir;
			lightingProperties._Normal = vNormal;
			lightingProperties._Diffuse = vColor;
			lightingProperties._Glossiness = vRoughness;
			lightingProperties._SpecularColor = vec3(vSpecular);
		#ifdef PDX_IMPROVED_BLINN_PHONG
			lightingProperties._NonLinearGlossiness = GetNonLinearGlossiness(vSpecular);
		#else
			lightingProperties._NonLinearGlossiness = 1.0f;
		#endif
			float3 diffuseLight = vec3(0.0);
			float3 specularLight = vec3(0.0);

			float4 vShadowFOW = tex2Dproj( ShadowMap, In.vScreenCoord );
			float vShadowValue = saturate( vShadowFOW.r + ( 1.0f - ShadowFadeFactor ) );
			float fShadowTerm = ( 1.0f - SHADOW_WEIGHT_TREE ) + SHADOW_WEIGHT_TREE * vShadowValue;

			float3 vGlobalNormal = CalcGlobeNormal( vPos.xz );
			float vNightFactor = DayNightFactor( vGlobalNormal );

			CalculateSunLightCached(lightingProperties, fShadowTerm, vGlobalNormal, vNightFactor, diffuseLight, specularLight);

			float vTranslucency = vCrownHeight * saturate( vNormal.y * 0.5f + 0.5f ) * ( 1.0f - vSnowAlpha ) * ( 1.0f - vNightFactor ) * fShadowTerm;
			diffuseLight += float3( 0.14f, 0.17f, 0.05f ) * vTranslucency;

		#ifndef LOW_END_GFX
			CalculatePointLights(lightingProperties, LightDataMap, LightIndexMap, diffuseLight, specularLight);

			float3 vEyeDir = -vToCamDir;
			float4 reflection = float4( reflect( vEyeDir, vNormal ), 3 - vRoughness * 3 );
			float3 reflectiveColor = texCUBEbias( EnvironmentMap, reflection ).rgb;

			diffuseLight += reflectiveColor * vSpecular;
		#endif

			vColor = ComposeLightSnowCached(lightingProperties, diffuseLight, specularLight, vSnowAlpha, vNightFactor );

			float3 vFOWColor = ApplyFOWSampled( vColor, vShadowFOW );
			if ( BORDER_FOW_REMOVAL_FACTOR > 0.0f )
			{
				vColor = lerp( vFOWColor, vColor, BORDER_FOW_REMOVAL_FACTOR * ( 1 - vBloomAlpha ) );
			}
			else
			{
				vColor = vFOWColor;
			}
			vColor.rgb = DayNightCached( vColor.rgb, vNightFactor );

			DebugReturn(vColor, lightingProperties, fShadowTerm);
			return float4( vColor, vTreeFade );
		}
	]]

	MainCode PixelShaderShadow
	[[	
		float4 main( VS_OUTPUT_SHADOW In ) : PDX_COLOR
		{
			float4 vDiffuseColor = tex2D( DiffuseMap, In.vTexCoord0_UV.xy );
			clip( vDiffuseColor.a - 0.5f );
			
			
			return float4( In.fDepth.xxx * In.fDepth.y, 1.0f);
		}
	]]

	MainCode PixelShaderUnlit
	[[
		float4 main( VS_OUTPUT In ) : PDX_COLOR
		{
			float4 vDiffuseColor = tex2D( DiffuseMap, In.vTexCoord0_TintUV.xy );
			if( vCamPos.y < 80.0f )
				clip( vDiffuseColor.a - 0.5f );
			
		
			float fShadowTerm = CalculateShadow( In.vShadowProj, ShadowMap);
			
			float FogColorFactor = 0.0;
			float FogAlphaFactor = 0.0;
			float ExtraHeight = In.vPrePos_vSeasonColumn.y * 4 - In.vPos.y * 0.5 + 6;
			GetFogFactors( FogColorFactor, FogAlphaFactor, In.vPos.xyz, ExtraHeight, TintMap, SeasonMap, ColorMap);
			
			return float4( fShadowTerm, FogColorFactor, FogAlphaFactor, 1.0f );
		}				
	]]
}


BlendState BlendState
{
	BlendEnable = yes
	AlphaTest = no
	WriteMask = "RED|GREEN|BLUE"
	
	SourceBlend = "SRC_ALPHA"
	DestBlend = "INV_SRC_ALPHA"
}


Effect tree_low_gfx
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
}

Effect tree
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
}

Effect treeshadow
{
	VertexShader = "VertexShaderShadow"
	PixelShader = "PixelShaderShadow"
}

Effect treeunlit
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderUnlit"
}

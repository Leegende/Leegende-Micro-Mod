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
		WaterColor =
		{
			Index = 0
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		Diffuse =
		{
			Index = 1
			MipMapLodBias = -0.4
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Clamp"
		}
		NormalMap =
		{
			Index = 2
			MipMapLodBias = -0.4
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Clamp"
		}
		RiverData =
		{
			Index = 3
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		LeanTexture1 =
		{
			Index = 4
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		LeanTexture2 =
		{
			Index = 5
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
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
		HeightNormal =
		{
			Index = 7
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		SnowMudTexture =
		{
			Index = 8
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		CityLightsAndSnowNoise =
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
		ReflectionCubeMap =
		{
			Index = 14
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
			Type = "Cube"
		}
		ShadowMap =
		{
			Index = 15
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
			Type = "Shadow"
		}
	}
}


VertexStruct VS_INPUT
{
    float4 vPosition   : POSITION;
	float4 vUV_Tangent : TEXCOORD0;
};

VertexStruct VS_OUTPUT
{
    float4 vPosition	    : PDX_POSITION;
	float2 vUV			    : TEXCOORD0;
	float2 vTangent			: TEXCOORD1;
	float4 vPrePos_Fade		: TEXCOORD2;
	float4 vScreenCoord		: TEXCOORD3;		
	float2 vWorldUV			: TEXCOORD4;
	float vTransp			: TEXCOORD5;
};


ConstantBuffer( 1, 32 )
{
	float4x4 ShadowMapTextureMatrix;
	float3 vTimeDirectionSeasonLerp;
};




VertexShader =
{
	MainCode VertexShader
	[[
		VS_OUTPUT main( const VS_INPUT v )
		{
			VS_OUTPUT Out;
		
			Out.vPosition = float4( v.vPosition.xyz, 1.0f );
		
			Out.vTransp = v.vPosition.w;
		
			float4 vTmpPos = float4( v.vPosition.xyz, 1.0f );
			Out.vPrePos_Fade.xyz = vTmpPos.xyz;
		
			float4 vDistortedPos = vTmpPos - float4( vCamLookAtDir * 0.05f, 0.0f );
		
			vTmpPos = mul( ViewProjectionMatrix, vTmpPos );
			
			// move z value slightly closer to camera to avoid intersections with terrain
			float vNewZ = dot( vDistortedPos, float4( GetMatrixData( ViewProjectionMatrix, 2, 0 ), GetMatrixData( ViewProjectionMatrix, 2, 1 ), GetMatrixData( ViewProjectionMatrix, 2, 2 ), GetMatrixData( ViewProjectionMatrix, 2, 3 ) ) );
			Out.vPosition = float4( vTmpPos.xy, vNewZ, vTmpPos.w );
			
			Out.vUV.yx = v.vUV_Tangent.xy;
			Out.vUV.x *= 0.15f;
		
			Out.vTangent = v.vUV_Tangent.zw;
			Out.vPrePos_Fade.w = saturate( 1.0f - v.vUV_Tangent.y );
		
			// Output the screen-space texture coordinates
			Out.vScreenCoord.x = ( Out.vPosition.x * 0.5 + Out.vPosition.w * 0.5 );
			Out.vScreenCoord.y = ( Out.vPosition.w * 0.5 - Out.vPosition.y * 0.5 );
		#ifdef PDX_OPENGL
			Out.vScreenCoord.y = -Out.vScreenCoord.y;
		#endif			
			Out.vScreenCoord.z = Out.vPosition.w;
			Out.vScreenCoord.w = Out.vPosition.w;
		
			Out.vWorldUV.x = ( Out.vPrePos_Fade.x + 0.5f ) / MAP_SIZE_X;
			Out.vWorldUV.y = ( Out.vPrePos_Fade.z + 0.5f - MAP_SIZE_Y ) / -MAP_SIZE_Y;	
			Out.vWorldUV.xy *= float2( MAP_POW2_X, MAP_POW2_Y );
		
			return Out;
		}
		
	]]
}

PixelShader =
{
	MainCode PixelShader
	[[
		float3 ApplyRiverSnow( float3 vColor, float3 vReflectColor, float3 vPos, inout float3 vNormal, float4 vMudSnowColor, in sampler2D SnowNoise, in float waterSideAlpha, out float vOutSpecGloss )
		{
			float vNoiseColor = tex2D( SnowNoise, vPos.xz * SNOW_ICE_NOISE_TILING ).a;
		
			float vIsSnow = GetSnow( vMudSnowColor );

			float vOpacity = cam_distance( SNOW_CAM_MIN, SNOW_CAM_MAX );
			vOpacity = SNOW_OPACITY_MIN + vOpacity * ( SNOW_OPACITY_MAX - SNOW_OPACITY_MIN );

			float vSnowAlpha = smoothstep( 0.0f, 1.0f, saturate( vIsSnow * vOpacity * 1.7 ) );
			vColor = lerp( vColor, 
			               lerp( saturate(SNOW_WATER_COLOR * vReflectColor), SNOW_COLOR, smoothstep(0.4, 0.75, saturate(vNoiseColor + waterSideAlpha))), 
			               vSnowAlpha );

			vNormal.y += lerp(20.0f, 1.0f, waterSideAlpha) * vSnowAlpha;
			vNormal = SafeNormalize3( vNormal, float3( 0.0f, 1.0f, 0.0f ) );
		
			vOutSpecGloss = vSnowAlpha;
		
			return vColor;
		}
	
		float4 main( VS_OUTPUT Input ) : PDX_COLOR
		{
			float2 vNewUV = Input.vUV;
			
			float vFlip = -1.0f;
			if ( Input.vUV.y < 0.5f )
			{
				vNewUV.y = 1.0f - vNewUV.y;
				vFlip = 1.0f;
			}
		
			vNewUV.y = saturate(vNewUV.y * 4 - 3);
		
			float3 waterColor = tex2D( WaterColor, Input.vWorldUV ).rgb;
		
			float4 diffuseColor = tex2D( Diffuse, float2( vNewUV.x, 1.0f - vNewUV.y ) );
			float2 waterSideAlpha = tex2D( RiverData, vNewUV ).br;
			if ( abs( Input.vUV.y - 0.5f ) <= 0.25f )
			{
				waterSideAlpha.x = 0.0f;
				waterSideAlpha.y = 1.0f; 
			}
				
			float2 B;
			float3 M;
			float3 waterNormal;
			float2 vTimeMultipliers[4];
			float loltime = 0.4;
			vTimeMultipliers[0] = vec2( 0.98f ) * loltime;
			vTimeMultipliers[1] = vec2( 1.03f ) * loltime;
			vTimeMultipliers[2] = vec2( 0.95f ) * loltime;
			vTimeMultipliers[3] = vec2( 1.02f ) * loltime;

			float2 vUVMultipliers[4];
			float lol1 = 0.6f;
			vUVMultipliers[0] = vec2( 0.4 ) * lol1;
			vUVMultipliers[1] = vec2( 0.4 ) * lol1;
			float lol = 0.4f;
			vUVMultipliers[2] = float2( 1.0f * lol, -1.0f * lol);
			vUVMultipliers[3] = float2( 1.0f * lol, -1.0f * lol);
		
			SampleWater( Input.vUV, vUVMultipliers, vTimeDirectionSeasonLerp.x * vTimeDirectionSeasonLerp.y * 0.05f, vTimeMultipliers, B, M, waterNormal, LeanTexture1, LeanTexture2 );
			
			float3 vToCamDir = SafeNormalize3( vCamPos - Input.vPrePos_Fade.xyz, float3( 0.0f, 1.0f, 0.0f ) );
			float3 Hraw = vToCamDir.xzy + float3( 0.0f, 0.0f, -1.0f );
			float Hlen2 = dot( Hraw, Hraw );
			float3 H = ( Hlen2 > 1e-8f ) ? ( Hraw * rsqrt( Hlen2 ) ) : float3( 0.0f, 0.0f, -1.0f );
			float Hz = ( abs( H.z ) > 1e-4f ) ? H.z : -1e-4f;
			float2 HWave = H.xy / Hz - B;
		
			float3 sigma = M - float3( B*B, B.x*B.y);
			float det = sigma.x*sigma.y - sigma.z*sigma.z;
			float e = HWave.x*HWave.x*sigma.y + HWave.y*HWave.y*sigma.x - 2*HWave.x*HWave.y*sigma.z;
			float spec = ( det <= 1e-6f ) ? 0.0f : min( exp( -0.5f * max( e, 0.0f ) / det ) / sqrt( det ), 5.0f );
		
			float3 normal = waterNormal;
		
		
			float gradientBorderFactor = clamp( cam_distance( GB_CAM_MIN, GB_CAM_MAX ), 0, GB_CAM_MAX_FILLING_CLAMP );

			float vBloomAlpha = 0.0f;	
			
			float3 vEyeDir = -vToCamDir;
			float3 reflection = reflect( vEyeDir, normal );
			float3 reflectiveColor = texCUBE( ReflectionCubeMap, reflection ).rgb * 1.3;

			float fresnelBias = 0.5f;
			float fresnel = saturate( dot( vToCamDir, normal ) ) * 0.5f;
			float fresnelInv = 1.0f - fresnel;
			float fresnelInv2 = fresnelInv * fresnelInv;
			float fresnelInv4 = fresnelInv2 * fresnelInv2;
			fresnel = saturate( fresnelBias + ( 1.0f - fresnelBias ) * ( fresnelInv4 * fresnelInv4 * fresnelInv2 ) );
			waterColor = waterColor * ( 1.0f - fresnel ) + reflectiveColor * fresnel;

			float3 diffuse = lerp( waterColor, diffuseColor.rgb, waterSideAlpha.x );
			
			float vSpecularIntensity = lerp( 0.085f, diffuseColor.a, waterSideAlpha.x ) * ( 1.0f - gradientBorderFactor*0.5 );
			float vGlossiness =  lerp( spec * 2.0f, 5.0f, waterSideAlpha.x );
			
			LightingProperties lightingProperties;
			lightingProperties._WorldSpacePos = Input.vPrePos_Fade.xyz;
			lightingProperties._ToCameraDir = vToCamDir;
			lightingProperties._Diffuse = diffuse;
			lightingProperties._Normal = normal;
			lightingProperties._Glossiness = vGlossiness;
			lightingProperties._SpecularColor = vec3(vSpecularIntensity);
			lightingProperties._NonLinearGlossiness = GetNonLinearGlossiness(vGlossiness);
			
			float3 diffuseLight = vec3(0.0);
			float3 specularLight = vec3(0.0);
		
			float4 vShadowFOW = tex2Dproj( ShadowMap, Input.vScreenCoord );
			float vShadowValue = saturate( vShadowFOW.r + ( 1.0f - ShadowFadeFactor ) );
			float fShadowTerm = ( 1.0f - SHADOW_WEIGHT_RIVER ) + SHADOW_WEIGHT_RIVER * vShadowValue;

			float3 vGlobeNormal = CalcGlobeNormal( Input.vPrePos_Fade.xz );
			float vNightFactor = DayNightFactor( vGlobeNormal );

			CalculateSunLightCached( lightingProperties, fShadowTerm, vGlobeNormal, vNightFactor, diffuseLight, specularLight );
			float3 vOut = ComposeLightCached(lightingProperties, diffuseLight, specularLight, vNightFactor);
			vOut = ApplyFOWSampled( vOut, vShadowFOW );
			vOut = DayNightWithBlendCached( vOut, vNightFactor, lerp(BORDER_NIGHT_DESATURATION_MAX, 1.0f, vBloomAlpha) );
			float vFadeValue = ( 1.0f - Input.vPrePos_Fade.w );
			float vFastFade = vFadeValue * vFadeValue * vFadeValue * vFadeValue;
			vFastFade = vFastFade * vFastFade;
			float vDesiredFade = (lerp( vFadeValue * 2.0f, 0.0f, saturate( waterSideAlpha.x * 4.0f ) ));
			float vAlphaMultiplier = saturate(lerp( vDesiredFade, 1.0f, vFastFade ));
			return float4( vOut, waterSideAlpha.y * vAlphaMultiplier * Input.vTransp );
		}
	]]
}


BlendState BlendState
{
	BlendEnable = yes
	AlphaTest = no
	SourceBlend = "src_alpha"
	DestBlend = "inv_src_alpha"
	WriteMask = "RED|GREEN|BLUE"
}

Effect river_low_gfx
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
}

Effect river
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
}

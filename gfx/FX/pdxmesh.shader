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
			MipMapLodBias = -0.5
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		SpecularMap =
		{
			Index = 1
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		NormalMap =
		{
			Index = 2
			MipMapLodBias = -0.35
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		FlagMap =
		{
			Index = 3
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "None"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		SnowMudData =
		{
			Index = 4
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		IntelMap =
		{
			Index = 5
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		FOWNoise =
		{
			Index = 6
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		EnvironmentMap =
		{
			Index = 7
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
			Type = "Cube"
		}
		LightIndexMap =
		{
			Index = 8
			MagFilter = "Point"
			MinFilter = "Point"
			MipFilter = "Point"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		LightDataMap =
		{
			Index = 9
			MagFilter = "Point"
			MinFilter = "Point"
			MipFilter = "Point"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		GradientBorderChannel1 =
		{
			Index = 10
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		GradientBorderChannel2 =
		{
			Index = 11
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}	
		ProvinceSecondaryColorMap =
		{
			Index = 12
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
		FOWHeight =
		{
			Index = 13
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Wrap"
			AddressV = "Wrap"
		}
	}
}


VertexStruct VS_INPUT_PDXMESHSTANDARD
{
    float3 vPosition		: POSITION;
	float3 vNormal      	: TEXCOORD0;
	float4 vTangent			: TEXCOORD1;
	float2 vUV0				: TEXCOORD2;
@ifdef PDX_MESH_UV1
	float2 vUV1				: TEXCOORD3;
@endif
};

VertexStruct VS_INPUT_PDXMESHSTANDARD_SKINNED
{
    float3 vPosition		: POSITION;
	float3 vNormal      	: TEXCOORD0;
	float4 vTangent			: TEXCOORD1;
	float2 vUV0				: TEXCOORD2;
@ifdef PDX_MESH_UV1
	float2 vUV1				: TEXCOORD3;
@endif
	uint4 vBoneIndex 		: TEXCOORD4;
	float3 vBoneWeight		: TEXCOORD5;
};

VertexStruct VS_OUTPUT_PDXMESHSTANDARD
{
    float4 vPosition	: PDX_POSITION;
	float3 vNormal		: TEXCOORD0;
	float3 vTangent		: TEXCOORD1;
	float3 vBitangent	: TEXCOORD2;
	float2 vUV0			: TEXCOORD3;
	float2 vUV1			: TEXCOORD4;
	float4 vPos_Height	: TEXCOORD5;
};

VertexStruct VS_OUTPUT_PDXMESHSHADOW
{
    float4 vPosition	: PDX_POSITION;
	float4 vDepthUV0	: TEXCOORD0;
};

VertexStruct VS_INPUT_DEBUGNORMAL
{
    float3 vPosition		: POSITION;
	float3 vNormal      	: TEXCOORD0;
	float4 vTangent			: TEXCOORD1;
	float2 vUV0				: TEXCOORD2;
	float2 vUV1				: TEXCOORD3;
	float  vOffset      	: TEXCOORD6;
};

VertexStruct VS_INPUT_DEBUGNORMAL_SKINNED
{
    float3 vPosition		: POSITION;
	float3 vNormal      	: TEXCOORD0;
	float4 vTangent			: TEXCOORD1;
	float2 vUV0				: TEXCOORD2;
	float2 vUV1				: TEXCOORD3;
	uint4 vBoneIndex		: TEXCOORD4;
	float3 vBoneWeight		: TEXCOORD5;
	float  vOffset      	: TEXCOORD6;
};

VertexStruct VS_OUTPUT_DEBUGNORMAL
{
    float4 vPosition : PDX_POSITION;
	float2 vUV0		 : TEXCOORD0;
	float  vOffset	 : TEXCOORD1;
};


ConstantBuffer( 1, 28 )
{
	float4x4 WorldMatrix;

	#// CMeshUserData
	float4 AtlasCoordinate;
	float vUVAnimSpeed;
};

#// this const buffer is only valid for trains
ConstantBuffer( 1, 28 )
{
	float4x4 WorldMatrix2; // an alias of WorldMatrix. i have to put a matrix here to shift train user data by 4x4 matrix since WorldMatrix is actually valud and being used
	float4 TrainColor;
	float2 TrainAlphaStart;
	float2 TrainAlphaDir;
};

ConstantBuffer( 2, 41 )
{
	float4x4 matBones[50]; // : Bones :register( c41 ); // 50 * 4 registers 41 - 241 
};


Code
[[

static const int PDXMESH_MAX_INFLUENCE = 4;

float3 SafeNormalize( float3 v, float3 fallback )
{
	float len2 = dot( v, v );
	return ( len2 > 1e-12f ) ? ( v * rsqrt( len2 ) ) : fallback;
}

]]


VertexShader =
{
	MainCode VertexPdxMeshStandard
	[[
		
		VS_OUTPUT_PDXMESHSTANDARD main( const VS_INPUT_PDXMESHSTANDARD v )
		{
		  	VS_OUTPUT_PDXMESHSTANDARD Out;
					
			float4 vPosition = float4( v.vPosition.xyz, 1.0f );
			Out.vNormal = SafeNormalize( mul( CastTo3x3( WorldMatrix ), v.vNormal ), float3( 0.0f, 1.0f, 0.0f ) );
			Out.vTangent = SafeNormalize( mul( CastTo3x3( WorldMatrix ), v.vTangent.xyz ), float3( 1.0f, 0.0f, 0.0f ) );
			Out.vBitangent = SafeNormalize( cross( Out.vNormal, Out.vTangent ) * v.vTangent.w, float3( 0.0f, 0.0f, 1.0f ) );
		
			Out.vPosition = mul( WorldMatrix, vPosition );
			Out.vPos_Height.xyz = Out.vPosition.xyz;
			Out.vPos_Height.w = v.vPosition.y;
			float wScale = ( abs( WorldMatrix[3][3] ) > 1e-6f ) ? WorldMatrix[3][3] : 1.0f;
			Out.vPos_Height /= wScale;
			Out.vPosition = mul( ViewProjectionMatrix, Out.vPosition );
			
			Out.vUV0 = v.vUV0;
#ifdef PDX_MESH_UV1
			Out.vUV1 = v.vUV1;
#else
			Out.vUV1 = v.vUV0;
#endif
		
			return Out;
		}
	]]

	MainCode VertexPdxMeshStandardSkinned
	[[
		
		VS_OUTPUT_PDXMESHSTANDARD main( const VS_INPUT_PDXMESHSTANDARD_SKINNED v )
		{
		  	VS_OUTPUT_PDXMESHSTANDARD Out;
					
			float4 vPosition = float4( v.vPosition.xyz, 1.0 );
			float4 vSkinnedPosition = float4( 0, 0, 0, 0 );
			float3 vSkinnedNormal = float3( 0, 0, 0 );
			float3 vSkinnedTangent = float3( 0, 0, 0 );
			float3 vSkinnedBitangent = float3( 0, 0, 0 );
		
			float4 vWeight = float4( v.vBoneWeight.xyz, 1.0f - v.vBoneWeight.x - v.vBoneWeight.y - v.vBoneWeight.z );
		
			for( int i = 0; i < PDXMESH_MAX_INFLUENCE; ++i )
		    {
				int nIndex = clamp( int( v.vBoneIndex[i] ), 0, 49 );
				float4x4 mat = matBones[nIndex];
				vSkinnedPosition += mul( mat, vPosition ) * vWeight[i];
		
				float3 vNormal = mul( CastTo3x3(mat), v.vNormal );
				float3 vTangent = mul( CastTo3x3(mat), v.vTangent.xyz );
				float3 vBitangent = cross( vNormal, vTangent ) * v.vTangent.w;
		
				vSkinnedNormal += vNormal * vWeight[i];
				vSkinnedTangent += vTangent * vWeight[i];
				vSkinnedBitangent += vBitangent * vWeight[i];
			}
		
			Out.vPosition = mul( WorldMatrix, vSkinnedPosition );
			Out.vPos_Height.xyz = Out.vPosition.xyz;
			Out.vPos_Height.w = vSkinnedPosition.y;
			float wScale = ( abs( WorldMatrix[3][3] ) > 1e-6f ) ? WorldMatrix[3][3] : 1.0f;
			Out.vPos_Height /= wScale;
			Out.vPosition = mul( ViewProjectionMatrix, Out.vPosition );
		
			Out.vNormal = SafeNormalize( mul( CastTo3x3(WorldMatrix), SafeNormalize( vSkinnedNormal, float3( 0.0f, 1.0f, 0.0f ) ) ), float3( 0.0f, 1.0f, 0.0f ) );
			Out.vTangent = SafeNormalize( mul( CastTo3x3(WorldMatrix), SafeNormalize( vSkinnedTangent, float3( 1.0f, 0.0f, 0.0f ) ) ), float3( 1.0f, 0.0f, 0.0f ) );
			Out.vBitangent = SafeNormalize( mul( CastTo3x3(WorldMatrix), SafeNormalize( vSkinnedBitangent, float3( 0.0f, 0.0f, 1.0f ) ) ), float3( 0.0f, 0.0f, 1.0f ) );
		
			Out.vUV0 = v.vUV0;
#ifdef PDX_MESH_UV1
			Out.vUV1 = v.vUV1;
#else
			Out.vUV1 = v.vUV0;
#endif			
			return Out;
		}
	]]

	MainCode VertexPdxMeshStandardShadow
	[[
		
		VS_OUTPUT_PDXMESHSHADOW main( const VS_INPUT_PDXMESHSTANDARD v )
		{
		  	VS_OUTPUT_PDXMESHSHADOW Out;
			float4 vPosition = float4( v.vPosition.xyz, 1.0 );
			Out.vPosition = mul( WorldMatrix, vPosition );
			Out.vPosition = mul( ViewProjectionMatrix, Out.vPosition );
			Out.vDepthUV0 = float4( Out.vPosition.zw, v.vUV0 );
			return Out;
		}
	]]

	MainCode VertexPdxMeshStandardSkinnedShadow
	[[
	
		VS_OUTPUT_PDXMESHSHADOW main( const VS_INPUT_PDXMESHSTANDARD_SKINNED v )
		{
		  	VS_OUTPUT_PDXMESHSHADOW Out;
					
			float4 vPosition = float4( v.vPosition.xyz, 1.0 );
			float4 vSkinnedPosition = float4( 0, 0, 0, 0 );
		
			float4 vWeight = float4( v.vBoneWeight.xyz, 1.0f - v.vBoneWeight.x - v.vBoneWeight.y - v.vBoneWeight.z );
		
			for( int i = 0; i < PDXMESH_MAX_INFLUENCE; ++i )
		    {
				int nIndex = clamp( int( v.vBoneIndex[i] ), 0, 49 );
				float4x4 mat = matBones[nIndex];
				vSkinnedPosition += mul( mat, vPosition ) * vWeight[i];
			}
		
			Out.vPosition = mul( WorldMatrix, vSkinnedPosition );
			Out.vPosition = mul( ViewProjectionMatrix, Out.vPosition );
			Out.vDepthUV0 = float4( Out.vPosition.zw, v.vUV0 );
			return Out;
		}
	]]

	MainCode VertexDebugNormal
	[[
		
		VS_OUTPUT_DEBUGNORMAL main( const VS_INPUT_DEBUGNORMAL v )
		{
		  	VS_OUTPUT_DEBUGNORMAL Out;
		
			Out.vPosition = mul( WorldMatrix, float4( v.vPosition.xyz, 1.0 ) );
			Out.vPosition.xyz += mul( CastTo3x3(WorldMatrix), v.vNormal ) * v.vOffset * 0.3f;
			Out.vPosition = mul( ViewProjectionMatrix, Out.vPosition );	
		
			Out.vUV0 = v.vUV0;
			Out.vOffset = v.vOffset; 
		
			return Out;
		}
	]]

	MainCode VertexDebugNormalSkinned
	[[
		
		VS_OUTPUT_DEBUGNORMAL main( const VS_INPUT_DEBUGNORMAL_SKINNED v )
		{
		  	VS_OUTPUT_DEBUGNORMAL Out;
					
			float4 vPosition = float4( v.vPosition.xyz, 1.0 );
			float4 vSkinnedPosition = float4( 0, 0, 0, 0 );
			float3 vSkinnedNormal = float3( 0, 0, 0 );
		
			float4 vWeight = float4( v.vBoneWeight.xyz, 1.0f - v.vBoneWeight.x - v.vBoneWeight.y - v.vBoneWeight.z );
		
			for( int i = 0; i < PDXMESH_MAX_INFLUENCE; ++i )
		    {
				int nIndex = clamp( int( v.vBoneIndex[i] ), 0, 49 );
				float4x4 mat = matBones[nIndex];
				vSkinnedPosition += mul( mat, vPosition ) * vWeight[i];	
				vSkinnedNormal += mul( CastTo3x3(mat), v.vNormal ) * vWeight[i];
			}
		
			Out.vPosition = mul( WorldMatrix, vSkinnedPosition );
			vSkinnedNormal = SafeNormalize( mul( CastTo3x3(WorldMatrix), vSkinnedNormal ), float3( 0.0f, 1.0f, 0.0f ) );
			Out.vPosition.xyz += vSkinnedNormal * v.vOffset * 0.3f * WorldMatrix[ 3 ][ 3 ];
			Out.vPosition = mul( ViewProjectionMatrix, Out.vPosition );	
		
			Out.vUV0 = v.vUV0;
			Out.vOffset = v.vOffset; 
			return Out;
		}
	]]
}

PixelShader =
{

	MainCode PixelPdxMeshStandard
	[[
		float3 ApplySnowMesh( float3 vColor, float3 vPos, inout float3 vNormal, float4 vFoWColor, out float vSnowAlpha )
		{
			float vIsSnow = GetSnow( vFoWColor );
			if ( vIsSnow <= 0.0f )
			{
				vSnowAlpha = 0.0f;
				return vColor;
			}
			float vSnowFade = saturate( saturate( vNormal.y - saturate( 1.0f - vIsSnow ) )*vIsSnow*5.5f*saturate( ( vNormal.y - 0.5f ) * 1000.0f ) );
						
			float vOpacity = cam_distance( SNOW_CAM_MIN, SNOW_CAM_MAX );
			vOpacity = SNOW_OPACITY_MIN + vOpacity * ( SNOW_OPACITY_MAX - SNOW_OPACITY_MIN );
			
			vColor = lerp( vColor, SNOW_COLOR, vSnowFade * vOpacity );
			vSnowAlpha = saturate( vIsSnow * 1.5f ) * vOpacity;
			
			//vNormal.y += 0.5f * vSnowFade;
			//vNormal = normalize( vNormal );
			
			return vColor;
		}

		float4 main( VS_OUTPUT_PDXMESHSTANDARD In ) : PDX_COLOR
		{
			float2 vUV0 = In.vUV0;

		#ifdef UV_ANIM
			const float SPEED_SCALE = 2.0f;
			float t = frac(vGlobalTime * vUVAnimSpeed * SPEED_SCALE);
			vUV0.y += t;
		#endif
		
		#ifdef ATLAS
			float4 vDiffuse = tex2D( DiffuseMap, (vUV0 + AtlasCoordinate.xy) / max( AtlasCoordinate.zw, vec2( 1e-5f ) ) );
		#else
			float4 vDiffuse = tex2D( DiffuseMap, vUV0 );
		#endif	

		#ifdef ALPHA_TEST
			clip(vDiffuse.a - 1.0);
		#endif
		
			float3 vPos = In.vPos_Height.xyz;
		
			float3 vColor = vDiffuse.rgb;
			float3 vInNormal = SafeNormalize( In.vNormal, float3( 0.0f, 1.0f, 0.0f ) );
			float4 vProperties = tex2D( SpecularMap, vUV0 );
			
			LightingProperties lightingProperties;
			
		#ifdef PDX_IMPROVED_BLINN_PHONG
			float4 vNormalMap = tex2D( NormalMap, vUV0 );
			
			#ifdef EMISSIVE
				float vEmissive = vNormalMap.b;
			#endif
			float3 vNormalSample =  UnpackRRxGNormal(vNormalMap);
			
			lightingProperties._Glossiness = vProperties.a;
			lightingProperties._NonLinearGlossiness = GetNonLinearGlossiness(lightingProperties._Glossiness);
		#else
			#ifdef EMISSIVE
				float vEmissive = vProperties.b;
			#endif
			float3 vNormalSample = UnpackNormal( NormalMap, vUV0 );
			
			lightingProperties._SpecularColor = vec3(vProperties.a);
			#ifdef GLOSSINESS
				lightingProperties._Glossiness = vProperties.g * 2048.0 * vProperties.g + 0.00001; // Small epsilon to avoid 0^0
			#else
				lightingProperties._Glossiness = SPECULAR_WIDTH;
			#endif
			lightingProperties._NonLinearGlossiness = 1.0f;
		#endif
		
			float3x3 TBN = Create3x3( SafeNormalize( In.vTangent, float3( 1.0f, 0.0f, 0.0f ) ), SafeNormalize( In.vBitangent, float3( 0.0f, 0.0f, 1.0f ) ), vInNormal );
			float3 vNormal = SafeNormalize( mul( vNormalSample, TBN ), vInNormal );
			
			// self shadowing
			float fShadowTerm = 1.0f;//CalculateShadowCascaded(vPos, ShadowMap);
			//fShadowTerm = (1.0f - SHADOW_WEIGHT_MESH) + SHADOW_WEIGHT_MESH * fShadowTerm;

			float vSnowAlpha = 0;
		#ifdef PDX_SNOW
			float4 vFoWColor = GetMudSnowColor( vPos, SnowMudData );
			vColor = ApplySnowMesh( vColor, vPos, vNormal, vFoWColor, vSnowAlpha );	
		#endif

		#ifdef PDX_GRADIENT_BORDERS
			// Gradient Borders
			float2 map_uv = float2( ( ( vPos.x+0.5f ) / MAP_SIZE_X ), ( ( vPos.z+0.5f-MAP_SIZE_Y ) / -MAP_SIZE_Y ));
			
			float vBloomAlpha = 0.0f;
			gradient_border_apply( vColor.rgb, vNormal, map_uv, GradientBorderChannel1, GradientBorderChannel2, 1.0f, vGBCamDistOverride_GBOutlineCutoff.zw, vGBCamDistOverride_GBOutlineCutoff.xy, vBloomAlpha );

			// Secondary color mask
			secondary_color_mask( vColor.rgb, vNormal, map_uv, ProvinceSecondaryColorMap, vBloomAlpha );	
		#endif
		
			float3 vToCamDir = SafeNormalize( vCamPos - vPos, float3( 0.0f, 1.0f, 0.0f ) );
			lightingProperties._WorldSpacePos = vPos;
			lightingProperties._ToCameraDir = vToCamDir;
			lightingProperties._Normal = vNormal;

		#ifdef PDX_IMPROVED_BLINN_PHONG
			float SpecRemapped = vProperties.g * vProperties.g * 0.4;
			float MetalnessRemapped = 1.0 - (1.0 - vProperties.b) * (1.0 - vProperties.b);
			lightingProperties._Diffuse = MetalnessToDiffuse(MetalnessRemapped, vColor);
			lightingProperties._SpecularColor = MetalnessToSpec(MetalnessRemapped, vColor, SpecRemapped);
		#else
			lightingProperties._Diffuse = vColor;
		#endif
			
			float3 diffuseLight = vec3(0.0);
			float3 specularLight = vec3(0.0);
			float3 vGlobalNormal = CalcGlobeNormal( vPos.xz );
			float vDayNightFactor = DayNightFactor( vGlobalNormal );

			CalculateSunLightCached(lightingProperties, fShadowTerm, vGlobalNormal, vDayNightFactor, diffuseLight, specularLight);
			CalculatePointLights(lightingProperties, LightDataMap, LightIndexMap, diffuseLight, specularLight);
		
		#ifdef PDX_IMPROVED_BLINN_PHONG
			float3 vEyeDir = -vToCamDir;
			float3 reflection = reflect( vEyeDir, vNormal );
			float MipmapIndex = GetEnvmapMipLevel(lightingProperties._Glossiness); 
			
			float3 reflectiveColor = texCUBElod( EnvironmentMap, float4(reflection, MipmapIndex) ).rgb * CubemapIntensity;
			specularLight += reflectiveColor * FresnelGlossy(lightingProperties._SpecularColor, -vEyeDir, lightingProperties._Normal, lightingProperties._Glossiness);
		#endif
		
		#ifdef PDX_SNOW
			vColor = ComposeLightSnowCached(lightingProperties, diffuseLight, specularLight, vSnowAlpha, vDayNightFactor);
		#else
			vColor = ComposeLightMeshCached(lightingProperties, diffuseLight, specularLight, vSnowAlpha, vDayNightFactor);
		#endif

			float alpha = 0.0f;
		#ifdef EMISSIVE
			vEmissive = vEmissive * vDayNightFactor;
			vColor = lerp( vColor, vDiffuse.rgb, vEmissive );
			alpha = vEmissive;
		#endif
		
			float FogColorFactor = 0.0;
			float FogAlphaFactor = 0.0;
			GetFogFactors( FogColorFactor, FogAlphaFactor, vPos, 0.0 /*In.vPos_Height.w * 1.0 + 2.5*/, FOWNoise, FOWHeight, IntelMap);
			vColor = ApplyFOW( vColor, FogColorFactor, min( FogAlphaFactor, NegFogMultiplier ) );

			vColor.rgb = DayNightCached( vColor.rgb, vDayNightFactor );

			DebugReturn(vColor, lightingProperties, fShadowTerm);
			
		#ifdef TRAIN
			alpha = TrainColor.a;
			vColor *= TrainColor.rgb;
			float2 toPos = vPos.xz - TrainAlphaStart;
			float cosPos2d = dot( toPos, TrainAlphaDir );
			float clipalpha = step( 0.0f, cosPos2d );
			float smoothalpha = smoothstep( 0.0f, 2.5f, length( toPos ) );

			alpha *= clipalpha * smoothalpha;

			return float4(vColor, alpha);
		#else
			return float4(vColor, max(alpha, MinMeshAlpha));
		#endif
		}
	]]
	
	
	MainCode PixelPdxMeshBuilding
	[[
		float4 main( VS_OUTPUT_PDXMESHSTANDARD In ) : PDX_COLOR
		{
			float2 vUV0 = In.vUV0;

		#ifdef ATLAS
			float4 vDiffuse = tex2D( DiffuseMap, (vUV0 + AtlasCoordinate.xy) / max( AtlasCoordinate.zw, vec2( 1e-5f ) ) );
		#else
			float4 vDiffuse = tex2D( DiffuseMap, vUV0 );
		#endif	

		#ifdef ALPHA_TEST
			clip(vDiffuse.a - 1.0);
		#endif
		
			float3 vPos = In.vPos_Height.xyz;
			float3 vColor = vDiffuse.rgb;

			// Fog of War
			float FogColorFactor = 0.0;
			float FogAlphaFactor = 0.0;
			GetFogFactors( FogColorFactor, FogAlphaFactor, vPos, 0.0, FOWNoise, FOWHeight, IntelMap);
			vColor = ApplyFOW( vColor, FogColorFactor, min( FogAlphaFactor, NegFogMultiplier ) );

			// Distance Fog
			vColor.rgb = ApplyDistanceFog( vColor.rgb, vPos );			

			return float4(vColor, 1.0f);
		}
	]]

	MainCode PixelPdxMeshBorder
	[[
	
		float4 main( VS_OUTPUT_PDXMESHSTANDARD In ) : PDX_COLOR
		{
			float4 vDiffuse = tex2D( DiffuseMap, In.vUV0 );
			
		#ifdef ALPHA_TEST
			clip(vDiffuse.a - 1.0);
		#endif
			
			float3 vPos = In.vPos_Height.xyz;
		
			float3 vColor = vDiffuse.rgb;
			float4 vProperties = tex2D( SpecularMap, In.vUV0 );
			
			float4 vNormalMap = tex2D( NormalMap, In.vUV0 );
			float3 vNormalSample = UnpackRRxGNormal(vNormalMap);
			
			LightingProperties lightingProperties;
			lightingProperties._Glossiness = vProperties.a;
			lightingProperties._NonLinearGlossiness = GetNonLinearGlossiness(lightingProperties._Glossiness);
		
			float3 vInNormal = SafeNormalize( In.vNormal, float3( 0.0f, 1.0f, 0.0f ) );
			float3x3 TBN = Create3x3( SafeNormalize( In.vTangent, float3( 1.0f, 0.0f, 0.0f ) ), SafeNormalize( In.vBitangent, float3( 0.0f, 0.0f, 1.0f ) ), vInNormal );
			float3 vNormal = SafeNormalize( mul( vNormalSample, TBN ), vInNormal );

			lightingProperties._WorldSpacePos = vPos;
			lightingProperties._ToCameraDir = SafeNormalize( vCamPos - vPos, float3( 0.0f, 1.0f, 0.0f ) );
			lightingProperties._Normal = vNormal;

			float SpecRemapped = vProperties.g * vProperties.g * 0.4;
			float MetalnessRemapped = 1.0 - (1.0 - vProperties.b) * (1.0 - vProperties.b);
			lightingProperties._Diffuse = MetalnessToDiffuse(MetalnessRemapped, vColor);
			lightingProperties._SpecularColor = MetalnessToSpec(MetalnessRemapped, vColor, SpecRemapped);
			
			float3 diffuseLight = vec3(0.0);
			float3 specularLight = vec3(0.0);
			ImprovedBlinnPhong(BORDER_SUN_INTENSITY, SafeNormalize( BORDER_SUN_DIRECTION, float3( 0.0f, 1.0f, 0.0f ) ), lightingProperties, diffuseLight, specularLight);
		
			//float3 vEyeDir = normalize( vPos - vCamPos.xyz );
			//float3 reflection = reflect( vEyeDir, vNormal );
			//float MipmapIndex = GetEnvmapMipLevel(lightingProperties._Glossiness); 
			
			//float3 reflectiveColor = texCUBElod( EnvironmentMap, float4(reflection, MipmapIndex) ).rgb * CubemapIntensity;
			//specularLight += reflectiveColor * FresnelGlossy(lightingProperties._SpecularColor, -vEyeDir, lightingProperties._Normal, lightingProperties._Glossiness);
		
			float3 DayAmbientColors[6];
			DayAmbientColors[0] = AmbientPosX;
			DayAmbientColors[1] = AmbientNegX;
			DayAmbientColors[2] = AmbientPosY;
			DayAmbientColors[3] = AmbientNegY;
			DayAmbientColors[4] = AmbientPosZ;
			DayAmbientColors[5] = AmbientNegZ;
		
			float3 vAmbientColor = AmbientLight(lightingProperties._Normal, 0.0, DayAmbientColors, DayAmbientColors);
			float3 diffuse = ((vAmbientColor + diffuseLight) * lightingProperties._Diffuse) * HdrRange;
			vColor = diffuse + specularLight;

			//vColor.rgb = ApplyDistanceFog( vColor.rgb, vPos );			
			
			return float4( vColor, 0 );
		}
	]]

	MainCode PixelPdxMeshStandardShadow
	[[
			
		float4 main( VS_OUTPUT_PDXMESHSHADOW In ) : PDX_COLOR
		{
			float safeDepthY = ( abs( In.vDepthUV0.y ) > 1e-6f ) ? In.vDepthUV0.y : 1e-6f;
			return float4( In.vDepthUV0.xxx / safeDepthY, 1.0f );
		}
	]]

	MainCode PixelPdxMeshNoShadow
	[[
			
		float4 main( VS_OUTPUT_PDXMESHSHADOW In ) : PDX_COLOR
		{
			clip( -1.f );
			return float4( 1,1,1,1 );
		}
	]]

	MainCode PixelPdxMeshAlphaBlendShadow
	[[
			
		float4 main( VS_OUTPUT_PDXMESHSHADOW In ) : PDX_COLOR
		{
			float4 vColor = tex2D( DiffuseMap, In.vDepthUV0.zw );
			clip( vColor.a - 0.5f );
			float safeDepthY = ( abs( In.vDepthUV0.y ) > 1e-6f ) ? In.vDepthUV0.y : 1e-6f;
			return float4( In.vDepthUV0.xxx / safeDepthY, 1.0f );
		}
	]]

	MainCode PixelDebugNormal
	[[
			
		float4 main( VS_OUTPUT_DEBUGNORMAL In ) : PDX_COLOR
		{
			float4 vColor = float4( 1.0f - In.vOffset, In.vOffset, 0.0f,  1.0f );
			return vColor;
		}
	]]
}


BlendState BlendState
{
	BlendEnable = no
	AlphaTest = no
}

BlendState BlendStateAlphaTest
{
	BlendEnable = no
	AlphaTest = yes
}

BlendState BlendStateAlphaTestTrain
{
	BlendEnable = yes
	SourceBlend = "SRC_ALPHA"
	DestBlend = "INV_SRC_ALPHA"
	WriteMask = "RED|GREEN|BLUE"
}

DepthStencilState DepthStencilStateDisableTransparencyPassthrough
{
	DepthEnable = yes
	StencilEnable = yes
	FrontStencilFailOp = "stencil_op_keep"
	FrontStencilDepthFailOp = "stencil_op_keep"
	FrontStencilPassOp = "stencil_op_replace"
	FrontStencilFunc = "comparison_always"
	StencilRef = 4
	StencilWriteMask = 4
}

DepthStencilState DepthStencilStateTransparencyPassthrough
{
	DepthEnable = yes
	StencilEnable = yes
	FrontStencilFailOp = "stencil_op_keep"
	FrontStencilDepthFailOp = "stencil_op_keep"
	FrontStencilPassOp = "stencil_op_replace"
	FrontStencilFunc = "comparison_always"
	StencilRef = 8
	StencilWriteMask = 8
}

Effect PdxMeshStandard
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshStandard"
	DepthStencilState = "DepthStencilStateDisableTransparencyPassthrough"
}

Effect PdxMeshStandardSkinned
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
	DepthStencilState = "DepthStencilStateDisableTransparencyPassthrough"
}

Effect PdxMeshStandardShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}

Effect PdxMeshStandardSkinnedShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}


Effect PdxMeshStandardSnow
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshStandard"
	DepthStencilState = "DepthStencilStateDisableTransparencyPassthrough"
}

Effect PdxMeshStandardSnowShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}


Effect PdxMeshAdvanced
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshStandard"
	DepthStencilState = "DepthStencilStateDisableTransparencyPassthrough"
	Defines = { "EMISSIVE" "PDX_IMPROVED_BLINN_PHONG" "RIM_LIGHT" }
}

Effect PdxMeshAdvancedSkinned
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
	DepthStencilState = "DepthStencilStateDisableTransparencyPassthrough"
	Defines = { "EMISSIVE" "PDX_IMPROVED_BLINN_PHONG" "ATLAS" "RIM_LIGHT"  }
}

Effect PdxMeshAdvancedShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}

Effect PdxMeshAdvancedSkinnedShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}


Effect PdxMeshAdvancedSnow
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshBuilding"
	DepthStencilState = "DepthStencilStateTransparencyPassthrough"
}

Effect PdxMeshAdvancedSnowSkinned
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
	Defines = { "EMISSIVE" "PDX_IMPROVED_BLINN_PHONG" "ATLAS" "PDX_SNOW" "RIM_LIGHT"  }
}

Effect PdxMeshAdvancedSnowShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshNoShadow"
}

Effect PdxMeshAdvancedSnowSkinnedShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}


Effect PdxMeshAdvancedSkinnedAlphaTest
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
	Defines = { "ALPHA_TEST" "ADD_COLOR" "EMISSIVE" "PDX_IMPROVED_BLINN_PHONG" }
}

Effect PdxMeshAdvancedSkinnedAlphaTestShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	Defines = { "ALPHA_TEST" }
}


Effect PdxMeshAdvancedAnimSkinned
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
	Defines = { "EMISSIVE" "PDX_IMPROVED_BLINN_PHONG" "UV_ANIM" "RIM_LIGHT" }
}

Effect PdxMeshAdvancedAnimSkinnedShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}


Effect PdxMeshAlphaBlend
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshStandard"
	BlendState = "BlendStateAlphaTest"
}

Effect PdxMeshAlphaBlendSkinned
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
	BlendState = "BlendStateAlphaTest"
}

Effect PdxMeshAlphaBlendShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshAlphaBlendShadow"
}

Effect PdxMeshAlphaBlendSkinnedShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshAlphaBlendShadow"
}


Effect PdxMeshSnow
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshStandard"
	DepthStencilState = "DepthStencilStateDisableTransparencyPassthrough"
	Defines = { "EMISSIVE" "PDX_IMPROVED_BLINN_PHONG" "RIM_LIGHT" }
}

Effect PdxMeshSnowSkinned
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
	Defines = { "PDX_SNOW" }
}

Effect PdxMeshSnowShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshNoShadow"
}

Effect PdxMeshSnowSkinnedShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}


Effect PdxMeshBorder
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshBorder"
	Defines = { "ALPHA_TEST" }
}

Effect PdxMeshBorderShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshNoShadow"
}


Effect DebugNormal
{
	VertexShader = "VertexDebugNormal"
	PixelShader = "PixelDebugNormal"
}

Effect DebugNormalSkinned
{
	VertexShader = "VertexDebugNormalSkinned"
	PixelShader = "PixelDebugNormal"
}

Effect PdxMeshStandard_NoFoW_NoTISkinned
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
}

Effect PdxMeshStandard_NoFoW_NoTISkinnedShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
}

Effect PdxMeshTrain
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshStandard"
	BlendState = "BlendStateAlphaTestTrain"
	Defines = { "EMISSIVE" "PDX_IMPROVED_BLINN_PHONG" "RIM_LIGHT" "TRAIN" "ALPHA_TEST" }
}

Effect PdxMeshTrainShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	Defines = { "TRAIN" }
}

Effect PdxMeshTrainSkinned
{
	VertexShader = "VertexPdxMeshStandardSkinned"
	PixelShader = "PixelPdxMeshStandard"
	BlendState = "BlendStateAlphaTestTrain"
	Defines = { "EMISSIVE" "PDX_IMPROVED_BLINN_PHONG" "RIM_LIGHT" "TRAIN" }
}

Effect PdxMeshTrainSkinnedShadow
{
	VertexShader = "VertexPdxMeshStandardSkinnedShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	Defines = { "TRAIN" }
}

Effect PdxMeshBuilding
{
	VertexShader = "VertexPdxMeshStandard"
	PixelShader = "PixelPdxMeshBuilding"
	DepthStencilState = "DepthStencilStateTransparencyPassthrough"
}

Effect PdxMeshBuildingShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshNoShadow"
}

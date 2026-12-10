
ConstantBuffer( 0, 0 )
{
	float4x4	ViewProjectionMatrix;
	float4x4	InvViewProjMatrix;
	float4 		vGBCamDistOverride_GBOutlineCutoff;
	float4 		vVirtualSunPos;
	float4		vVirtualMoonPos;
	float4 		vSecondVirtualSunPos;
	float4		vSecondVirtualMoonPos;
	float3 		vCamPos;
	float 		HdrRange;
	float3 		vCamLookAtDir;
	float 		vGlobalTime;
	float4		vFoWOpacity_FoWTime_SnowMudFade_MaxGameSpeed;
	float4		DayNight_Hour_SunDir;

	float3		AmbientPosX;
	float		ShadowFadeFactor;
	float3		AmbientNegX;
	float		FOWFadeFactor;
	float3		AmbientPosY;
	float		MinMeshAlpha;
	float3		AmbientNegY;
	float		NegFogMultiplier;
	float3		AmbientPosZ;
	float3		AmbientNegZ;
	float		CubemapIntensity;
	float4		SunDiffuseIntensity;
	float4		MoonDiffuseIntensity;
	float		GB_TextureHeight;
	float		SunSpecularIntensity;
};


Code
[[
	float3 SafeNormalize3( float3 v, float3 fallback )
	{
		float len2 = dot( v, v );
		return ( len2 > 1e-12f ) ? ( v * rsqrt( len2 ) ) : fallback;
	}

	float ToGamma(float aLinear)
	{
		return pow(max(aLinear, 0.0f), 0.45);
	}

	float3 ToGamma(float3 aLinear)
	{
		return pow(max(aLinear, vec3(0.0f)), vec3(0.45));
	}

	float3 ToLinear(float3 aGamma)
	{
		return pow(max(aGamma, vec3(0.0f)), vec3(2.2));
	}

	float4 ToLinear(float4 aGamma)
	{
		return float4(pow(max(aGamma.rgb, vec3(0.0f)), vec3(2.2)), aGamma.a);
	}

	// Standard functions
	float3 RotateVectorByVector( float3 v1, float3 v2 )
	{
		float3 zaxis = v1; //normal
		float3 xaxis = cross( zaxis, float3( 0, 0, 1 ) ); //tangent
		float xlen2 = dot( xaxis, xaxis );
		xaxis = ( xlen2 > 1e-8f ) ? ( xaxis * rsqrt( xlen2 ) ) : float3( 1.0f, 0.0f, 0.0f );
		float3 yaxis = SafeNormalize3( cross( xaxis, zaxis ), float3( 0.0f, 1.0f, 0.0f ) ); //bitangent
		return xaxis * v2.x + zaxis * v2.y + yaxis * v2.z;
	}

	float2 RotateVector2D( float2 v, float vAngle )
	{
		float oldX = v.x;
		float vCos = cos( vAngle );
		float vSin = sin( vAngle );
		v.x = ( v.x * vCos ) - ( v.y * vSin );
		v.y = ( v.y * vCos ) + ( oldX * vSin );
		return v;
	}

]]

PixelShader = 
{
	Code
	[[

	static const float3 STANDARD_vDiffuseLight = float3( 1.4f, 1.2f, 1.0f );
	static const float  STANDARD_vIntensity    = 1.f;
	static const float STANDARD_HDR_RANGE 	= 0.9f;

	// Photoshop filters, kinda...
	float3 HuePost( float H )
	{
		float X = 1 - abs( ( mod( H, 2 ) ) - 1 );
		if ( H < 1.0f )			return float3( 1.0f,    X, 0.0f );
		else if ( H < 2.0f )	return float3(    X, 1.0f, 0.0f );
		else if ( H < 3.0f )	return float3( 0.0f, 1.0f,    X );
		else if ( H < 4.0f )	return float3( 0.0f,    X, 1.0f );
		else if ( H < 5.0f )	return float3(    X, 0.0f, 1.0f );
		else					return float3( 1.0f, 0.0f,    X );
	}

	float3 HSVtoRGBPost( in float3 aHSV )
	{
		if ( aHSV.y != 0.0f )
		{
			float C = aHSV.y * aHSV.z;
			return clamp( HuePost( aHSV.x ) * C + ( aHSV.z - C ), 0.0f, 1.0f );
		}
		return saturate( aHSV.zzz );
	}

	float3 RGBtoHSV( in float3 RGB )
	{
		float Cmax = max( RGB.r, max( RGB.g, RGB.b ) );
		float Cmin = min( RGB.r, min( RGB.g, RGB.b ) );
		float diff = Cmax - Cmin;
		
		float H = 0.0;
		float S = 0.0;
		if (diff > 1e-6f && Cmax > 1e-6f)
		{
			S = diff / Cmax;
			
			if (Cmax == RGB.r)
				H = (RGB.g - RGB.b) / diff + 6.0;
			else if (Cmax == RGB.g)
				H = (RGB.b - RGB.r) / diff + 2.0;
			else
				H = (RGB.r - RGB.g) / diff + 4.0;
		}

		return float3(H, S, Cmax);
	}


	float3 Hue(float H)
	{
	    float R = abs(H * 6 - 3) - 1;
	    float G = 2 - abs(H * 6 - 2);
	    float B = 2 - abs(H * 6 - 4);
	    return saturate(float3(R,G,B));
	}

	// used for manual input, converts to linear
	float3 HSVtoRGB(float H, float S, float V)
	{
		float3 hue = Hue(H);
		float3 val = (hue - vec3(1)) * S + vec3(1);
		val *= V;

	    return ToLinear( val );
	}

	float3 HSVtoRGB(float3 hsv)
	{
		return HSVtoRGB(hsv.r, hsv.g, hsv.b);
	}

	float3 GetOverlay( float3 vColor, float3 vOverlay, float vOverlayPercent )
	{
		float3 vColorGamma = ToGamma(vColor);
		float3 vOverlayGamma = ToGamma(vOverlay);

		float3 vLow = 2.0f * vOverlayGamma * vColorGamma;
		float3 vHigh = 1.0f - 2.0f * (1.0f - vOverlayGamma) * (1.0f - vColorGamma);
		float3 res = lerp( vLow, vHigh, step( vec3(0.5f), vOverlayGamma ) );
		res = ToLinear(res);
		return lerp( vColor, res, vOverlayPercent );
	}

	// Borrowed from below - Numerous other variants had artifacts
	// https://www.shadertoy.com/view/4dKcWK
		static const float EPSILON = 1e-7; // DX11 is -7, DX9 can do -10. If error higher then sign will flip, negative saturation etc.
		float3 RGBtoHCV(in float3 rgb)
		{
			// RGB [0..1] to Hue-Chroma-Value [0..1]
			// Based on work by Sam Hocevar and Emil Persson
			float4 p = (rgb.g < rgb.b) ? float4(rgb.bg, -1., 2. / 3.) : float4(rgb.gb, 0., -1. / 3.);
			float4 q = (rgb.r < p.x) ? float4(p.xyw, rgb.r) : float4(rgb.r, p.yzx);
			float c = q.x - min(q.w, q.y);
			float h = abs((q.w - q.y) / (6. * c + EPSILON) + q.z);
			return float3(h, c, q.x);
		}
		float3 RGBtoHSL(in float3 rgb)
		{
			// RGB [0..1] to Hue-Saturation-Lightness [0..1]
			float3 hcv = RGBtoHCV(rgb);
			float z = hcv.z - hcv.y * 0.5;
			float s = hcv.y / (1. - abs(z * 2. - 1.) + EPSILON);
			return float3(hcv.x, s, z);
		}
		float3 HUEtoRGB(in float hue)
		{
			// Hue [0..1] to RGB [0..1]
			// See http://www.chilliant.com/rgb2hsv.html
			float3 rgb = abs(hue * 6. - float3(3, 2, 4)) * float3(1, -1, -1) + float3(-1, 2, 2);
			return clamp(rgb, 0., 1.);
		}
		float3 HSLtoRGB(in float3 hsl)
		{
			// Hue-Saturation-Lightness [0..1] to RGB [0..1]
			float3 rgb = HUEtoRGB(hsl.x);
			float c = (1. - abs(2. * hsl.z - 1.)) * hsl.y;
			return (rgb - 0.5) * c + hsl.z;
		}
	//~~~~
	
	float3 Levels( float3 vInColor, float vMinInput, float vMaxInput )
	{
		float3 vRet = saturate( vInColor - vMinInput );
		float vDenom = vMaxInput - vMinInput;
		vDenom = ( abs( vDenom ) > 1e-5f ) ? vDenom : 1e-5f;
		vRet /= vDenom;
		return saturate( vRet );
	}

	float Levels( float vInValue, float vMinValue, float vMaxValue )
	{
		float vDenom = vMaxValue - vMinValue;
		vDenom = ( abs( vDenom ) > 1e-5f ) ? vDenom : 1e-5f;
		return saturate( ( vInValue - vMinValue ) / vDenom );
	}

	float cam_distance( float vMin, float vMax )
	{
		float vDenom = vMax - vMin;
		vDenom = ( abs( vDenom ) > 1e-5f ) ? vDenom : 1e-5f;
		return ( clamp( vCamPos.y, vMin, vMax ) - vMin ) / vDenom;
	}

	float GetFoW( float3 vPos, in sampler2D TexFoW )
	{
		float vStrength = 1.0f - cam_distance( FOW_CAMERA_MIN, FOW_CAMERA_MAX );
		vStrength *= FOW_MAX;
		return tex2D( TexFoW, float2( ( ( vPos.x + 0.5f ) / MAP_SIZE_X ) * FOW_POW2_X, ( (vPos.z + 0.5f ) / MAP_SIZE_Y) ) * FOW_POW2_Y ).a * vStrength;
		//return GetFoWColor( vPos, TexFoW ).a;
		//float vFoWDiffuse = tex2D( FoWDiffuse, ( vPos.xz + 0.5f ) / 256.0f + vFoWOpacity_FoWTime_SnowMudFade_MaxGameSpeed.y * 0.02f ).r;
		//vFoWDiffuse = sin( ( vFoWDiffuse + frac( vFoWOpacity_FoWTime_SnowMudFade_MaxGameSpeed.y * 0.1f ) ) * 6.28318531f ) * 0.1f;
		//float vShade = vFoWDiffuse + 0.5f;
		//float vIsFow = vFoWColor.a;
		//return lerp( 1.0f, saturate( vIsFow + vShade ), vFoWOpacity_FoWTime_SnowMudFade_MaxGameSpeed.x );
		//return 1.0f; // <- TODO
	}

	float CalculateDistanceFogFactor(float3 vPos)
	{
		return 0.0f;
	}

	float3 ApplyDistanceFog( float3 vColor, float vFogFactor )
	{
		// IMO this looks bad.
		return vColor;//lerp( vColor, FOG_COLOR, vFogFactor );
	}

	float3 ApplyDistanceFog( float3 vColor, float3 vPos )
	{
		return vColor;
	}
	
	float4 GetMudSnowColor( float3 vPos, in sampler2D MudSnowTexture)
	{
		return tex2D( MudSnowTexture, float2( ( ( vPos.x + 0.5f ) / MAP_SIZE_X ) * FOW_POW2_X, ( (vPos.z + 0.5f ) / MAP_SIZE_Y) ) * FOW_POW2_Y );
	}

	
	float3 GetMudColor( in float3 vResult, in float4 vMudSnowColor, in float3 vPos, inout float3 vNormal, inout float vGlossiness, inout float vSpec,
						 in sampler2D MudDiffuseGlossSampler, in sampler2D MudNormalSpecSampler )
	{
		float vMudCurrent = lerp( vMudSnowColor.r, vMudSnowColor.a, vFoWOpacity_FoWTime_SnowMudFade_MaxGameSpeed.z );
		if ( MUD_NORMAL_CUTOFF < 1.0f )
		{
			vMudCurrent *= 1.0 - saturate( saturate( vNormal.y - MUD_NORMAL_CUTOFF ) * ( ( 1.0 - MUD_NORMAL_CUTOFF ) * 1000.0 ) );
		}
		vMudCurrent = saturate( vMudCurrent * MUD_STRENGHTEN );
		float2 vMudUV = vPos.xz * MUD_TILING;
	#ifndef PDX_OPENGL
		// Perf: with vMudCurrent == 0 every lerp below returns its first argument, so the
		// result equals the input. Skip the 2 texture fetches + HSL math on mud-free pixels.
		// Gradients are taken outside the branch so the mip level matches tex2D.
		float2 vMudDX = ddx( vMudUV );
		float2 vMudDY = ddy( vMudUV );
		[branch]
		if( vMudCurrent > 0.0f )
		{
			float4 vMudDiffuseGloss = tex2Dgrad( MudDiffuseGlossSampler, vMudUV, vMudDX, vMudDY );
			float4 vMudNormalSpec = tex2Dgrad( MudNormalSpecSampler, vMudUV, vMudDX, vMudDY );
	#else
		float4 vMudDiffuseGloss = tex2D( MudDiffuseGlossSampler, vMudUV );
		float4 vMudNormalSpec = tex2D( MudNormalSpecSampler, vMudUV );
		if( vMudCurrent > 0.0f )
		{
	#endif
			float3 vMudNormal = SafeNormalize3( vMudNormalSpec.rbg - 0.5, float3( 0.0f, 1.0f, 0.0f ) );
			vMudNormal = SafeNormalize3( RotateVectorByVector( vMudNormal, vNormal ), vNormal );
			vNormal = SafeNormalize3( lerp( vNormal, vMudNormal, vMudCurrent ), vNormal );
			vGlossiness = lerp( vGlossiness, vMudDiffuseGloss.a, vMudCurrent );
			vSpec = lerp( vSpec, vMudNormalSpec.a, vMudCurrent );

			// Adjust luminosity of mud based on luminosity of underlying terrain
			// Weighted for clarity - Essential for clean mud blending. Difficult to discern underlying terrain otherwise.
			float3 hsl = RGBtoHSL(vMudDiffuseGloss.rgb);
			float lum = dot(vResult, float3(0.2126, 0.7152, 0.0722));
			float weight = 0.32;
			vMudDiffuseGloss.rgb = HSLtoRGB(float3(hsl.rg, hsl.b*weight + lum*(1-weight)));

			vResult = lerp( vResult, vMudDiffuseGloss.rgb, vMudCurrent );
		}
		return vResult;
	}

	float GetSnow( float4 vMudSnowColor )
	{
		return lerp( vMudSnowColor.b, vMudSnowColor.g, vFoWOpacity_FoWTime_SnowMudFade_MaxGameSpeed.z ); //Get winter;
	}

	// Snow maths shared by both paths (unchanged from the original ApplySnow body).
	float3 ApplySnowCore( float3 vColor, float3 vPos, inout float3 vNormal, float vIsSnow, float4 vSnowTexture, float vNoise,
						 inout float vGlossiness, inout float vSnowAlphaOut )
	{
		float vSnowFade = saturate( vPos.y - SNOW_START_HEIGHT );
		float vNormalFade = saturate( saturate( vNormal.y - SNOW_NORMAL_START ) * SNOW_CLIFFS );

		//Increase snow on ridges
		float vTransp = vNoise;
		vTransp += saturate( vPos.y - SNOW_RIDGE_START_HEIGHT )*( saturate( (vNormal.y-0.9f) * 1000.0f )*vIsSnow );
		vTransp = saturate( vTransp );

		float vSnow = saturate( saturate( vTransp - ( 1.0f - vIsSnow ) ) * 5.0f );
		float vFrost = saturate( saturate( vTransp + 0.5f ) - ( 1.0f - vIsSnow ) );

		float vCamDist = cam_distance( SNOW_CAM_MIN, SNOW_CAM_MAX );
		float vOpacity = SNOW_OPACITY_MIN + vCamDist * ( SNOW_OPACITY_MAX - SNOW_OPACITY_MIN );

		float vSnowAlpha = saturate( ( saturate( vSnow + vFrost ) * vSnowFade * vNormalFade * saturate(vIsSnow * 2.25) * vOpacity ) );
		float vMinSnow = smoothstep( 0.0f, 1.0f, vIsSnow );
		float vFrostEffect = SNOW_FROST_MIN_EFFECT * lerp( 0.70f, 1.0f, vCamDist ) * vMinSnow;
		vColor = lerp( vColor, vSnowTexture.a * SNOW_COLOR, vSnowAlphaOut * saturate( vSnowAlpha + vFrostEffect ) );

		float3 vSnowNormal = SafeNormalize3( vSnowTexture.rbg - 0.5f, float3( 0.0f, 1.0f, 0.0f ) );
		vSnowNormal = SafeNormalize3( RotateVectorByVector( vSnowNormal, vNormal ), vNormal );
		vNormal = SafeNormalize3( lerp( vNormal, vSnowNormal, vSnowAlpha ), vNormal ); // mah physics!

		vSnowAlphaOut = vSnowAlpha;
		vGlossiness += vSnowTexture.a * vSnowAlpha * SNOW_SPEC_GLOSS_MULT;

		return vColor;
	}

	float3 ApplySnow( float3 vColor, float3 vPos, inout float3 vNormal, float4 vMudSnowColor, in sampler2D SnowTextureSampler,
					 in sampler2D SnowNoise, inout float vGlossiness, inout float vSnowAlphaOut )
	{
		float vIsSnow = GetSnow( vMudSnowColor );
		// SNOW_TILING and SNOW_NOISE_TILING are both 0.00f in constants.fxh, so
		// tex2Dlod0 matches tex2D exactly without computing screen-space gradients.
	#ifndef PDX_OPENGL
		[branch]
	#endif
		if( vIsSnow > 0.0f )
		{
			float4 vSnowTexture = tex2Dlod0( SnowTextureSampler, vPos.xz * SNOW_TILING );
			float vNoise = tex2Dlod0( SnowNoise, vPos.xz * SNOW_NOISE_TILING ).a;
			vColor = ApplySnowCore( vColor, vPos, vNormal, vIsSnow, vSnowTexture, vNoise, vGlossiness, vSnowAlphaOut );
		}
		else
		{
			vSnowAlphaOut = 0.0f;
		}
		return vColor;
	}

	float3 UnpackNormal( in sampler2D NormalTex, float2 uv )
	{
		float3 vNormalSample = SafeNormalize3( tex2D( NormalTex, uv ).rgb - 0.5f, float3( 0.0f, 0.0f, 1.0f ) );
		vNormalSample.g = -vNormalSample.g;
		return vNormalSample;
	}


	float3 UnpackRRxGNormal(float4 NormalMapSample)
	{
		float x = NormalMapSample.g * 2.0 - 1.0;
		float y = NormalMapSample.a * 2.0 - 1.0;
		y = -y;
		float z = sqrt(saturate(1.0 - x * x - y * y));
		return float3(x, y, z);
	}


	//#define NO_NIGHT

	static const float GMT_OFFSET = 2793.0f; // X position on map, of Greenwitch GMT+0
	static const float FEATHER_MIN = -0.01f;
	static const float FEATHER_MAX = 0.01f;
	static const float MOON_FEATHER_MIN = -0.01f;
	static const float MOON_FEATHER_MAX = 0.01;
	static const float NIGHT_OPACITY = 0.85f;
	static const float NIGHT_DARKNESS = 0.5f;
	static const float SOUTH_POLE_OFFSET = 0.17f; // Our map is missing big parts of globe on north and south
	static const float NORTH_POLE_OFFSET = 0.93f;
	static const float GLOBE_NORMAL_LIMIT = 0.8f;


	float3 GlobeNormalToMapNormal( float3 vGlobeNormal, float3 vNormal )
	{
		float3 vOrigNormal = vNormal;
		float vTemp = vGlobeNormal.y;
		vGlobeNormal.y = clamp( abs( vGlobeNormal.z ), GLOBE_NORMAL_LIMIT, 1.0f );
		vGlobeNormal.z = vTemp;
		vGlobeNormal.x = -vGlobeNormal.x;
		vGlobeNormal = SafeNormalize3( vGlobeNormal, float3( 0.0f, 1.0f, 0.0f ) );
		vNormal = RotateVectorByVector( vNormal, vGlobeNormal );
		return lerp( vOrigNormal, SafeNormalize3( vNormal, vOrigNormal ), vFoWOpacity_FoWTime_SnowMudFade_MaxGameSpeed.w );
	}

	float3 CalcGlobeNormal( float2 vWorldXZ )
	{
		float x = fmod_loop( ( vWorldXZ.x - GMT_OFFSET ) / MAP_SIZE_X + DayNight_Hour_SunDir.x, 1.0f );
		float y = vWorldXZ.y / MAP_SIZE_Y;
		y = SOUTH_POLE_OFFSET + ( NORTH_POLE_OFFSET - SOUTH_POLE_OFFSET ) * y;
		y = -cos( y * 3.1415f );
		float xzLen = 1.0f - abs( y );
		float3 vGlobeNormal = float3( sin( x * 6.2831f ) * xzLen, y, cos( x * 6.2831f ) * xzLen );
		return SafeNormalize3( vGlobeNormal, float3( 0.0f, 1.0f, 0.0f ) );
	}

	float DayNightFactor( float3 vGlobeNormal, float vMin, float vMax )
	{
		float vDot = dot( vGlobeNormal, DayNight_Hour_SunDir.yzw );
		float vDenom = vMax - vMin;
		vDenom = ( abs( vDenom ) > 1e-5f ) ? vDenom : 1e-5f;
		return saturate( ( vDot - vMin ) / vDenom ) * vFoWOpacity_FoWTime_SnowMudFade_MaxGameSpeed.w;
	}


	float DayNightFactor( float3 vGlobeNormal )
	{
		return DayNightFactor( vGlobeNormal, FEATHER_MIN, FEATHER_MAX );
	}

	float3 NightifyColor( float3 vDayColor, float vBlend )
	{
		float vDesaturation = 0.8f * vBlend * vBlend * vBlend;

		float Grey = dot( vDayColor.rgb, float3( 0.4f, 0.3f, 0.05f ) );
		float3 vNightColor = saturate( Grey * float3( 0.8f, 0.925f, 1.05f ) );

		float3 vColor = lerp(vDayColor, vNightColor, vec3(vDesaturation));

	    return vColor * NIGHT_DARKNESS;
	}

	float3 DayNightWithBlendCached( float3 vDayColor, float vNightFactor, float vBlend )
	{
		#ifdef NO_NIGHT
		return vDayColor;
		#endif

		// lerp between day and night
		return lerp( vDayColor, NightifyColor(vDayColor, vBlend), vNightFactor * NIGHT_OPACITY );
	}

	float3 DayNightWithBlend( float3 vDayColor, float3 vGlobeNormal, float vBlend )
	{	
		#ifdef NO_NIGHT
		return vDayColor;
		#endif

	    // lerp between day and night
		return DayNightWithBlendCached(vDayColor, DayNightFactor( vGlobeNormal ), vBlend);
	}

	float3 DayNightCached( float3 vDayColor, float vNightFactor )
	{
		return DayNightWithBlendCached(vDayColor, vNightFactor, 1.0f);
	}

	// Darken the color by the night opacity
	float3 DayNight( float3 vDayColor, float3 vGlobeNormal )
	{	
		return DayNightWithBlend(vDayColor, vGlobeNormal, 1.0f);
	}

	float3 DayNightCityMask( float3 vDayColor, float3 vGlobeNormal, float vCityLightMask, float vFogFactor )
	{
		#ifdef NO_NIGHT
		return vDayColor;
		#endif

		float vNightFactor = DayNightFactor( vGlobeNormal );

	    // lerp between day and night
		float3 Result = lerp( vDayColor, NightifyColor(vDayColor , 0.0f), vNightFactor * NIGHT_OPACITY );

		Result += vCityLightMask * float3(2.0f, 2.0f, 0.3f) * vNightFactor * (1.0f - vFogFactor * vFogFactor);

		return Result;
	}
	
	struct PointLight
	{
		float3 _Position;
		float _Radius;
		float3 _Color;
		float _Falloff;
	};

	PointLight GetPointLight(float4 PositionAndRadius, float4 ColorAndFalloff)
	{
		PointLight pointLight;
		pointLight._Position = PositionAndRadius.xyz;
		pointLight._Radius = PositionAndRadius.w;
		pointLight._Color = ColorAndFalloff.xyz;
		pointLight._Falloff = ColorAndFalloff.w;
		return pointLight;
	}

	struct LightingProperties
	{
		float3 _WorldSpacePos;
		float3 _ToCameraDir;
		float3 _Normal;
		float3 _Diffuse;
		
		float3 _SpecularColor;
		float _Glossiness;
		float _NonLinearGlossiness;
	};


	float3 AmbientLight( float3 WorldNormal, float vDayFactor, float3 DayAmbientColors_[6], float3 NightAmbientColors_[6] ) 
	{	
		// add more of bottom ambient below objects
		WorldNormal = lerp( WorldNormal, SafeNormalize3( WorldNormal - smoothstep(-0.6, 0.5, dot(WorldNormal, float3(0, -1, 0))) * float3(0, 0.9, 0), WorldNormal ), NegFogMultiplier );

		float3 Squared = WorldNormal * WorldNormal; 
	#ifdef	PDX_OPENGL
		int3 isNegative = int3(lessThan(WorldNormal, vec3(0.0)));
	#else
		int3 isNegative = (WorldNormal < 0.0);
	#endif
	
		float3 Color = Squared.x * lerp( DayAmbientColors_[isNegative.x], saturate(NIGHT_AMBIENT_BOOST * NightAmbientColors_[isNegative.x]), vDayFactor )
			+ Squared.y * lerp( DayAmbientColors_[isNegative.y+2],  saturate(NIGHT_AMBIENT_BOOST * NightAmbientColors_[isNegative.y+2]), vDayFactor )
			+ Squared.z * lerp( DayAmbientColors_[isNegative.z+4],  saturate(NIGHT_AMBIENT_BOOST * NightAmbientColors_[isNegative.z+4]), vDayFactor );

		return Color;
	}

	float3 AmbientLight( float3 WorldNormal, float vDayFactor ) 
	{	
		float3 DayAmbientColors[6];
		DayAmbientColors[0] = DayAmbientMapPosX;
		DayAmbientColors[1] = DayAmbientMapNegX;
		DayAmbientColors[2] = DayAmbientMapPosY;
		DayAmbientColors[3] = DayAmbientMapNegY;
		DayAmbientColors[4] = DayAmbientMapPosZ;
		DayAmbientColors[5] = DayAmbientMapNegZ;

		float3 NightAmbientColors[6];
		NightAmbientColors[0] = NightAmbientMapPosX;
		NightAmbientColors[1] = NightAmbientMapNegX;
		NightAmbientColors[2] = NightAmbientMapPosY;
		NightAmbientColors[3] = NightAmbientMapNegY;
		NightAmbientColors[4] = NightAmbientMapPosZ;
		NightAmbientColors[5] = NightAmbientMapNegZ;


		return AmbientLight(WorldNormal, vDayFactor, DayAmbientColors, NightAmbientColors);
	}

	// Direct lighting
	float3 FresnelSchlick(float3 SpecularColor, float3 E, float3 H)
	{
		float x = 1.0 - saturate(dot(E, H));
		float x2 = x * x;
		return SpecularColor + (vec3(1.0f) - SpecularColor) * (x2 * x2 * x);
	}

	// Indirect lighting
	float3 FresnelGlossy(float3 SpecularColor, float3 E, float3 N, float Smoothness)
	{
		float x = 1.0 - saturate(dot(E, N));
		float x2 = x * x;
		return SpecularColor + (max(vec3(Smoothness), SpecularColor) - SpecularColor) * (x2 * x2 * x);
	}

	float3 MetalnessToDiffuse(float Metalness, float3 DiffuseValue)
	{
		return lerp(DiffuseValue, vec3(0.0), Metalness);
	}

	float3 MetalnessToSpec(float Metalness, float3 DiffuseValue, float Spec)
	{
		return lerp(vec3(Spec), DiffuseValue, Metalness);
	}

	//------------------------------
	// Phong -----------------------
	//------------------------------
	float3 CalculatePBRSpecularPowerCached( float3 vToCamDir, float3 vNormal, float3 vMaterialSpecularColor, float vSpecularPower, float3 vLightColor, float3 vLightDirIn )
	{
		float3 H = SafeNormalize3( vToCamDir + -vLightDirIn, vNormal );
		float NdotH = saturate( dot( H, vNormal ) );
		float NdotL = saturate( dot( -vLightDirIn, vNormal ) );
		return FresnelSchlick( vMaterialSpecularColor * SPECULAR_MULTIPLIER, -vLightDirIn, H) * ((vSpecularPower + 2) / 8 ) * saturate( pow( max( NdotH, 1e-6f ), max( vSpecularPower, 0.0f ) ) ) * NdotL * vLightColor;
	}

	float3 CalculatePBRSpecularPower( float3 vPos, float3 vNormal, float3 vMaterialSpecularColor, float vSpecularPower, float3 vLightColor, float3 vLightDirIn )
	{
		return CalculatePBRSpecularPowerCached( SafeNormalize3( vCamPos - vPos, float3( 0.0f, 1.0f, 0.0f ) ), vNormal, vMaterialSpecularColor, vSpecularPower, vLightColor, vLightDirIn );
	}

	float3 CalculateLight( float3 vNormal, float3 vLightDirection, float3 vLightIntensity )
	{
		float NdotL = dot( vNormal, -vLightDirection );
		return max(NdotL, 0.0) * vLightIntensity;
	}

	void PhongPointLight(PointLight aPointlight, LightingProperties aProperties, inout float3 aDiffuseLightOut, inout float3 aSpecularLightOut)
	{
		float3 lightdir = aProperties._WorldSpacePos - aPointlight._Position;
		float lightdist = length(lightdir);
		
		float vLightIntensity = saturate((aPointlight._Radius - lightdist) / max(aPointlight._Falloff, 0.0001f));

		if (vLightIntensity > 0 && lightdist > 0.0001f)
		{
			lightdir /= lightdist;
			aDiffuseLightOut += CalculateLight(aProperties._Normal, lightdir, aPointlight._Color * vLightIntensity);
			aSpecularLightOut += CalculatePBRSpecularPowerCached(aProperties._ToCameraDir, aProperties._Normal, aProperties._SpecularColor, aProperties._Glossiness, aPointlight._Color * vLightIntensity, lightdir);
		}
	}


	//------------------------------
	// Blinn-Phong -----------------
	//------------------------------
	float GetNonLinearGlossiness(float aGlossiness)
	{
		return exp2(11.0 * aGlossiness); //exp2(GlossScale * Gloss + GlossBias)
	}

	float GetEnvmapMipLevel(float aGlossiness)
	{
		return (1.0 - aGlossiness) * (8.0);
	}

	void ImprovedBlinnPhong(float3 aLightColor, float3 aToLightDir, LightingProperties aProperties, out float3 aDiffuseLightOut, out float3 aSpecularLightOut)
	{
		float3 H = SafeNormalize3( aProperties._ToCameraDir + aToLightDir, aProperties._Normal );
		float NdotL = saturate(dot(aProperties._Normal, aToLightDir));
		float NdotH = saturate(dot(aProperties._Normal, H));

		float normalization = (aProperties._NonLinearGlossiness + 2.0) / 8.0;
		float3 specColor = normalization * pow(max(NdotH, 1e-6f), aProperties._NonLinearGlossiness) * FresnelSchlick(aProperties._SpecularColor, aToLightDir, H);
		
		aDiffuseLightOut = aLightColor * NdotL;
		aSpecularLightOut = specColor * aLightColor * NdotL;
	}

	// TODO other, square, falloff?
	void ImprovedBlinnPhongPointLight(PointLight aPointlight, LightingProperties aProperties, inout float3 aDiffuseLightOut, inout float3 aSpecularLightOut)
	{
		float3 posToLight = aPointlight._Position - aProperties._WorldSpacePos;
		float lightDistance = length(posToLight);
		
		float lightIntensity = saturate((aPointlight._Radius - lightDistance) / max(aPointlight._Falloff, 0.0001f));
		if (lightIntensity > 0 && lightDistance > 0.0001f)
		{
			float3 toLightDir = posToLight / lightDistance;
			float3 diffLight;
			float3 specLight;
			ImprovedBlinnPhong(aPointlight._Color * lightIntensity, toLightDir, aProperties, diffLight, specLight);
			aDiffuseLightOut += diffLight;
			aSpecularLightOut += specLight;
		}
	}

	float3 CalculateSunDirection( float3 vWorldPos, float3 vGlobeNormal, float3 SunPos, float3 SecondSunPos, float3 MoonPos, float3 SecondMoonPos )
	{
		float vSelected = DayNightFactor( vGlobeNormal, 0.0f, 0.0001f );
		float3 vSourcePos = lerp( SunPos, MoonPos, vSelected );
		float3 vSecondSourcePos = lerp( SecondSunPos, SecondMoonPos, vSelected );

		if ( vWorldPos.x - vSourcePos.x > MAP_SIZE_X * 0.5 )
		{
			vSourcePos.x += MAP_SIZE_X;
		}
		else if ( vWorldPos.x - vSourcePos.x < -MAP_SIZE_X * 0.5 )
		{
			vSourcePos.x -= MAP_SIZE_X;
		}
		
		if ( vWorldPos.x - vSecondSourcePos.x > MAP_SIZE_X * 0.5 )
		{
			vSecondSourcePos.x += MAP_SIZE_X;
		}
		else if ( vWorldPos.x - vSecondSourcePos.x < -MAP_SIZE_X * 0.5 )
		{
			vSecondSourcePos.x -= MAP_SIZE_X;
		}
		
		float lerpFactor = abs( vWorldPos.x - vSourcePos.x ) / (MAP_SIZE_X * 0.5);
		lerpFactor = smoothstep(0.5, 1.0, lerpFactor);
		vSourcePos = lerp( vSourcePos, vSecondSourcePos, lerpFactor );

		return SafeNormalize3( vWorldPos - vSourcePos, float3( 0.0f, 1.0f, 0.0f ) );
	}

	float3 CalculateSunDirection( float3 vWorldPos, float3 SunPos, float3 SecondSunPos, float3 MoonPos, float3 SecondMoonPos )
	{
		return CalculateSunDirection( vWorldPos, CalcGlobeNormal( vWorldPos.xz ), SunPos, SecondSunPos, MoonPos, SecondMoonPos );
	}
	
	float3 CalculateSunDirection( float3 vWorldPos )
	{
		return CalculateSunDirection( vWorldPos, vVirtualSunPos.xyz, vSecondVirtualSunPos.xyz, vVirtualMoonPos.xyz, vSecondVirtualMoonPos.xyz );
	}

	float3 CalculateSunDirectionWater( float3 vWorldPos, float3 vGlobeNormal )
	{
		return CalculateSunDirection( vWorldPos, vGlobeNormal, vVirtualSunPos.xwz, vSecondVirtualSunPos.xwz, vVirtualMoonPos.xwz, vSecondVirtualMoonPos.xwz );
	}

	float3 CalculateSunDirectionWater( float3 vWorldPos )
	{
		return CalculateSunDirectionWater( vWorldPos, CalcGlobeNormal( vWorldPos.xz ) );
	}

	//-------------------------------
	// Common lighting functions ----
	//-------------------------------
	float3 GetSunIntensityCached( float aShadowTerm, float vNightFactor )
	{
		float vDayFactor = 1.0f - vNightFactor;
		return ( SunDiffuseIntensity.rgb * SunDiffuseIntensity.a * vDayFactor
			+ MoonDiffuseIntensity.rgb * MoonDiffuseIntensity.a * vNightFactor ) * aShadowTerm;
	}

	void CalculateSunLightDirCached( LightingProperties aProperties, float aShadowTerm, float3 vLightSourceDirection, float vNightFactor, out float3 aDiffuseLightOut, out float3 aSpecularLightOut )
	{
		float3 sunIntensity = GetSunIntensityCached( aShadowTerm, vNightFactor );

	#ifdef PDX_IMPROVED_BLINN_PHONG
		ImprovedBlinnPhong(sunIntensity, -vLightSourceDirection, aProperties, aDiffuseLightOut, aSpecularLightOut);
	#else
		aDiffuseLightOut = CalculateLight(aProperties._Normal, vLightSourceDirection, sunIntensity);
		aSpecularLightOut = CalculatePBRSpecularPowerCached(aProperties._ToCameraDir, aProperties._Normal, aProperties._SpecularColor, aProperties._Glossiness, sunIntensity, vLightSourceDirection);
	#endif
	}

	void CalculateSunLight(LightingProperties aProperties, float aShadowTerm, float3 vLightSourceDirection, out float3 aDiffuseLightOut, out float3 aSpecularLightOut )
	{
		float vNightFactor = DayNightFactor( CalcGlobeNormal( aProperties._WorldSpacePos.xz ) );
		CalculateSunLightDirCached( aProperties, aShadowTerm, vLightSourceDirection, vNightFactor, aDiffuseLightOut, aSpecularLightOut );
	}

	#ifndef PDX_OPENGL
	static const int numPoints = 4;
	static const float spacingX = MAP_SIZE_X/numPoints;
	static const float height  = 270;
	static const float offsetY = 400;
	static const float3 Points[numPoints] = {
		float3(MAP_SIZE_X-100, height, 1100+offsetY-200),
		float3(spacingX, height, 1100-offsetY+100),
		float3(spacingX*2-100, height, 1100+offsetY-100),
		float3(spacingX*3+100, height, 1100-offsetY-100)
	};

	float3 CalculateWrappedSunDirection( float3 vWorldPos )
	{
		float wrappedX = fmod_loop( vWorldPos.x, MAP_SIZE_X );
		int iSun = clamp( int( floor( ( wrappedX / MAP_SIZE_X ) * numPoints ) ), 0, numPoints - 1 );
		int iSun2 = ( iSun + 1 ) % numPoints; // Will wrap around
		float3 p1 = Points[iSun];
		float3 p2 = Points[iSun2];

		if ( wrappedX - p1.x > MAP_SIZE_X * 0.5 )
			p1.x += MAP_SIZE_X;
		else if ( wrappedX - p1.x < -MAP_SIZE_X * 0.5 )
			p1.x -= MAP_SIZE_X;

		if ( wrappedX - p2.x > MAP_SIZE_X * 0.5 )
			p2.x += MAP_SIZE_X;
		else if ( wrappedX - p2.x < -MAP_SIZE_X * 0.5 )
			p2.x -= MAP_SIZE_X;

		float segLen = max( abs( p1.x - p2.x ), 1e-4f );
		float3 vSourcePos;
		if(iSun < iSun2){
			float lerpFactor = abs( wrappedX - p1.x ) / segLen;
			lerpFactor = smoothstep(0, 1, lerpFactor);
			vSourcePos = lerp( p1, p2, lerpFactor );
		}else{
			float lerpFactor = abs( wrappedX - p2.x ) / segLen;
			lerpFactor = smoothstep(0, 1, lerpFactor);
			vSourcePos = lerp( p2, p1, lerpFactor );
		}
		vSourcePos.x -= 400;
		float3 wrappedWorldPos = float3( wrappedX, vWorldPos.y, vWorldPos.z );
		float3 delta = wrappedWorldPos - vSourcePos;
		float len2 = dot( delta, delta );
		return ( len2 > 1e-8f ) ? ( delta * rsqrt( len2 ) ) : float3( 0.0f, -1.0f, 0.0f );
	}
	#endif

	void CalculateSunLightCached( LightingProperties aProperties, float aShadowTerm, float3 vGlobeNormal, float vNightFactor, out float3 aDiffuseLightOut, out float3 aSpecularLightOut )
	{
		#ifdef PDX_OPENGL
		float3 vLightSourceDirection = CalculateSunDirection( aProperties._WorldSpacePos, vGlobeNormal, vVirtualSunPos.xyz, vSecondVirtualSunPos.xyz, vVirtualMoonPos.xyz, vSecondVirtualMoonPos.xyz );
		CalculateSunLightDirCached(aProperties, aShadowTerm, vLightSourceDirection, vNightFactor, aDiffuseLightOut, aSpecularLightOut );
		#else
		float3 vLightSourceDirection = CalculateWrappedSunDirection( aProperties._WorldSpacePos );
		CalculateSunLightDirCached(aProperties, aShadowTerm, vLightSourceDirection, vNightFactor, aDiffuseLightOut, aSpecularLightOut );
		aDiffuseLightOut = aDiffuseLightOut*0.8 + 0.18;
		aDiffuseLightOut *= 1.3;
		#endif
	}

	void CalculateSunLightDiffuseCached( LightingProperties aProperties, float aShadowTerm, float3 vGlobeNormal, float vNightFactor, out float3 aDiffuseLightOut )
	{
		float3 sunIntensity = GetSunIntensityCached( aShadowTerm, vNightFactor );
		#ifdef PDX_OPENGL
		float3 vLightSourceDirection = CalculateSunDirection( aProperties._WorldSpacePos, vGlobeNormal, vVirtualSunPos.xyz, vSecondVirtualSunPos.xyz, vVirtualMoonPos.xyz, vSecondVirtualMoonPos.xyz );
		aDiffuseLightOut = CalculateLight(aProperties._Normal, vLightSourceDirection, sunIntensity);
		#else
		float3 vLightSourceDirection = CalculateWrappedSunDirection( aProperties._WorldSpacePos );
		aDiffuseLightOut = CalculateLight(aProperties._Normal, vLightSourceDirection, sunIntensity);
		aDiffuseLightOut = aDiffuseLightOut*0.8 + 0.18;
		aDiffuseLightOut *= 1.3;
		#endif
	}

	void CalculateSunLight(LightingProperties aProperties, float aShadowTerm, out float3 aDiffuseLightOut, out float3 aSpecularLightOut )
	{
		float3 vGlobeNormal = CalcGlobeNormal( aProperties._WorldSpacePos.xz );
		float vNightFactor = DayNightFactor( vGlobeNormal );
		CalculateSunLightCached( aProperties, aShadowTerm, vGlobeNormal, vNightFactor, aDiffuseLightOut, aSpecularLightOut );
	}

	void CalculatePointLight(PointLight aPointlight, LightingProperties aProperties, inout float3 aDiffuseLightOut, inout float3 aSpecularLightOut)
	{
	#ifdef PDX_IMPROVED_BLINN_PHONG
		ImprovedBlinnPhongPointLight(aPointlight, aProperties, aDiffuseLightOut, aSpecularLightOut);
	#else
		PhongPointLight(aPointlight, aProperties, aDiffuseLightOut, aSpecularLightOut);
	#endif
	}

	void CalculatePointLightDiffuse(PointLight aPointlight, LightingProperties aProperties, inout float3 aDiffuseLightOut)
	{
		float3 lightdir = aProperties._WorldSpacePos - aPointlight._Position;
		float lightdist = length(lightdir);
		float vLightIntensity = saturate((aPointlight._Radius - lightdist) / max(aPointlight._Falloff, 0.0001f));
		if (vLightIntensity > 0 && lightdist > 0.0001f)
		{
			lightdir /= lightdist;
			aDiffuseLightOut += CalculateLight(aProperties._Normal, lightdir, aPointlight._Color * vLightIntensity);
		}
	}

	float3 ComposeLightCached(LightingProperties aProperties, float3 aDiffuseLight, float3 aSpecularLight, float vDayNight )
	{
		float3 vAmbientColor = AmbientLight(aProperties._Normal, vDayNight);
		float3 diffuse = ((vAmbientColor + aDiffuseLight) * aProperties._Diffuse) * HdrRange;
		float3 specular = aSpecularLight;

		return diffuse + specular;
	}

	float3 ComposeLight(LightingProperties aProperties, float3 aDiffuseLight, float3 aSpecularLight )
	{
		float vDayNight = DayNightFactor( CalcGlobeNormal( aProperties._WorldSpacePos.xz ) );
		return ComposeLightCached(aProperties, aDiffuseLight, aSpecularLight, vDayNight);
	}


	float3 CalcSnowAmbient( float3 aDiffuseLight, float vSnowFactor )
	{
		//float vAmbientIntensity = 1 - saturate(dot(aDiffuseLight, float3(1,1,1)));
		return float3(0.2, 0.7, 1) * 0.07 * smoothstep(0.0, 0.1, vSnowFactor );
	}

	float3 ComposeLightSnowCached(LightingProperties aProperties, float3 aDiffuseLight, float3 aSpecularLight, float vSnowFactor, float vDayNight )
	{
		float3 vAmbientColor = AmbientLight(aProperties._Normal, vDayNight);
	#ifdef LOW_END_GFX
		return (((vAmbientColor + aDiffuseLight) * aProperties._Diffuse) * HdrRange) + aSpecularLight;
	#else
		float3 SnowAmbient = CalcSnowAmbient(aDiffuseLight, vSnowFactor);
		return (((SnowAmbient + vAmbientColor + aDiffuseLight) * aProperties._Diffuse) * HdrRange) + aSpecularLight;
	#endif
	}

	float3 ComposeLightSnow(LightingProperties aProperties, float3 aDiffuseLight, float3 aSpecularLight, float vSnowFactor )
	{
		float vDayNight = DayNightFactor( CalcGlobeNormal( aProperties._WorldSpacePos.xz ) );
		return ComposeLightSnowCached(aProperties, aDiffuseLight, aSpecularLight, vSnowFactor, vDayNight);
	}

	float3 ComposeLightMeshCached(LightingProperties aProperties, float3 aDiffuseLight, float3 aSpecularLight, float vSnowFactor, float vDayNight )
	{
		float3 DayAmbientColors[6];
		DayAmbientColors[0] = AmbientPosX;
		DayAmbientColors[1] = AmbientNegX;
		DayAmbientColors[2] = AmbientPosY;
		DayAmbientColors[3] = AmbientNegY;
		DayAmbientColors[4] = AmbientPosZ;
		DayAmbientColors[5] = AmbientNegZ;

		float3 NightAmbientColors[6];
		NightAmbientColors[0] = NightAmbientPosX;
		NightAmbientColors[1] = NightAmbientNegX;
		NightAmbientColors[2] = NightAmbientPosY;
		NightAmbientColors[3] = NightAmbientNegY;
		NightAmbientColors[4] = NightAmbientPosZ;
		NightAmbientColors[5] = NightAmbientNegZ;

		float3 vAmbientColor = AmbientLight(aProperties._Normal, vDayNight, DayAmbientColors, NightAmbientColors);
		float3 SnowAmbient = CalcSnowAmbient(aDiffuseLight, vSnowFactor);
		float3 diffuse = ((SnowAmbient + vAmbientColor + aDiffuseLight) * aProperties._Diffuse) * HdrRange;
		float3 specular = aSpecularLight;

		return diffuse + specular;
	}

	float3 ComposeLightMesh(LightingProperties aProperties, float3 aDiffuseLight, float3 aSpecularLight, float vSnowFactor )
	{
		float vDayNight = DayNightFactor( CalcGlobeNormal( aProperties._WorldSpacePos.xz ) );
		return ComposeLightMeshCached(aProperties, aDiffuseLight, aSpecularLight, vSnowFactor, vDayNight);
	}


	//-------------------------------
	// Debugging --------------------
	//-------------------------------
	//#define PDX_DEBUG_NORMAL
	//#define PDX_DEBUG_DIFFUSE
	//#define PDX_DEBUG_SPEC
	//#define PDX_DEBUG_GLOSSINESS
	//#define PDX_DEBUG_SHADOW
	//#define PDX_DEBUG_SUN_LIGHT
	//#define PDX_DEBUG_SUN_LIGHT_WITH_SHADOW
	//#define PDX_DEBUG_AMBIENT
	void DebugReturn(inout float3 aReturn, LightingProperties aProperties, float aShadowTerm)//
	{
	#ifdef PDX_DEBUG_NORMAL
		aReturn = saturate(aProperties._Normal);
	#endif

	#ifdef PDX_DEBUG_DIFFUSE
		aReturn = aProperties._Diffuse;
	#endif

	#ifdef PDX_DEBUG_SPEC
		aReturn = aProperties._SpecularColor;
	#endif

	#ifdef PDX_DEBUG_GLOSSINESS
		aReturn = vec3(aProperties._Glossiness);
	#endif

	#ifdef PDX_DEBUG_SHADOW
		aReturn = vec3(aShadowTerm);
	#endif

	#if defined(PDX_DEBUG_SUN_LIGHT) || defined (PDX_DEBUG_SUN_LIGHT_WITH_SHADOW)
		float3 diffuseLight = vec3(0.0);
		float3 specularLight = vec3(0.0);
		aProperties._SpecularColor = vec3(0);
		aProperties._Diffuse = vec3(0.5);
		
		#ifdef PDX_DEBUG_SUN_LIGHT_WITH_SHADOW
			CalculateSunLight(aProperties, aShadowTerm, diffuseLight, specularLight);
		#else
			CalculateSunLight(aProperties, 1.0, diffuseLight, specularLight);
		#endif
		
		aReturn = ComposeLight(aProperties, diffuseLight, specularLight);
	#endif

	#ifdef PDX_DEBUG_AMBIENT 
		float vDayNight = DayNightFactor( CalcGlobeNormal( aProperties._WorldSpacePos.xz ) );
		aReturn = AmbientLight(aProperties._Normal, vDayNight) * aProperties._Diffuse;
	#endif
	}

	float4 gradient_border_multisample_alpha( in float4 vCh, in sampler2D TexCh, in float2 vUV )
	{
	#ifdef LOW_END_GFX
		return vCh;
	#else
		float vOffsetX = -0.5f / MAP_SIZE_X;
		float vOffsetY = -0.5f / MAP_SIZE_Y;
		float4 vResult = vCh;
		vResult += tex2D( TexCh, vUV + float2( -vOffsetX, 0 ) );
		vResult += tex2D( TexCh, vUV + float2( 0, -vOffsetY ) );
		vResult += tex2D( TexCh, vUV + float2( vOffsetX, 0 ) );
		vResult += tex2D( TexCh, vUV + float2( 0, vOffsetY ) );
		vResult += tex2D( TexCh, vUV + float2( -vOffsetX, -vOffsetY ) );
		vResult += tex2D( TexCh, vUV + float2(  vOffsetX, -vOffsetY ) );
		vResult += tex2D( TexCh, vUV + float2(  vOffsetX,  vOffsetY ) );
		vResult += tex2D( TexCh, vUV + float2( -vOffsetX,  vOffsetY ) );
		vResult /= 9;
		return vResult;
		//return vCh;
	#endif
	}

	float gradient_border_camera_distance()
	{
		return 1.0f - clamp( cam_distance( GB_CAM_MIN, GB_CAM_MAX ), 0, GB_CAM_MAX_FILLING_CLAMP );
	}

	float gradient_border_distance_to_alpha( float vDist, float vCamDist )
	{
		vDist = 1.0f - vDist;
		vDist *= ( vCamDist - GB_THRESHOLD ) / max( abs( GB_THRESHOLD2 ), 1e-5f );
		return 1.0f - saturate( vDist );
	}

	float CalculateBorderStripes( in float2 uv )
	{
		// diagonal
		float t = 3.14159 * 2 / 3;	    
		float w = BORDER_MAP_TILE;			  // larger value gives smaller width
		
		float stripeVal = cos( ( uv.x * cos( t ) * w ) + ( uv.y * sin( t ) * w ) ); 
		float camDist = cam_distance( 100.0, 200.0 );
		stripeVal += .75f + camDist;

		stripeVal = smoothstep(0.0, 1.0, stripeVal * 2 ) * lerp(1.0, 0.3, camDist);
		stripeVal = lerp ( lerp( -.03, .01, stripeVal ), 0.f, camDist );
		return stripeVal;
	}	
	
	float gradient_border_process_channel_gl( out float3 vCh, float3 vInit, float vCamDist, float3 vNormal, float2 uv, in sampler2D gbTex, in sampler2D gbTex2, float vOutlineMult, float vOutlineCutoff, float vStrength, float vPulse, out float vTransp )
	{
		vCh = vInit;

		float2 FX_Alpha = tex2D( gbTex2, uv ).bg;
		vTransp = FX_Alpha.g;

		// Grab multisampled border color outside branch for GLSL derivative safety
		float4 vGBDist = gradient_border_multisample_alpha( tex2D( gbTex, uv ), gbTex, uv );
		if ( FX_Alpha.g <= 0.0f )
		{
			return 0.0f;
		}

		vStrength *= lerp( lerp( 0.45f, 1.0f, 1.0f - FX_Alpha.r ), 1.0f, vPulse );

		float vFullWidth = 5.25f / 255.0f;
		float vGradientWidth = 0.5f / 255.0f;

		// Darken country colors
		vGBDist.rgb = pow( max( vGBDist.rgb, vec3( 0.0f ) ), vec3( 1.25f ) ) * 0.76f;

		float Alpha = vGBDist.a;

		// Check how much color and how much outline there is
		float vColorOpacity = Levels( Alpha, 0.0f, vOutlineCutoff );
		float vOutline = 1.0f - Levels( Alpha, vOutlineCutoff, 1.0f );
		float vOldOutline = vOutline;
		vOutline *= floor(vColorOpacity);
		vOutline *= vOutlineMult;

		// Convert "heightmap" to "fill" regarding camera distance (the whole magic in this function)
		vColorOpacity = gradient_border_distance_to_alpha( vColorOpacity, vCamDist );

		// Now when vOutline > 0 then vColorOpacity = 0, and other way around.
		// Never both values will be > 0.
		float vFloorOldOutline = floor( vOldOutline );
		vColorOpacity *= vFloorOldOutline;

		float vThick = smoothstep( 0.f, 1.f, Levels( Alpha, vOutlineCutoff - vFullWidth, vOutlineCutoff - vFullWidth + vGradientWidth ) );
		vThick *= vFloorOldOutline;

		float vMaxGradient = max( vColorOpacity, vOutline );
		float vBlendMask = max( vMaxGradient, vThick );

		vCh = lerp( vCh, vGBDist.rgb, vBlendMask * vStrength );

		// Make the outline edge darker (only for outlines, not over water)
		vCh *= 1.0f - 0.5f * vThick * saturate( vOutlineMult );

		return vBlendMask * FX_Alpha.g;
	}

	float gradient_border_process_channel( out float3 vCh, float3 vInit, float vCamDist, float3 vNormal, float2 uv, in sampler2D gbTex, in sampler2D gbTex2, float vOutlineMult, float vOutlineCutoff, float vStrength )
	{
		float vTransp;
		float vPulse = ( sin( vGlobalTime * 3.5f ) + 1.0f ) * 0.5f;
		return gradient_border_process_channel_gl( vCh, vInit, vCamDist, vNormal, uv, gbTex, gbTex2, vOutlineMult, vOutlineCutoff, vStrength, vPulse, vTransp );
	}

#ifndef PDX_OPENGL
	// Perf variants of the two functions above with explicit gradients, so they may run
	// inside dynamic branches. ddx/ddy of (uv + constant offset) equal ddx/ddy of uv, so
	// every tap gets the same mip level as the tex2D original.
	float4 gradient_border_multisample_alpha_grad( in float4 vCh, in sampler2D TexCh, in float2 vUV, float2 vDX, float2 vDY )
	{
	#ifdef LOW_END_GFX
		return vCh;
	#else
		float vOffsetX = -0.5f / MAP_SIZE_X;
		float vOffsetY = -0.5f / MAP_SIZE_Y;
		float4 vResult = vCh;
		vResult += tex2Dgrad( TexCh, vUV + float2( -vOffsetX, 0 ), vDX, vDY );
		vResult += tex2Dgrad( TexCh, vUV + float2( 0, -vOffsetY ), vDX, vDY );
		vResult += tex2Dgrad( TexCh, vUV + float2( vOffsetX, 0 ), vDX, vDY );
		vResult += tex2Dgrad( TexCh, vUV + float2( 0, vOffsetY ), vDX, vDY );
		vResult += tex2Dgrad( TexCh, vUV + float2( -vOffsetX, -vOffsetY ), vDX, vDY );
		vResult += tex2Dgrad( TexCh, vUV + float2(  vOffsetX, -vOffsetY ), vDX, vDY );
		vResult += tex2Dgrad( TexCh, vUV + float2(  vOffsetX,  vOffsetY ), vDX, vDY );
		vResult += tex2Dgrad( TexCh, vUV + float2( -vOffsetX,  vOffsetY ), vDX, vDY );
		return vResult / 9.0f;
	#endif
	}

	float gradient_border_process_channel_grad( out float3 vCh, float3 vInit, float vCamDist, float3 vNormal, float2 uv, in sampler2D gbTex, float2 FX_Alpha, float vOutlineMult, float vOutlineCutoff, float vStrength, float vPulse, float2 vDX, float2 vDY )
	{
		vCh = vInit;

		vStrength *= lerp( lerp( 0.45f, 1.0f, 1.0f - FX_Alpha.r ), 1.0f, vPulse );

		float vFullWidth = 5.25f / 255.0f;
		float vGradientWidth = 0.5f / 255.0f;

		float4 vGBDist = gradient_border_multisample_alpha_grad( tex2Dgrad( gbTex, uv, vDX, vDY ), gbTex, uv, vDX, vDY );
		vGBDist.rgb = pow( max( vGBDist.rgb, vec3( 0.0f ) ), vec3( 1.25f ) ) * 0.76f;

		float Alpha = vGBDist.a;
		float vColorOpacity = Levels( Alpha, 0.0f, vOutlineCutoff );
		float vOutline = 1.0f - Levels( Alpha, vOutlineCutoff, 1.0f );
		float vOldOutline = vOutline;
		vOutline *= floor(vColorOpacity);
		vOutline *= vOutlineMult;

		vColorOpacity = gradient_border_distance_to_alpha( vColorOpacity, vCamDist );
		float vFloorOldOutline = floor( vOldOutline );
		vColorOpacity *= vFloorOldOutline;

		float vThick = smoothstep( 0.f, 1.f, Levels( Alpha, vOutlineCutoff - vFullWidth, vOutlineCutoff - vFullWidth + vGradientWidth ) );
		vThick *= vFloorOldOutline;

		float vMaxGradient = max( vColorOpacity, vOutline );
		float vBlendMask = max( vMaxGradient, vThick );

		vCh = lerp( vCh, vGBDist.rgb, vBlendMask * vStrength );
		vCh *= 1.0f - 0.5f * vThick * saturate( vOutlineMult );

		return vBlendMask * FX_Alpha.g;
	}
#endif

	void gradient_border_apply( inout float3 vColor, float3 vNormal, float2 vUV, 
		in sampler2D TexCh1, in sampler2D TexCh2, 
		float vOutlineMult, float2 vOutlineCutoff, float2 vCamDistOverride, inout float vBloomAlpha )
	{

	#ifndef GRADIENT_BORDERS
		vBloomAlpha = 1.0f;
		return;
	#endif

		// Check the distance of camera (value 0-1)
		float vGBCamDist = gradient_border_camera_distance();

		// Handle camera distance overriding (unique for each channel)
		float vGBCamDistCh1 = saturate( ( vGBCamDist * int( 1.0f - vCamDistOverride.x ) ) + vCamDistOverride.x );
		float vGBCamDistCh2 = saturate( ( vGBCamDist * int( 1.0f - vCamDistOverride.y ) ) + vCamDistOverride.y );

		// Split UV to correct offset in height, as 1st channel is the top half part of the texture, and 2nd channel is bottom half
		float HalfPix = 0.5f / max( GB_TextureHeight, 1.0f );
		vUV.y *= 0.5f - HalfPix;
		float2 vUV2 = float2( vUV.x, vUV.y + 0.5f );

		float vGBOpacity = GB_OPACITY_NEAR + ( 1.0f - vGBCamDist ) * ( GB_OPACITY_FAR - GB_OPACITY_NEAR );
		float vPulse = ( sin( vGlobalTime * 3.5f ) + 1.0f ) * 0.5f;

		// Calculate color and transparency of both channels
		float3 vGradMix;
		
	#ifndef PDX_OPENGL
		// Perf: process_channel returns (...) * FX_Alpha.g and the colour is lerped by
		// (...) * Transp, where FX_Alpha.g and Transp are the same texel (TexCh2, uv).g.
		// When it is 0 the channel changes neither colour nor alpha, so skip its 10 taps.
		float2 vGBDX = ddx( vUV );
		float2 vGBDY = ddy( vUV );	// vUV2 = vUV + const -> same gradients

		float2 vFXA = tex2Dgrad( TexCh2, vUV, vGBDX, vGBDY ).bg;
		float vAlpha1 = 0.0f;
		[branch]
		if( vFXA.y > 0.0f )
		{
			vAlpha1 = gradient_border_process_channel_grad( vGradMix, vColor, vGBCamDistCh1, vNormal, vUV, TexCh1, vFXA, vOutlineMult, vOutlineCutoff.x, GB_STRENGTH_CH1, vPulse, vGBDX, vGBDY );
			vColor = lerp( vColor, vGradMix, vGBOpacity * vFXA.y );
		}

		float2 vFXB = tex2Dgrad( TexCh2, vUV2, vGBDX, vGBDY ).bg;
		float vAlpha2 = 0.0f;
		[branch]
		if( vFXB.y > 0.0f )
		{
			vAlpha2 = gradient_border_process_channel_grad( vGradMix, vColor, vGBCamDistCh2, vNormal, vUV2, TexCh1, vFXB, vOutlineMult, vOutlineCutoff.y, (1.0 - vAlpha1 * GB_STRENGTH_CH1 * GB_FIRST_LAYER_PRIORITY) * GB_STRENGTH_CH2, vPulse, vGBDX, vGBDY );
			vColor = lerp( vColor, vGradMix, vGBOpacity * vFXB.y );
		}
	#else
		float TranspA = 0.0f;
		float vAlpha1 = gradient_border_process_channel_gl( vGradMix, vColor, vGBCamDistCh1, vNormal, vUV, TexCh1, TexCh2, vOutlineMult, vOutlineCutoff.x, GB_STRENGTH_CH1, vPulse, TranspA );
		if ( TranspA > 0.0f )
		{
			vColor = lerp( vColor, vGradMix, vGBOpacity * TranspA );
		}

		float TranspB = 0.0f;
		float vAlpha2 = gradient_border_process_channel_gl( vGradMix, vColor, vGBCamDistCh2, vNormal, vUV2, TexCh1, TexCh2, vOutlineMult, vOutlineCutoff.y, (1.0 - vAlpha1 * GB_STRENGTH_CH1 * GB_FIRST_LAYER_PRIORITY) * GB_STRENGTH_CH2, vPulse, TranspB );
		if ( TranspB > 0.0f )
		{
			vColor = lerp( vColor, vGradMix, vGBOpacity * TranspB );
		}
	#endif

		// Return some alpha, so the postprocess will ignore gradient borders
		// when applying season coloring overlay 
		// (we don't want to affect the colors especially when camera is zoomed out, and
		//  everything is 100% filled)
		vBloomAlpha = 1.0f - max( vAlpha1, vAlpha2 );
	}

	/*
	float gradient_border_process_channel( out float3 vCh, float3 vInit, float vCamDist, float3 vNormal, float2 uv, in sampler2D gbTex, float vOutlineMult, float vOutlineCutoff, float vStrength )
	{
		vCh = vInit;

		// Grab multisampled border color
		float4 vGBDist = gradient_border_multisample_alpha( tex2D( gbTex, uv ), gbTex, uv );
		// Check how much color and how much outline there is
		float vColorOpacity = Levels( vGBDist.a, 0.0f, vOutlineCutoff );
		float vOutline = 1.0f - Levels( vGBDist.a, vOutlineCutoff, 1.0f );
		float vOldOutline = vOutline;
		vOutline *= floor(vColorOpacity);
		vOutline *= vOutlineMult;

			
		// Convert "heightmap" to "fill" regarding camera distance (the whole magic in this function)
		vColorOpacity = gradient_border_distance_to_alpha( vColorOpacity, vCamDist );

		// Now when vOutline > 0 then vColorOpacity = 0, and other way around.
		// Never both values will be > 0.
		vColorOpacity *= floor(vOldOutline);
	
		float vFullWidth = 2.25f / 255.f;
		float vGradientWidth = .5f / 255.f;

		float vThick = smoothstep( 0.f, 1.f, Levels( vGBDist.a, vOutlineCutoff - vFullWidth, vOutlineCutoff - vFullWidth + vGradientWidth ) ) ;
		//vThick *= floor(vOldOutline);
		float vMaxGradient = max( vColorOpacity, vOutline );
		vCh = lerp( vCh, vGBDist.rgb,vMaxGradient* vStrength);
		vCh = lerp( vCh, vCh * .5, vThick );
	
		return max( vMaxGradient * 0.5, vThick );
	}
	*/
	
	float CalculateOccupationMask( in float2 uv )
	{
		// diagonal
		float t = 3.14159 / 8.0;	    
		float w = SEC_MAP_TILE;			  // larger value gives smaller width
		
		float stripeVal = cos( ( uv.x * cos( t ) * w ) + ( uv.y * sin( t ) * w ) ); 
		float camDist = cam_distance( 300.0, 1200.0 );
		stripeVal += camDist * 1.5;

		stripeVal = smoothstep(0.0, 1.0, stripeVal*1.7) * lerp(1.0, 0.3, camDist);
		return stripeVal;
	}	
	
	void secondary_color_mask( inout float3 vColor, float3 vNormal, float2 vUV, in sampler2D TexMaskSampler, inout float vBloomAlpha )
	{
		float4 vColorMask = tex2D( TexMaskSampler, vUV ).rgba;
		if ( vColorMask.a > 0.0f )
		{
			vColorMask.rgb = pow( max( vColorMask.rgb, vec3( 0.0f ) ), vec3( 1.25f ) ) * 0.76f;

			float vOccupationMask = CalculateOccupationMask( vUV ) * vColorMask.a;
			vBloomAlpha = vBloomAlpha * ( 1.0f - vOccupationMask );
			vColor = lerp( vColor, vColorMask.rgb, vOccupationMask );
		}
	}
	
	void dominance_fx_apply(inout float3 Color, float3 Normal, float2 UV, in sampler2D Texture1, in sampler2D Texture2, in sampler2D Texture3, float2 OutlineCutoff, float2 CameraDistOverride, float OutlineMult)
	{
		// Since the gradient border texture is divided in two vertically, we need to map the UV to the expected part

		float HalfPix = 0.5f / max( GB_TextureHeight, 1.0f );
		float2 GBUV = float2(UV.x, UV.y * 0.5f - HalfPix);
		
		float4 Sample = tex2D( Texture2, GBUV );
		float4 ColorMask = float4(ToGamma(Sample.rgb),saturate(ceil(Sample.a*2)*0.5f));

		// Some constants, defining them here probably isn't best practice, 
		// but they only impact this function, and it seems excessive to try to 
		// send any of these except potentially TexSize through the constant buffer.
		const float FadeSpeed = 1.5f;
		const float ContestedPulseSpeed = 2.5f;
		const float MinFade = 0.2;
		const float MaxFade = 0.23;

		float3 EnemyColor = tex2D(Texture3, float2(0,0)).rgb;
		float3 FriendlyColor = tex2D(Texture3, float2(1,0)).rgb;

		// Calculate the pulsating effect, very simple sine function with some parameters.
		float Opacity = lerp( MinFade, MaxFade, ( sin( vGlobalTime * FadeSpeed ) + 1 ) * 0.5);
		float ContestedIntensity = lerp( 0.8f, 1.5f, ( sin( vGlobalTime * FadeSpeed*2 ) + 1 ) * 0.5);

		// Mapped direction is whether the dominance is increasing or decreasing, where 1 is increasing, -1 is decreasing, and 0 is neither.
		// ColorMask.a will be in 0-1 space, where 0-0.49999... will be neither. values of 0.5 - 1.0 will be mapped to -1 and 1. 
		// We do a bit of math magic to transpose it to the desired values.
		// Control of the region is the same, but with the red channel instead of the alpha
		float ContestedBy = round(Sample.a) * ( Sample.a * 4.f - 3.f );
		float Control = round(ColorMask.r) * ( ColorMask.r * 4.f - 3.f );
		float3 OverlayColor = abs(Control)*lerp(EnemyColor, FriendlyColor, (Control + 1)/2);
		
		/* This part is taken from the gradient_border_apply function */ 
		/* It calculates the actual border gradient, and we use it for the alpha*/
		float4 GBDist =  gradient_border_multisample_alpha(tex2D( Texture1, GBUV ), Texture1, GBUV );
		float Alpha = GBDist.a;
	
		float IsRegionRelevant = saturate(abs(Control) + abs(ContestedBy))* (1- floor(Alpha));
		if (IsRegionRelevant < 0.99)
		{
			return;
		}
	
		float ColorOpacity = Levels( Alpha, 0.0f, OutlineCutoff.x );
		float Outline = 1.0f - Levels( Alpha,OutlineCutoff.x, 1.0f );
		float OldOutline = Outline;
		Outline *= floor(ColorOpacity);
		if (Outline > 0)
		{
			return;
		}
		Outline *= OutlineMult;

		float GBCamDist = gradient_border_camera_distance();
		float SaturatedCamDistOveride = saturate( ( GBCamDist * int( 1.0f - CameraDistOverride.x ) ) + CameraDistOverride.x );
		ColorOpacity = gradient_border_distance_to_alpha( ColorOpacity, SaturatedCamDistOveride );
		ColorOpacity *= floor(OldOutline);
		float MaxGradient = max(ColorOpacity,Outline);

		float OuterFade = max(1.f - (MaxGradient + 0.05f), 0.0f);
		if (abs(ContestedBy) > 0.7f)
		{
			float3 ContestedColor = lerp(EnemyColor, FriendlyColor, (ContestedBy + 1)/2);
			OverlayColor = lerp(OverlayColor, ContestedColor,saturate(MaxGradient * ContestedIntensity));
			OuterFade = saturate(OuterFade * 2);
		}
 		/* ------------------------------------------------------------ */

		// Finally, we apply it to the input color by interpolating our resulting color, 
		// using our numerous alphas as the t value. Most of them are either 1 or 0, 
		// which essentially filters out the effect for regions that shouldn't be affected by it
		Color = lerp( Color, OverlayColor, Opacity * OuterFade);
	}

	// Taken out from pdxmap.lua so other shaders can have access to it
	void calculate_map_tex_index( float4 IDs, out float4 IndexU, out float4 IndexV, out float vAllSame )
	{
		IDs *= 255.0f;
		vAllSame = saturate( IDs.z - 98.0f ); // we've added 100 to first if all IDs are same
		IDs.z -= vAllSame * 100.0f;

		IndexV = trunc( ( IDs + 0.5f ) / MAP_NUM_TILES );
		IndexU = trunc( IDs - ( IndexV * MAP_NUM_TILES ) + 0.5f );
	}

	/*float calculate_water_or_land( float4 IDs )
	{
		IDs *= 255.0f;
		float vAllSame = saturate( IDs.z - 98.0f ); // we've added 100 to first if all IDs are same
		IDs.z -= vAllSame * 100.0f;
		IDs.x = Levels( IDs.x, 64.0f, 255.0f );
		IDs.y = Levels( IDs.y, 64.0f, 255.0f );
		IDs.z = Levels( IDs.z, 64.0f, 255.0f );
		IDs.w = Levels( IDs.w, 64.0f, 255.0f );
		return ( IDs.x + IDs.y + IDs.z + IDs.w ) * 0.25f;
	}*/

	/*float calculate_water_or_land_mutilsample( in sampler2D TerrainId, in float2 vUV )
	{
		float vOffsetX = -0.5f / MAP_SIZE_X;
		float vOffsetY = -0.5f / MAP_SIZE_Y;
		float vValue = calculate_water_or_land( tex2D( TerrainId, vUV ) );
		vValue += calculate_water_or_land( tex2D( TerrainId, vUV + float2( -vOffsetX, 0 ) ) );
		vValue += calculate_water_or_land( tex2D( TerrainId, vUV + float2(  vOffsetX, 0 ) ) );
		vValue += calculate_water_or_land( tex2D( TerrainId, vUV + float2( 0, -vOffsetY ) ) );
		vValue += calculate_water_or_land( tex2D( TerrainId, vUV + float2( 0,  vOffsetY ) ) );
		return saturate( vValue / 5 );
	}*/

	float mipmapLevel( float2 uv )
	{
	#ifdef PDX_OPENGL

	#ifdef NO_SHADER_TEXTURE_LOD
		return 1.0f;
	#else

	#ifdef	PIXEL_SHADER
		float dx = fwidth( uv.x * TEXELS_PER_TILE );
		float dy = fwidth( uv.y * TEXELS_PER_TILE );
	    float d = max( dot(dx, dx), dot(dy, dy) );
		return 0.5 * log2( max( d, 1e-8 ) );
	#else
		return 3.0f;
	#endif //PIXEL_SHADER

	#endif // NO_SHADER_TEXTURE_LOD

	#else
	    float2 dx = ddx( uv * TEXELS_PER_TILE );
	    float2 dy = ddy( uv * TEXELS_PER_TILE );
	    float d = max( dot(dx, dx), dot(dy, dy) );
	    return 0.5f * log2( max( d, 1e-8f ) );
	#endif //PDX_OPENGL
	}

	float4 sample_terrain( float IndexU, float IndexV, float2 vTileRepeat, float vMipTexels, float lod )
	{
		vTileRepeat = frac( vTileRepeat );
	#ifdef NO_SHADER_TEXTURE_LOD
		vTileRepeat *= 0.96;
		vTileRepeat += 0.02;
	#endif
		
		float safeMipTexels = max( vMipTexels, 1.0f );
		float vTexelsPerTile = max( safeMipTexels / MAP_NUM_TILES, 1.0f );

		vTileRepeat *= ( vTexelsPerTile - 1.0f ) / vTexelsPerTile;
		return float4( ( float2( IndexU, IndexV ) + vTileRepeat ) / MAP_NUM_TILES + 0.5f / safeMipTexels, 0.0f, lod );
	}

	float3 CalcWaterNormal( float2 uv, float vSpeed, in sampler2D NoiseSampler )
	{
		float2 time1 = vSpeed * float2( 0.3f, 0.7f ) * 2.0f;
		float2 uv1 = uv * 250.f;
		
		float2 time2 = vSpeed * float2( -0.6f, 0.45f ) * 2.0f;
		float2 uv2 = uv * 190.f;

		float2 time3 = vSpeed * float2( 0.3f, -0.7f ) * 2.0f;
		float2 uv3 = uv * 80.f;

		float2 time4 = vSpeed * float2( -0.2f, 0.5f ) * 3.75f;
		float2 uv4 = uv * 160.f;

		float3 noiseNormal1 = SafeNormalize3( tex2D( NoiseSampler, uv1 + time1 ).rbg - 0.5f, float3( 0.0f, 1.0f, 0.0f ) );
		float3 noiseNormal2 = SafeNormalize3( tex2D( NoiseSampler, uv2 + time2 ).rbg - 0.5f, float3( 0.0f, 1.0f, 0.0f ) );
		float3 noiseNormal3 = SafeNormalize3( ( tex2D( NoiseSampler, uv3 + time3 ).rbg - 0.5f ) * float3( 1, 4, 1 ), float3( 0.0f, 1.0f, 0.0f ) );
		float3 noiseNormal4 = SafeNormalize3( ( tex2D( NoiseSampler, uv4 + time4 ).rbg - 0.5f ) * float3( 1, 4, 1 ), float3( 0.0f, 1.0f, 0.0f ) );

		float3 normalNoise = lerp( noiseNormal1 + noiseNormal2, noiseNormal3 + noiseNormal4, saturate( vCamPos.y / 500.0f ) );
		//normalNoise = noiseNormal4;
		return SafeNormalize3( normalNoise, float3( 0.0f, 1.0f, 0.0f ) );
	}


	void BlendLEAN( float t, float2 B1, float3 M1, float2 B2, float3 M2, out float2 Bout, out float3 Mout )
	{
		float u = t;
		t = 1.0f - t;
		float t2 = t * t;
		float u2 = u * u;

		Bout = B1 * t + B2 * u;

		Mout.x = M1.x*t2 + M2.x*u2 + 2*t*u*B1.x*B2.x;
		Mout.y = M1.y*t2 + M2.y*u2 + 2*t*u*B1.y*B2.y;
		Mout.z = M1.z*t2 + M2.z*u2 + t*u*B1.x*B2.y + t*u*B1.y*B2.x;
	}

	void SampleLEAN( float2 uv, out float2 Bout, out float3 Mout, in sampler2D LeanTexture1Sampler, in sampler2D LeanTexture2Sampler )
	{
		float4 lean1 = tex2D( LeanTexture1Sampler, uv );
		float4 lean2 = tex2D( LeanTexture2Sampler, uv );

		float vScale = 1.7f;
		Bout = ( 2*lean2.xy - 1 ) * vScale;
		Mout = float3( lean2.zw, ( 2*lean1.w - 1 ) * 0.5) * vScale * vScale;
	}

	void SampleBlendLEAN( float t, float2 uv1, float2 uv2, out float2 Bout, out float3 Mout, in sampler2D Lean1, in sampler2D Lean2 )
	{
		float2 B1, B2;
		float3 M1, M2;

		SampleLEAN( uv1, B1, M1, Lean1, Lean2 );
		SampleLEAN( uv2, B2, M2, Lean1, Lean2 );

		BlendLEAN( t, B1, M1, B2, M2, Bout, Mout );
	}

	void SampleWater( float2 uv, float2 vUVMultipliers[4], float vTime, float2 vTimeMultipliers[4], out float2 B, out float3 M, out float3 normal, in sampler2D Lean1, in sampler2D Lean2 )
	{
		float2 B1;
		float2 B2;
		float3 M1;
		float3 M2;

		SampleBlendLEAN( 0.5f,
			uv * vUVMultipliers[0] + vTime * vTimeMultipliers[0],
			uv * vUVMultipliers[1] + vTime * vTimeMultipliers[1],
			B1, M1, Lean1, Lean2 );

		SampleBlendLEAN( 0.5f, 
			uv * vUVMultipliers[2] + vTime * vTimeMultipliers[2],
			uv * vUVMultipliers[3] + vTime * vTimeMultipliers[3],
			B2, M2, Lean1, Lean2 );

		BlendLEAN( 0.5f, B1, M1, B2, M2, B, M );

		normal = float3( B.x, 1.0f, B.y );

		float vMultiplier = rsqrt( max( dot( normal, normal ), 1e-12f ) );
		normal *= vMultiplier;
	}

	void SampleWater( float2 uv, float vTime, out float2 B, out float3 M, out float3 normal, in sampler2D Lean1, in sampler2D Lean2 )
	{
		float2 vUVMultipliers[4];
		vUVMultipliers[0] = 1000.0f * float2( 0.9f, 1.0f );
		vUVMultipliers[1] = 700.0f * float2( 0.95f, 1.05f );
		vUVMultipliers[2] = 534.0f * float2( 1.05f, 0.95f );
		vUVMultipliers[3] = 300.0f * float2( 1.0f, 1.0f );

		float2 vTimeMultipliers[4];
		vTimeMultipliers[0] = float2( 1.0f, 0.1f );
		vTimeMultipliers[1] = float2( 0.1f, 2.0f );
		vTimeMultipliers[2] = float2( -0.2f, -2.0f );
		vTimeMultipliers[3] = float2( -1.0f, -0.1f );

		SampleWater( uv, vUVMultipliers, vTime * WATER_TIME_SCALE, vTimeMultipliers, B, M, normal, Lean1, Lean2 );
	}

	void SampleWater( float2 uv, float vTime, out float3 normal, in sampler2D Lean1, in sampler2D Lean2 )
	{
		float2 B;
		float3 M;
		SampleWater( uv, vTime, B, M, normal, Lean1, Lean2 );
	}

	void SampleWaterNormal( float2 uv, float vTime, out float3 normal, in sampler2D Lean2 )
	{
		float vT = vTime * WATER_TIME_SCALE;
		float2 s = tex2D( Lean2, uv * ( 1000.0f * float2( 0.9f, 1.0f ) ) + vT * float2( 1.0f, 0.1f ) ).xy;
		s += tex2D( Lean2, uv * ( 700.0f * float2( 0.95f, 1.05f ) ) + vT * float2( 0.1f, 2.0f ) ).xy;
		s += tex2D( Lean2, uv * ( 534.0f * float2( 1.05f, 0.95f ) ) + vT * float2( -0.2f, -2.0f ) ).xy;
		s += tex2D( Lean2, uv * 300.0f + vT * float2( -1.0f, -0.1f ) ).xy;
		float2 B = ( 0.5f * s - 1.0f ) * 1.7f;
		normal = normalize( float3( B.x, 1.0f, B.y ) );
	}

#ifndef PDX_OPENGL
	void SampleWaterNormalGrad( float2 uv, float vTime, float2 vDX, float2 vDY, out float3 normal, in sampler2D Lean2 )
	{
		float vT = vTime * WATER_TIME_SCALE;
		float2 m0 = 1000.0f * float2( 0.9f, 1.0f );
		float2 m1 = 700.0f * float2( 0.95f, 1.05f );
		float2 m2 = 534.0f * float2( 1.05f, 0.95f );
		float2 m3 = float2( 300.0f, 300.0f );
		float2 s = tex2Dgrad( Lean2, uv * m0 + vT * float2( 1.0f, 0.1f ), vDX * m0, vDY * m0 ).xy;
		s += tex2Dgrad( Lean2, uv * m1 + vT * float2( 0.1f, 2.0f ), vDX * m1, vDY * m1 ).xy;
		s += tex2Dgrad( Lean2, uv * m2 + vT * float2( -0.2f, -2.0f ), vDX * m2, vDY * m2 ).xy;
		s += tex2Dgrad( Lean2, uv * m3 + vT * float2( -1.0f, -0.1f ), vDX * m3, vDY * m3 ).xy;
		float2 B = ( 0.5f * s - 1.0f ) * 1.7f;
		normal = normalize( float3( B.x, 1.0f, B.y ) );
	}
#endif
	]]

}

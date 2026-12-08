PixelShader = 
{
	Code
	[[
	static const float HEIGHT_FOG_END = 0.0;
	static const float HEIGHT_FOG_START = 0.0;
	static const float HEIGHT_FOG_POW = 0.0;
	static const float HEIGHT_FOG_MAX = 0.0;
	static const float FOW_TRANSPARENCY_MIN = 0.0;
	static const float FOW_TRANSPARENCY_MAX = 0.0;
	static const float FOW_COLOR_MIN = 0.0;
	static const float FOW_COLOR_MAX = 0.0;
	static const float FOW_NOISE_TILING = 0.0;
	static const float FOW_NOISE_SPEED = 0.0;
	static const float3 BRIGHT_FOW_COLOR = float3(0.0, 0.0, 0.0);
	static const float3 DARK_FOW_COLOR = float3(0.00, 0.00, 0.00);

	static const float INTEL_CUTOFF = 0.0;
	
	float GetIntelFactor( float3 WorldPosition, in sampler2D IntelTex )
	{
		return tex2D( IntelTex, float2( ( ( WorldPosition.x + 0.5 ) / MAP_SIZE_X ) * FOW_POW2_X, ( (WorldPosition.z + 0.5 ) / MAP_SIZE_Y) ) * FOW_POW2_Y ).a;
	}
	
	float GetExtraFogFactor( float3 WorldPosition, in sampler2D ExtraFOW )
	{
		float sample = tex2D( ExtraFOW, float2( ( ( WorldPosition.x + 0.5 ) / MAP_SIZE_X ) * FOW_POW2_X, ( (WorldPosition.z + 0.5 - MAP_SIZE_Y ) / -MAP_SIZE_Y) ) * FOW_POW2_Y ).g;
		return sample * 2.0 - 1.0;
	}
	
	float GetHeightFogFactor( float3 vPos )
	{
		return 0.0f;
	}
	
	float GetFOWTransparency( float3 WorldPosition, in sampler2D NoiseTex )
	{
		return 0.0f;
	}
	
	float GetFOWColor( float3 WorldPosition, in sampler2D NoiseTex )
	{
		return 0.0f;
	}
	
	void GetFogFactors( out float FogColorFactor, out float FogAlphaFactor, float3 WorldPosition, float ExtraHeight,
						 in sampler2D NoiseTex, in sampler2D ExtraFOW, in sampler2D IntelMapSampler )
	{
		float IntelFactor = GetIntelFactor( WorldPosition, IntelMapSampler );
		float FOWExtra = GetExtraFogFactor( WorldPosition, ExtraFOW );

		// Constants in this mod set HEIGHT_FOG_MAX, FOW_TRANSPARENCY_*, FOW_COLOR_*,
		// BRIGHT_FOW_COLOR and DARK_FOW_COLOR all to 0.0.
		FogColorFactor = 0.0f;
		FogAlphaFactor = saturate( FOWExtra ) * IntelFactor * FOWFadeFactor;
	}
	
	float3 ApplyFOW( float3 Color, float FogColorFactor, float FogAlphaFactor )
	{
		return Color * ( 1.0f - FogAlphaFactor );
	}
	
	float3 ApplyFOW( float3 Color, in sampler2D FOWTexture, float4 UV )
	{
		float FogAlphaFactor = tex2Dproj( FOWTexture, UV ).z;
		return Color * ( 1.0f - FogAlphaFactor );
	}

	float3 ApplyFOWSampled( float3 Color, float4 FogValues )
	{
		return Color * ( 1.0f - FogValues.z );
	}

	]]
}

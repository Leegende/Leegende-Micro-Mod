Includes = {
	"constants.fxh"
	"standardfuncsgfx.fxh"
	"posteffect_base.fxh"
}

PixelShader =
{
	Samplers =
	{
		MainScene =
		{
			Index = 0
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		RestoreBloom =
		{
			Index = 1
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "None"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
		ColorCube =
		{
			Index = 2
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "None"
			AddressU = "Clamp"
			AddressV = "Clamp"
			MaxAnisotropy = 0
		}
		AverageLuminanceTexture =
		{
			Index = 3
			MagFilter = "Linear"
			MinFilter = "Linear"
			MipFilter = "Linear"
			AddressU = "Clamp"
			AddressV = "Clamp"
		}
	}
}


VertexStruct VS_INPUT
{
    int2 position	: POSITION;
};

VertexStruct VS_OUTPUT_BLOOM
{
    float4 position			: PDX_POSITION;
	float2 uv				: TEXCOORD0;
};



VertexShader =
{
	MainCode VertexShader
	[[
		VS_OUTPUT_BLOOM main( const VS_INPUT VertexIn )
		{
			VS_OUTPUT_BLOOM VertexOut;
			VertexOut.position = float4( VertexIn.position, 0.0f, 1.0f );
		
			VertexOut.uv = float2(VertexIn.position.x, FIX_FLIPPED_UV(VertexIn.position.y)) * 0.5 + 0.5;
			VertexOut.uv.y = 1.0f - VertexOut.uv.y;
		
		#ifdef PDX_DIRECTX_9 // Half pixel offset
			VertexOut.position.xy += float2( -InvWindowSize.x, InvWindowSize.y );
		#endif
		
			return VertexOut;
		}
	]]
}

PixelShader =
{
	MainCode PixelShader
	[[
		static const float CubeSize = 32.0;
		float3 SampleColorCube(float3 aColor)
		{	
			aColor = saturate( aColor );
			float scale = (CubeSize - 1.0) / CubeSize;
			float offset = 0.5 / CubeSize;
			
			float x = ((scale * aColor.r + offset) / CubeSize);
			float y = scale * aColor.g + offset;
			
			float zFloor = floor((scale * aColor.b + offset) * CubeSize);
			float xOffset1 = zFloor / CubeSize;
			float xOffset2 = min(CubeSize - 1.0, zFloor + 1.0) / CubeSize;
			
			float3 color1 = tex2Dlod0( ColorCube, float2(x + xOffset1, y) ).rgb;
			float3 color2 = tex2Dlod0( ColorCube, float2(x + xOffset2, y) ).rgb;
			
			float3 color = lerp(color1, color2, scale * aColor.b * CubeSize - zFloor );
				
			return color;
		}
		
		static const float2 LevelValue = float2( 0.04f, 0.8f );    // First: DARKNESS 0.0 Normal, the higher the darker   Second: Brightness, Lower = brighter
		float4 RestoreScene( float3 inColor )
		{
		#ifdef COLOR_LUT
			float3 color = SampleColorCube( inColor );
			float3 HSV_ = RGBtoHSV( color.rgb );
			HSV_.yz *= HSV.yz;
			HSV_.x += HSV.x;
			HSV_.x = mod( HSV_.x, 6.0 );
			color = HSVtoRGBPost( HSV_ );
		
			color = saturate( color * ColorBalance );
			color = Levels( color, LevelValue.x, LevelValue.y );
		
			return float4( color, 1.0f );
		#else
			return float4( inColor, 1.0f );
		#endif
		}
		
		// Exposure *******************************************************
		#define ADJUSTED_EXPOSURE
		//#define AUTO_KEY_ADJUSTED_EXPOSURE
		//#define FIXED_EXPOSURE
		float3 Exposure(float3 inColor)
		{
		#ifdef ADJUSTED_EXPOSURE
			float AverageLuminance = max( tex2Dlod0(AverageLuminanceTexture, vec2(0.5)).r, 0.0001f );
			return inColor * (MiddleGrey / AverageLuminance);
		#endif
		
		#ifdef AUTO_KEY_ADJUSTED_EXPOSURE
			float AverageLuminance = max( tex2Dlod0(AverageLuminanceTexture, vec2(0.5)).r, 0.0001f );
			float AutoKey = 1.13 - (2.0 / (2.0 + log10(AverageLuminance + 1.0)));
			return inColor * (AutoKey / AverageLuminance);
		#endif
		
		#ifdef FIXED_EXPOSURE
			float vExposure = 1.0;
			return inColor * vExposure;
		#endif
		}
		
		// Tonemapping *****************************************************
		float3 Uncharted2Tonemap(float3 x)
		{
			float A = 0.22;
			float B = 0.30;
			float C = 0.10;
			float D = 0.20;
			float E = 0.01;
			float F = 0.30;
			
			return ((x*(A*x+C*B)+D*E)/(x*(A*x+B)+D*F))-E/F;
		}
		
		//#define REINHARD
		//#define REINHARD_MODIFIED
		//#define FILMIC
		#define UNCHARTED
		static const float UNCHARTED_INV_WHITE = 1.0f / (((11.2f*(0.22f*11.2f+0.03f)+0.002f)/(11.2f*(0.22f*11.2f+0.30f)+0.06f))-0.01f/0.30f);
		float3 ToneMap(float3 inColor)
		{
		#ifdef REINHARD
			float3 retColor = inColor / (1.0 + inColor);
			retColor = pow( max( retColor, vec3( 0.0f ) ), vec3( 1.0 / 2.2 ) );
			return retColor;
		#endif
		
		#ifdef REINHARD_MODIFIED
			float Luminance = dot(inColor, LUMINANCE_VECTOR);
			float LDRLuminance = (Luminance * (1.0 + (Luminance / LumWhite2))) / (1.0 + Luminance);
		
			float vScale = LDRLuminance / max( Luminance, 0.0001f );
			//return LDRLuminance.xxx;
			return pow( max( inColor * vScale, vec3( 0.0f ) ), vec3( 1.0 / 2.2 ) );
		#endif
		
		#ifdef FILMIC
			float3 x = max(0.0, inColor - 0.004);
			float3 retColor = (x * (6.2 * x + 0.5)) / (x * (6.2 * x + 1.7) + 0.06);
			return retColor;
		#endif
		
		#ifdef UNCHARTED	
			float ExposureBias = 1.0f;
			
			float3 curr = Uncharted2Tonemap(ExposureBias * inColor);
			float3 color = curr * UNCHARTED_INV_WHITE;
			color = pow( max( color, vec3( 0.0f ) ), vec3( 1.0 / 2.2 ) );
			return color;
		#endif
		}
		
		float4 main( VS_OUTPUT_BLOOM Input ) : PDX_COLOR
		{
			float3 color = clamp( tex2Dlod0( MainScene, Input.uv ).rgb, vec3( 0.0f ), vec3( 65504.0f ) );
			
		#ifdef BLOOM
			float3 bloom = clamp( tex2Dlod0( RestoreBloom, Input.uv * BloomToScreenScale ).rgb, vec3( 0.0f ), vec3( 65504.0f ) );
			color = bloom.rgb + color; // todo * bloomscale?
		#endif
		
		#ifdef HDR
			color = Exposure(color);
			color = ToneMap(color);
		#endif
		
			//return float4( Input.uvv, 1.0);
			//return float4(tex2D( MainScene, Input.uv ).rgb, 1);
			
			return RestoreScene( saturate(color) );
		}
	]]
}


BlendState BlendState
{
	BlendEnable = no
	WriteMask = "RED|GREEN|BLUE"
}


Effect RestoreBloom
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
	Defines = { "BLOOM" }
}

Effect Restore
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
}


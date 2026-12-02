Includes = {
	"constants.fxh"
	"standardfuncsgfx.fxh"
	"posteffect_base.fxh"
}

PixelShader =
{
	Samplers =
	{
		BloomSource =
		{
			Index = 0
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
	float2 uvBloom			: TEXCOORD0;
};


ConstantBuffer( 2, 39 )
{
	float2 InvBloomSize;
	float Axis;
	float Weight0;
	float4 Weights;
	float4 Offsets;
};


VertexShader =
{
	MainCode VertexShader
	[[
		VS_OUTPUT_BLOOM main( const VS_INPUT VertexIn )
		{
			VS_OUTPUT_BLOOM VertexOut;
			VertexOut.position = float4( VertexIn.position, 0.0f, 1.0f );
		
			VertexOut.uvBloom = ( VertexIn.position + 1.0f ) * 0.5f;
			VertexOut.uvBloom.y = 1.0f - VertexOut.uvBloom.y;
		
		#ifdef PDX_DIRECTX_9 // Half pixel offset
			VertexOut.position.xy += float2( -InvBloomSize.x, InvBloomSize.y );
		#endif
		
			return VertexOut;
		}
	]]
}

PixelShader =
{
	MainCode PixelShader
	[[
		float4 main( VS_OUTPUT_BLOOM Input ) : PDX_COLOR
		{
			float3 color = tex2Dlod0( BloomSource, Input.uvBloom ).rgb * Weight0;
			return float4(color, 1.0);
		}
	]]
	
	MainCode PixelShaderAlpha
	[[
		float4 main( VS_OUTPUT_BLOOM Input ) : PDX_COLOR
		{
			return float4(0.0, 0.0, 0.0, 0.0);
		}
	]]
}


BlendState BlendState
{
	BlendEnable = no
}


Effect bloom
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShader"
}

Effect bloom_alpha
{
	VertexShader = "VertexShader"
	PixelShader = "PixelShaderAlpha"
}


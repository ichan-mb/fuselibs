using Uno;

namespace Fuse.Controls.Native
{
	public interface INativeEffectTarget
	{
		void ClearEffects();
		bool SetShadow(float4 color, float2 offset, float radius);
		bool SetBlur(float sigma);
	}
}

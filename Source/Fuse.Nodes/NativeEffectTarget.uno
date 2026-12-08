using Uno;
using Uno.UX;

namespace Fuse.Controls.Native
{
	public interface INativeEffectTarget
	{
		void ClearEffects();
		bool SetShadow(float4 color, float2 offset, float radius, float spread);
		bool SetBlur(float sigma);
		bool SetMask(FileSource file, int mode);
		bool SetColorMatrix(float[] matrix);
		bool SetBackdropBlur(float radius, float4 cornerRadius, bool circle, object background);
		bool SetHalftone(float spacing, float intensity, float smoothness, float dotTint, float paperTint);
	}

	public static class NativeColorMatrix
	{
		public static float[] Identity()
		{
			return new float[] { 1, 0, 0, 0, 0,  0, 1, 0, 0, 0,  0, 0, 1, 0, 0,  0, 0, 0, 1, 0 };
		}

		public static float[] Concat(float[] first, float[] second)
		{
			var result = new float[20];
			for (int row = 0; row < 4; row++)
			{
				for (int col = 0; col < 5; col++)
				{
					var v = col == 4 ? second[row * 5 + 4] : 0.0f;
					for (int k = 0; k < 4; k++)
						v += second[row * 5 + k] * first[k * 5 + col];
					result[row * 5 + col] = v;
				}
			}
			return result;
		}

		public static float[] Saturation(float amount)
		{
			var w0 = 0.299f * amount;
			var w1 = 0.587f * amount;
			var w2 = 0.114f * amount;
			var k = 1.0f - amount;
			return new float[] { k + w0, w1, w2, 0, 0,  w0, k + w1, w2, 0, 0,  w0, w1, k + w2, 0, 0,  0, 0, 0, 1, 0 };
		}

		public static float[] Duotone(float3 shadow, float3 light, float amount)
		{
			var d = light - shadow;
			var k = 1.0f - amount;
			var a = amount;
			return new float[] {
				k + a * d.X * 0.299f, a * d.X * 0.587f, a * d.X * 0.114f, 0, a * shadow.X,
				a * d.Y * 0.299f, k + a * d.Y * 0.587f, a * d.Y * 0.114f, 0, a * shadow.Y,
				a * d.Z * 0.299f, a * d.Z * 0.587f, k + a * d.Z * 0.114f, 0, a * shadow.Z,
				0, 0, 0, 1, 0 };
		}
	}
}

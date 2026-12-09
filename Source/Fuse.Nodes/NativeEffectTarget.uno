using Uno;
using Uno.UX;

namespace Fuse.Controls.Native
{
	public interface INativeEffectTarget
	{
		void ClearEffects();
		bool SetShadow(float4 color, float2 offset, float radius, float spread);
		bool SetInnerShadow(float4 color, float2 offset, float radius, float4 cornerRadius, float[] outline);
		bool SetBlur(float sigma);
		bool SetMask(FileSource file, int mode);
		bool SetColorMatrix(float[] matrix);
		bool SetBackdropBlur(float radius, float4 cornerRadius, bool circle, object background);
		bool SetHalftone(float spacing, float intensity, float smoothness, float dotTint, float paperTint);
	}

	public interface INativeEffectShape
	{
		float4 NativeCornerRadius { get; }
		float[] NativeOutline { get; }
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

		public static float[] Contrast(float contrast)
		{
			var t = 0.5f * (1.0f - contrast);
			return new float[] { contrast, 0, 0, 0, t,  0, contrast, 0, 0, t,  0, 0, contrast, 0, t,  0, 0, 0, 1, 0 };
		}

		public static float[] Brightness(float brightness)
		{
			return new float[] { 1, 0, 0, 0, brightness,  0, 1, 0, 0, brightness,  0, 0, 1, 0, brightness,  0, 0, 0, 1, 0 };
		}

		public static float[] HueRotate(float degrees)
		{
			var radians = degrees * (Math.PIf / 180.0f);
			var c = Math.Cos(radians);
			var s = Math.Sin(radians);
			return new float[] {
				0.213f + c * 0.787f - s * 0.213f, 0.715f - c * 0.715f - s * 0.715f, 0.072f - c * 0.072f + s * 0.928f, 0, 0,
				0.213f - c * 0.213f + s * 0.143f, 0.715f + c * 0.285f + s * 0.140f, 0.072f - c * 0.072f - s * 0.283f, 0, 0,
				0.213f - c * 0.213f - s * 0.787f, 0.715f - c * 0.715f + s * 0.715f, 0.072f + c * 0.928f + s * 0.072f, 0, 0,
				0, 0, 0, 1, 0 };
		}

		public static float[] Invert(float amount)
		{
			var k = 1.0f - 2.0f * amount;
			return new float[] { k, 0, 0, 0, amount,  0, k, 0, 0, amount,  0, 0, k, 0, amount,  0, 0, 0, 1, 0 };
		}

		public static float[] Tint(float4 color)
		{
			var k = 1.0f - color.W;
			return new float[] { k, 0, 0, 0, color.W * color.X,  0, k, 0, 0, color.W * color.Y,  0, 0, k, 0, color.W * color.Z,  0, 0, 0, 1, 0 };
		}

		public static float[] Adjust(float brightness, float contrast, float saturation, float hue, float invert, float4 tint)
		{
			var m = Identity();
			if (contrast != 1.0f)
				m = Concat(m, Contrast(contrast));
			if (brightness != 0.0f)
				m = Concat(m, Brightness(brightness));
			if (saturation != 1.0f)
				m = Concat(m, Saturation(1.0f - saturation));
			if (hue != 0.0f)
				m = Concat(m, HueRotate(hue));
			if (invert != 0.0f)
				m = Concat(m, Invert(invert));
			if (tint.W != 0.0f)
				m = Concat(m, Tint(tint));
			return m;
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

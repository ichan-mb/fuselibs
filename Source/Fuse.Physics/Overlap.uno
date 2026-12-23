using Uno;
using Fuse.Elements;

namespace Fuse.Physics
{
	static class Overlap
	{
		static float2[] _source = new float2[16];
		static float2[] _scratch = new float2[16];
		static float2[] _target = new float2[4];

		static void Corners(Element e, float2[] dst)
		{
			var m = e.WorldTransform;
			var s = e.ActualSize;
			dst[0] = Vector.TransformCoordinate(float2(0, 0), m);
			dst[1] = Vector.TransformCoordinate(float2(s.X, 0), m);
			dst[2] = Vector.TransformCoordinate(s, m);
			dst[3] = Vector.TransformCoordinate(float2(0, s.Y), m);
		}

		static float SignedArea(float2[] p, int n)
		{
			float a = 0;
			for (int i = 0; i < n; i++)
			{
				var q = p[(i + 1) % n];
				a += p[i].X * q.Y - q.X * p[i].Y;
			}
			return a * 0.5f;
		}

		static float Side(float2 a, float2 b, float2 p)
		{
			return (b.X - a.X) * (p.Y - a.Y) - (b.Y - a.Y) * (p.X - a.X);
		}

		internal static float Ratio(Element source, Element target)
		{
			Corners(target, _target);
			Corners(source, _source);

			var targetArea = SignedArea(_target, 4);
			var sign = targetArea < 0 ? -1f : 1f;
			targetArea = Math.Abs(targetArea);
			var sourceArea = Math.Abs(SignedArea(_source, 4));
			if (targetArea <= 0 || sourceArea <= 0)
				return Float.MinValue;

			var input = _source;
			var output = _scratch;
			var n = 4;
			for (int e = 0; e < 4 && n > 0; e++)
			{
				var c0 = _target[e];
				var c1 = _target[(e + 1) % 4];
				var m = 0;
				for (int i = 0; i < n; i++)
				{
					var p = input[i];
					var q = input[(i + 1) % n];
					var dp = Side(c0, c1, p) * sign;
					var dq = Side(c0, c1, q) * sign;
					if (dp >= 0)
						output[m++] = p;
					if ((dp >= 0) != (dq >= 0))
						output[m++] = p + (q - p) * (dp / (dp - dq));
				}
				n = m;
				var t = input;
				input = output;
				output = t;
			}

			if (n < 3)
				return Float.MinValue;
			var area = Math.Abs(SignedArea(input, n));
			if (area < 0.001f)
				return Float.MinValue;
			return area / Math.Min(sourceArea, targetArea);
		}
	}
}

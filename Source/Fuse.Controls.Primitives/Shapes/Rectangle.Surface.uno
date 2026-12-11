using Uno;
using Uno.Collections;

using Fuse.Drawing;

namespace Fuse.Controls
{
	public partial class Rectangle
	{
		protected override bool NeedSurface
		{
			get { return VisualContext != VisualContext.Graphics || HasSurfaceOnlyStroke || CornerSmoothing > 0; }
		}

		protected override SurfacePath CreateSurfacePath(Surface surface)
		{
			return surface.CreatePath(CreateRectangleSegments(0));
		}

		internal override SurfacePath CreateStrokeSurfacePath(Surface surface, float delta)
		{
			return surface.CreatePath(CreateRectangleSegments(delta));
		}

		List<LineSegment> CreateRectangleSegments(float delta)
		{
			var rs = ActualSize;
			var radius = ConstrainedCornerRadius;
			var left = -delta;
			var top = -delta;
			var right = rs.X + delta;
			var bottom = rs.Y + delta;
			if (right < left)
				left = right = (left + right) * 0.5f;
			if (bottom < top)
				top = bottom = (top + bottom) * 0.5f;

			var budget = Math.Min(right - left, bottom - top) * 0.5f;
			var smoothing = Math.Clamp(CornerSmoothing, 0.0f, 1.0f);
			var tl = new RectangleCorner(Math.Min(Math.Max(0, radius[0] + delta), budget), smoothing, budget);
			var tr = new RectangleCorner(Math.Min(Math.Max(0, radius[1] + delta), budget), smoothing, budget);
			var br = new RectangleCorner(Math.Min(Math.Max(0, radius[2] + delta), budget), smoothing, budget);
			var bl = new RectangleCorner(Math.Min(Math.Max(0, radius[3] + delta), budget), smoothing, budget);

			var list = new List<LineSegment>();
			list.Add(new LineSegment{ Type = LineSegmentType.Move, To = float2(left + tl.Reach, top) });
			list.Add(new LineSegment{ Type = LineSegmentType.Straight, To = float2(right - tr.Reach, top) });
			tr.Add(list, float2(right - tr.Reach, top), float2(1, 0), float2(0, 1));
			list.Add(new LineSegment{ Type = LineSegmentType.Straight, To = float2(right, bottom - br.Reach) });
			br.Add(list, float2(right, bottom - br.Reach), float2(0, 1), float2(-1, 0));
			list.Add(new LineSegment{ Type = LineSegmentType.Straight, To = float2(left + bl.Reach, bottom) });
			bl.Add(list, float2(left + bl.Reach, bottom), float2(-1, 0), float2(0, -1));
			list.Add(new LineSegment{ Type = LineSegmentType.Straight, To = float2(left, top + tl.Reach) });
			tl.Add(list, float2(left, top + tl.Reach), float2(0, -1), float2(1, 0));
			list.Add(new LineSegment{ Type = LineSegmentType.Close });
			return list;
		}
	}

	struct RectangleCorner
	{
		const float Epsilon = 1e-4f;

		readonly float _radius;
		readonly float _a, _b, _c, _d;
		readonly float _arcLength;

		public readonly float Reach;

		public RectangleCorner(float radius, float smoothing, float budget)
		{
			_radius = radius;
			_a = _b = _c = _d = 0;
			_arcLength = radius;
			Reach = radius;

			if (radius <= 0 || smoothing <= 0)
				return;

			var s = Math.Min(smoothing, Math.Max(budget / radius - 1, 0.0f));
			if (s <= 0)
				return;

			var p = Math.Min((1 + s) * radius, budget);
			var arcMeasure = Math.PIf * 0.5f * (1 - s);
			_arcLength = Math.Sin(arcMeasure * 0.5f) * radius * Math.Sqrt(2.0f);

			var alpha = (Math.PIf * 0.5f - arcMeasure) * 0.5f;
			var p3ToP4 = radius * Math.Tan(alpha * 0.5f);
			var beta = Math.PIf * 0.25f * s;
			_c = p3ToP4 * Math.Cos(beta);
			_d = _c * Math.Tan(beta);
			_b = (p - _arcLength - _c - _d) / 3;
			_a = 2 * _b;
			Reach = p;
		}

		public void Add(List<LineSegment> list, float2 start, float2 u, float2 v)
		{
			if (_radius <= 0)
				return;

			var at = start;
			var ease = _a + _b + _c;
			if (ease > Epsilon || _d > Epsilon)
			{
				var to = at + u * ease + v * _d;
				list.Add(new LineSegment{ Type = LineSegmentType.BezierCurve,
					A = at + u * _a, B = at + u * (_a + _b), To = to });
				at = to;
			}

			if (_arcLength > Epsilon)
			{
				at = at + (u + v) * _arcLength;
				list.Add(new LineSegment{ Type = LineSegmentType.EllipticArc,
					To = at, A = float2(_radius), B = float2(0),
					Flags = LineSegmentFlags.EllipticArcSweep });
			}

			if (ease > Epsilon || _d > Epsilon)
			{
				var to = at + u * _d + v * ease;
				list.Add(new LineSegment{ Type = LineSegmentType.BezierCurve,
					A = at + u * _d + v * _c, B = at + u * _d + v * (_b + _c), To = to });
			}
		}
	}
}

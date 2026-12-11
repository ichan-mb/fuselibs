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

		internal override SurfacePath CreateStrokeSurfacePath(Surface surface, float delta, StrokeEdges edges)
		{
			if (edges == StrokeEdges.All)
				return surface.CreatePath(CreateRectangleSegments(delta));
			return surface.CreatePath(CreateEdgeSegments(delta, edges));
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

		List<LineSegment> CreateEdgeSegments(float delta, StrokeEdges edges)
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

			var tlStart = float2(left, top + tl.Reach);
			var trStart = float2(right - tr.Reach, top);
			var brStart = float2(right, bottom - br.Reach);
			var blStart = float2(left + bl.Reach, bottom);

			var up = float2(0, -1);
			var right_ = float2(1, 0);
			var down = float2(0, 1);
			var left_ = float2(-1, 0);

			var chunks = new List<LineSegment>[4];
			var starts = new float2[4];
			for (int i = 0; i < 4; ++i)
				chunks[i] = new List<LineSegment>();

			starts[0] = tl.Middle(tlStart, up, right_);
			tl.Add(chunks[0], tlStart, up, right_, RectangleCornerPart.Second);
			chunks[0].Add(new LineSegment{ Type = LineSegmentType.Straight, To = trStart });
			tr.Add(chunks[0], trStart, right_, down, RectangleCornerPart.First);

			starts[1] = tr.Middle(trStart, right_, down);
			tr.Add(chunks[1], trStart, right_, down, RectangleCornerPart.Second);
			chunks[1].Add(new LineSegment{ Type = LineSegmentType.Straight, To = brStart });
			br.Add(chunks[1], brStart, down, left_, RectangleCornerPart.First);

			starts[2] = br.Middle(brStart, down, left_);
			br.Add(chunks[2], brStart, down, left_, RectangleCornerPart.Second);
			chunks[2].Add(new LineSegment{ Type = LineSegmentType.Straight, To = blStart });
			bl.Add(chunks[2], blStart, left_, up, RectangleCornerPart.First);

			starts[3] = bl.Middle(blStart, left_, up);
			bl.Add(chunks[3], blStart, left_, up, RectangleCornerPart.Second);
			chunks[3].Add(new LineSegment{ Type = LineSegmentType.Straight, To = tlStart });
			tl.Add(chunks[3], tlStart, up, right_, RectangleCornerPart.First);

			var selected = new bool[4];
			selected[0] = edges.HasFlag(StrokeEdges.Top);
			selected[1] = edges.HasFlag(StrokeEdges.Right);
			selected[2] = edges.HasFlag(StrokeEdges.Bottom);
			selected[3] = edges.HasFlag(StrokeEdges.Left);

			var list = new List<LineSegment>();
			for (int i = 0; i < 4; ++i)
			{
				if (!selected[i] || selected[(i + 3) % 4])
					continue;

				list.Add(new LineSegment{ Type = LineSegmentType.Move, To = starts[i] });
				var k = i;
				while (selected[k])
				{
					for (int j = 0; j < chunks[k].Count; ++j)
						list.Add(chunks[k][j]);
					k = (k + 1) % 4;
				}
			}
			return list;
		}
	}


	enum RectangleCornerPart
	{
		Whole,
		First,
		Second,
	}

	struct RectangleCorner
	{
		const float Epsilon = 1e-4f;

		readonly float _radius;
		readonly float _a, _b, _c, _d;
		readonly float _arcLength;
		readonly float _arcMeasure;

		public readonly float Reach;

		public RectangleCorner(float radius, float smoothing, float budget)
		{
			_radius = radius;
			_a = _b = _c = _d = 0;
			_arcLength = radius;
			_arcMeasure = Math.PIf * 0.5f;
			Reach = radius;

			if (radius <= 0 || smoothing <= 0)
				return;

			var s = Math.Min(smoothing, Math.Max(budget / radius - 1, 0.0f));
			if (s <= 0)
				return;

			var p = Math.Min((1 + s) * radius, budget);
			_arcMeasure = Math.PIf * 0.5f * (1 - s);
			_arcLength = Math.Sin(_arcMeasure * 0.5f) * radius * Math.Sqrt(2.0f);

			var alpha = (Math.PIf * 0.5f - _arcMeasure) * 0.5f;
			var p3ToP4 = radius * Math.Tan(alpha * 0.5f);
			var beta = Math.PIf * 0.25f * s;
			_c = p3ToP4 * Math.Cos(beta);
			_d = _c * Math.Tan(beta);
			_b = (p - _arcLength - _c - _d) / 3;
			_a = 2 * _b;
			Reach = p;
		}

		float2 AfterFirstEase(float2 start, float2 u, float2 v)
		{
			return start + u * (_a + _b + _c) + v * _d;
		}

		float2 ArcMiddle(float2 start, float2 u, float2 v)
		{
			var arcStart = AfterFirstEase(start, u, v);
			var sagitta = _radius * (1 - Math.Cos(_arcMeasure * 0.5f));
			return arcStart + (u + v) * (_arcLength * 0.5f) + (u - v) * (sagitta / Math.Sqrt(2.0f));
		}

		public float2 Middle(float2 start, float2 u, float2 v)
		{
			if (_radius <= 0)
				return start;
			return ArcMiddle(start, u, v);
		}

		public void Add(List<LineSegment> list, float2 start, float2 u, float2 v, RectangleCornerPart part = RectangleCornerPart.Whole)
		{
			if (_radius <= 0)
				return;

			var at = start;
			var ease = _a + _b + _c;
			var hasEase = ease > Epsilon || _d > Epsilon;
			var first = part != RectangleCornerPart.Second;
			var second = part != RectangleCornerPart.First;

			if (hasEase)
			{
				var to = at + u * ease + v * _d;
				if (first)
					list.Add(new LineSegment{ Type = LineSegmentType.BezierCurve,
						A = at + u * _a, B = at + u * (_a + _b), To = to });
				at = to;
			}

			if (_arcLength > Epsilon)
			{
				var end = at + (u + v) * _arcLength;
				if (part == RectangleCornerPart.Whole)
				{
					list.Add(new LineSegment{ Type = LineSegmentType.EllipticArc,
						To = end, A = float2(_radius), B = float2(0),
						Flags = LineSegmentFlags.EllipticArcSweep });
				}
				else
				{
					var middle = ArcMiddle(start, u, v);
					if (first)
						list.Add(new LineSegment{ Type = LineSegmentType.EllipticArc,
							To = middle, A = float2(_radius), B = float2(0),
							Flags = LineSegmentFlags.EllipticArcSweep });
					if (second)
						list.Add(new LineSegment{ Type = LineSegmentType.EllipticArc,
							To = end, A = float2(_radius), B = float2(0),
							Flags = LineSegmentFlags.EllipticArcSweep });
				}
				at = end;
			}

			if (second && hasEase)
			{
				var to = at + u * _d + v * ease;
				list.Add(new LineSegment{ Type = LineSegmentType.BezierCurve,
					A = at + u * _d + v * _c, B = at + u * _d + v * (_b + _c), To = to });
			}
		}
	}
}

using Uno;
using Uno.Collections;

namespace Fuse.Drawing
{
	/** Point-in-shape test on line segments. */
	public static class GeometryHitTest
	{
		const int _curveSteps = 16;

		public static bool Contains(IList<LineSegment> segments, float2 point, bool evenOdd)
		{
			var winding = 0;
			var current = float2(0);
			var start = float2(0);
			var arcs = new List<LineSegment>();
			var open = false;

			for (int i = 0; i < segments.Count; ++i)
			{
				var s = segments[i];
				switch (s.Type)
				{
					case LineSegmentType.Move:
						if (open)
							winding += Edge(current, start, point);
						current = start = s.To;
						open = true;
						break;
					case LineSegmentType.Straight:
						winding += Edge(current, s.To, point);
						current = s.To;
						open = true;
						break;
					case LineSegmentType.BezierCurve:
						winding += Bezier(current, s.A, s.B, s.To, point);
						current = s.To;
						open = true;
						break;
					case LineSegmentType.EllipticArc:
						arcs.Clear();
						SurfaceUtil.EllipticArcToBezierCurve(current, s, arcs);
						var from = current;
						for (int j = 0; j < arcs.Count; ++j)
						{
							winding += Bezier(from, arcs[j].A, arcs[j].B, arcs[j].To, point);
							from = arcs[j].To;
						}
						current = s.To;
						open = true;
						break;
					case LineSegmentType.Close:
						winding += Edge(current, start, point);
						current = start;
						open = false;
						break;
				}
			}
			if (open)
				winding += Edge(current, start, point);

			return evenOdd ? (winding & 1) != 0 : winding != 0;
		}

		static int Bezier(float2 p0, float2 p1, float2 p2, float2 p3, float2 point)
		{
			var winding = 0;
			var prev = p0;
			for (int i = 1; i <= _curveSteps; ++i)
			{
				var t = i / (float)_curveSteps;
				var u = 1 - t;
				var next = u*u*u*p0 + 3*u*u*t*p1 + 3*u*t*t*p2 + t*t*t*p3;
				winding += Edge(prev, next, point);
				prev = next;
			}
			return winding;
		}

		static int Edge(float2 a, float2 b, float2 p)
		{
			var cross = (b.X - a.X) * (p.Y - a.Y) - (p.X - a.X) * (b.Y - a.Y);
			if (a.Y <= p.Y)
			{
				if (b.Y > p.Y && cross > 0)
					return 1;
			}
			else if (b.Y <= p.Y && cross < 0)
				return -1;
			return 0;
		}
	}
}

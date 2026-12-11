using Uno;
using Uno.Collections;

using Fuse.Drawing;

namespace Fuse.Controls
{
	public partial class Rectangle
	{
		protected override bool NeedSurface
		{
			get { return VisualContext != VisualContext.Graphics || HasSurfaceOnlyStroke; }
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

			var tl = Math.Max(0, radius[0] + delta);
			var tr = Math.Max(0, radius[1] + delta);
			var br = Math.Max(0, radius[2] + delta);
			var bl = Math.Max(0, radius[3] + delta);

			var list = new List<LineSegment>();
			list.Add(new LineSegment{ Type = LineSegmentType.Move, To = float2(left + tl, top) });
			list.Add(new LineSegment{ Type = LineSegmentType.Straight, To = float2(right - tr, top) });
			AddCorner(list, tr, float2(right, top + tr));
			list.Add(new LineSegment{ Type = LineSegmentType.Straight, To = float2(right, bottom - br) });
			AddCorner(list, br, float2(right - br, bottom));
			list.Add(new LineSegment{ Type = LineSegmentType.Straight, To = float2(left + bl, bottom) });
			AddCorner(list, bl, float2(left, bottom - bl));
			list.Add(new LineSegment{ Type = LineSegmentType.Straight, To = float2(left, top + tl) });
			AddCorner(list, tl, float2(left + tl, top));
			list.Add(new LineSegment{ Type = LineSegmentType.Close });
			return list;
		}

		static void AddCorner(List<LineSegment> list, float radius, float2 to)
		{
			if (radius <= 0)
				return;
			list.Add(new LineSegment{ Type = LineSegmentType.EllipticArc,
				To = to,
				A = float2(radius), B = float2(0),
				Flags = LineSegmentFlags.EllipticArcSweep });
		}
	}
}

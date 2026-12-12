using Uno;
using Uno.Testing;

using Fuse.Controls;
using Fuse.Drawing;

using FuseTest;

namespace Fuse.Controls.Primitives.Test
{
	public class ShapeTest : TestBase
	{
		[Test]
		public void NullFill()
		{
			var s = new Rectangle();
			s.Fill = null;

			Assert.AreEqual(0, s.Fills.Count);
		}

		[Test]
		public void CornerSmoothingDefaultsToCircular()
		{
			var r = new Rectangle();
			Assert.AreEqual(0, r.CornerSmoothing);
			r.CornerSmoothing = 0.6f;
			Assert.AreEqual(0.6f, r.CornerSmoothing);
		}

		[Test]
		public void SolidStrokeBecomesDashedAfterRooting()
		{
			var r = new Rectangle();
			r.StrokeWidth = 2;
			using (var root = TestRootPanel.CreateWithChild(r))
			{
				Assert.IsFalse(r.HasSurface);
				r.StrokeDashLength = 4;
				Assert.IsTrue(r.HasSurface);
			}
		}

		[Test]
		public void SquircleCornersAfterRootingNeedSurface()
		{
			var r = new Rectangle();
			using (var root = TestRootPanel.CreateWithChild(r))
			{
				Assert.IsFalse(r.HasSurface);
				r.CornerSmoothing = 0.6f;
				Assert.IsTrue(r.HasSurface);
			}
		}

		[Test]
		public void StrokeShorthandsReachTheStroke()
		{
			var r = new Rectangle();
			r.StrokeWidth = 2;
			r.StrokeDashLength = 5;
			r.StrokeDashOffset = 1;
			r.StrokeTrimStart = 0.25f;
			r.StrokeTrimEnd = 0.75f;

			var stroke = r.Strokes[0];
			Assert.AreEqual(5, stroke.DashLength);
			Assert.AreEqual(5, stroke.GapLength);
			Assert.AreEqual(1, stroke.DashOffset);
			Assert.AreEqual(0.25f, stroke.TrimStart);
			Assert.AreEqual(0.75f, stroke.TrimEnd);
			Assert.IsTrue(stroke.IsDashed && stroke.IsTrimmed);

			r.StrokeGapLength = 2;
			Assert.AreEqual(2, stroke.GapLength);
		}

		[Test]
		public void StrokeEdgeCombinations()
		{
			Assert.AreEqual(15, (int)StrokeEdges.All);
			Assert.AreEqual(StrokeEdges.Top | StrokeEdges.Bottom, StrokeEdges.TopAndBottom);
			Assert.AreEqual(StrokeEdges.Right | StrokeEdges.Bottom | StrokeEdges.Left, StrokeEdges.RightBottomAndLeft);

			var s = new Stroke();
			Assert.IsTrue(s.HasAllEdges);
			s.Edges = StrokeEdges.Bottom;
			Assert.IsFalse(s.HasAllEdges);
		}

		[Test]
		public void LineDefaultsToAHorizontalRule()
		{
			var l = new Line();
			Assert.AreEqual(float2(0, 0.5f), l.StartPoint);
			Assert.AreEqual(float2(1, 0.5f), l.EndPoint);
		}

		[Test]
		public void RingDefaults()
		{
			var r = new Ring();
			Assert.AreEqual(0.6f, r.InnerRadius);
			r.InnerRadius = 0;
			Assert.AreEqual(0, r.InnerRadius);
		}

		[Test]
		public void PointListsAreParsed()
		{
			using (var diagnostics = new RecordDiagnosticGuard())
			{
				var p = new Polygon();
				p.Points = "0,0 1,0; 0.5 1";
				Assert.AreEqual("0,0 1,0; 0.5 1", p.Points);

				var l = new Polyline();
				l.Points = "  0,1\n0.5,0 \t 1,1 ";
				Assert.AreEqual(0, diagnostics.DequeueAll().Count);
			}
		}

		[Test]
		public void BadPointListsReportAnError()
		{
			using (var diagnostics = new RecordDiagnosticGuard())
			{
				new Polygon().Points = "0,0 1,x 2";
				Assert.AreEqual(1, diagnostics.DequeueAll().Count);

				new Polyline().Points = "0,0 1,1 2";
				Assert.AreEqual(1, diagnostics.DequeueAll().Count);
			}
		}

		[Test]
		public void NullStoke()
		{
			var s = new Rectangle();
			s.Stroke = null;

			Assert.AreEqual(0, s.Strokes.Count);
		}

		[Test]
		public void LoadingResource()
		{
			var p = new UX.Shape.LoadingResource();
			using (var root = TestRootPanel.CreateWithChild(p))
			{
				Assert.AreEqual(1, TriggerProgress(p.WL));
				Assert.AreEqual(1, TriggerProgress(p.WB));

				p.LB.IsLoading = false;
				root.PumpDeferred();
				Assert.AreEqual(0, TriggerProgress(p.WL));
				Assert.AreEqual(0, TriggerProgress(p.WB));
			}
		}

		[Test]
		/* Assuming LoadingResource is working this is the quickest way to test that ImageFill
			reports loading as well */
		public void LoadingImageFill()
		{
			var p = new UX.Shape.LoadingImageFill();
			using (var root = TestRootPanel.CreateWithChild(p))
			{
				//the image source starts pending, which also triggers the IsLoading (should it?)
				Assert.AreEqual(1, TriggerProgress(p.WL));
				Assert.AreEqual(1, TriggerProgress(p.WB));

				p.LI.MarkLoading();
				root.PumpDeferred();
				Assert.AreEqual(1, TriggerProgress(p.WL));
				Assert.AreEqual(1, TriggerProgress(p.WB));

				p.LI.MarkReady();
				root.PumpDeferred();
				Assert.AreEqual(0, TriggerProgress(p.WL));
				Assert.AreEqual(0, TriggerProgress(p.WB));
			}
		}
	}

}

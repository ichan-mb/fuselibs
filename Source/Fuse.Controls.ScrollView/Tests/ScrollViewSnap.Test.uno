using Uno;
using Uno.Testing;

using FuseTest;

namespace Fuse.Controls.ScrollViewTest
{
	public class ScrollViewSnapTest : TestBase
	{
		//panel tops: 0 100 160 300 380 500 600 800, bottoms: 100 160 300 380 500 600 800 860
		//viewport 200, scroll range 0..660

		void Settle(TestRootPanel root)
		{
			for (int i = 0; i < 40; ++i)
				root.StepFrame(0.1f);
		}

		void ScrollTo(TestRootPanel root, ScrollView p, float y)
		{
			p.ScrollPosition = float2(0, y);
			Settle(root);
		}

		[Test]
		public void StartSnapsToNearestTop()
		{
			var p = new UX.SnapStart();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				ScrollTo(root, p, 140);
				Assert.AreEqual(160, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 370);
				Assert.AreEqual(380, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 120);
				Assert.AreEqual(100, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void StartClampsToScrollRange()
		{
			var p = new UX.SnapStart();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				ScrollTo(root, p, 650);
				Assert.AreEqual(660, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void CenterSnapsToNearestMiddle()
		{
			var p = new UX.SnapCenter();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				//panel 2 spans 160..300, centered at scroll 130
				ScrollTo(root, p, 140);
				Assert.AreEqual(130, p.ScrollPosition.Y, 0.6f);
				//panel 5 spans 500..600, centered at scroll 450
				ScrollTo(root, p, 440);
				Assert.AreEqual(450, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void CenterClampsFirstItemToStart()
		{
			var p = new UX.SnapCenter();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				ScrollTo(root, p, 5);
				Assert.AreEqual(0, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void EndSnapsToNearestBottom()
		{
			var p = new UX.SnapEnd();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				//panel 2 bottom 300 aligns at scroll 100
				ScrollTo(root, p, 90);
				Assert.AreEqual(100, p.ScrollPosition.Y, 0.6f);
				//panel 5 bottom 600 aligns at scroll 400
				ScrollTo(root, p, 420);
				Assert.AreEqual(400, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void ProximityOnlySnapsWhenClose()
		{
			var p = new UX.SnapProximity();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				ScrollTo(root, p, 135);
				Assert.AreEqual(135, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 152);
				Assert.AreEqual(160, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void PaddingInsetsTheSnapPort()
		{
			var p = new UX.SnapPadding();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				ScrollTo(root, p, 290);
				Assert.AreEqual(280, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void HorizontalSnaps()
		{
			var p = new UX.SnapHorizontal();
			using (var root = TestRootPanel.CreateWithChild(p, int2(200,100)))
			{
				Settle(root);
				p.ScrollPosition = float2(140, 0);
				Settle(root);
				Assert.AreEqual(160, p.ScrollPosition.X, 0.6f);
				Assert.AreEqual(0, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void StopAlwaysPreventsSkipping()
		{
			var p = new UX.SnapStop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				ScrollTo(root, p, 590);
				Assert.AreEqual(300, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 590);
				Assert.AreEqual(600, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 100);
				Assert.AreEqual(300, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void AlignNoneIsNotATarget()
		{
			var p = new UX.SnapNone();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				//panels 1 and 2 (tops 100 and 160) are not targets, 0 and 300 are
				ScrollTo(root, p, 160);
				Assert.AreEqual(300, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 120);
				Assert.AreEqual(0, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void PerElementAlignment()
		{
			var p = new UX.SnapPerElement();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				//only panels 0 (start: 0), 2 (center: 130) and 4 (end: 300) are targets
				ScrollTo(root, p, 160);
				Assert.AreEqual(130, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 290);
				Assert.AreEqual(300, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 50);
				Assert.AreEqual(0, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void WhileScrollSnappingFollowsTheNearestTarget()
		{
			var p = new UX.SnapTrigger();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				Assert.AreEqual(0.5f, p.p0.Opacity);
				Assert.AreEqual(1, p.p1.Opacity);
				ScrollTo(root, p, 160);
				Assert.AreEqual(1, p.p0.Opacity);
				Assert.AreEqual(1, p.p1.Opacity);
				Assert.AreEqual(0.5f, p.p2.Opacity);
				ScrollTo(root, p, 380);
				Assert.AreEqual(1, p.p2.Opacity);
				Assert.AreEqual(0.5f, p.p4.Opacity);
			}
		}

		int _snaps;
		void OnSnap(object s, Fuse.VisualEventArgs a) { _snaps++; }

		[Test]
		public void SnapHandlerFiresOncePerNewTarget()
		{
			var p = new UX.SnapStart();
			p.snap.SnapHandler += OnSnap;
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				var initial = _snaps;
				ScrollTo(root, p, 160);
				Assert.AreEqual(initial + 1, _snaps);
				Settle(root);
				Assert.AreEqual(initial + 1, _snaps);
				ScrollTo(root, p, 380);
				Assert.AreEqual(initial + 2, _snaps);
			}
		}

		[Test]
		public void ReleaseFlingDecelaratesStraightToTheSnapPoint()
		{
			var p = new UX.SnapStart();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				root.PointerPress(float2(50, 190));
				root.PointerSlide(float2(50, 190), float2(50, 150), 400);
				root.PointerRelease(float2(50, 150));

				var previous = p.ScrollPosition.Y;
				var stalled = 0;
				var reversed = false;
				var moved = false;
				for (int i = 0; i < 60; ++i)
				{
					root.StepFrame(1.0f / 60.0f);
					var y = p.ScrollPosition.Y;
					if (y < previous - 6)
						reversed = true;
					if (y > previous + 0.5f)
					{
						if (stalled >= 3 && moved && y < 150)
							reversed = true;
						moved = true;
						stalled = 0;
					}
					else if (moved)
						stalled++;
					previous = y;
				}
				Assert.IsTrue(moved);
				Assert.IsFalse(reversed);
				Assert.AreEqual(160, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void RepeatedRootingAndUnrootingKeepsSnapping()
		{
			for (int i = 0; i < 25; ++i)
			{
				var p = new UX.SnapStart();
				using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
				{
					root.StepFrame(0.1f);
					p.ScrollPosition = float2(0, 140);
					root.StepFrame(0.05f);
				}
			}

			var q = new UX.SnapStart();
			using (var root = TestRootPanel.CreateWithChild(q, int2(100,200)))
			{
				Settle(root);
				ScrollTo(root, q, 140);
				Assert.AreEqual(160, q.ScrollPosition.Y, 0.6f);
			}
		}
	}
}

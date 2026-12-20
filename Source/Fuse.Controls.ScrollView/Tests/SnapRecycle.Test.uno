using Uno;
using Uno.Testing;

using FuseTest;

namespace Fuse.Controls.ScrollViewTest
{
	public class ScrollViewSnapRecycleTest : TestBase
	{
		void Settle(TestRootPanel root)
		{
			for (int i = 0; i < 60; ++i)
				root.StepFrame(0.1f);
		}

		void ScrollTo(TestRootPanel root, ScrollView p, float y)
		{
			p.ScrollPosition = float2(0, y);
			Settle(root);
		}

		[Test]
		public void StartSnapsInsideTheWindow()
		{
			var p = new UX.SnapRecycleFixed();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				root.StepFrameJS();
				Settle(root);
				ScrollTo(root, p, 1230);
				Assert.AreEqual(1250, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 1280);
				Assert.AreEqual(1300, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void StartSnapsAfterAFarJump()
		{
			var p = new UX.SnapRecycleFixed();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				root.StepFrameJS();
				Settle(root);
				ScrollTo(root, p, 9980);
				Assert.AreEqual(10000, p.ScrollPosition.Y, 0.6f);
				ScrollTo(root, p, 3120);
				Assert.AreEqual(3100, p.ScrollPosition.Y, 0.6f);
			}
		}

		[Test]
		public void StartSnapsEveryStepWhileScrolling()
		{
			var p = new UX.SnapRecycleFixed();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				root.StepFrameJS();
				Settle(root);
				var worst = 0f;
				for (int i = 0; i < 80; ++i)
				{
					var y = 37.3f + i * 91;
					ScrollTo(root, p, y);
					var snapped = Math.Floor(y / 50 + 0.5f) * 50;
					worst = Math.Max(worst, Math.Abs(p.ScrollPosition.Y - snapped));
				}
				Assert.IsTrue(worst < 0.6f);
			}
		}

		float Fling(ScrollView p, TestRootPanel root, float speed)
		{
			root.StepFrameJS();
			Settle(root);
			root.PointerPress(float2(50, 190));
			root.PointerSlide(float2(50, 190), float2(50, 10), speed);
			root.PointerRelease(float2(50, 10));
			var previous = p.ScrollPosition.Y;
			var back = 0f;
			var stalled = 0;
			var restarts = 0;
			var moved = false;
			for (int i = 0; i < 600; ++i)
			{
				root.StepFrame(1.0f / 60.0f);
				var y = p.ScrollPosition.Y;
				back = Math.Max(back, previous - y);
				if (y > previous + 0.5f)
				{
					if (moved && stalled >= 3)
						restarts++;
					moved = true;
					stalled = 0;
				}
				else if (moved)
					stalled++;
				previous = y;
			}
			Assert.IsTrue(back < 6);
			Assert.AreEqual(0, restarts);
			return p.ScrollPosition.Y;
		}

		[Test]
		public void FlingRestsWhereTheNonRecycledListRests()
		{
			var speeds = new float[] { 800, 2000, 5000 };
			for (int i = 0; i < speeds.Length; ++i)
			{
				float plain = 0;
				var a = new UX.SnapPlainFixed();
				using (var root = TestRootPanel.CreateWithChild(a, int2(100,200)))
					plain = Fling(a, root, speeds[i]);
				float recycled = 0;
				var b = new UX.SnapRecycleFixed();
				using (var root = TestRootPanel.CreateWithChild(b, int2(100,200)))
					recycled = Fling(b, root, speeds[i]);
				Assert.AreEqual(plain, recycled, 0.6f);
				Assert.AreEqual(0, Math.Floor(recycled / 50 + 0.5f) * 50 - recycled, 0.6f);
			}
		}

		[Test]
		public void CenterSnapsOnARowMiddle()
		{
			var p = new UX.SnapRecycleVar();
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				root.StepFrameJS();
				Settle(root);
				for (int i = 0; i < 40; ++i)
				{
					ScrollTo(root, p, 313.0f + i * 177);
					var mid = p.ScrollPosition.Y + 100;
					float best = 1000000;
					for (int j = 0; j < p.list.Children.Count; ++j)
					{
						var e = p.list.Children[j] as Fuse.Elements.Element;
						if (e == null) continue;
						var c = e.ActualPosition.Y + e.ActualSize.Y * 0.5f;
						best = (float)Math.Min(best, Math.Abs(c - mid));
					}
					Assert.IsTrue(best < 0.6f);
				}
			}
		}
	}
}

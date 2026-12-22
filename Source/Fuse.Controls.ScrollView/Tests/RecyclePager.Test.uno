using Uno;
using Uno.Testing;

using FuseTest;

namespace Fuse.Controls.ScrollViewTest
{
	public class RecyclePagerTest : TestBase
	{
		void VerifyRows(ScrollView p, StackPanel list)
		{
			var view = Math.Max(0, Math.Min(p.ScrollPosition.Y, p.MaxScroll.Y));
			int first = int.MaxValue, last = -1, count = 0;
			for (int i = 0; i < list.Children.Count; ++i)
			{
				var t = list.Children[i] as Fuse.Controls.Text;
				if (t == null)
					continue;
				var index = (int)Math.Round(t.ActualPosition.Y / 50);
				Assert.AreEqual("" + index, t.Value);
				first = Math.Min(first, index);
				last = Math.Max(last, index);
				++count;
			}
			Assert.IsTrue(count <= 12);
			Assert.IsTrue(first <= (int)Math.Floor(view / 50));
			Assert.IsTrue(last >= (int)Math.Floor((view + 199) / 50));
		}

		void Settle(TestRootPanel root)
		{
			for (int i = 0; i < 10; ++i)
				root.StepFrameJS();
		}

		void Jumps(ScrollView p, StackPanel list)
		{
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				VerifyRows(p, list);

				var jumps = new float[] { 500, 3000, 9000, 14700, 120, 14800, 6000, 0 };
				foreach (var y in jumps)
				{
					p.ScrollPosition = float2(0, y);
					Settle(root);
					Assert.AreEqual(Math.Min(y, p.MaxScroll.Y), p.ScrollPosition.Y, 1);
					VerifyRows(p, list);
				}
			}
		}

		[Test]
		public void JumpsWithPreserveVisual()
		{
			var p = new UX.EachRecyclePreserveVisual();
			Jumps(p, p.list);
		}

		[Test]
		public void JumpsWithPagerAndPreserveVisual()
		{
			var p = new UX.EachRecyclePagerVisual();
			using (var dg = new RecordDiagnosticGuard())
			{
				Jumps(p, p.list);
				Assert.AreEqual(0, dg.DequeueAll().Count);
			}
		}

		void ScrollToLoad(ScrollView p, StackPanel list, FuseTest.DudElement ends, float startEnds)
		{
			using (var dg = new RecordDiagnosticGuard())
			using (var root = TestRootPanel.CreateWithChild(p, int2(100,200)))
			{
				Settle(root);
				Assert.AreEqual(startEnds, ends.Value);

				for (int step = 0; step < 2000; ++step)
				{
					var y = p.ScrollPosition.Y + 20;
					p.ScrollPosition = float2(0, y);
					root.StepFrameJS();
					Assert.AreEqual(y, p.ScrollPosition.Y, 1e-3f);
					VerifyRows(p, list);
				}
				Assert.IsTrue(ends.Value - startEnds >= 5);
				Assert.IsTrue(p.MaxScroll.Y > p.ScrollPosition.Y + 2000);
				Assert.AreEqual(0, dg.DequeueAll().Count);
			}
		}

		[Test]
		public void PagerOnlyRaisesEvents()
		{
			var p = new UX.EachRecyclePager();
			ScrollToLoad(p, p.list, p.ends, 1);
		}

		[Test]
		public void PagerWithPreserveVisualOnlyRaisesEvents()
		{
			var p = new UX.EachRecyclePagerVisual();
			ScrollToLoad(p, p.list, p.ends, 1);
		}

		[Test]
		public void ScrolledLoadsMore()
		{
			var p = new UX.EachRecycleScrolled();
			ScrollToLoad(p, p.list, p.ends, 0);
		}
	}
}

using Uno;
using Uno.Testing;
using Uno.UX;

using FuseTest;

namespace Fuse.Drawing.Test
{
	public class StrokeTest : TestBase
	{
		[Test]
		public void Issue3217()
		{
			var p = new UX.Issue3217();
			using (var root = TestRootPanel.CreateWithChild(p))
			{
				root.StepFrameJS();
			}
		}

		[Test]
		public void SolidByDefault()
		{
			var s = new Stroke();
			Assert.IsFalse(s.IsDashed);
			Assert.AreEqual(0, s.DashLength);
			Assert.AreEqual(0, s.GapLength);
			Assert.AreEqual(0, s.DashOffset);
		}

		[Test]
		public void GapDefaultsToDashLength()
		{
			var s = new Stroke();
			s.DashLength = 6;
			Assert.IsTrue(s.IsDashed);
			Assert.AreEqual(6, s.GapLength);

			s.GapLength = 2;
			Assert.AreEqual(2, s.GapLength);
			Assert.IsTrue(s.IsDashed);

			s.GapLength = 0;
			Assert.IsFalse(s.IsDashed);
		}

		[Test]
		public void DotsNeedACap()
		{
			var s = new Stroke();
			s.GapLength = 5;
			Assert.IsFalse(s.IsDashed);

			s.LineCap = LineCap.Round;
			Assert.IsTrue(s.IsDashed);
		}
	}
}
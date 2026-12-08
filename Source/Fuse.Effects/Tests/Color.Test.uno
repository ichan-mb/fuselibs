using Uno;
using Uno.Testing;

using FuseTest;

namespace Fuse.Effects.Test
{
	public class ColorEffectsTest : TestBase
	{
		const float Luminance = 0.5468f;

		[Test]
		public void Desaturate()
		{
			var p = new global::UX.DesaturateRed();
			using (var root = TestRootPanel.CreateWithChild(p, int2(10)))
			{
				using (var fb = root.CaptureDraw())
					fb.AssertPixel(float4(Luminance, Luminance, Luminance, 1), int2(5, 5), 0.02f);
			}
		}

		[Test]
		public void DesaturateNone()
		{
			var p = new global::UX.DesaturateNone();
			using (var root = TestRootPanel.CreateWithChild(p, int2(10)))
			{
				using (var fb = root.CaptureDraw())
					fb.AssertPixel(float4(1, 0, 0, 1), int2(5, 5), 0.02f);
			}
		}

		[Test]
		public void Duotone()
		{
			var p = new global::UX.DuotoneRed();
			using (var root = TestRootPanel.CreateWithChild(p, int2(10)))
			{
				using (var fb = root.CaptureDraw())
					fb.AssertPixel(float4(0, Luminance, 1 - Luminance, 1), int2(5, 5), 0.02f);
			}
		}
	}
}

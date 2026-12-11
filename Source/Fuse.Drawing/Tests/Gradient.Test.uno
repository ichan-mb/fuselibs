using Uno;
using Uno.Testing;

using FuseTest;

namespace Fuse.Drawing.Test
{
	public class GradientTest : TestBase
	{
		[Test]
		public void RadialDefaults()
		{
			var g = new RadialGradient();
			Assert.AreEqual(float2(0.5f), g.CenterPoint);
			Assert.AreEqual(0, g.StartRadius);
			Assert.AreEqual(0.5f, g.EndRadius);
		}

		[Test]
		public void RadialGeometryUsesShorterSide()
		{
			var g = new RadialGradient();
			g.CenterPoint = float2(0.25f, 0.5f);
			g.StartRadius = 0.1f;
			g.EndRadius = 0.5f;

			var size = float2(200, 100);
			Assert.AreEqual(float2(50, 50), g.GetEffectiveCenter(size));
			Assert.AreEqual(10, g.GetEffectiveStartRadius(size), 1e-4f);
			Assert.AreEqual(50, g.GetEffectiveEndRadius(size), 1e-4f);
		}

		[Test]
		public void RadialEndRadiusNeverBeforeStart()
		{
			var g = new RadialGradient();
			g.StartRadius = 0.4f;
			g.EndRadius = 0.2f;
			Assert.IsTrue(g.GetEffectiveEndRadius(float2(100)) > g.GetEffectiveStartRadius(float2(100)));
		}

		[Test]
		public void AngularAngleUnits()
		{
			var g = new AngularGradient();
			Assert.AreEqual(0, g.StartAngle);
			g.StartAngleDegrees = 90;
			Assert.AreEqual(Math.PIf / 2, g.StartAngle, 1e-5f);
			g.StartAngle = Math.PIf;
			Assert.AreEqual(180, g.StartAngleDegrees, 1e-3f);
			Assert.AreEqual(float2(30, 20), new AngularGradient{ CenterPoint = float2(0.3f, 0.2f) }.GetEffectiveCenter(float2(100)));
		}

		[Test]
		public void StopsAreShared()
		{
			var radial = new RadialGradient(new GradientStop(float4(1), 0), new GradientStop(float4(0), 1));
			var angular = new AngularGradient(new GradientStop(float4(1), 0), new GradientStop(float4(0), 1));
			var linear = new LinearGradient(new GradientStop(float4(1), 0), new GradientStop(float4(0), 1));
			Assert.AreEqual(2, radial.SortedStops.Length);
			Assert.AreEqual(2, angular.SortedStops.Length);
			Assert.AreEqual(2, linear.SortedStops.Length);
			Assert.IsTrue(radial is GradientBrush && angular is GradientBrush && linear is GradientBrush);
		}
	}
}

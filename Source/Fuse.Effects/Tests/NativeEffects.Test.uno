using Uno;
using Uno.Collections;
using Uno.Testing;
using Uno.UX;

using Fuse.Controls;
using Fuse.Controls.Native;
using Fuse.Drawing;
using Fuse.Elements;

using FuseTest;

namespace Fuse.Effects.Test
{
	public class RecordingEffectTarget : INativeEffectTarget
	{
		public int Clears;
		public int Shadows;
		public float4 ShadowColor;
		public float2 ShadowOffset;
		public float ShadowRadius;
		public float BlurSigma;
		public FileSource MaskFile;
		public int MaskMode = -1;
		public float[] ColorMatrix;

		public void ClearEffects() { Clears++; }

		public bool SetColorMatrix(float[] matrix)
		{
			ColorMatrix = matrix;
			return true;
		}

		public bool SetMask(FileSource file, int mode)
		{
			MaskFile = file;
			MaskMode = mode;
			return true;
		}

		public bool SetBlur(float sigma)
		{
			BlurSigma = sigma;
			return true;
		}

		public bool SetShadow(float4 color, float2 offset, float radius)
		{
			Shadows++;
			ShadowColor = color;
			ShadowOffset = offset;
			ShadowRadius = radius;
			return true;
		}
	}

	public class NativeEffectsRenderer : Panel, ITreeRenderer, INativeEffectsTreeRenderer
	{
		public override ITreeRenderer TreeRenderer
		{
			get { return this; }
		}

		public HashSet<Element> EffectsChangedElements = new HashSet<Element>();
		void INativeEffectsTreeRenderer.EffectsChanged(Element e)
		{
			EffectsChangedElements.Add(e);
		}

		void ITreeRenderer.RootingStarted(Element e) { }
		void ITreeRenderer.Rooted(Element e) { }
		void ITreeRenderer.Unrooted(Element e) { }
		void ITreeRenderer.BackgroundChanged(Element e, Brush background) { }
		void ITreeRenderer.TransformChanged(Element e) { }
		void ITreeRenderer.Placed(Element e) { }
		void ITreeRenderer.IsVisibleChanged(Element e, bool isVisible) { }
		void ITreeRenderer.IsEnabledChanged(Element e, bool isEnabled) { }
		void ITreeRenderer.OpacityChanged(Element e, float opacity) { }
		void ITreeRenderer.ClipToBoundsChanged(Element e, bool clipToBounds) { }
		void ITreeRenderer.ZOrderChanged(Element e, Visual[] zorder) { }
		void ITreeRenderer.HitTestModeChanged(Element e, bool enabled) { }
		void ITreeRenderer.RenderBoundsChanged(Element e) { }

		bool ITreeRenderer.Measure(Element e, LayoutParams lp, out float2 size)
		{
			size = float2(0);
			return false;
		}
	}

	public class NativeEffectsTest : TestBase
	{
		[Test]
		public void DropShadowIsApplied()
		{
			var host = new NativeEffectsRenderer();
			var r = new Rectangle();
			var shadow = new DropShadow();
			shadow.Size = 10;
			shadow.Distance = 4;
			shadow.Angle = 90;
			shadow.Color = float4(1, 0, 0, 0.5f);
			r.Children.Add(shadow);
			host.Children.Add(r);

			using (var root = TestRootPanel.CreateWithChild(host))
			{
				Assert.IsTrue(host.EffectsChangedElements.Contains(r));

				var target = new RecordingEffectTarget();
				r.ApplyNativeEffects(target);
				Assert.AreEqual(1, target.Clears);
				Assert.AreEqual(1, target.Shadows);
				Assert.AreEqual(float4(1, 0, 0, 0.5f), target.ShadowColor);
				Assert.AreEqual(0, target.ShadowOffset.X, 1e-4f);
				Assert.AreEqual(4, target.ShadowOffset.Y, 1e-4f);
				Assert.AreEqual(10, target.ShadowRadius);

				host.EffectsChangedElements.Clear();
				shadow.Size = 20;
				Assert.IsTrue(host.EffectsChangedElements.Contains(r));
				r.ApplyNativeEffects(target);
				Assert.AreEqual(20, target.ShadowRadius);
			}
		}

		[Test]
		public void RemovingEffectNotifies()
		{
			var host = new NativeEffectsRenderer();
			var r = new Rectangle();
			var shadow = new DropShadow();
			shadow.Size = 10;
			r.Children.Add(shadow);
			host.Children.Add(r);

			using (var root = TestRootPanel.CreateWithChild(host))
			{
				host.EffectsChangedElements.Clear();
				r.Children.Remove(shadow);
				Assert.IsTrue(host.EffectsChangedElements.Contains(r));

				var target = new RecordingEffectTarget();
				r.ApplyNativeEffects(target);
				Assert.AreEqual(1, target.Clears);
				Assert.AreEqual(0, target.Shadows);
			}
		}

		[Test]
		public void BlurIsApplied()
		{
			var host = new NativeEffectsRenderer();
			var r = new Rectangle();
			var blur = new Blur();
			blur.Radius = 7;
			r.Children.Add(blur);
			host.Children.Add(r);

			using (var root = TestRootPanel.CreateWithChild(host))
			{
				var target = new RecordingEffectTarget();
				r.ApplyNativeEffects(target);
				Assert.AreEqual(7, target.BlurSigma);
			}
		}

		[Test]
		public void MaskIsApplied()
		{
			var p = new global::UX.MaskRGBAWithWhite();
			var host = new NativeEffectsRenderer();
			host.Children.Add(p);

			using (var root = TestRootPanel.CreateWithChild(host))
			{
				Assert.IsTrue(host.EffectsChangedElements.Contains(p));
				var target = new RecordingEffectTarget();
				p.ApplyNativeEffects(target);
				Assert.IsTrue(target.MaskFile != null);
				Assert.AreEqual(2, target.MaskMode);
			}
		}

		[Test]
		public void DesaturateAndDuotoneMatrices()
		{
			var host = new NativeEffectsRenderer();
			var r = new Rectangle();
			var desaturate = new Desaturate();
			desaturate.Amount = 1;
			r.Children.Add(desaturate);
			host.Children.Add(r);

			using (var root = TestRootPanel.CreateWithChild(host))
			{
				var target = new RecordingEffectTarget();
				r.ApplyNativeEffects(target);
				Assert.AreEqual(0.299f, target.ColorMatrix[0], 1e-4f);
				Assert.AreEqual(0.587f, target.ColorMatrix[1], 1e-4f);
				Assert.AreEqual(0.114f, target.ColorMatrix[5 + 2], 1e-4f);
				Assert.AreEqual(1, target.ColorMatrix[15 + 3]);

				desaturate.Amount = 0;
				r.ApplyNativeEffects(target);
				Assert.AreEqual(1, target.ColorMatrix[0], 1e-4f);
				Assert.AreEqual(0, target.ColorMatrix[1], 1e-4f);
			}

			var duotone = new Duotone();
			duotone.Light = float3(0, 1, 0);
			duotone.Shadow = float3(0, 0, 1);
			var m = NativeColorMatrix.Duotone(duotone.Shadow, duotone.Light, 1);
			Assert.AreEqual(0, m[4], 1e-4f);
			Assert.AreEqual(0, m[9], 1e-4f);
			Assert.AreEqual(1, m[14], 1e-4f);
			Assert.AreEqual(0.299f * -1, m[10], 1e-4f);
		}

		[Test]
		public void UnsupportedEffectReports()
		{
			var host = new NativeEffectsRenderer();
			var r = new Rectangle();
			r.Children.Add(new Halftone());
			host.Children.Add(r);

			using (var dg = new RecordDiagnosticGuard())
			using (var root = TestRootPanel.CreateWithChild(host))
			{
				dg.DequeueAll();
				r.ApplyNativeEffects(new RecordingEffectTarget());
				var d = dg.DequeueAll();
				Assert.AreEqual(1, d.Count);
				Assert.AreEqual(DiagnosticType.Unsupported, d[0].Type);
			}
		}
	}
}

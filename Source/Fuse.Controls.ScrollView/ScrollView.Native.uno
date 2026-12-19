using Uno;
using Uno.Collections;
using Fuse.Elements;
using Fuse.Controls.Native;

namespace Fuse.Controls
{
	interface IScrollSnapProvider
	{
		bool TryGetSnapTarget(float2 velocity, float2 proposed, out float2 target);
	}

	public partial class ScrollViewBase
	{
		IScrollView NativeScrollView
		{
			get { return NativeView as IScrollView; }
		}

		float IScrollViewHost.PixelsPerPoint
		{
			get { return Viewport.PixelsPerPoint; }
		}

		void IScrollViewHost.OnScrollPositionChanged(float2 newScrollPosition)
		{
			SetScrollPosition(newScrollPosition, null);
		}

		internal IScrollSnapProvider SnapProvider;

		internal bool IsNativeUserActive
		{
			get
			{
				var nsv = NativeScrollView;
				return nsv != null && nsv.IsUserActive;
			}
		}

		internal bool TryGetSnapTarget(float2 velocity, float2 proposed, out float2 target)
		{
			target = proposed;
			var provider = SnapProvider;
			return provider != null && provider.TryGetSnapTarget(velocity, proposed, out target);
		}

		bool IScrollViewHost.TryGetSnapTarget(float2 velocity, float2 proposed, out float2 target)
		{
			return TryGetSnapTarget(velocity, proposed, out target);
		}

		void IScrollViewHost.OnInteractionChanged(bool isInteracting)
		{
			if (isInteracting)
				BeginInteraction(_interactionId, OnCancelInteraction);
			else
				EndInteraction(_interactionId);
		}

		void OnCancelInteraction()
		{
			EndInteraction(_interactionId);
		}

		float2 IScrollViewHost.ContentSize
		{
			get
			{
				var content = Children.FirstOrDefault() as Element;
				return content != null ? content.ActualSize : float2(0.0f);
			}
		}

		internal sealed override void CompensateForScrollView(ref float4x4 t)
		{
			t.M41 = t.M41 + ScrollPosition.X;
			t.M42 = t.M42 + ScrollPosition.Y;
		}

		protected override void PushPropertiesToNativeView()
		{
			base.PushPropertiesToNativeView();
			UpdateNativeScrollViewParam();
		}

		private void UpdateNativeScrollViewParam()
		{
			var nsv = NativeScrollView;
			if (nsv != null)
			{
				nsv.AllowedScrollDirections = AllowedScrollDirections;
				nsv.UserScroll = UserScroll;
				nsv.SnapMinTransform = SnapMinTransform;
				nsv.SnapMaxTransform = SnapMaxTransform;
			}
		}
	}
}

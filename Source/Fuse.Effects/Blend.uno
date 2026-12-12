using Uno;
using Uno.UX;
using Fuse.Controls.Native;

namespace Fuse.Effects
{
	/** How an @Element is combined with what is behind it. See @Blend. */
	public enum BlendMode
	{
		/** The element covers what is behind it. */
		Normal,
		/** The colors are multiplied, which darkens. White has no effect. */
		Multiply,
		/** The inverse of `Multiply`, which lightens. Black has no effect. */
		Screen,
		/** The colors are added, which lightens and can burn out to white. */
		Add,
	}

	/** Blends an @Element with what is behind it, instead of covering it.

		```xml
		<Panel Background="#f97316">
			<Rectangle Width="120" Height="120" Color="#3b82f6">
				<Blend Mode="Multiply" />
			</Rectangle>
		</Panel>
		```

		The platform blends the whole element, with its children, as one against what is behind it. Blending is only done for native views: inside
		a @GraphicsView the element is drawn normally, with a warning.

		A blended element is rendered through a layer, so it is not free: use it where the look needs it.
	*/
	public sealed class Blend : BasicEffect
	{
		public Blend() : base(EffectType.Underlay)
		{
		}

		BlendMode _mode = BlendMode.Multiply;
		/** The way the element is combined with what is behind it. The default is `Multiply`. */
		public BlendMode Mode
		{
			get { return _mode; }
			set
			{
				if (_mode != value)
				{
					_mode = value;
					OnRenderingChanged();
				}
			}
		}

		public override bool ApplyNative(INativeEffectTarget target)
		{
			return target.SetBlend((int)_mode);
		}

		bool _warned;

		protected override void OnRender(DrawContext dc, Rect elementRect)
		{
			if (_warned)
				return;
			_warned = true;
			Fuse.Diagnostics.UserWarning( "Blend is only applied to native views, not in a GraphicsView", this );
		}
	}
}

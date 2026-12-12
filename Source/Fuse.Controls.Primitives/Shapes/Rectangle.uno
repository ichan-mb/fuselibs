using Uno;
using Uno.UX;

using Fuse.Drawing;

namespace Fuse.Controls
{
	/** Displays a rectangle.

		Setting the rectangle's `Color` property gives it a solid color fill:
		```xml
			<Rectangle Color="Blue" Width="100" Height="100" />
		```
		Rectangles can have an arbitrary number of @Fills and @Strokes. Fills are of
		type @Brush, and can be specified as tags inside the rectangle.

		> Note that by default, a Rectangle has no fills or strokes, making it
		> invisible unless you provide some or specify something.

		## Example
		```xml
		    <Grid Alignment="Center" Rows="100,100,100" Columns="100">
				<Rectangle Margin="10" CornerRadius="4">
					<SolidColor Color="#a542db" />
				</Rectangle>
				<Rectangle Margin="10" CornerRadius="4">
					<LinearGradient>
						<GradientStop Offset="0" Color="#a542db" />
						<GradientStop Offset="1" Color="#3579e6" />
					</LinearGradient>
				</Rectangle>
				<Rectangle Margin="10" CornerRadius="4">
					<Stroke Offset="4" Width="1" Color="#3579e6" />
					<SolidColor Color="#3579e6" />
				</Rectangle>
			</Grid>
		```
	*/
	public partial class Rectangle : Shape
	{
		float4 _cornerRadius;
		/** The size of the rounded corner, in points.

			By default, rectangles have sharp corners.

			@default 0
		*/
		[UXOriginSetter("SetCornerRadius")]
		public float4 CornerRadius
		{
			get { return _cornerRadius; }
			set { SetCornerRadius(value, this); }
		}

		static Selector _cornerSmoothingName = "CornerSmoothing";
		float _cornerSmoothing;
		/**
			Makes the rounded corners continuous, like the corners of iOS icons, instead of plain circular arcs.

			The corner curve starts to bend earlier and eases into the arc, so there is no visible point where the straight
			edge ends and the circle begins. `0` (the default) gives circular corners and `1` the smoothest corners. A value
			of about `0.6` matches iOS. It has no effect on a rectangle without `CornerRadius`.

			```xml
			<Rectangle Width="120" Height="120" Color="#3b82f6" CornerRadius="28" CornerSmoothing="0.6" />
			```

			As with dashed strokes, a rectangle that has a smoothing is drawn through the surface (also inside a @GraphicsView), decided when it is rooted. If it
			has no smoothing then, setting one later has no effect.

			@default 0
		*/
		public float CornerSmoothing
		{
			get { return _cornerSmoothing; }
			set
			{
				if (_cornerSmoothing != value)
				{
					_cornerSmoothing = value;
					OnPropertyChanged(_cornerSmoothingName);
					EnsureSurface();
					InvalidateSurfacePath();
				}
			}
		}

		/**
			Limits the corner radius to half the size provided (usually the ActualSize).
		*/
		internal override float4 NativeCornerRadiusValue { get { return CornerRadius; } }

		float4 GetConstrainedCornerRadius( float2 sz )
		{
			float4 useCornerRadius = CornerRadius;
			var mn = Math.Min(sz.X/2, sz.Y/2);
			for (int i=0; i < 4; ++i)
				useCornerRadius[i] = Math.Clamp(useCornerRadius[i],0,mn);
			return useCornerRadius;
		}

		float4 ConstrainedCornerRadius
		{
			get { return GetConstrainedCornerRadius(ActualSize); }
		}

		public static readonly Selector CornerRadiusPropertyName = "CornerRadius";
		public void SetCornerRadius(float4 value, IPropertyListener origin)
		{
			if (_cornerRadius != value)
			{
				_cornerRadius = value;
				OnPropertyChanged(CornerRadiusPropertyName, origin);
				InvalidateSurfacePath();
			}
		}
	}

}

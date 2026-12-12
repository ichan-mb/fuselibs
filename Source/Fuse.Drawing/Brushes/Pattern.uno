using Uno;
using Uno.UX;

namespace Fuse.Drawing
{
	/** The look of a @Pattern. */
	public enum PatternKind
	{
		/** Parallel lines. */
		Stripes,
		/** Lines in two directions at right angles, which make squares. */
		Grid,
		/** Round dots in rows and columns. */
		Dots,
		/** Squares in two alternating colors. */
		Checkers,
	}

	/**
		A repeating pattern @Brush: stripes, a grid, dots or a checkerboard, without needing an image.

		```xml
		<Rectangle Width="200" Height="40" CornerRadius="8">
			<Pattern Kind="Stripes" Color="#ffffff55" BackgroundColor="#2563eb" CellSize="14" AngleDegrees="45" />
		</Rectangle>
		```

		The pattern repeats every `CellSize` points. For `Stripes` and `Grid`, `Thickness` is the width of a line, for `Dots` the diameter of a dot, and `Checkers`
		has squares of `CellSize` in `Color` and `BackgroundColor`. `AngleDegrees` turns the pattern, around the top-left corner of the shape, and `Shift` moves it.
		`Color` is drawn on top of `BackgroundColor`, which is transparent by default.

		This brush works on strokes as well as fills of shapes, but not on text.
	*/
	public sealed class Pattern: DynamicBrush
	{
		int _tileVersion;

		/** Changes whenever something that is baked into the tile changes. The angle and the shift are not, they are applied when the tile is drawn. */
		public int TileVersion { get { return _tileVersion; } }

		static Selector _kindName = "Kind";
		PatternKind _kind = PatternKind.Stripes;

		/** The look of the pattern. The default is `Stripes`. */
		public PatternKind Kind
		{
			get { return _kind; }
			set { if (_kind != value) { _kind = value; _tileVersion++; OnPropertyChanged(_kindName); } }
		}

		static Selector _colorName = "Color";
		float4 _color = float4(0, 0, 0, 1);

		/** The color of the stripes, lines, dots or the dark squares. The default is black. */
		public float4 Color
		{
			get { return _color; }
			set { if (_color != value) { _color = value; _tileVersion++; OnPropertyChanged(_colorName); } }
		}

		static Selector _backgroundName = "BackgroundColor";
		float4 _background = float4(0);

		/** The color in between. The default is transparent. */
		public float4 BackgroundColor
		{
			get { return _background; }
			set { if (_background != value) { _background = value; _tileVersion++; OnPropertyChanged(_backgroundName); } }
		}

		static Selector _cellSizeName = "CellSize";
		float _cellSize = 12;

		/** The distance after which the pattern repeats, in points. The default is `12`. */
		public float CellSize
		{
			get { return _cellSize; }
			set { if (_cellSize != value) { _cellSize = value; _tileVersion++; OnPropertyChanged(_cellSizeName); } }
		}

		static Selector _thicknessName = "Thickness";
		float _thickness = -1;
		bool _hasThickness;

		/**
			The width of the lines, or the diameter of the dots, in points. By default it is a quarter of `CellSize` for `Stripes` and `Grid`, and a half for `Dots`.
		*/
		public float Thickness
		{
			get { return _hasThickness ? _thickness : (_kind == PatternKind.Dots ? 0.5f : 0.25f) * _cellSize; }
			set { _hasThickness = true; if (_thickness != value) { _thickness = value; _tileVersion++; OnPropertyChanged(_thicknessName); } }
		}

		static Selector _angleName = "AngleDegrees";
		float _angle;

		/** The rotation of the pattern, in degrees. The default is `0`. */
		public float AngleDegrees
		{
			get { return _angle; }
			set { if (_angle != value) { _angle = value; OnPropertyChanged(_angleName); } }
		}

		static Selector _shiftName = "Shift";
		float2 _shift;

		/** Moves the pattern, in points. */
		public float2 Shift
		{
			get { return _shift; }
			set { if (_shift != value) { _shift = value; OnPropertyChanged(_shiftName); } }
		}

		public override bool IsCompletelyTransparent
		{
			get { return base.IsCompletelyTransparent || (_color.W == 0 && _background.W == 0); }
		}

		/** The distance after which the pattern repeats in both directions, in points. */
		public float Period { get { return Math.Max(_cellSize, 0.01f) * (_kind == PatternKind.Checkers ? 2 : 1); } }

		/** How much of the point `u`, `v` is `Color`, with the point given in cells. */
		public float Coverage(float u, float v)
		{
			var cell = Math.Max(_cellSize, 0.01f);
			var fu = u - Math.Floor(u);
			var fv = v - Math.Floor(v);
			var line = Thickness / cell;
			switch (_kind)
			{
				case PatternKind.Stripes:
					return fu < line ? 1.0f : 0.0f;
				case PatternKind.Grid:
					return (fu < line || fv < line) ? 1.0f : 0.0f;
				case PatternKind.Dots:
				{
					var dx = fu - 0.5f;
					var dy = fv - 0.5f;
					var radius = line * 0.5f;
					return dx * dx + dy * dy < radius * radius ? 1.0f : 0.0f;
				}
				default:
					return (((int)Math.Floor(u) + (int)Math.Floor(v)) & 1) == 1 ? 1.0f : 0.0f;
			}
		}

		/** The number of pixels on each side of the tile that `BakePremultipliedBytes` gives. */
		public int TilePixels(float pixelsPerPoint)
		{
			return Math.Clamp((int)Math.Round(Period * pixelsPerPoint), 1, 512);
		}

		/** One period of the pattern as RGBA bytes with premultiplied alpha, `TilePixels` on each side. */
		public byte[] BakePremultipliedBytes(float pixelsPerPoint)
		{
			var size = TilePixels(pixelsPerPoint);
			var bytes = new byte[size * size * 4];
			var cell = Math.Max(_cellSize, 0.01f);
			var cellsPerTile = Period / cell;
			const int samples = 4;
			for (int y = 0; y < size; ++y)
			{
				for (int x = 0; x < size; ++x)
				{
					var t = 0.0f;
					for (int sy = 0; sy < samples; ++sy)
					for (int sx = 0; sx < samples; ++sx)
					{
						var u = (x + (sx + 0.5f) / samples) / size * cellsPerTile;
						var v = (y + (sy + 0.5f) / samples) / size * cellsPerTile;
						t += Coverage(u, v);
					}
					t /= samples * samples;
					var c = _background * (1 - t) + _color * t;
					var o = (y * size + x) * 4;
					bytes[o + 0] = (byte)(c.X * c.W * 255 + 0.5f);
					bytes[o + 1] = (byte)(c.Y * c.W * 255 + 0.5f);
					bytes[o + 2] = (byte)(c.Z * c.W * 255 + 0.5f);
					bytes[o + 3] = (byte)(c.W * 255 + 0.5f);
				}
			}
			return bytes;
		}

		/** The same as `BakePremultipliedBytes`, as packed ARGB with straight alpha, which is what `android.graphics.Bitmap` wants. */
		public int[] BakeArgb(float pixelsPerPoint)
		{
			var size = TilePixels(pixelsPerPoint);
			var cell = Math.Max(_cellSize, 0.01f);
			var cellsPerTile = Period / cell;
			var result = new int[size * size];
			const int samples = 4;
			for (int y = 0; y < size; ++y)
			{
				for (int x = 0; x < size; ++x)
				{
					var t = 0.0f;
					for (int sy = 0; sy < samples; ++sy)
					for (int sx = 0; sx < samples; ++sx)
					{
						var u = (x + (sx + 0.5f) / samples) / size * cellsPerTile;
						var v = (y + (sy + 0.5f) / samples) / size * cellsPerTile;
						t += Coverage(u, v);
					}
					t /= samples * samples;
					var premultiplied = _background * float4(_background.W, _background.W, _background.W, 1) * (1 - t)
						+ _color * float4(_color.W, _color.W, _color.W, 1) * t;
					var a = premultiplied.W;
					var straight = a > 0 ? float4(premultiplied.XYZ / a, a) : float4(0);
					result[y * size + x] = (int)Uno.Color.ToArgb(straight);
				}
			}
			return result;
		}

		float _radians: AngleDegrees * Math.PIf / 180;
		float2 patternPixel: req(TexCoord as float2) pixel TexCoord * CanvasSize - Shift;
		float2 patternPosition: float2(
			patternPixel.X * Math.Cos(_radians) + patternPixel.Y * Math.Sin(_radians),
			-patternPixel.X * Math.Sin(_radians) + patternPixel.Y * Math.Cos(_radians)) / Math.Max(CellSize, 0.01f);
		float2 patternCell: patternPosition;
		float2 patternFract: patternCell - Math.Floor(patternCell);
		float patternEdge: 0.5f / Math.Max(CellSize, 0.01f);
		float patternLine: Thickness / Math.Max(CellSize, 0.01f);
		float patternStripe: 1.0f - Math.SmoothStep(patternLine - patternEdge, patternLine + patternEdge, patternFract.X);
		float patternStripeY: 1.0f - Math.SmoothStep(patternLine - patternEdge, patternLine + patternEdge, patternFract.Y);
		float patternDot: 1.0f - Math.SmoothStep(patternLine * 0.5f - patternEdge, patternLine * 0.5f + patternEdge, Vector.Length(patternFract - float2(0.5f)));
		float patternChecker: Math.Fract(Math.Floor(patternCell.X) * 0.5f + Math.Floor(patternCell.Y) * 0.5f) > 0.25f ? 1.0f : 0.0f;
		float patternAmount: Kind == PatternKind.Stripes ? patternStripe
			: (Kind == PatternKind.Grid ? Math.Max(patternStripe, patternStripeY)
			: (Kind == PatternKind.Dots ? patternDot : patternChecker));
		float4 patternMix: BackgroundColor * (1.0f - patternAmount) + Color * patternAmount;

		FinalColor: float4(patternMix.XYZ * patternMix.W, patternMix.W);
	}
}

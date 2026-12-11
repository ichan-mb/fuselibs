using Uno;
using Uno.Collections;
using Uno.Graphics;
using Uno.UX;

namespace Fuse.Drawing
{
	/** A color of a @MeshGradient. */
	public sealed class MeshPoint: PropertyObject
	{
		static Selector _colorName = "Color";
		float4 _color = float4(1);

		/**
			The color at this point of the mesh.

			For more information on what notations Color supports, check out [this subpage](articles:ux-markup/literals#colors).
		*/
		public float4 Color
		{
			get { return _color; }
			set
			{
				if (_color != value)
				{
					_color = value;
					OnPropertyChanged(_colorName);
				}
			}
		}

		public MeshPoint() {}

		public MeshPoint(float4 color)
		{
			_color = color;
		}
	}

	/**
		A mesh gradient @Brush.

		A mesh gradient blends the colors of a grid of points smoothly in all directions, which gives soft, organic color fields that a
		@LinearGradient or @RadialGradient cannot. The points are given row by row, from the top-left corner; `Columns` says how many
		there are in a row. The grid is stretched over the shape, so the first and last points are at the corners.

		```xml
		<Rectangle Width="240" Height="160" CornerRadius="16">
			<MeshGradient Columns="3">
				<MeshPoint Color="#f43f5e" /> <MeshPoint Color="#fb923c" /> <MeshPoint Color="#facc15" />
				<MeshPoint Color="#a855f7" /> <MeshPoint Color="#ec4899" /> <MeshPoint Color="#f97316" />
				<MeshPoint Color="#3b82f6" /> <MeshPoint Color="#06b6d4" /> <MeshPoint Color="#22c55e" />
			</MeshGradient>
		</Rectangle>
		```

		A mesh needs at least two rows and two columns, and a complete last row. Between the points the colors follow a smooth curve
		(Catmull-Rom), so the gradient passes through the colors of the points. The mesh is rendered into a small image that is stretched
		to the size of the shape, so it is cheap however large the shape is.

		This brush works on strokes as well as fills.
	*/
	public sealed class MeshGradient: DynamicBrush, IPropertyListener
	{
		const int BakeSize = 64;

		static Selector _pointsName = "Points";
		static Selector _columnsName = "Columns";
		static Selector _pointColorName = "Color";

		RootableList<MeshPoint> _points = new RootableList<MeshPoint>();

		/** The points of the mesh, row by row. See `Columns`. */
		[UXContent]
		public IList<MeshPoint> Points { get { return _points; } }

		int _columns = 3;

		/** The number of points in each row. The default is `3`. */
		public int Columns
		{
			get { return _columns; }
			set
			{
				if (_columns != value)
				{
					_columns = value;
					_invalid = true;
					OnPropertyChanged(_columnsName);
				}
			}
		}

		public int Rows
		{
			get { return _columns > 0 ? _points.Count / _columns : 0; }
		}

		public bool IsValid
		{
			get { return _columns >= 2 && _points.Count >= _columns * 2 && _points.Count % _columns == 0; }
		}

		void IPropertyListener.OnPropertyChanged(PropertyObject sender, Selector property)
		{
			if (property == _pointColorName)
			{
				_invalid = true;
				OnPropertyChanged(_pointsName);
			}
		}

		void OnAdded(MeshPoint p)
		{
			p.AddPropertyListener(this);
			_invalid = true;
			if (IsPinned)
				OnPropertyChanged(_pointsName);
		}

		void OnRemoved(MeshPoint p)
		{
			p.RemovePropertyListener(this);
			_invalid = true;
			if (IsPinned)
				OnPropertyChanged(_pointsName);
		}

		public MeshGradient() {}

		public MeshGradient(int columns, params MeshPoint[] points)
		{
			_columns = columns;
			foreach (var p in points) _points.Add(p);
		}

		float4 Point(int column, int row)
		{
			column = Math.Clamp(column, 0, _columns - 1);
			row = Math.Clamp(row, 0, Rows - 1);
			return _points[row * _columns + column].Color;
		}

		static float4 CatmullRom(float4 p0, float4 p1, float4 p2, float4 p3, float t)
		{
			var t2 = t * t;
			var t3 = t2 * t;
			return 0.5f * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (3 * p1 - p0 - 3 * p2 + p3) * t3);
		}

		/**
			The mesh as a square image of straight (not premultiplied) colors, `BakeSize` pixels on each side, row by row from the top.
		*/
		public float4[] BakeColors()
		{
			var result = new float4[BakeSize * BakeSize];
			if (_points.Count == 0)
				return result;

			if (!IsValid)
			{
				var first = _points[0].Color;
				for (int i = 0; i < result.Length; ++i)
					result[i] = first;
				return result;
			}

			var rows = Rows;
			for (int y = 0; y < BakeSize; ++y)
			{
				var v = (y + 0.5f) / BakeSize * (rows - 1);
				var row = (int)Math.Floor(v);
				var fy = v - row;
				for (int x = 0; x < BakeSize; ++x)
				{
					var u = (x + 0.5f) / BakeSize * (_columns - 1);
					var column = (int)Math.Floor(u);
					var fx = u - column;

					var c = float4(0);
					var r0 = CatmullRowAt(column, row - 1, fx);
					var r1 = CatmullRowAt(column, row, fx);
					var r2 = CatmullRowAt(column, row + 1, fx);
					var r3 = CatmullRowAt(column, row + 2, fx);
					c = CatmullRom(r0, r1, r2, r3, fy);
					result[y * BakeSize + x] = Math.Clamp(c, float4(0), float4(1));
				}
			}
			return result;
		}

		float4 CatmullRowAt(int column, int row, float fx)
		{
			return CatmullRom(Point(column - 1, row), Point(column, row), Point(column + 1, row), Point(column + 2, row), fx);
		}

		/** The mesh as RGBA bytes with premultiplied alpha, `BakeSize` pixels on each side. */
		public byte[] BakePremultipliedBytes()
		{
			var colors = BakeColors();
			var bytes = new byte[colors.Length * 4];
			for (int i = 0; i < colors.Length; ++i)
			{
				var c = colors[i];
				bytes[i * 4 + 0] = (byte)(c.X * c.W * 255 + 0.5f);
				bytes[i * 4 + 1] = (byte)(c.Y * c.W * 255 + 0.5f);
				bytes[i * 4 + 2] = (byte)(c.Z * c.W * 255 + 0.5f);
				bytes[i * 4 + 3] = (byte)(c.W * 255 + 0.5f);
			}
			return bytes;
		}

		/** The mesh as packed ARGB with straight alpha, as `android.graphics.Bitmap` wants it. */
		public int[] BakeArgb()
		{
			var colors = BakeColors();
			var argb = new int[colors.Length];
			for (int i = 0; i < colors.Length; ++i)
				argb[i] = (int)Uno.Color.ToArgb(colors[i]);
			return argb;
		}

		public static int BakedSize { get { return BakeSize; } }

		protected override void OnPinned()
		{
			base.OnPinned();
			_points.RootSubscribe(OnAdded, OnRemoved);
		}

		//public for `draw`
		public texture2D _meshTexture;
		bool _invalid = true;

		protected override void OnPrepare(DrawContext dc, float2 canvasSize)
		{
			if (_meshTexture == null)
			{
				_meshTexture = new texture2D(int2(BakeSize), Format.RGBA8888, false);
				_invalid = true;
			}

			if (_invalid)
			{
				if (_points.Count > 0 && !IsValid)
					Fuse.Diagnostics.UserError( "A MeshGradient needs at least two columns and two full rows of points", this );
				_meshTexture.Update(BakePremultipliedBytes());
				_invalid = false;
			}
		}

		protected override void OnUnpinned()
		{
			_points.RootUnsubscribe();
			if (_meshTexture != null)
			{
				_meshTexture.Dispose();
				_meshTexture = null;
				_invalid = true;
			}
			base.OnUnpinned();
		}

		float2 meshTexCoord: req(TexCoord as float2) TexCoord;

		FinalColor: sample(_meshTexture, meshTexCoord, Uno.Graphics.SamplerState.LinearClamp);
	}
}

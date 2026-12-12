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

		static Selector _xName = "X";
		float _x;
		/**
			Moves the point horizontally, as a fraction of the width of the shape. The default is `0`, the point stays at its place in the grid.
		*/
		public float X
		{
			get { return _x; }
			set
			{
				if (_x != value)
				{
					_x = value;
					OnPropertyChanged(_xName);
				}
			}
		}

		static Selector _yName = "Y";
		float _y;
		/**
			Moves the point vertically, as a fraction of the height of the shape. The default is `0`, the point stays at its place in the grid.
		*/
		public float Y
		{
			get { return _y; }
			set
			{
				if (_y != value)
				{
					_y = value;
					OnPropertyChanged(_yName);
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

		A point can be moved with `X` and `Y`, as a fraction of the size of the shape, and its `Color`, `X` and `Y` can be animated or bound. The colors
		follow the moved points, which warps the gradient.

		This brush works on strokes as well as fills.
	*/
	public sealed class MeshGradient: DynamicBrush, IPropertyListener
	{
		const int BakeSize = 64;

		static Selector _pointsName = "Points";
		static Selector _columnsName = "Columns";
		static Selector _pointColorName = "Color";
		static Selector _pointXName = "X";
		static Selector _pointYName = "Y";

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
			if (property == _pointColorName || property == _pointXName || property == _pointYName)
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
			var result = BakeUnwarped();
			if (IsValid && HasMovedPoints)
				PaintWarped(result);
			return result;
		}

		bool HasMovedPoints
		{
			get
			{
				for (int i = 0; i < _points.Count; ++i)
					if (_points[i].X != 0 || _points[i].Y != 0)
						return true;
				return false;
			}
		}

		float2 Offset(int column, int row)
		{
			column = Math.Clamp(column, 0, _columns - 1);
			row = Math.Clamp(row, 0, Rows - 1);
			var p = _points[row * _columns + column];
			return float2(p.X, p.Y);
		}

		float2 CatmullRowOffsetAt(int column, int row, float fx)
		{
			var a = Offset(column - 1, row);
			var b = Offset(column, row);
			var c = Offset(column + 1, row);
			var d = Offset(column + 2, row);
			var r = CatmullRom(float4(a, 0, 0), float4(b, 0, 0), float4(c, 0, 0), float4(d, 0, 0), fx);
			return float2(r.X, r.Y);
		}

		const int WarpSteps = 8;

		void PaintWarped(float4[] image)
		{
			var rows = Rows;
			int nx = (_columns - 1) * WarpSteps + 1;
			int ny = (rows - 1) * WarpSteps + 1;
			var pos = new float2[nx * ny];
			var col = new float4[nx * ny];
			for (int j = 0; j < ny; ++j)
			{
				var v = (float)j / WarpSteps;
				var row = Math.Min((int)Math.Floor(v), rows - 2);
				var fy = v - row;
				for (int i = 0; i < nx; ++i)
				{
					var u = (float)i / WarpSteps;
					var column = Math.Min((int)Math.Floor(u), _columns - 2);
					var fx = u - column;

					var o0 = CatmullRowOffsetAt(column, row - 1, fx);
					var o1 = CatmullRowOffsetAt(column, row, fx);
					var o2 = CatmullRowOffsetAt(column, row + 1, fx);
					var o3 = CatmullRowOffsetAt(column, row + 2, fx);
					var o = CatmullRom(float4(o0, 0, 0), float4(o1, 0, 0), float4(o2, 0, 0), float4(o3, 0, 0), fy);
					pos[j * nx + i] = float2(u / (_columns - 1) + o.X, v / (rows - 1) + o.Y);

					var c0 = CatmullRowAt(column, row - 1, fx);
					var c1 = CatmullRowAt(column, row, fx);
					var c2 = CatmullRowAt(column, row + 1, fx);
					var c3 = CatmullRowAt(column, row + 2, fx);
					col[j * nx + i] = Math.Clamp(CatmullRom(c0, c1, c2, c3, fy), float4(0), float4(1));
				}
			}

			for (int j = 0; j < ny - 1; ++j)
			for (int i = 0; i < nx - 1; ++i)
			{
				var a = j * nx + i;
				var b = a + 1;
				var c = a + nx;
				var d = c + 1;
				FillTriangle(image, pos[a], pos[b], pos[c], col[a], col[b], col[c]);
				FillTriangle(image, pos[b], pos[d], pos[c], col[b], col[d], col[c]);
			}
		}

		static void FillTriangle(float4[] image, float2 p0, float2 p1, float2 p2, float4 c0, float4 c1, float4 c2)
		{
			var a = p0 * BakeSize;
			var b = p1 * BakeSize;
			var c = p2 * BakeSize;
			var area = (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X);
			if (Math.Abs(area) < 1e-6f)
				return;

			int minX = Math.Max(0, (int)Math.Floor(Math.Min(a.X, Math.Min(b.X, c.X)) - 0.5f));
			int maxX = Math.Min(BakeSize - 1, (int)Math.Ceil(Math.Max(a.X, Math.Max(b.X, c.X)) - 0.5f));
			int minY = Math.Max(0, (int)Math.Floor(Math.Min(a.Y, Math.Min(b.Y, c.Y)) - 0.5f));
			int maxY = Math.Min(BakeSize - 1, (int)Math.Ceil(Math.Max(a.Y, Math.Max(b.Y, c.Y)) - 0.5f));
			const float eps = -0.001f;
			for (int y = minY; y <= maxY; ++y)
			for (int x = minX; x <= maxX; ++x)
			{
				var px = x + 0.5f;
				var py = y + 0.5f;
				var w0 = ((b.X - px) * (c.Y - py) - (b.Y - py) * (c.X - px)) / area;
				var w1 = ((c.X - px) * (a.Y - py) - (c.Y - py) * (a.X - px)) / area;
				var w2 = 1 - w0 - w1;
				if (w0 >= eps && w1 >= eps && w2 >= eps)
					image[y * BakeSize + x] = w0 * c0 + w1 * c1 + w2 * c2;
			}
		}

		float4[] BakeUnwarped()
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

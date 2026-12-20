using Uno;
using Uno.Collections;
using Uno.UX;

using Fuse.Elements;
using Fuse.Controls;

namespace Fuse.Controls
{
	/**
		Where an element is locked relative to the viewport of a `ScrollView` when it snaps.
	*/
	public enum SnapAlign
	{
		Start,
		Center,
		End,
		/** The element is not a snap target. */
		None
	}

	/**
		How strictly the viewport is locked to a snap point once scrolling stops.
	*/
	public enum SnapType
	{
		/** The viewport always rests on a snap point. */
		Mandatory,
		/** The viewport rests on a snap point only when it stopped close to one. */
		Proximity
	}

	/**
		Whether a fling may pass over a snap target.
	*/
	public enum SnapStop
	{
		/** The viewport may scroll past this element in a single gesture. */
		Normal,
		/** A single gesture cannot scroll past this element, it has to stop on it. */
		Always
	}

	/**
		Adds scroll snapping to a `ScrollView`: when scrolling ends the viewport comes to rest on a snap point. This
		follows CSS scroll snap.

		```xml
			<ScrollView>
				<StackPanel>
					<Each Count="100">
						<Panel Height="120" Color="#AAA" />
					</Each>
				</StackPanel>
				<ScrollViewSnap SnapAlignment="Center" />
			</ScrollView>
		```

		## Snap targets

		Snap points come from the layout, so targets can have different sizes and any element inside the content can be
		a target. By default every direct child of the content is a target and aligns as set by @SnapAlignment.
		Set `ScrollViewSnap.Align` on an element to choose per element. `None` takes the element out of the targets.

		```xml
			<ScrollView>
				<StackPanel>
					<Panel Height="300" ScrollViewSnap.Align="Start" />
					<Panel Height="80" ScrollViewSnap.Align="None" />
					<Panel Height="200" ScrollViewSnap.Align="Center" ScrollViewSnap.Stop="Always" />
				</StackPanel>
				<ScrollViewSnap SnapType="Proximity" SnapPadding="20,0,20,0" />
			</ScrollView>
		```

		The viewport is clamped to the scroll range, so the first and last target do not need padding in the content.
		Horizontal and vertical scrolling both work, `AllowedScrollDirections="Both"` snaps each axis on its own.

		## CSS equivalents

		| CSS                              | Fuse                                          |
		| -------------------------------- | --------------------------------------------- |
		| `scroll-snap-type: y mandatory`  | `SnapType="Mandatory"` (the default)          |
		| `scroll-snap-type: y proximity`  | `SnapType="Proximity"`, `ProximityDistance`   |
		| `scroll-snap-align`              | `ScrollViewSnap.Align` and `SnapAlignment`    |
		| `scroll-snap-stop: always`       | `ScrollViewSnap.Stop="Always"`                |
		| `scroll-padding`                 | `SnapPadding` (left, top, right, bottom)      |
		| `scroll-margin`                  | `ScrollViewSnap.Margin` (left, top, right, bottom) |
		| `:snapped`                       | @WhileScrollSnapping                          |
		| `scrollsnapchange`               | `SnapHandler`                                 |

		## How the snap point is chosen

		When the finger is lifted, the point the fling would come to rest at is worked out from the release velocity
		and the closest snap point to it is used. The fling then decelerates straight to that point, so there is no stop
		followed by a second movement. With `Stop="Always"` a single gesture cannot pass an element and with
		`SnapType="Proximity"` a fling that would end further than `ProximityDistance` from every snap point is left
		alone.

		A release without a fling, the mouse wheel and programmatic scrolls snap once the position has been still for
		a few frames.

		## Platforms

		On iOS the target is set in `scrollViewWillEndDragging`, on Android the native fling is replaced by an animation
		that starts at the release velocity and ends on the snap point, and everywhere else the scroller continues its
		own motion to the snap point.

		## Changes from the first version

		`LayoutMode="PreserveVisual"`, a `StackPanel` content and equal-size children are no longer required, and the
		content is no longer padded to be able to center the first and last child. Add padding to the content if the first
		and last child have to be centered. The viewport snaps to the closest point instead of using the scroll direction.

		@experimental
	*/
	public partial class ScrollViewSnap : Behavior, IPropertyListener, IScrollSnapProvider
	{
		static readonly PropertyHandle _alignProperty = Fuse.Properties.CreateHandle();
		static readonly PropertyHandle _stopProperty = Fuse.Properties.CreateHandle();
		static readonly PropertyHandle _marginProperty = Fuse.Properties.CreateHandle();

		[UXAttachedPropertySetter("ScrollViewSnap.Align")]
		/** Whether and where this element snaps. Overrides @SnapAlignment for this element. */
		public static void SetAlign(Element elm, SnapAlign align)
		{
			elm.Properties.Set(_alignProperty, align);
		}

		[UXAttachedPropertyGetter("ScrollViewSnap.Align")]
		public static SnapAlign GetAlign(Element elm)
		{
			object val;
			if (elm.Properties.TryGet(_alignProperty, out val))
				return (SnapAlign)val;
			return SnapAlign.None;
		}

		[UXAttachedPropertyResetter("ScrollViewSnap.Align")]
		public static void ResetAlign(Element elm)
		{
			elm.Properties.Clear(_alignProperty);
		}

		static bool TryGetAlign(Element elm, out SnapAlign align)
		{
			object val;
			if (elm.Properties.TryGet(_alignProperty, out val))
			{
				align = (SnapAlign)val;
				return true;
			}
			align = SnapAlign.None;
			return false;
		}

		[UXAttachedPropertySetter("ScrollViewSnap.Stop")]
		/** Whether a single gesture may scroll past this element. */
		public static void SetStop(Element elm, SnapStop stop)
		{
			elm.Properties.Set(_stopProperty, stop);
		}

		[UXAttachedPropertyGetter("ScrollViewSnap.Stop")]
		public static SnapStop GetStop(Element elm)
		{
			object val;
			if (elm.Properties.TryGet(_stopProperty, out val))
				return (SnapStop)val;
			return SnapStop.Normal;
		}

		[UXAttachedPropertyResetter("ScrollViewSnap.Stop")]
		public static void ResetStop(Element elm)
		{
			elm.Properties.Clear(_stopProperty);
		}

		[UXAttachedPropertySetter("ScrollViewSnap.Margin")]
		/** Extra space (left, top, right, bottom) around the element that is kept inside the viewport when it snaps. */
		public static void SetMargin(Element elm, float4 margin)
		{
			elm.Properties.Set(_marginProperty, margin);
		}

		[UXAttachedPropertyGetter("ScrollViewSnap.Margin")]
		public static float4 GetMargin(Element elm)
		{
			object val;
			if (elm.Properties.TryGet(_marginProperty, out val))
				return (float4)val;
			return float4(0);
		}

		[UXAttachedPropertyResetter("ScrollViewSnap.Margin")]
		public static void ResetMargin(Element elm)
		{
			elm.Properties.Clear(_marginProperty);
		}

		SnapAlign _snapAlign = SnapAlign.Center;
		static Selector _snapAlignmentName = "SnapAlignment";
		/**
			Where direct children of the content snap when they do not set `ScrollViewSnap.Align` themselves.
			@Default Center
		*/
		public SnapAlign SnapAlignment
		{
			get { return _snapAlign; }
			set
			{
				SetSnapAlignment(value, this);
			}
		}

		public void SetSnapAlignment(SnapAlign snapAlign, IPropertyListener origin)
		{
			if (snapAlign != _snapAlign)
			{
				_snapAlign = snapAlign;
				OnPropertyChanged(_snapAlignmentName, origin);
				RequestSettle();
			}
		}

		SnapType _snapType = SnapType.Mandatory;
		/**
			Whether the viewport always snaps or only when it stopped close to a snap point.
			@Default Mandatory
		*/
		public SnapType SnapType
		{
			get { return _snapType; }
			set
			{
				if (_snapType != value)
				{
					_snapType = value;
					RequestSettle();
				}
			}
		}

		float _proximityDistance = 0;
		/**
			With `SnapType="Proximity"`, how far in points the viewport may rest from a snap point and still snap.
			The default, 0, is 30% of the viewport size.
		*/
		public float ProximityDistance
		{
			get { return _proximityDistance; }
			set
			{
				_proximityDistance = value;
				RequestSettle();
			}
		}

		float4 _snapPadding = float4(0);
		/**
			Inset of the area of the viewport that elements align to, in the order left, top, right, bottom.
			This is like `scroll-padding` in CSS.
		*/
		public float4 SnapPadding
		{
			get { return _snapPadding; }
			set
			{
				_snapPadding = value;
				RequestSettle();
			}
		}

		/**
			Raised when the viewport has come to rest on a new snap target.
		*/
		public event VisualEventHandler SnapHandler;

		ScrollViewBase _scrollable;
		Element _content;

		protected override void OnRooted()
		{
			base.OnRooted();
			_scrollable = Parent.FindByType<ScrollViewBase>();
			if (_scrollable == null)
			{
				Fuse.Diagnostics.UserError( "Could not find a ScrollView control.", this );
				return;
			}

			_content = _scrollable.Content;
			if (_content == null)
			{
				Fuse.Diagnostics.UserError( "The ScrollView has no content to snap.", this );
				_scrollable = null;
				return;
			}

			_scrollable.AddPropertyListener(this);
			_scrollable.IsInteractingChanged += OnInteractingChanged;
			_scrollable.SnapProvider = this;
			_anchor = _scrollable.ScrollPosition;
			RequestSettle();
		}

		protected override void OnUnrooted()
		{
			if (_scrollable != null)
			{
				_scrollable.RemovePropertyListener(this);
				_scrollable.IsInteractingChanged -= OnInteractingChanged;
				if (_scrollable.SnapProvider == this)
					_scrollable.SnapProvider = null;
				StopWatching();
				_scrollable = null;
				_content = null;
				_snapped = null;
				ClearTargets();
				_candidates.Clear();
				_spare.Clear();
			}
			base.OnUnrooted();
		}

		static Selector SizingChanged = "SizingChanged";
		static Selector ScrollPositionName = "ScrollPosition";

		void IPropertyListener.OnPropertyChanged(PropertyObject obj, Selector prop)
		{
			if (obj != _scrollable)
				return;

			if (prop == ScrollPositionName || prop == SizingChanged)
			{
				_targetsFrame = -1;
				RequestSettle();
			}
		}

		void OnInteractingChanged(object s, object a)
		{
			RequestSettle();
		}

		class SnapTarget
		{
			public Element Element;
			public float2 Position;
			public float2 Size;
			public bool Stop;
		}

		List<SnapTarget> _targets = new List<SnapTarget>();
		List<float2> _gaps = new List<float2>();
		List<int> _gapAxes = new List<int>();
		List<float> _gapRows = new List<float>();
		List<SnapTarget> _estimated = new List<SnapTarget>();
		List<SnapTarget> _spare = new List<SnapTarget>();
		List<SnapTarget> _candidates = new List<SnapTarget>();

		SnapTarget NewTarget()
		{
			if (_spare.Count == 0)
				return new SnapTarget();
			var t = _spare[_spare.Count - 1];
			_spare.RemoveAt(_spare.Count - 1);
			return t;
		}

		void ReleaseTargets(List<SnapTarget> list)
		{
			for (int i = 0; i < list.Count; ++i)
			{
				list[i].Element = null;
				_spare.Add(list[i]);
			}
			list.Clear();
		}

		void ClearTargets()
		{
			ReleaseTargets(_targets);
			ReleaseTargets(_estimated);
			_gaps.Clear();
			_gapAxes.Clear();
			_gapRows.Clear();
		}
		int _targetsFrame = -1;
		float2 _targetsPosition;

		bool UsesAxis(int axis)
		{
			var d = _scrollable.AllowedScrollDirections;
			if (d == ScrollDirections.Both)
				return true;
			return axis == 0 ? d == ScrollDirections.Horizontal : d == ScrollDirections.Vertical;
		}

		static float Get(float2 v, int axis)
		{
			return axis == 0 ? v.X : v.Y;
		}

		static float Get(float4 v, int axis, bool far)
		{
			return axis == 0 ? (far ? v.Z : v.X) : (far ? v.W : v.Y);
		}

		float2 OffsetInContent(Element e)
		{
			var p = float2(0);
			Visual v = e;
			while (v != null && v != _content)
			{
				var el = v as Element;
				if (el != null)
					p += el.ActualPosition;
				v = v.Parent;
			}
			return p;
		}

		float SnapPositionOf(Element e, SnapAlign align, int axis)
		{
			var size = Get(e.ActualSize, axis);
			var margin = GetMargin(e);
			var start = Get(OffsetInContent(e), axis) - Get(margin, axis, false);
			var end = Get(OffsetInContent(e), axis) + size + Get(margin, axis, true);
			var viewport = Get(_scrollable.ActualSize, axis);
			var portStart = Get(_snapPadding, axis, false);
			var portEnd = viewport - Get(_snapPadding, axis, true);
			float result;
			switch (align)
			{
				case SnapAlign.Start:
					result = start - portStart;
					break;
				case SnapAlign.End:
					result = end - portEnd;
					break;
				default:
					result = (start + end) * 0.5f - (portStart + portEnd) * 0.5f;
					break;
			}
			var min = Get(_scrollable.MinScroll, axis);
			var max = Get(_scrollable.MaxScroll, axis);
			return Math.Clamp(result, min, Math.Max(min, max));
		}

		void CollectTargets(Visual parent, bool direct)
		{
			for (var n = parent.FirstChild<Visual>(); n != null; n = n.NextSibling<Visual>())
			{
				var e = n as Element;
				if (e == null)
					continue;

				var spacer = e as RecycleSpacer;
				if (spacer != null)
				{
					var axis = spacer.Horizontal ? 0 : 1;
					var start = Get(OffsetInContent(e), axis);
					_gaps.Add(float2(start, start + Get(e.ActualSize, axis)));
					_gapAxes.Add(axis);
					_gapRows.Add(spacer.RowLength);
					continue;
				}

				SnapAlign align;
				if (!TryGetAlign(e, out align))
					align = direct ? _snapAlign : SnapAlign.None;

				if (align != SnapAlign.None)
				{
					var t = NewTarget();
					t.Element = e;
					t.Size = e.ActualSize;
					t.Stop = GetStop(e) == SnapStop.Always;
					var pos = float2(0);
					if (UsesAxis(0))
						pos.X = SnapPositionOf(e, align, 0);
					if (UsesAxis(1))
						pos.Y = SnapPositionOf(e, align, 1);
					t.Position = pos;
					_targets.Add(t);
				}

				CollectTargets(e, false);
			}
		}

		void RefreshTargets()
		{
			var pos = _scrollable.ScrollPosition;
			if (_targetsFrame != UpdateManager.FrameIndex || _targetsPosition != pos)
			{
				ClearTargets();
				CollectTargets(_content, true);
				_targetsFrame = UpdateManager.FrameIndex;
				_targetsPosition = pos;
			}
		}

		List<SnapTarget> Targets
		{
			get
			{
				RefreshTargets();
				return _targets;
			}
		}

		float Distance(SnapTarget t, float2 pos)
		{
			var d = float2(0);
			if (UsesAxis(0))
				d.X = t.Position.X - pos.X;
			if (UsesAxis(1))
				d.Y = t.Position.Y - pos.Y;
			return Vector.Length(d);
		}

		internal bool IsNearestTarget(Element e, float within)
		{
			if (_scrollable == null)
				return false;

			var pos = _scrollable.ScrollPosition;
			SnapTarget nearest = null;
			var best = float.MaxValue;
			var ts = Targets;
			for (int i = 0; i < ts.Count; ++i)
			{
				var d = Distance(ts[i], pos);
				if (d < best)
				{
					best = d;
					nearest = ts[i];
				}
			}
			if (nearest == null || nearest.Element != e)
				return false;

			var size = Math.Max(UsesAxis(0) ? nearest.Size.X : 0, UsesAxis(1) ? nearest.Size.Y : 0);
			return best <= size * within + 0.001f;
		}

		bool PickAxis(int axis, float current, float anchor, out float result)
		{
			result = current;
			var ts = Candidates;
			var bestD = float.MaxValue;
			var found = false;
			for (int i = 0; i < ts.Count; ++i)
			{
				var v = Get(ts[i].Position, axis);
				var d = Math.Abs(v - current);
				if (d < bestD)
				{
					bestD = d;
					result = v;
					found = true;
				}
			}
			if (!found)
				return false;

			if (_snapType == SnapType.Proximity)
			{
				var range = _proximityDistance > 0 ? _proximityDistance : 0.3f * Get(_scrollable.ActualSize, axis);
				if (bestD > range)
					return false;
			}

			var target = result;
			for (int i = 0; i < ts.Count; ++i)
			{
				if (!ts[i].Stop)
					continue;
				var v = Get(ts[i].Position, axis);
				if (target > anchor + 0.5f && v > anchor + 0.5f && v < target - 0.5f && (result == target || v < result))
					result = v;
				else if (target < anchor - 0.5f && v < anchor - 0.5f && v > target + 0.5f && (result == target || v > result))
					result = v;
			}
			return true;
		}

		bool EstimateTargets(int axis, float position)
		{
			RefreshTargets();
			ReleaseTargets(_estimated);
			var port = Get(_scrollable.ActualSize, axis);
			var portStart = Get(_snapPadding, axis, false);
			var portEnd = port - Get(_snapPadding, axis, true);
			var min = Get(_scrollable.MinScroll, axis);
			var max = Math.Max(min, Get(_scrollable.MaxScroll, axis));
			var unknown = false;
			for (int i = 0; i < _gaps.Count; ++i)
			{
				if (_gapAxes[i] != axis)
					continue;
				var g = _gaps[i];
				var length = g.Y - g.X;
				if (length <= 0.5f)
					continue;
				var row = _gapRows[i];
				if (row <= 0.5f || _snapAlign == SnapAlign.None)
				{
					if (g.X < position + port && g.Y > position)
						unknown = true;
					continue;
				}

				var count = (int)Math.Floor(length / row + 0.5f);
				float offset;
				switch (_snapAlign)
				{
					case SnapAlign.Start:
						offset = -portStart;
						break;
					case SnapAlign.End:
						offset = row - portEnd;
						break;
					default:
						offset = row * 0.5f - (portStart + portEnd) * 0.5f;
						break;
				}
				var near = (int)Math.Floor((position - g.X - offset) / row + 0.5f);
				for (int k = near - 1; k <= near + 1; ++k)
				{
					if (k < 0 || k >= count)
						continue;
					var t = NewTarget();
					t.Element = null;
					t.Stop = false;
					var p = float2(0);
					var v = Math.Clamp(g.X + k * row + offset, min, max);
					if (axis == 0)
						p.X = v;
					else
						p.Y = v;
					t.Position = p;
					t.Size = float2(row);
					_estimated.Add(t);
				}
			}
			return unknown;
		}

		List<SnapTarget> Candidates
		{
			get
			{
				var ts = Targets;
				if (_estimated.Count == 0)
					return ts;
				_candidates.Clear();
				for (int i = 0; i < ts.Count; ++i)
					_candidates.Add(ts[i]);
				for (int i = 0; i < _estimated.Count; ++i)
					_candidates.Add(_estimated[i]);
				return _candidates;
			}
		}

		bool IScrollSnapProvider.TryGetSnapTarget(float2 velocity, float2 proposed, out float2 target)
		{
			target = proposed;
			if (_scrollable == null)
				return false;

			var any = false;
			float v = 0;
			if (UsesAxis(0) && !EstimateTargets(0, proposed.X) && PickAxis(0, proposed.X, _anchor.X, out v))
			{
				target.X = v;
				any = true;
			}
			ReleaseTargets(_estimated);
			if (UsesAxis(1) && !EstimateTargets(1, proposed.Y) && PickAxis(1, proposed.Y, _anchor.Y, out v))
			{
				target.Y = v;
				any = true;
			}
			ReleaseTargets(_estimated);
			_candidates.Clear();
			return any;
		}

		float2 _anchor;
		Element _snapped;
		bool _watching;
		bool _gotoIssued;
		int _stillFrames;
		int _retries;
		float2 _lastSeen;

		void RequestSettle()
		{
			if (_scrollable == null)
				return;

			_stillFrames = 0;
			if (!_watching)
			{
				_watching = true;
				UpdateManager.AddAction(OnFrame);
			}
		}

		void StopWatching()
		{
			if (_watching)
			{
				UpdateManager.RemoveAction(OnFrame);
				_watching = false;
			}
		}

		void OnFrame()
		{
			if (_scrollable == null)
			{
				StopWatching();
				return;
			}

			var p = _scrollable.ScrollPosition;
			if (_scrollable.IsInteracting || _scrollable.IsNativeUserActive || p != _lastSeen)
			{
				_lastSeen = p;
				_stillFrames = 0;
				return;
			}

			if (++_stillFrames < 3)
				return;

			StopWatching();
			Settle();
		}

		void Settle()
		{
			var current = _scrollable.ScrollPosition;
			var target = current;
			var move = false;
			float v = 0;
			if (UsesAxis(0) && PickAxis(0, current.X, _anchor.X, out v))
			{
				target.X = v;
				move = true;
			}
			if (UsesAxis(1) && PickAxis(1, current.Y, _anchor.Y, out v))
			{
				target.Y = v;
				move = true;
			}

			if (move && Vector.Length(target - current) > 0.5f && _retries < 3)
			{
				_retries++;
				_scrollable.Goto(target);
				RequestSettle();
				return;
			}

			_retries = 0;
			_anchor = current;
			Notify(move && Vector.Length(target - current) <= 1.5f);
		}

		void Notify(bool onSnapPoint)
		{
			Element nearest = null;
			if (onSnapPoint)
			{
				var pos = _scrollable.ScrollPosition;
				var best = float.MaxValue;
				var ts = Targets;
				for (int i = 0; i < ts.Count; ++i)
				{
					var d = Distance(ts[i], pos);
					if (d < best)
					{
						best = d;
						nearest = ts[i].Element;
					}
				}
			}

			if (nearest == _snapped)
				return;

			_snapped = nearest;
			if (SnapHandler != null && nearest != null)
			{
				Snappable snappable;
				if (!TryFindSnappable(nearest, out snappable))
				{
					snappable = new Snappable(SnapHandler);
					nearest.Children.Add(snappable);
				}
				snappable.Perform();
			}
		}

		bool TryFindSnappable( Node n, out Snappable snappable)
		{
			snappable = null;
			while (n != null)
			{
				var vs = n as Visual;
				if (vs != null)
				{
					if (snappable == null)
					{
						snappable = vs.FirstChild<Snappable>();
						if (snappable != null)
							return true;
					}
				}

				n = n.ContextParent;
			}
			snappable = null;
			return false;
		}
	}

	class Snappable : Behavior
	{

		public event VisualEventHandler SnapHandler;

		public Snappable(VisualEventHandler snapHandler)
		{
			SnapHandler = snapHandler;
		}

		public void Perform()
		{
			SnapHandler(this, new VisualEventArgs(Parent));
		}
	}


}

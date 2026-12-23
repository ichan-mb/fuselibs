using Uno;
using Uno.UX;
using Fuse.Elements;
using Fuse.Input;

namespace Fuse.Physics
{
	public enum Axis2D
	{
		XY,
		X,
		Y
	}

	/**
		Lets the user move its parent element with a finger or the mouse.

		Add `<Draggable />` to an element and the element follows the pointer while it is pressed.
		When the pointer is released the element keeps the speed it had and slows down with friction,
		so a quick swipe throws the element. The resting position is kept in @Translation, relative to
		where layout placed the element.

		The element follows the pointer also when it, or one of its ancestors, is scaled or rotated.

		## Limiting the movement

		* @Axis locks the movement to the X or Y axis.
		* @Bounds keeps the element inside another element. The element is moved back inside when the
		  bounds element changes size.
		* `Physics.Friction` on the dragged element sets how quickly a throw slows down. The default
		  is `0.05`. Use a higher value to stop sooner, `0` to keep it moving.

		```xml
		<Panel ux:Name="area" Width="300" Height="300">
			<Rectangle Width="60" Height="60" Color="#2196F3" Alignment="TopLeft" Physics.Friction="0.1">
				<Draggable Bounds="area" />
			</Rectangle>
		</Panel>
		```

		## Reacting to a drag

		* @WhileDragging is active while the user is dragging the element.
		* @DragStarted pulses when a drag begins, @DragEnded when it ends. A tap that does not move the
		  pointer far enough to start a drag pulses neither.
		* @WhileDraggingOver, @WhileDroppingBy and @Dropped react to the element being dragged over,
		  or dropped onto, another element.

		## Moving the element from code

		Set @Translation to move the element. This also stops any throw that is still in motion, so it
		can be used to snap the element back:

		```xml
		<Rectangle Width="60" Height="60" Color="#2196F3">
			<Draggable ux:Name="drag" />
		</Rectangle>
		<Button Text="Reset" Alignment="Bottom">
			<Clicked>
				<Set drag.Translation="0,0" />
			</Clicked>
		</Button>
		```

		## Performance

		The physics simulation only runs while something is moving. Once every element has come to rest,
		and every @PointAttractor and @Spring has stopped pulling, it stops until the next drag, until
		@Translation changes, or until the layout of a dragged element, its @Bounds, an attractor or a
		spring end changes. A custom @ForceField keeps the simulation running.

		## Notes

		* Only one finger drags an element at a time. Other fingers pressed on the same element are
		  ignored until the first one is released.
		* Removing the element while it is being dragged ends the drag. @DragEnded pulses, but
		  @Dropped does not.

		@mount Physics
	*/
	public class Draggable : Behavior, IRule, IIdleRule, IGesture
	{
		Body _body;
		Gesture _gesture;

		float2 _translation;

		/**
			The offset of the element from its layout position, in the parent's coordinates.

			Updated while the element is dragged or thrown. Setting it moves the element right away and
			stops any throw still in motion.
		*/
		[UXOriginSetter("SetTranslation")]
		public float2 Translation
		{
			get { return _translation; }
			set { SetTranslation(value, null); }
		}

		static Selector _translationName = "Translation";
		public void SetTranslation(float2 value, IPropertyListener origin)
		{
			if (_translation != value)
			{
				_translation = value;
				OnPropertyChanged(_translationName);
			}
		}

		[WeakReference]
		Element _bounds;

		/**
			Keeps the dragged element inside this element.

			The element can't be dragged or thrown past the edges of `Bounds`, and is moved back inside
			if `Bounds` or the element is laid out again.
		*/
		public Element Bounds
		{
			get { return _bounds; }
			set
			{
				if (_bounds == value)
					return;
				if (_body != null && _bounds != null)
					_bounds.Placed -= OnPlaced;
				_bounds = value;
				if (_body != null)
				{
					if (_bounds != null)
						_bounds.Placed += OnPlaced;
					_body.World.Wake();
				}
			}
		}

		void OnPlaced(object sender, PlacedArgs args)
		{
			if (_body != null)
				_body.World.Wake();
		}

		/**
			Sets the draggable behavior to be locked to a single axis.
			Can be set to X, Y or XY (the default, unconstrained)
		*/
		public Axis2D Axis { get; set; }

		protected override void OnRooted()
		{
			base.OnRooted();
			_point = new Point();
			_forceMotion = float3(0);
			_body = Body.Pin(Parent);
			_body.World.AddRule(this);

			_gesture = Input.Gestures.Add( this, Parent, GestureType.Multi);

			_placedElement = Parent as Element;
			if (_placedElement != null)
				_placedElement.Placed += OnPlaced;
			if (_bounds != null)
				_bounds.Placed += OnPlaced;
		}

		Element _placedElement;

		protected override void OnUnrooted()
		{
			_unrooting = true;
			_gesture.Dispose();
			_gesture = null;
			_unrooting = false;

			if (_placedElement != null)
				_placedElement.Placed -= OnPlaced;
			_placedElement = null;
			if (_bounds != null)
				_bounds.Placed -= OnPlaced;

			_body.World.RemoveRule(this);
			_body.Unpin();
			_body = null;
			_forceMotion = float3(0);
			base.OnUnrooted();
		}

		float3 GetPointerPosition(Fuse.Input.PointerEventArgs args)
		{
			return float3(args.WindowPoint, 0);
		}

		float3 ToMotionSpace(float3 windowPoint)
		{
			var space = Parent != null ? Parent.Parent : null;
			if (space == null)
				return windowPoint;
			return float3(space.WindowToLocal(windowPoint.XY), 0);
		}

		bool _hasLock;

		class Point {
			public int Down = -1;
			public float3 Start, Current, Previous;
		}

		Point _point = new Point();

		GesturePriorityConfig IGesture.Priority
		{
			get
			{
				float sig = _point.Down == -1 ? 0f : Vector.Length( _point.Current - _point.Start );

				return new GesturePriorityConfig( GesturePriority.Low, sig );
			}
		}

		void IGesture.OnLostCapture(bool forced)
		{
			_point.Down = -1;
			EndDrag();
		}

		bool _unrooting;

		void EndDrag()
		{
			if (!_hasLock)
				return;
			_hasLock = false;
			_body.UnlockMotion(!_unrooting);
			WhileDragging.End(_body.Visual);
			_body.ReleasePointer();
		}


		GestureRequest IGesture.OnPointerPressed(PointerPressedArgs args)
		{
			if (_point.Down > -1) {
				return GestureRequest.Cancel;
			}

			_point.Down = args.PointIndex;
			_point.Current = _point.Start = _point.Previous = GetPointerPosition(args);

			return GestureRequest.Capture;
		}

		GestureRequest IGesture.OnPointerReleased(PointerReleasedArgs args)
		{
			EndDrag();
			return GestureRequest.Cancel;
		}

		void IGesture.OnCaptureChanged(PointerEventArgs args, CaptureType type, CaptureType prev )
		{
			if (CaptureTypeHelper.BecameHard(prev, type))
			{
				_hasLock = _body.TryLockMotion(this);

				if (!_hasLock) return;

				_body.World.Wake();

				_point.Down = args.PointIndex;
				_point.Current = GetPointerPosition(args);

				_body.SetPointerPosition(_point.Current);

				WhileDragging.Begin(_body.Visual);
			}
		}


		float3 _forceMotion;

		GestureRequest IGesture.OnPointerMoved(PointerMovedArgs args)
		{
			_point.Current = GetPointerPosition(args);

			if (_hasLock) {
				var delta = ToMotionSpace(_point.Current) - ToMotionSpace(_point.Previous);
				_point.Previous = _point.Current;

				switch(Axis)
				{
					case Axis2D.X:
						delta.Y = 0;
						break;
					case Axis2D.Y:
						delta.X = 0;
						break;
				}

				_forceMotion += delta;
				_body.World.Wake();
			}

			return GestureRequest.Capture;
		}

		void IRule.Update(double deltaTime, World world)
		{
			_body.Move(_forceMotion);
			if (deltaTime > 0)
				_body.ApplyForce(_forceMotion*0.3f / (float)deltaTime);
			_body.ConstrainToBounds(Bounds);

			_forceMotion = float3(0);
		}

		bool IIdleRule.IsIdle
		{
			get { return _forceMotion.X == 0 && _forceMotion.Y == 0 && _forceMotion.Z == 0; }
		}
	}

	/**
		Active while the element is being dragged.

		It activates when the pointer has moved far enough to start the drag and deactivates when the
		pointer is released, before the element has stopped moving.

		@examples Docs/WhileDragging.md
	*/
	public class WhileDragging : Fuse.Triggers.Trigger
	{
		internal static void Begin(Visual n)
		{
			for (var v = n.FirstChild<WhileDragging>(); v != null; v = v.NextSibling<WhileDragging>())
				v.Activate();
		}

		internal static void End(Visual n)
		{
			for (var v = n.FirstChild<WhileDragging>(); v != null; v = v.NextSibling<WhileDragging>())
				v.Deactivate();
		}
	}
}
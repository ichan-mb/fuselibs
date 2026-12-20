using Uno;
using Uno.UX;

using Fuse.Elements;
using Fuse.Controls;

namespace Fuse.Triggers
{
	/**
		Active while the element is the snap target the viewport is closest to, like `:snapped` in CSS.

		It needs a @ScrollViewSnap on the `ScrollView`. The element has to be a snap target, which direct children of
		the content are by default.

		```xml
			<ScrollView>
				<StackPanel>
					<Each Count="100">
						<Panel ux:Name="panel" Height="140" Color="#AAA">
							<Text ux:Name="text" Value="Data-{= index() }"/>

							<WhileScrollSnapping>
								<Change panel.Color="Blue" />
								<Change text.Color="White" />
							</WhileScrollSnapping>
						</Panel>
					</Each>
				</StackPanel>

				<ScrollViewSnap SnapAlignment="Center" />
			</ScrollView>
		```

		The trigger follows the viewport while it moves. @Within limits how far from the snap point, as a fraction of the
		element size, the viewport may be.

		@experimental
	*/
	public class WhileScrollSnapping : WhileTrigger, IPropertyListener
	{
		ScrollView _scrollable;
		ScrollViewSnap _scrollViewSnap;
		protected override void OnRooted()
		{
			base.OnRooted();
			_scrollable = Parent.FindByType<ScrollView>();
			if (_scrollable == null)
			{
				Fuse.Diagnostics.UserError( "Could not find a ScrollView control.", this );
				return;
			}

			_scrollable.AddPropertyListener(this);
			_scrollViewSnap = _scrollable.FirstChild<ScrollViewSnap>();

			if (_scrollViewSnap == null)
			{
				Fuse.Diagnostics.UserError( "Could not find a ScrollViewSnap Behavior.", this );
				return;
			}
		}

		protected override void OnUnrooted()
		{
			if (_scrollable != null)
			{
				_scrollable.RemovePropertyListener(this);
				_scrollable = null;
				_scrollViewSnap = null;
			}
			base.OnUnrooted();
		}

		void IPropertyListener.OnPropertyChanged(PropertyObject obj, Selector prop)
		{
			SetActive(IsOn);
		}


		bool IsOn
		{
			get
			{
				var element = Parent as Element;
				if (_scrollViewSnap == null || element == null)
					return false;
				return _scrollViewSnap.IsNearestTarget(element, Within);
			}
		}

		float _within = 0.5f;
		public float Within
		{
			get { return _within; }
			set
			{
				_within = Math.Clamp(value, 0, 1);
				SetActive(IsOn);
			}
		}
	}
}
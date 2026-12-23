using Uno;
using Uno.Testing;
using Fuse.Elements;

using FuseTest;

namespace Fuse.Physics.Test
{
	public class DraggableTest : TestBase
	{
		static void DragAndHold(TestRootPanel root, float2 from, float2 to)
		{
			root.PointerPress(from);
			root.PointerSlide(from, to, 300);
			for (int i = 0; i < 20; ++i)
				root.PointerMove(to);
		}

		static void Settle(TestRootPanel root, int frames = 60)
		{
			for (int i = 0; i < frames; ++i)
				root.StepFrame();
		}

		[Test]
		public void DragMovesElement()
		{
			var p = new UX.Draggable.Basic();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(50,50), float2(150,50));
				Assert.AreEqual(1.0, p.whileDragging.Progress);
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(0.0, p.whileDragging.Progress);
				Assert.AreEqual(1, p.ended.PerformedCount);
				Assert.AreEqual(100, p.box.WorldPosition.X, 3);
				Assert.AreEqual(0, p.box.WorldPosition.Y, 3);
			}
		}

		[Test]
		public void FollowsPointerInScaledParent()
		{
			var p = new UX.Draggable.Scaled();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(50,50), float2(150,50));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(100, p.box.WorldPosition.X, 3);
			}
		}

		[Test]
		public void UnrootWhilePressed()
		{
			var p = new UX.Draggable.Basic();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				root.PointerPress(float2(50,50));
				p.holder.Children.Remove(p.box);
				Settle(root, 5);
				root.PointerRelease();
			}
		}

		[Test]
		public void UnrootWhileDragging()
		{
			var p = new UX.Draggable.Basic();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(50,50), float2(150,50));
				p.holder.Children.Remove(p.box);
				Settle(root, 5);
				root.PointerRelease();
				Assert.AreEqual(0.0, p.whileDragging.Progress);
			}
		}

		[Test]
		public void DragAfterReroot()
		{
			var p = new UX.Draggable.Basic();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				p.holder.Children.Remove(p.box);
				Settle(root, 2);
				p.holder.Children.Add(p.box);
				Settle(root, 2);
				DragAndHold(root, float2(50,50), float2(150,50));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(100, p.box.WorldPosition.X, 3);
			}
		}

		[Test]
		public void ReturnOnMissAfterFling()
		{
			var p = new UX.Draggable.Drop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				root.PointerSwipe(float2(25,25), float2(25,150), 1500);
				Settle(root, 120);
				Assert.AreEqual(0, p.box.WorldPosition.X, 1);
				Assert.AreEqual(0, p.box.WorldPosition.Y, 1);
			}
		}

		[Test]
		public void SourceRemovedOverTarget()
		{
			var p = new UX.Draggable.Drop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(300,300));
				Assert.AreEqual(1.0, p.over.Progress);
				Assert.AreEqual(1.0, p.dropping.Progress);
				p.holder.Children.Remove(p.box);
				Settle(root, 5);
				root.PointerRelease();
				Assert.AreEqual(0.0, p.dropping.Progress);
			}
		}

		[Test]
		public void DraggingOverAfterReroot()
		{
			var p = new UX.Draggable.Drop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(230,230));
				Assert.AreEqual(1.0, p.over.Progress);
				root.PointerRelease();
				Settle(root, 10);
				p.holder.Children.Remove(p.box);
				Settle(root, 2);
				p.holder.Children.Add(p.box);
				Settle(root, 10);
				Assert.AreEqual(205, p.box.WorldPosition.X, 3);
				var at = float2(p.box.WorldPosition.X, p.box.WorldPosition.Y) + float2(15);
				DragAndHold(root, at, float2(25,25));
				Assert.AreEqual(0.0, p.over.Progress);
				Assert.AreEqual(10, p.box.WorldPosition.X, 3);
				root.PointerRelease();
				Settle(root, 10);
				DragAndHold(root, float2(25,25), float2(300,300));
				Assert.AreEqual(1.0, p.over.Progress);
				root.PointerRelease();
			}
		}

		[Test]
		public void ClassTargetAddedLater()
		{
			var p = new UX.Draggable.ClassTarget();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				var zone = new UX.DropZone();
				zone.Alignment = Fuse.Elements.Alignment.TopLeft;
				zone.X = 250;
				zone.Y = 250;
				p.zones.Children.Add(zone);
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(300,300));
				Assert.AreEqual(1.0, p.over.Progress);
				root.PointerRelease();
			}
		}

		[Test]
		public void SettlesAfterFling()
		{
			var p = new UX.Draggable.Basic();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				root.PointerSwipe(float2(50,50), float2(150,50), 1500);
				Settle(root, 180);
				var t = p.drag.Translation;
				Settle(root, 60);
				Assert.AreEqual(t, p.drag.Translation);
			}
		}

		[Test]
		public void DeactivateOnDrop()
		{
			var p = new UX.Draggable.Drop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(230,230));
				Assert.AreEqual(1.0, p.over.Progress);
				Assert.AreEqual(1.0, p.overOff.Progress);
				Assert.AreEqual(1.0, p.dropping.Progress);
				Assert.AreEqual(1.0, p.droppingOff.Progress);
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(1.0, p.over.Progress);
				Assert.AreEqual(0.0, p.overOff.Progress);
				Assert.AreEqual(1.0, p.dropping.Progress);
				Assert.AreEqual(0.0, p.droppingOff.Progress);

				DragAndHold(root, float2(215,215), float2(240,240));
				Assert.AreEqual(1.0, p.overOff.Progress);
				Assert.AreEqual(1.0, p.droppingOff.Progress);
				root.PointerRelease();
				Settle(root);
			}
		}

		[Test]
		public void AreaThreshold()
		{
			var p = new UX.Draggable.Drop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(230,230));
				Assert.AreEqual(1.0, p.over.Progress);
				Assert.AreEqual(0.0, p.overHalf.Progress);
				root.PointerMove(float2(300,300));
				for (int i = 0; i < 20; ++i)
					root.PointerMove(float2(300,300));
				Assert.AreEqual(1.0, p.overHalf.Progress);
				root.PointerRelease();
				Settle(root);
			}
		}

		[Test]
		public void DropReachesTarget()
		{
			var p = new UX.Draggable.Drop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				object received = null;
				p.received.Handler += (object s, DroppableEventArgs a) => { received = a.Data; };
				p.dropped.Data = "payload";
				p.dropped.DataTranferMode = DataTransferMode.Move;
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(300,300));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(1, p.receivedCount.PerformedCount);
				Assert.AreEqual("payload", received);
				Assert.AreEqual(null, p.dropped.Data);
				Assert.AreEqual(275, p.box.WorldPosition.X, 3);
			}
		}

		[Test]
		public void ReturnOnMissWithClassTarget()
		{
			var p = new UX.Draggable.ClassTarget();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(200,100));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(0, p.box.WorldPosition.X, 1);
				Assert.AreEqual(0, p.box.WorldPosition.Y, 1);
			}
		}

		[Test]
		public void StartedAndEndedPulse()
		{
			var p = new UX.Draggable.Basic();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				root.PointerPress(float2(50,50));
				root.PointerRelease();
				Settle(root, 5);
				Assert.AreEqual(0, p.started.PerformedCount);
				Assert.AreEqual(0, p.ended.PerformedCount);
				DragAndHold(root, float2(50,50), float2(150,50));
				Assert.AreEqual(1, p.started.PerformedCount);
				Assert.AreEqual(0, p.ended.PerformedCount);
				root.PointerRelease();
				Settle(root, 5);
				Assert.AreEqual(1, p.ended.PerformedCount);
			}
		}

		[Test]
		public void AxisLock()
		{
			var p = new UX.Draggable.Basic();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				p.drag.Axis = Axis2D.X;
				Settle(root, 2);
				DragAndHold(root, float2(50,50), float2(150,120));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(100, p.box.WorldPosition.X, 3);
				Assert.AreEqual(0, p.box.WorldPosition.Y, 0.01f);
			}
		}

		[Test]
		public void FollowsPointerInRotatedParent()
		{
			var p = new UX.Draggable.Rotated();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				Assert.AreEqual(200, p.box.WorldPosition.X, 1);
				Assert.AreEqual(0, p.box.WorldPosition.Y, 1);
				DragAndHold(root, float2(175,25), float2(275,25));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(300, p.box.WorldPosition.X, 3);
				Assert.AreEqual(0, p.box.WorldPosition.Y, 3);
			}
		}

		[Test]
		public void BoundsFollowResize()
		{
			var p = new UX.Draggable.Bounds();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(50,50), float2(350,50));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(200, p.box.WorldPosition.X, 1);
				p.area.Width = 200;
				Settle(root);
				Assert.AreEqual(100, p.box.WorldPosition.X, 1);
			}
		}

		[Test]
		public void SleepsWhenIdle()
		{
			var p = new UX.Draggable.Basic();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 5);
				var world = World.FindWorld(p.box);
				Assert.IsFalse(world.IsSimulating);

				root.PointerPress(float2(50,50));
				root.PointerSlide(float2(50,50), float2(150,50), 300);
				Assert.IsTrue(world.IsSimulating);
				root.PointerRelease();
				Settle(root, 240);
				Assert.IsFalse(world.IsSimulating);

				p.drag.Translation = float2(120,30);
				Assert.AreEqual(120, p.box.WorldPosition.X, 0.01f);
				Assert.AreEqual(30, p.box.WorldPosition.Y, 0.01f);
				Settle(root, 5);
				Assert.AreEqual(120, p.box.WorldPosition.X, 0.01f);
				Assert.IsFalse(world.IsSimulating);
			}
		}

		static void AssertRatio(float expected, float actual)
		{
			Assert.AreEqual(expected, actual, 0.001f);
		}

		[Test]
		public void OverlapRatio()
		{
			var p = new UX.Draggable.Overlap();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				AssertRatio(0.25f, Overlap.Ratio(p.big, p.shifted));
				AssertRatio(1, Overlap.Ratio(p.inner, p.big));
				AssertRatio(1, Overlap.Ratio(p.big, p.inner));
				Assert.AreEqual(Float.MinValue, Overlap.Ratio(p.big, p.touching));
				Assert.AreEqual(Float.MinValue, Overlap.Ratio(p.corner, p.diamond));
				AssertRatio(1, Overlap.Ratio(p.inner, p.diamond));
				AssertRatio(0.25f, Overlap.Ratio(p.scaled, p.far));
				AssertRatio(0.25f, Overlap.Ratio(p.far, p.scaled));
				Assert.AreEqual(Float.MinValue, Overlap.Ratio(p.hiddenProbe, p.clipped));
				AssertRatio(1, Overlap.Ratio(p.visibleProbe, p.clipped));
				Assert.AreEqual(Float.MinValue, Overlap.Ratio(p.big, p.invisible));
			}
		}

		[Test]
		public void DropOntoListItem()
		{
			var p = new UX.Draggable.List();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				root.StepFrameJS();
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(150,250));
				root.PointerRelease();
				Settle(root, 5);
				root.StepFrameJS();
				Assert.AreEqual("b:7:7", p.resultText.Value);
			}
		}

		[Test]
		public void DropOntoRecycledListItem()
		{
			var p = new UX.Draggable.RecycledList();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				root.StepFrameJS();
				Settle(root, 2);
				p.scroll.ScrollPosition = float2(0, 1000);
				Settle(root, 5);
				int rows = 0;
				for (var r = p.list.FirstChild<UX.RecycledRow>(); r != null; r = r.NextSibling<UX.RecycledRow>())
					rows++;
				Assert.IsTrue(rows > 0 && rows < 20);
				DragAndHold(root, float2(25,25), float2(225,75));
				root.PointerRelease();
				Settle(root, 5);
				root.StepFrameJS();
				Assert.AreEqual("r21", p.resultText.Value);
			}
		}

		[Test]
		public void AttractorSleepsAndWakes()
		{
			var p = new UX.Draggable.Attractor();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 600);
				var world = World.FindWorld(p.box);
				Assert.AreEqual(175, p.box.WorldPosition.X, 1);
				Assert.AreEqual(175, p.box.WorldPosition.Y, 1);
				Assert.IsFalse(world.IsSimulating);

				p.well.X = 50;
				Settle(root, 600);
				Assert.AreEqual(75, p.box.WorldPosition.X, 1);
				Assert.AreEqual(175, p.box.WorldPosition.Y, 1);
				Assert.IsFalse(world.IsSimulating);
			}
		}

		[Test]
		public void SpringSleepsAndWakes()
		{
			var p = new UX.Draggable.SpringPair();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 900);
				var world = World.FindWorld(p.a);
				Assert.AreEqual(100, Vector.Length(p.a.WorldPosition - p.b.WorldPosition), 1);
				Assert.IsFalse(world.IsSimulating);

				p.b.X = 350;
				Settle(root, 900);
				Assert.AreEqual(100, Vector.Length(p.a.WorldPosition - p.b.WorldPosition), 1);
				Assert.IsFalse(world.IsSimulating);
			}
		}

		[Test]
		public void DragOnlyFromHandle()
		{
			var p = new UX.Draggable.Handle();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(80,80), float2(180,80));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(0, p.box.WorldPosition.X, 0.01f);

				DragAndHold(root, float2(10,10), float2(110,10));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(100, p.box.WorldPosition.X, 3);
			}
		}

		[Test]
		public void SnapToTarget()
		{
			var p = new UX.Draggable.Snap();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(230,230));
				root.PointerRelease();
				root.StepFrame();
				root.StepFrame();
				Assert.AreEqual(0, p.received.PerformedCount);
				Settle(root);
				Assert.AreEqual(1, p.received.PerformedCount);
				Assert.AreEqual(275, p.box.WorldPosition.X, 1);
				Assert.AreEqual(275, p.box.WorldPosition.Y, 1);
			}
		}

		[Test]
		public void SnapToVisiblePartOfTarget()
		{
			var p = new UX.Draggable.SnapClipped();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(240,215));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(225, p.box.WorldPosition.X, 1);
				Assert.AreEqual(200, p.box.WorldPosition.Y, 1);
			}
		}

		[Test]
		public void ReturnOnHit()
		{
			var p = new UX.Draggable.ReturnOnHit();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(230,230));
				root.PointerRelease();
				root.StepFrame();
				Assert.AreEqual(1, p.received.PerformedCount);
				Assert.IsTrue(p.box.WorldPosition.X > 50);
				Settle(root);
				Assert.AreEqual(1, p.received.PerformedCount);
				Assert.AreEqual(0, p.box.WorldPosition.X, 0.5f);
				Assert.AreEqual(0, p.box.WorldPosition.Y, 0.5f);
			}
		}

		[Test]
		public void MissOnOneDroppedDoesNotReturnHit()
		{
			var p = new UX.Draggable.TwoTargets();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(250,275));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(1, p.received.PerformedCount);
				Assert.AreEqual(0, p.binned.PerformedCount);
				Assert.AreEqual(275, p.box.WorldPosition.X, 1);
				Assert.AreEqual(275, p.box.WorldPosition.Y, 1);

				DragAndHold(root, float2(300,300), float2(150,150));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(1, p.received.PerformedCount);
				Assert.AreEqual(0, p.box.WorldPosition.X, 0.5f);
				Assert.AreEqual(0, p.box.WorldPosition.Y, 0.5f);
			}
		}

		[Test]
		public void DropsOnlyOnBestOverlap()
		{
			var p = new UX.Draggable.TwoTargets();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(250,240));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(1, p.binned.PerformedCount);
				Assert.AreEqual(0, p.received.PerformedCount);
				Assert.AreEqual(275, p.box.WorldPosition.X, 1);
				Assert.AreEqual(165, p.box.WorldPosition.Y, 1);
			}
		}

		[Test]
		public void GrabDuringSnapDrops()
		{
			var p = new UX.Draggable.Snap();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(230,230));
				root.PointerRelease();
				root.StepFrame();
				root.StepFrame();
				Assert.AreEqual(0, p.received.PerformedCount);
				var at = p.box.WorldPosition.XY + float2(25);
				DragAndHold(root, at, at - float2(100));
				root.StepFrame();
				Assert.AreEqual(1, p.received.PerformedCount);
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(1, p.received.PerformedCount);
			}
		}

		[Test]
		public void RemovedDuringSnapDoesNotDrop()
		{
			var p = new UX.Draggable.Snap();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(230,230));
				root.PointerRelease();
				root.StepFrame();
				p.Children.Remove(p.box);
				Settle(root);
				Assert.AreEqual(0, p.received.PerformedCount);
			}
		}

		[Test]
		public void ReturnIsAnimated()
		{
			var p = new UX.Draggable.Snap();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(125,25));
				root.PointerRelease();
				root.StepFrame();
				root.StepFrame();
				Assert.IsTrue(p.box.WorldPosition.X > 5);
				Settle(root);
				Assert.AreEqual(0, p.box.WorldPosition.X, 0.01f);
				Assert.AreEqual(0, p.received.PerformedCount);
			}
		}

		[Test]
		public void DropAction()
		{
			var p = new UX.Draggable.Snap();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				p.go.Value = true;
				Settle(root);
				Assert.AreEqual(1, p.received.PerformedCount);
				Assert.AreEqual(275, p.box.WorldPosition.X, 1);
				Assert.AreEqual(275, p.box.WorldPosition.Y, 1);
			}
		}

		[Test]
		public void DropActionIgnoresHiddenTarget()
		{
			var p = new UX.Draggable.Snap();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				p.target.Visibility = Visibility.Hidden;
				p.go.Value = true;
				Settle(root);
				Assert.AreEqual(0, p.received.PerformedCount);
				Assert.AreEqual(0, p.box.WorldPosition.X, 0.01f);
			}
		}

		[Test]
		public void TransformedElementFollowsPointer()
		{
			var p = new UX.Draggable.Transformed();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(75,75), float2(175,95));
				root.PointerRelease();
				root.StepFrame();
				Assert.AreEqual(float2(175,95), Vector.TransformCoordinate(float2(25), p.rotated.WorldTransform), 1);

				DragAndHold(root, float2(75,275), float2(175,295));
				root.PointerRelease();
				root.StepFrame();
				Assert.AreEqual(float2(175,295), Vector.TransformCoordinate(float2(25), p.scaled.WorldTransform), 1);
			}
		}

		[Test]
		public void RotatedElementGrabbedOffCenterStaysUnderPointer()
		{
			var p = new UX.Draggable.RotatedGrab();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400,500)))
			{
				Settle(root, 2);
				var center = float2(245,365);
				var press = float2(255,360);
				var to = float2(155,200);
				var grab = p.diamond.WindowToLocal(press);
				Assert.AreEqual(center, Vector.TransformCoordinate(float2(30), p.diamond.WorldTransform), 0.5f);

				DragAndHold(root, press, to);
				root.StepFrame();
				Assert.AreEqual(to, Vector.TransformCoordinate(grab, p.diamond.WorldTransform), 0.5f);

				root.PointerRelease();
				Settle(root, 5);
				Assert.AreEqual(to + (center - press) * 1.1f, Vector.TransformCoordinate(float2(30), p.diamond.WorldTransform), 0.5f);

				p.diamondDrag.Translation = float2(0);
				Settle(root, 2);
				Assert.AreEqual(center, Vector.TransformCoordinate(float2(30), p.diamond.WorldTransform), 0.5f);
			}
		}

		int _fieldEntered;
		int _fieldExited;
		void OnFieldEntered(object s, ForceFieldEventArgs a) { _fieldEntered++; }
		void OnFieldExited(object s, ForceFieldEventArgs a) { _fieldExited++; }

		[Test]
		public void ForceFieldIgnoresBodiesBeforeLayout()
		{
			var p = new UX.Draggable.FieldOnRoot();
			_fieldEntered = 0;
			_fieldExited = 0;
			p.entered.Handler += OnFieldEntered;
			p.exited.Handler += OnFieldExited;
			var holder = new Fuse.Controls.Panel();
			using (var root = TestRootPanel.CreateWithChild(holder, int2(400)))
			{
				Settle(root, 2);
				holder.Children.Add(p);
				Settle(root, 10);
				Assert.AreEqual(0, _fieldEntered);
				Assert.AreEqual(0, _fieldExited);
				Assert.AreEqual(float2(0), p.ball.ActualPosition - float2(20));

				DragAndHold(root, float2(40,40), float2(330,330));
				root.StepFrame();
				Assert.AreEqual(1, _fieldEntered);
				root.PointerRelease();
			}
		}

		[Test]
		public void QuickSwipeScrollsWithHold()
		{
			var p = new UX.Draggable.Hold();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				root.PointerSwipe(float2(50,90), float2(50,10), 300);
				Settle(root);
				Assert.IsTrue(p.scroll.ScrollPosition.Y > 10);
				Assert.AreEqual(0, p.started.PerformedCount);
				Assert.AreEqual(float2(0), p.drag.Translation);
			}
		}

		[Test]
		public void HoldStartsDrag()
		{
			var p = new UX.Draggable.Hold();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				root.PointerPress(float2(50,50));
				Settle(root, 10);
				Assert.AreEqual(0, p.started.PerformedCount);
				Settle(root, 20);
				Assert.AreEqual(1, p.started.PerformedCount);
				Assert.AreEqual(1.0, p.whileDragging.Progress);

				root.PointerSlide(float2(50,50), float2(50,150), 300);
				for (int i = 0; i < 20; ++i)
					root.PointerMove(float2(50,150));
				root.PointerRelease();
				Settle(root);
				Assert.AreEqual(0, p.scroll.ScrollPosition.Y, 0.01f);
				Assert.AreEqual(100, p.box.WorldPosition.Y, 3);
			}
		}

		static readonly float4 Red = float4(1,0,0,1);
		static readonly float4 Blue = float4(0,0,1,1);

		[Test]
		public void ClippedWithoutDrawOnTop()
		{
			var p = new UX.Draggable.OnTop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(225,225));
				using (var fb = root.CaptureDraw())
					fb.AssertPixel(Blue, int2(225,225), 0.01f);
				root.PointerRelease();
			}
		}

		[Test]
		public void DrawOnTopWhileDropActionSnaps()
		{
			var p = new UX.Draggable.OnTopDrop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				Settle(root, 2);
				p.go.Value = true;
				for (int i = 0; i < 4; ++i)
					root.StepFrame();
				var center = (int2)(p.box.WorldPosition.XY + float2(25));
				Assert.IsTrue(center.X > 110);
				using (var fb = root.CaptureDraw())
					fb.AssertPixel(Red, center, 0.01f);
				Settle(root, 240);
				using (var fb = root.CaptureDraw())
					fb.AssertPixel(Blue, int2(250,250), 0.01f);
			}
		}

		[Test]
		public void DrawOnTopWhileDragging()
		{
			var p = new UX.Draggable.OnTop();
			using (var root = TestRootPanel.CreateWithChild(p, int2(400)))
			{
				p.drag.DrawOnTop = true;
				Settle(root, 2);
				DragAndHold(root, float2(25,25), float2(225,225));
				using (var fb = root.CaptureDraw())
				{
					fb.AssertPixel(Red, int2(225,225), 0.01f);
					fb.AssertPixel(Blue, int2(290,290), 0.01f);
				}
				root.PointerRelease();
				Settle(root, 240);
				using (var fb = root.CaptureDraw())
					fb.AssertPixel(Blue, int2(225,225), 0.01f);
			}
		}
	}
}

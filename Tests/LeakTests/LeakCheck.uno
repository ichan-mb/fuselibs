using Uno;
using Uno.Collections;
using Uno.Testing;
using Uno.Compiler.ExportTargetInterop;

using Fuse;
using Fuse.Controls;
using FuseTest;

namespace Fuse.Leaks.Test
{
	public static class LeakCheck
	{
		public const int Cycles = 10;

		public static int CountKept(Func<Node> make, bool expectDiagnostics = false, int waitForAtMost = -1, int cycles = Cycles)
		{
			var run = new Run(make, waitForAtMost, cycles);
			LeakCounter.Reset();
			InPool(run.All);
			if (expectDiagnostics)
			{
				if (run.Diagnostics.Count == 0)
					throw new Exception("No diagnostics while running the case (it may not have reached what it tests)");
			}
			else if (run.Diagnostics.Count > 0)
				throw new Exception("Diagnostics while running the case (it may not have reached what it tests): " + run.Diagnostics[0]);
			return run.Kept;
		}

		public const int JsCycles = 40;
		public const int JsAllowedKept = 12;

		/**
			For cases bound to JavaScript. The JavaScript engine releases its references to the
			elements when it collects garbage, so the most recent instances are still alive for a
			while. A leak keeps nearly all of them; this accepts up to JsAllowedKept of JsCycles.
		*/
		public static void AssertFreedJs(Func<Node> make, int countersPerCase = 1)
		{
			var allowed = JsAllowedKept * countersPerCase;
			var kept = CountKept(make, false, allowed, JsCycles);
			Assert.IsTrue(kept <= allowed, "Kept " + kept + " counters of " + JsCycles * countersPerCase + " in cases bound to JavaScript (up to " + allowed + " are expected before the JavaScript engine collects)");
		}

		public static void AssertFreed(Func<Node> make, int countersPerCase = 1, bool expectDiagnostics = false)
		{
			var kept = CountKept(make, expectDiagnostics);
			Assert.IsTrue(kept <= countersPerCase, "Kept " + kept + " counters (" + countersPerCase + " per case, " + Cycles + " cycles)");
		}

		class Run
		{
			readonly Func<Node> _make;
			Panel _parent;
			TestRootPanel _root;

			public int Kept;
			public readonly List<string> Diagnostics = new List<string>();

			public Run(Func<Node> make, int waitForAtMost, int cycles)
			{
				_make = make;
				_waitForAtMost = waitForAtMost;
				_cycles = cycles;
			}

			readonly int _waitForAtMost;
			readonly int _cycles;

			public void All()
			{
				var diagnostics = new RecordDiagnosticGuard();
				try
				{
					_parent = new Panel();
					var root = TestRootPanel.CreateWithChild(_parent, int2(200, 200));
					using (root)
					{
						_root = root;
						for (int i = 0; i < _cycles; i++)
							InPool(Cycle);
						InPool(TwoFrames);
						if (_waitForAtMost >= 0)
							WaitForJavaScriptThread();
						Kept = LeakCounter.Alive;
					}
					_parent = null;
					_root = null;
				}
				finally
				{
					foreach (var d in diagnostics.DequeueAll())
						Diagnostics.Add(d.ToString());
					diagnostics.Dispose();
				}
			}

			void WaitForJavaScriptThread()
			{
				for (int i = 0; i < 40 && LeakCounter.Alive > _waitForAtMost; i++)
				{
					InPool(TwoFrames);
					Uno.Threading.Thread.Sleep(50);
				}
			}

			void TwoFrames()
			{
				_root.IncrementFrame();
				_root.IncrementFrame();
			}

			void Cycle()
			{
				var node = _make();
				_parent.Children.Add(node);
				_root.IncrementFrame();
				_root.IncrementFrame();
				_parent.Children.Remove(node);
				_root.IncrementFrame();
			}
		}

		public static void InPool(Action action)
		{
			if defined(CPLUSPLUS)
			{
				extern "uAutoReleasePool __leakCheckPool";
				action();
			}
			else
				action();
		}
	}
}

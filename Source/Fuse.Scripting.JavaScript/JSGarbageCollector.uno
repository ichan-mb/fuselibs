using Uno;
using Fuse;
using Fuse.Scripting;

namespace Fuse.Scripting.JavaScript
{
	static class JSGarbageCollector
	{
		const double QuietPeriod = 1.0;
		const double LongestWait = 5.0;

		static bool _scheduled;
		static double _first;
		static double _last;

		public static void Request()
		{
			var now = Time.FrameTime;
			_last = now;
			if (_scheduled)
				return;

			_scheduled = true;
			_first = now;
			UpdateManager.AddAction(Update);
		}

		static void Update()
		{
			var now = Time.FrameTime;
			if (now - _last < QuietPeriod && now - _first < LongestWait)
				return;

			UpdateManager.RemoveAction(Update);
			_scheduled = false;

			if (Fuse.Reactive.JavaScript.Worker != null)
				Fuse.Reactive.JavaScript.Worker.Invoke(Collect);
		}

		static void Collect(Scripting.Context context)
		{
			var js = context as JSContext;
			if (js != null)
				js.CollectGarbage();
		}
	}
}

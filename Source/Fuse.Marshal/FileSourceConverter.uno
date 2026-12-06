using Uno;
using Uno.Collections;
using Uno.IO;
using Uno.UX;

namespace Fuse
{
	class FileSourceConverter: Marshal.IConverter
	{
		public bool CanConvert(Type t) { return t == typeof(FileSource) || t.IsSubclassOf(typeof(FileSource)); }
		public object TryConvert(Type t, object obj)
		{
			if (!CanConvert(t)) return null;

			if (obj is string)
			{
				var path = (string)obj;

				foreach(var f in Uno.IO.Bundle.AllFiles)
				{
					if (f.SourcePath == path) return BundleSource(f);
				}

				return new JSFileSource((string)obj);
			}
			else if (obj is IObject) return new JSFileSource(((IObject)obj)["path"] as string);
			return null;
		}

		static Dictionary<BundleFile, Uno.UX.BundleFileSource> _bundleSources = new Dictionary<BundleFile, Uno.UX.BundleFileSource>();
		static Uno.UX.BundleFileSource BundleSource(BundleFile f)
		{
			lock (_bundleSources)
			{
				Uno.UX.BundleFileSource s;
				if (!_bundleSources.TryGetValue(f, out s))
				{
					s = new Uno.UX.BundleFileSource(f);
					_bundleSources.Add(f, s);
				}
				return s;
			}
		}
	}

	class JSFileSource: FileSource
	{
		string _path;

		public JSFileSource(string path): base(path)
		{
			_path = path;
		}

		public override Stream OpenRead()
		{
			return Uno.IO.File.OpenRead(_path);
		}

		public override byte[] ReadAllBytes()
		{
			return Uno.IO.File.ReadAllBytes(_path);
		}

		public override string ReadAllText()
		{
			return Uno.IO.File.ReadAllText(_path);
		}

		public override bool Equals(object o)
		{
			var other = o as JSFileSource;
			return other != null && other._path == _path;
		}

		public override int GetHashCode()
		{
			return _path == null ? 0 : _path.GetHashCode();
		}
	}
}

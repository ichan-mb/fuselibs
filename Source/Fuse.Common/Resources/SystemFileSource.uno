using Uno.UX;
using Uno.IO;

namespace Fuse.Resources
{
	internal sealed class SystemFileSource : FileSource
	{
		readonly string _path;

		public SystemFileSource(string file)
			: base(file)
		{
			_path = file;
		}

		internal SystemFileSource(string name, string path)
			: base(name)
		{
			_path = path ?? name;
		}

		public override Stream OpenRead()
		{
			return File.OpenRead(_path);
		}
	}
}

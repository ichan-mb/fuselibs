package com.fuse.android.views;

public class TextInnerShadow {

	private static final java.util.WeakHashMap<android.view.View, java.lang.ref.WeakReference<ShadowDrawable>> _drawables = new java.util.WeakHashMap<android.view.View, java.lang.ref.WeakReference<ShadowDrawable>>();

	public static boolean set(android.view.View view, int color, float dx, float dy, float sigma) {
		if (!(view instanceof android.widget.TextView))
			return false;
		clear(view);
		float density = view.getResources().getDisplayMetrics().density;
		ShadowDrawable drawable = new ShadowDrawable((android.widget.TextView)view, color, dx * density, dy * density, sigma * density);
		view.getOverlay().add(drawable);
		view.addOnAttachStateChangeListener(drawable);
		_drawables.put(view, new java.lang.ref.WeakReference<ShadowDrawable>(drawable));
		view.invalidate();
		return true;
	}

	public static void clear(android.view.View view) {
		java.lang.ref.WeakReference<ShadowDrawable> reference = _drawables.remove(view);
		ShadowDrawable drawable = reference != null ? reference.get() : null;
		if (drawable == null)
			return;
		view.removeOnAttachStateChangeListener(drawable);
		view.getOverlay().remove(drawable);
		drawable.release();
		view.invalidate();
	}

	private static float blurRadius(float sigma) {
		return sigma > 0.5f ? (sigma - 0.5f) / 0.57735f : 0f;
	}

	private static class ShadowDrawable extends android.graphics.drawable.Drawable implements android.view.View.OnAttachStateChangeListener {
		private final android.widget.TextView _view;
		private final int _color;
		private final float _dx;
		private final float _dy;
		private final float _radius;
		private final android.graphics.Paint _bitmapPaint = new android.graphics.Paint();
		private final android.graphics.Paint _glyphPaint = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
		private final android.graphics.Paint _shadowPaint = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
		private final android.graphics.Paint _maskPaint = new android.graphics.Paint();
		private final android.graphics.Path _glyphs = new android.graphics.Path();
		private final android.graphics.Path _line = new android.graphics.Path();
		private final android.graphics.Path _ring = new android.graphics.Path();
		private final android.graphics.Path _simplified = new android.graphics.Path();
		private final android.graphics.Path _empty = new android.graphics.Path();
		private final android.graphics.Canvas _canvas = new android.graphics.Canvas();
		private final android.graphics.Canvas _maskCanvas = new android.graphics.Canvas();

		private android.graphics.Bitmap _bitmap;
		private android.graphics.Bitmap _mask;
		private int _originX;
		private int _originY;
		private final android.graphics.RectF _bounds = new android.graphics.RectF();
		private String _lastText;
		private int _lastWidth;
		private int _lastHeight;
		private float _lastSize;
		private int _lastTypeface;
		private float _lastSpacing;
		private int _lastLines;
		private int _lastGravity;
		private int _lastMaxLines;
		private int _lastFlags;
		private int _lastPaddingLeft;
		private int _lastPaddingTop;

		ShadowDrawable(android.widget.TextView view, int color, float dx, float dy, float sigma) {
			_view = view;
			_color = color;
			_dx = dx;
			_dy = dy;
			_radius = blurRadius(sigma);
			_glyphPaint.setColor(0xff000000);
			_shadowPaint.setColor(color);
			if (_radius > 0)
				_shadowPaint.setMaskFilter(new android.graphics.BlurMaskFilter(_radius, android.graphics.BlurMaskFilter.Blur.NORMAL));
			_maskPaint.setXfermode(new android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.DST_IN));
		}

		void release() {
			if (_bitmap != null) {
				_bitmap.recycle();
				_bitmap = null;
			}
			if (_mask != null) {
				_mask.recycle();
				_mask = null;
			}
			_canvas.setBitmap(null);
			_maskCanvas.setBitmap(null);
			_glyphs.reset();
			_line.reset();
			_ring.reset();
			_simplified.reset();
			_lastText = null;
		}

		@Override
		public void onViewAttachedToWindow(android.view.View v) {
		}

		@Override
		public void onViewDetachedFromWindow(android.view.View v) {
			release();
		}

		private boolean upToDate(android.text.Layout layout, int w, int h) {
			if (_lastText == null)
				return false;
			android.text.TextPaint paint = layout.getPaint();
			int flags = (paint.isFakeBoldText() ? 1 : 0) | (paint.isAntiAlias() ? 2 : 0);
			return w == _lastWidth && h == _lastHeight
				&& paint.getTextSize() == _lastSize
				&& System.identityHashCode(paint.getTypeface()) == _lastTypeface
				&& paint.getLetterSpacing() == _lastSpacing
				&& layout.getLineCount() == _lastLines
				&& _view.getGravity() == _lastGravity
				&& _view.getMaxLines() == _lastMaxLines
				&& flags == _lastFlags
				&& _view.getCompoundPaddingLeft() == _lastPaddingLeft
				&& _view.getExtendedPaddingTop() == _lastPaddingTop
				&& _lastText.contentEquals(layout.getText());
		}

		private void remember(android.text.Layout layout, int w, int h) {
			android.text.TextPaint paint = layout.getPaint();
			_lastText = layout.getText().toString();
			_lastWidth = w;
			_lastHeight = h;
			_lastSize = paint.getTextSize();
			_lastTypeface = System.identityHashCode(paint.getTypeface());
			_lastSpacing = paint.getLetterSpacing();
			_lastLines = layout.getLineCount();
			_lastGravity = _view.getGravity();
			_lastMaxLines = _view.getMaxLines();
			_lastFlags = (paint.isFakeBoldText() ? 1 : 0) | (paint.isAntiAlias() ? 2 : 0);
			_lastPaddingLeft = _view.getCompoundPaddingLeft();
			_lastPaddingTop = _view.getExtendedPaddingTop();
		}

		private void buildGlyphs(android.text.Layout layout, int w, int h) {
			_glyphs.rewind();
			CharSequence text = layout.getText();
			String string = text.toString();
			android.text.TextPaint paint = layout.getPaint();
			int boxHeight = h - _view.getExtendedPaddingTop() - _view.getExtendedPaddingBottom();
			int offsetY = 0;
			int vertical = _view.getGravity() & android.view.Gravity.VERTICAL_GRAVITY_MASK;
			if (vertical == android.view.Gravity.BOTTOM)
				offsetY = boxHeight - layout.getHeight();
			else if (vertical == android.view.Gravity.CENTER_VERTICAL)
				offsetY = (boxHeight - layout.getHeight()) / 2;
			float originX = _view.getCompoundPaddingLeft();
			float originY = _view.getExtendedPaddingTop() + Math.max(0, offsetY);

			for (int i = 0; i < layout.getLineCount(); i++) {
				int start = layout.getLineStart(i);
				int end = layout.getLineEnd(i);
				while (end > start && text.charAt(end - 1) == '\n')
					end--;
				int from = start;
				int to = end;
				boolean ellipsis = layout.getEllipsisCount(i) > 0;
				if (ellipsis)
					to = Math.min(start + layout.getEllipsisStart(i), end);
				if (to > from) {
					_line.rewind();
					paint.getTextPath(string, from, to, 0, 0, _line);
					_glyphs.addPath(_line, originX + layout.getLineLeft(i), originY + layout.getLineBaseline(i));
				}
				if (ellipsis) {
					_line.rewind();
					float advance = paint.measureText(text, from, to);
					paint.getTextPath("\u2026", 0, 1, advance, 0, _line);
					_glyphs.addPath(_line, originX + layout.getLineLeft(i), originY + layout.getLineBaseline(i));
				}
			}

			if (android.os.Build.VERSION.SDK_INT >= 19) {
				_simplified.rewind();
				if (_simplified.op(_glyphs, _empty, android.graphics.Path.Op.UNION)) {
					_glyphs.rewind();
					_glyphs.addPath(_simplified);
				}
			}
		}

		private static android.graphics.Bitmap fit(android.graphics.Bitmap bitmap, int w, int h) {
			if (bitmap != null && bitmap.getAllocationByteCount() >= w * h * 4) {
				bitmap.reconfigure(w, h, android.graphics.Bitmap.Config.ARGB_8888);
				bitmap.eraseColor(0);
				return bitmap;
			}
			if (bitmap != null)
				bitmap.recycle();
			return android.graphics.Bitmap.createBitmap(w, h, android.graphics.Bitmap.Config.ARGB_8888);
		}

		private void rebuild(android.text.Layout layout, int w, int h) {
			buildGlyphs(layout, w, h);
			remember(layout, w, h);

			_glyphs.computeBounds(_bounds, true);
			if (_bounds.isEmpty()) {
				if (_bitmap != null)
					_bitmap.recycle();
				_bitmap = null;
				return;
			}

			int pad = (int)Math.ceil(_radius * 2) + (int)Math.ceil(Math.max(Math.abs(_dx), Math.abs(_dy))) + 3;
			_originX = (int)Math.floor(_bounds.left) - 1;
			_originY = (int)Math.floor(_bounds.top) - 1;
			int bw = (int)Math.ceil(_bounds.right) - _originX + 1;
			int bh = (int)Math.ceil(_bounds.bottom) - _originY + 1;

			_mask = fit(_mask, bw, bh);
			_maskCanvas.setBitmap(_mask);
			_maskCanvas.save();
			_maskCanvas.translate(-_originX, -_originY);
			_maskCanvas.drawPath(_glyphs, _glyphPaint);
			_maskCanvas.restore();

			_bitmap = fit(_bitmap, bw, bh);
			_canvas.setBitmap(_bitmap);
			_ring.rewind();
			_ring.setFillType(android.graphics.Path.FillType.EVEN_ODD);
			_ring.addRect(_bounds.left - pad, _bounds.top - pad, _bounds.right + pad, _bounds.bottom + pad, android.graphics.Path.Direction.CW);
			_ring.addPath(_glyphs);
			_canvas.save();
			_canvas.translate(-_originX + _dx, -_originY + _dy);
			_canvas.drawPath(_ring, _shadowPaint);
			_canvas.restore();
			_canvas.drawBitmap(_mask, 0, 0, _maskPaint);
		}

		@Override
		public void draw(android.graphics.Canvas canvas) {
			android.text.Layout layout = _view.getLayout();
			int w = _view.getWidth();
			int h = _view.getHeight();
			if (layout == null || w <= 0 || h <= 0 || layout.getText().length() == 0)
				return;
			if (!upToDate(layout, w, h))
				rebuild(layout, w, h);
			if (_bitmap != null)
				canvas.drawBitmap(_bitmap, _originX, _originY, _bitmapPaint);
		}

		@Override
		public void setAlpha(int alpha) {
		}

		@Override
		public void setColorFilter(android.graphics.ColorFilter colorFilter) {
		}

		@Override
		public int getOpacity() {
			return android.graphics.PixelFormat.TRANSLUCENT;
		}
	}
}

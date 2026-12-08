package com.fuse.android.views;

public class ViewGroup extends android.widget.FrameLayout {

	public boolean HitTestEnabled;

	private boolean _hasShadow;
	private int _shadowColor;
	private float _shadowDx;
	private float _shadowDy;
	private float _shadowSigma;
	private android.graphics.Paint _shadowPaint;
	private android.graphics.Bitmap _maskBitmap;
	private int _maskMode;

	public ViewGroup(android.content.Context context)
	{
		super(context);
		HitTestEnabled = true;
	}

	public boolean onInterceptTouchEvent(android.view.MotionEvent ev) {
		return !HitTestEnabled;
	}

	public static void UpdateChildRect(android.view.View view, int x, int y, int w, int h) {
		android.widget.FrameLayout.LayoutParams lp = new android.widget.FrameLayout.LayoutParams(w, h);
		lp.setMargins(x, y, 0, 0);
		view.setLayoutParams(lp);
	}

	private static float blurRadius(float sigma) {
		return sigma > 0.5f ? (sigma - 0.5f) / 0.57735f : 0f;
	}

	public static boolean setShadow(android.view.View view, int color, float dx, float dy, float sigma) {
		float density = view.getResources().getDisplayMetrics().density;
		if (view instanceof ViewGroup) {
			((ViewGroup)view).applyShadow(color, dx * density, dy * density, sigma * density);
			return true;
		}
		if (view instanceof android.widget.TextView) {
			((android.widget.TextView)view).setShadowLayer(blurRadius(sigma * density), dx * density, dy * density, color);
			return true;
		}
		return false;
	}

	public static boolean setBlur(android.view.View view, float sigma) {
		if (android.os.Build.VERSION.SDK_INT < 31)
			return false;
		float px = sigma * view.getResources().getDisplayMetrics().density;
		view.setRenderEffect(android.graphics.RenderEffect.createBlurEffect(px, px, android.graphics.Shader.TileMode.DECAL));
		android.view.ViewParent parent = view.getParent();
		if (parent instanceof android.view.ViewGroup)
			((android.view.ViewGroup)parent).setClipChildren(false);
		return true;
	}

	public static boolean setMask(android.view.View view, String path, int mode) {
		if (!(view instanceof ViewGroup))
			return false;
		android.graphics.Bitmap bitmap = android.graphics.BitmapFactory.decodeFile(path);
		if (bitmap == null)
			return false;
		((ViewGroup)view).applyMask(bitmap, mode);
		return true;
	}

	public static void clearMask(android.view.View view) {
		if (view instanceof ViewGroup)
			((ViewGroup)view).removeMask();
	}

	private void applyMask(android.graphics.Bitmap bitmap, int mode) {
		_maskBitmap = bitmap;
		_maskMode = mode;
		invalidate();
	}

	private void removeMask() {
		if (_maskBitmap == null)
			return;
		_maskBitmap = null;
		invalidate();
	}

	public static void setColorMatrix(android.view.View view, float[] matrix) {
		float[] values = new float[20];
		for (int i = 0; i < 20; i++)
			values[i] = (i % 5 == 4) ? matrix[i] * 255f : matrix[i];
		android.graphics.Paint paint = new android.graphics.Paint();
		paint.setColorFilter(new android.graphics.ColorMatrixColorFilter(new android.graphics.ColorMatrix(values)));
		view.setLayerType(android.view.View.LAYER_TYPE_HARDWARE, paint);
	}

	public static void clearColorMatrix(android.view.View view) {
		view.setLayerType(android.view.View.LAYER_TYPE_NONE, null);
	}

	public static void clearBlur(android.view.View view) {
		if (android.os.Build.VERSION.SDK_INT >= 31)
			view.setRenderEffect(null);
	}

	public static void clearShadow(android.view.View view) {
		if (view instanceof ViewGroup)
			((ViewGroup)view).removeShadow();
		else if (view instanceof android.widget.TextView)
			((android.widget.TextView)view).setShadowLayer(0, 0, 0, 0);
	}

	private void applyShadow(int color, float dx, float dy, float sigma) {
		_hasShadow = true;
		_shadowColor = color;
		_shadowDx = dx;
		_shadowDy = dy;
		_shadowSigma = sigma;
		_shadowPaint = null;
		updateClipping();
		invalidate();
	}

	private void removeShadow() {
		if (!_hasShadow)
			return;
		_hasShadow = false;
		_shadowPaint = null;
		invalidate();
	}

	private void updateClipping() {
		android.view.ViewParent parent = getParent();
		if (parent instanceof android.view.ViewGroup)
			((android.view.ViewGroup)parent).setClipChildren(false);
	}

	@Override
	protected void onAttachedToWindow() {
		super.onAttachedToWindow();
		if (_hasShadow)
			updateClipping();
	}

	@Override
	public void draw(android.graphics.Canvas canvas) {
		int w = getWidth();
		int h = getHeight();
		if ((!_hasShadow && _maskBitmap == null) || w <= 0 || h <= 0) {
			super.draw(canvas);
			return;
		}

		float radius = _hasShadow ? blurRadius(_shadowSigma) : 0f;
		int pad = _hasShadow ? (int)Math.ceil(radius * 2) + 1 : 0;
		android.graphics.Bitmap content = android.graphics.Bitmap.createBitmap(w + 2 * pad, h + 2 * pad, android.graphics.Bitmap.Config.ARGB_8888);
		android.graphics.Canvas contentCanvas = new android.graphics.Canvas(content);
		contentCanvas.translate(pad, pad);
		super.draw(contentCanvas);

		if (_maskBitmap != null) {
			android.graphics.Paint maskPaint = new android.graphics.Paint(android.graphics.Paint.FILTER_BITMAP_FLAG);
			android.graphics.Rect dst = new android.graphics.Rect(0, 0, w, h);
			if (_maskMode == 2) {
				maskPaint.setXfermode(new android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.MULTIPLY));
			} else {
				maskPaint.setXfermode(new android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.DST_IN));
				if (_maskMode == 1) {
					maskPaint.setColorFilter(new android.graphics.ColorMatrixColorFilter(new float[] {
						0, 0, 0, 0, 0,
						0, 0, 0, 0, 0,
						0, 0, 0, 0, 0,
						1, 0, 0, 0, 0 }));
				}
			}
			contentCanvas.drawBitmap(_maskBitmap, null, dst, maskPaint);
		}

		if (_hasShadow) {
			if (_shadowPaint == null) {
				_shadowPaint = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
				if (radius > 0)
					_shadowPaint.setMaskFilter(new android.graphics.BlurMaskFilter(radius, android.graphics.BlurMaskFilter.Blur.NORMAL));
			}

			int[] offset = new int[2];
			android.graphics.Bitmap alpha = content.extractAlpha(_shadowPaint, offset);
			android.graphics.Paint colorPaint = new android.graphics.Paint();
			colorPaint.setColor(_shadowColor);
			canvas.drawBitmap(alpha, offset[0] - pad + _shadowDx, offset[1] - pad + _shadowDy, colorPaint);
			alpha.recycle();
		}

		canvas.drawBitmap(content, -pad, -pad, null);
		content.recycle();
	}

}

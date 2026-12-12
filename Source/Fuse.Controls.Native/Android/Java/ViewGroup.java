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
	private android.graphics.ColorMatrixColorFilter _colorFilter;
	private boolean _useDrawColor;
	private int _blendMode;
	private boolean _hasRenderEffect;
	private float _softBlurSigma;
	private android.graphics.Bitmap _softBitmap;
	private android.graphics.Canvas _softCanvas;
	private static final boolean FORCE_SOFT_BLUR = false;
	private float _shadowSpread = 1f;
	private android.view.View _backdropView;
	private float _backdropSigma;
	private float[] _backdropCorners;
	private boolean _backdropCircle;
	private java.util.ArrayList<ViewGroup> _backdropListeners;
	private boolean _notifyingBackdrop;
	private int _maskMode;
	private boolean _hasInner;
	private int _innerColor;
	private float _innerDx;
	private float _innerDy;
	private float _innerSigma;
	private float[] _innerCorners;
	private float[] _innerOutline;
	private android.graphics.Bitmap _innerBitmap;
	private int _innerX;
	private int _innerY;
	private int _innerW;
	private int _innerH;
	private final android.graphics.Paint _innerPaint = new android.graphics.Paint();
	private final android.graphics.Path _innerShape = new android.graphics.Path();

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

	public static boolean setShadow(android.view.View view, int color, float dx, float dy, float sigma, float spreadScale) {
		float density = view.getResources().getDisplayMetrics().density;
		if (view instanceof ViewGroup) {
			((ViewGroup)view).applyShadow(color, dx * density, dy * density, sigma * density, spreadScale);
			return true;
		}
		if (view instanceof android.widget.TextView) {
			((android.widget.TextView)view).setShadowLayer(blurRadius(sigma * density), dx * density, dy * density, color);
			return true;
		}
		return false;
	}

	private static final String HALFTONE_AGSL =
		"uniform shader content;\n" +
		"uniform float spacing;\n" +
		"uniform float intensity;\n" +
		"uniform float smoothness;\n" +
		"uniform float dotTint;\n" +
		"uniform float paperTint;\n" +
		"uniform float density;\n" +
		"uniform float2 size;\n" +
		"half4 main(float2 fragCoord) {\n" +
		"  if (fragCoord.x < 0.0 || fragCoord.y < 0.0 || fragCoord.x >= size.x || fragCoord.y >= size.y) return half4(0.0);\n" +
		"  half4 c = content.eval(fragCoord);\n" +
		"  if (c.a <= 0.0) return half4(0.0);\n" +
		"  float2 p = fragCoord / density;\n" +
		"  float angle = 0.7853982;\n" +
		"  float ca = cos(angle);\n" +
		"  float sa = sin(angle);\n" +
		"  float2 rotTarget = float2(p.x * ca - p.y * sa, p.x * sa + p.y * ca);\n" +
		"  float2 rotFloor = (floor(rotTarget / spacing) + 0.5) * spacing;\n" +
		"  float2 target = float2(rotFloor.x * ca + rotFloor.y * sa, -rotFloor.x * sa + rotFloor.y * ca);\n" +
		"  float lum = 1.0 - dot(c.rgb * c.rgb, float3(0.299, 0.587, 0.114));\n" +
		"  float dotSize = (1.0 - sqrt(max(lum, 0.0) / 3.14159265)) * spacing * intensity;\n" +
		"  float edge = dotSize - length(p - target);\n" +
		"  float coverage = clamp(0.5 - edge * density * (1.0 / smoothness), 0.0, 1.0);\n" +
		"  half4 paper = mix(half4(1.0, 1.0, 1.0, c.a), c, paperTint);\n" +
		"  half4 dotColor = mix(half4(0.0, 0.0, 0.0, c.a), c, dotTint);\n" +
		"  half4 result = mix(paper, dotColor, coverage);\n" +
		"  return half4(result.rgb * result.a, result.a);\n" +
		"}\n";

	private static final java.util.WeakHashMap<android.view.View, android.view.View.OnLayoutChangeListener> _halftoneListeners = new java.util.WeakHashMap<android.view.View, android.view.View.OnLayoutChangeListener>();

	public static int setRenderEffects(android.view.View view, final float blurSigma, final float[] halftone) {
		android.view.View.OnLayoutChangeListener previous = _halftoneListeners.remove(view);
		if (previous != null)
			view.removeOnLayoutChangeListener(previous);
		if (halftone != null) {
			final java.lang.ref.WeakReference<android.view.View> viewRef = new java.lang.ref.WeakReference<android.view.View>(view);
			android.view.View.OnLayoutChangeListener listener = new android.view.View.OnLayoutChangeListener() {
				public void onLayoutChange(android.view.View v, int l, int t, int r, int b, int ol, int ot, int or, int ob) {
					if (r - l != or - ol || b - t != ob - ot)
						v.post(new Runnable() {
							public void run() {
								android.view.View target = viewRef.get();
								if (target != null)
									applyRenderEffects(target, blurSigma, halftone);
							}
						});
				}
			};
			_halftoneListeners.put(view, listener);
			view.addOnLayoutChangeListener(listener);
		}
		return applyRenderEffects(view, blurSigma, halftone);
	}

	private static int applyRenderEffects(android.view.View view, float blurSigma, float[] halftone) {
		int applied = 0;
		android.graphics.RenderEffect effect = null;
		float softSigma = 0f;
		if (blurSigma > 0 && (android.os.Build.VERSION.SDK_INT < 31 || FORCE_SOFT_BLUR) && view instanceof ViewGroup) {
			softSigma = blurSigma * view.getResources().getDisplayMetrics().density;
			applied |= 1;
		} else if (android.os.Build.VERSION.SDK_INT >= 31 && blurSigma > 0) {
			float px = blurSigma * view.getResources().getDisplayMetrics().density;
			effect = android.graphics.RenderEffect.createBlurEffect(px, px, android.graphics.Shader.TileMode.DECAL);
			applied |= 1;
		}
		if (android.os.Build.VERSION.SDK_INT >= 33 && halftone != null) {
			float density = view.getResources().getDisplayMetrics().density;
			android.graphics.RuntimeShader shader = new android.graphics.RuntimeShader(HALFTONE_AGSL);
			shader.setFloatUniform("spacing", halftone[0]);
			shader.setFloatUniform("intensity", halftone[1]);
			shader.setFloatUniform("smoothness", halftone[2]);
			shader.setFloatUniform("dotTint", halftone[3]);
			shader.setFloatUniform("paperTint", halftone[4]);
			shader.setFloatUniform("density", density);
			shader.setFloatUniform("size", (float)view.getWidth(), (float)view.getHeight());
			android.graphics.RenderEffect halftoneEffect = android.graphics.RenderEffect.createRuntimeShaderEffect(shader, "content");
			effect = effect == null ? halftoneEffect : android.graphics.RenderEffect.createChainEffect(halftoneEffect, effect);
			applied |= 2;
		}
		if (view instanceof ViewGroup) {
			ViewGroup group = (ViewGroup)view;
			group._hasRenderEffect = effect != null;
			group._softBlurSigma = softSigma;
			group.updateColorMode();
			group.invalidate();
		}
		if (softSigma > 0) {
			android.view.ViewParent softParent = view.getParent();
			if (softParent instanceof android.view.ViewGroup)
				((android.view.ViewGroup)softParent).setClipChildren(false);
		}
		if (effect == null)
			return applied;
		view.setRenderEffect(effect);
		android.view.ViewParent parent = view.getParent();
		if (parent instanceof android.view.ViewGroup)
			((android.view.ViewGroup)parent).setClipChildren(false);
		return applied;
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

	public static boolean setClipPath(android.view.View view, float[] outline, float width, float height, float density, boolean evenOdd) {
		if (!(view instanceof ViewGroup))
			return false;
		int w = Math.max(1, Math.round(width * density));
		int h = Math.max(1, Math.round(height * density));
		android.graphics.Path path = new android.graphics.Path();
		for (int i = 0; i + 6 < outline.length; i += 7) {
			int type = (int)outline[i];
			if (type == 0) path.moveTo(outline[i + 1] * density, outline[i + 2] * density);
			else if (type == 1) path.lineTo(outline[i + 1] * density, outline[i + 2] * density);
			else if (type == 2) path.cubicTo(outline[i + 3] * density, outline[i + 4] * density, outline[i + 5] * density, outline[i + 6] * density, outline[i + 1] * density, outline[i + 2] * density);
			else path.close();
		}
		path.setFillType(evenOdd ? android.graphics.Path.FillType.EVEN_ODD : android.graphics.Path.FillType.WINDING);
		android.graphics.Bitmap bitmap = android.graphics.Bitmap.createBitmap(w, h, android.graphics.Bitmap.Config.ARGB_8888);
		android.graphics.Canvas canvas = new android.graphics.Canvas(bitmap);
		android.graphics.Paint paint = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
		paint.setColor(0xff000000);
		canvas.drawPath(path, paint);
		((ViewGroup)view).applyMask(bitmap, 0);
		return true;
	}

	public static void clearMask(android.view.View view) {
		if (view instanceof ViewGroup)
			((ViewGroup)view).removeMask();
	}

	private void applyMask(android.graphics.Bitmap bitmap, int mode) {
		_maskBitmap = bitmap;
		_maskMode = mode;
		_silhouetteDirty = true;
		updateColorMode();
		invalidate();
	}

	private void removeMask() {
		if (_maskBitmap == null)
			return;
		_maskBitmap = null;
		updateColorMode();
		invalidate();
	}

	public static boolean setBackdrop(android.view.View view, android.view.View background, float sigma, float[] corners, boolean circle) {
		if (!(view instanceof ViewGroup))
			return false;
		((ViewGroup)view).applyBackdrop(background, sigma * view.getResources().getDisplayMetrics().density, corners, circle);
		return true;
	}

	public static void clearBackdrop(android.view.View view) {
		if (view instanceof ViewGroup)
			((ViewGroup)view).removeBackdrop();
	}

	private void applyBackdrop(android.view.View background, float sigmaPx, float[] corners, boolean circle) {
		removeBackdrop();
		_backdropView = background;
		_backdropSigma = sigmaPx;
		float density = getResources().getDisplayMetrics().density;
		_backdropCorners = new float[8];
		for (int i = 0; i < 8; i++)
			_backdropCorners[i] = corners[i] * density;
		_backdropCircle = circle;
		if (background instanceof ViewGroup) {
			ViewGroup group = (ViewGroup)background;
			if (group._backdropListeners == null)
				group._backdropListeners = new java.util.ArrayList<ViewGroup>();
			group._backdropListeners.add(this);
		}
		updateClipping();
		updateColorMode();
		invalidate();
		postInvalidateDelayed(100);
		postInvalidateDelayed(400);
		postInvalidateDelayed(1200);
	}

	private void removeBackdrop() {
		if (_backdropView == null)
			return;
		if (_backdropView instanceof ViewGroup) {
			ViewGroup group = (ViewGroup)_backdropView;
			if (group._backdropListeners != null)
				group._backdropListeners.remove(this);
		}
		_backdropView = null;
		updateColorMode();
		invalidate();
	}

	private void notifyBackdropListeners() {
		if (_backdropListeners == null || _backdropListeners.isEmpty() || _notifyingBackdrop)
			return;
		_notifyingBackdrop = true;
		try {
			for (int i = 0; i < _backdropListeners.size(); i++)
				_backdropListeners.get(i).invalidate();
		} finally {
			_notifyingBackdrop = false;
		}
	}

	@Override
	public void invalidate() {
		_silhouetteDirty = true;
		super.invalidate();
		notifyBackdropListeners();
	}

	@Override
	public void onDescendantInvalidated(android.view.View child, android.view.View target) {
		super.onDescendantInvalidated(child, target);
		notifyBackdropListeners();
	}

	private static void boxBlurPass(int[] src, int[] dst, int w, int h, int r, boolean horizontal) {
		int lines = horizontal ? h : w;
		int length = horizontal ? w : h;
		int stride = horizontal ? 1 : w;
		int div = 2 * r + 1;
		for (int line = 0; line < lines; line++) {
			int base = horizontal ? line * w : line;
			int a = 0, rr = 0, g = 0, b = 0;
			for (int i = -r; i <= r; i++) {
				int idx = Math.min(Math.max(i, 0), length - 1);
				int p = src[base + idx * stride];
				a += p >>> 24; rr += (p >> 16) & 0xff; g += (p >> 8) & 0xff; b += p & 0xff;
			}
			for (int i = 0; i < length; i++) {
				dst[base + i * stride] = ((a / div) << 24) | ((rr / div) << 16) | ((g / div) << 8) | (b / div);
				int add = src[base + Math.min(i + r + 1, length - 1) * stride];
				int sub = src[base + Math.max(i - r, 0) * stride];
				a += (add >>> 24) - (sub >>> 24);
				rr += ((add >> 16) & 0xff) - ((sub >> 16) & 0xff);
				g += ((add >> 8) & 0xff) - ((sub >> 8) & 0xff);
				b += (add & 0xff) - (sub & 0xff);
			}
		}
	}

	private int[] _blurA;
	private int[] _blurB;
	private android.graphics.Bitmap _regionBitmap;
	private android.graphics.Canvas _regionCanvas;
	private final android.graphics.Paint _regionPaint = new android.graphics.Paint(android.graphics.Paint.FILTER_BITMAP_FLAG);
	private final android.graphics.Rect _regionDst = new android.graphics.Rect();
	private final android.graphics.RectF _regionRect = new android.graphics.RectF();
	private final android.graphics.Path _regionClip = new android.graphics.Path();
	private final int[] _here = new int[2];
	private final int[] _there = new int[2];

	private void gaussianBlur(android.graphics.Bitmap bitmap, float sigma) {
		int w = bitmap.getWidth();
		int h = bitmap.getHeight();
		int boxes = 3;
		int size = (int)Math.floor(Math.sqrt(12.0 * sigma * sigma / boxes + 1.0));
		int r = Math.max(1, (size - 1) / 2);
		if (_blurA == null || _blurA.length != w * h) {
			_blurA = new int[w * h];
			_blurB = new int[w * h];
		}
		int[] a = _blurA;
		int[] b = _blurB;
		bitmap.getPixels(a, 0, w, 0, 0, w, h);
		for (int i = 0; i < a.length; i++) {
			int p = a[i];
			int alpha = p >>> 24;
			if (alpha != 255)
				a[i] = (alpha << 24) | ((((p >> 16) & 0xff) * alpha / 255) << 16) | ((((p >> 8) & 0xff) * alpha / 255) << 8) | ((p & 0xff) * alpha / 255);
		}
		for (int i = 0; i < boxes; i++) {
			boxBlurPass(a, b, w, h, r, true);
			boxBlurPass(b, a, w, h, r, false);
		}
		for (int i = 0; i < a.length; i++) {
			int p = a[i];
			int alpha = p >>> 24;
			if (alpha != 255 && alpha != 0)
				a[i] = (alpha << 24) | (Math.min(255, ((p >> 16) & 0xff) * 255 / alpha) << 16) | (Math.min(255, ((p >> 8) & 0xff) * 255 / alpha) << 8) | Math.min(255, (p & 0xff) * 255 / alpha);
		}
		bitmap.setPixels(a, 0, w, 0, 0, w, h);
	}

	private void drawBackdrop(android.graphics.Canvas canvas, int w, int h) {
		android.view.View background = _backdropView;
		if (background == null || background.getWidth() <= 0 || background.getHeight() <= 0)
			return;

		float scale = _backdropSigma >= 8f ? 0.25f : 0.5f;
		int sw = Math.max(1, Math.round(w * scale));
		int sh = Math.max(1, Math.round(h * scale));
		if (_regionBitmap == null || _regionBitmap.getWidth() != sw || _regionBitmap.getHeight() != sh) {
			if (_regionBitmap != null)
				_regionBitmap.recycle();
			_regionBitmap = android.graphics.Bitmap.createBitmap(sw, sh, android.graphics.Bitmap.Config.ARGB_8888);
			_regionCanvas = new android.graphics.Canvas(_regionBitmap);
		} else {
			_regionBitmap.eraseColor(0);
		}
		_regionCanvas.save();
		_regionCanvas.scale(sw / (float)w, sh / (float)h);
		getLocationInWindow(_here);
		background.getLocationInWindow(_there);
		_regionCanvas.translate(_there[0] - _here[0], _there[1] - _here[1]);
		background.draw(_regionCanvas);
		_regionCanvas.restore();
		gaussianBlur(_regionBitmap, Math.max(0.5f, _backdropSigma * scale));

		_regionClip.rewind();
		_regionRect.set(0, 0, w, h);
		if (_backdropCircle)
			_regionClip.addOval(_regionRect, android.graphics.Path.Direction.CW);
		else
			_regionClip.addRoundRect(_regionRect, _backdropCorners, android.graphics.Path.Direction.CW);

		_regionDst.set(0, 0, w, h);
		canvas.save();
		canvas.clipPath(_regionClip);
		canvas.drawBitmap(_regionBitmap, null, _regionDst, _regionPaint);
		canvas.restore();
	}

	public static void setColorMatrix(android.view.View view, float[] matrix) {
		float[] values = new float[20];
		for (int i = 0; i < 20; i++)
			values[i] = (i % 5 == 4) ? matrix[i] * 255f : matrix[i];
		android.graphics.ColorMatrixColorFilter filter = new android.graphics.ColorMatrixColorFilter(new android.graphics.ColorMatrix(values));
		if (view instanceof ViewGroup) {
			ViewGroup group = (ViewGroup)view;
			group._colorFilter = filter;
			group.updateColorMode();
			group.invalidate();
		} else {
			android.graphics.Paint paint = new android.graphics.Paint();
			paint.setColorFilter(filter);
			view.setLayerType(android.view.View.LAYER_TYPE_HARDWARE, paint);
		}
	}

	public static void clearColorMatrix(android.view.View view) {
		if (view instanceof ViewGroup) {
			ViewGroup group = (ViewGroup)view;
			group._colorFilter = null;
			group.updateColorMode();
			group.invalidate();
		} else {
			view.setLayerType(android.view.View.LAYER_TYPE_NONE, null);
		}
	}

	private static boolean applyBlend(android.graphics.Paint paint, int mode) {
		if (mode <= 0)
			return false;
		if (android.os.Build.VERSION.SDK_INT >= 29) {
			android.graphics.BlendMode[] modes = new android.graphics.BlendMode[] {
				null,
				android.graphics.BlendMode.MULTIPLY,
				android.graphics.BlendMode.SCREEN,
				android.graphics.BlendMode.PLUS,
				android.graphics.BlendMode.OVERLAY,
				android.graphics.BlendMode.DARKEN,
				android.graphics.BlendMode.LIGHTEN,
				android.graphics.BlendMode.COLOR_DODGE,
				android.graphics.BlendMode.COLOR_BURN,
				android.graphics.BlendMode.HARD_LIGHT,
				android.graphics.BlendMode.SOFT_LIGHT,
				android.graphics.BlendMode.DIFFERENCE,
				android.graphics.BlendMode.EXCLUSION,
				android.graphics.BlendMode.HUE,
				android.graphics.BlendMode.SATURATION,
				android.graphics.BlendMode.COLOR,
				android.graphics.BlendMode.LUMINOSITY
			};
			if (mode >= modes.length)
				return false;
			paint.setBlendMode(modes[mode]);
			return true;
		}
		android.graphics.PorterDuff.Mode[] older = new android.graphics.PorterDuff.Mode[] {
			null,
			android.graphics.PorterDuff.Mode.MULTIPLY,
			android.graphics.PorterDuff.Mode.SCREEN,
			android.graphics.PorterDuff.Mode.ADD,
			android.graphics.PorterDuff.Mode.OVERLAY,
			android.graphics.PorterDuff.Mode.DARKEN,
			android.graphics.PorterDuff.Mode.LIGHTEN
		};
		if (mode >= older.length)
			return false;
		paint.setXfermode(new android.graphics.PorterDuffXfermode(older[mode]));
		return true;
	}

	public static boolean setBlend(android.view.View view, int mode) {
		if (mode > 0 && !applyBlend(new android.graphics.Paint(), mode))
			return false;
		if (view instanceof ViewGroup) {
			ViewGroup group = (ViewGroup)view;
			group._blendMode = mode;
			group.updateColorMode();
			group.invalidate();
		} else {
			android.graphics.Paint paint = new android.graphics.Paint();
			if (applyBlend(paint, mode))
				view.setLayerType(android.view.View.LAYER_TYPE_HARDWARE, paint);
			else
				view.setLayerType(android.view.View.LAYER_TYPE_NONE, null);
		}
		return true;
	}

	private void updateColorMode() {
		android.graphics.Paint blendPaint = new android.graphics.Paint();
		boolean blended = applyBlend(blendPaint, _blendMode);
		if (_colorFilter == null && !blended) {
			_useDrawColor = false;
			setLayerType(LAYER_TYPE_NONE, null);
		} else {
			boolean overflowing = _hasShadow || _maskBitmap != null || _backdropView != null || _hasRenderEffect || _softBlurSigma > 0;
			if (overflowing && _colorFilter != null) {
				_useDrawColor = true;
				setLayerType(LAYER_TYPE_NONE, null);
			} else {
				_useDrawColor = false;
				android.graphics.Paint paint = new android.graphics.Paint();
				paint.setColorFilter(_colorFilter);
				if (blended)
					applyBlend(paint, _blendMode);
				setLayerType(LAYER_TYPE_HARDWARE, paint);
			}
		}
		if (_hasShadow || _hasInner || _maskBitmap != null || _backdropView != null || _useDrawColor || _softBlurSigma > 0)
			setWillNotDraw(false);
	}

	public static void clearBlur(android.view.View view) {
		if (view instanceof ViewGroup) {
			ViewGroup group = (ViewGroup)view;
			group._hasRenderEffect = false;
			group._softBlurSigma = 0;
			group.updateColorMode();
			group.invalidate();
		}
		if (android.os.Build.VERSION.SDK_INT >= 31)
			view.setRenderEffect(null);
	}

	public static void clearShadow(android.view.View view) {
		if (view instanceof ViewGroup)
			((ViewGroup)view).removeShadow();
		else if (view instanceof android.widget.TextView)
			((android.widget.TextView)view).setShadowLayer(0, 0, 0, 0);
	}

	private void applyShadow(int color, float dx, float dy, float sigma, float spreadScale) {
		_hasShadow = true;
		_shadowSpread = spreadScale;
		_shadowColor = color;
		_shadowDx = dx;
		_shadowDy = dy;
		_shadowSigma = sigma;
		_shadowPaint = null;
		dropShadowCache();
		updateClipping();
		updateColorMode();
		invalidate();
	}

	private void removeShadow() {
		if (!_hasShadow)
			return;
		_hasShadow = false;
		_shadowPaint = null;
		dropShadowCache();
		updateColorMode();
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

	private android.graphics.Bitmap _contentBitmap;
	private android.graphics.Canvas _contentCanvas;
	private android.graphics.Bitmap _shadowAlpha;
	private int _shadowAlphaX;
	private int _shadowAlphaY;
	private final android.graphics.Paint _maskPaint = new android.graphics.Paint(android.graphics.Paint.FILTER_BITMAP_FLAG);
	private final android.graphics.Paint _shadowDrawPaint = new android.graphics.Paint();
	private final android.graphics.Paint _contentPaint = new android.graphics.Paint();
	private final android.graphics.Rect _maskDst = new android.graphics.Rect();
	private final int[] _extractOffset = new int[2];

	public static boolean setInnerShadow(android.view.View view, int color, float dx, float dy, float sigma, float[] corners, float[] outline) {
		if (!(view instanceof ViewGroup))
			return false;
		ViewGroup group = (ViewGroup)view;
		float density = view.getResources().getDisplayMetrics().density;
		group._hasInner = true;
		group._innerColor = color;
		group._innerDx = dx * density;
		group._innerDy = dy * density;
		group._innerSigma = sigma * density;
		group._innerCorners = new float[8];
		for (int i = 0; i < 8; i++)
			group._innerCorners[i] = corners[i] * density;
		group._innerOutline = outline;
		if (outline != null)
			for (int i = 0; i < outline.length; i++)
				if (i % 7 != 0)
					outline[i] *= density;
		group.dropInnerCache();
		group.setWillNotDraw(false);
		group.invalidate();
		return true;
	}

	public static void clearInnerShadow(android.view.View view) {
		if (!(view instanceof ViewGroup))
			return;
		ViewGroup group = (ViewGroup)view;
		if (!group._hasInner)
			return;
		group._hasInner = false;
		group.dropInnerCache();
		group.invalidate();
	}

	private void dropInnerCache() {
		if (_innerBitmap != null) {
			_innerBitmap.recycle();
			_innerBitmap = null;
		}
	}

	private void buildInnerShape(int w, int h) {
		_innerShape.rewind();
		android.graphics.RectF rect = new android.graphics.RectF(0, 0, w, h);
		if (_innerOutline != null) {
			for (int i = 0; i + 6 < _innerOutline.length; i += 7) {
				int type = (int)_innerOutline[i];
				float x = _innerOutline[i + 1];
				float y = _innerOutline[i + 2];
				if (type == 0)
					_innerShape.moveTo(x, y);
				else if (type == 1)
					_innerShape.lineTo(x, y);
				else if (type == 2)
					_innerShape.cubicTo(_innerOutline[i + 3], _innerOutline[i + 4], _innerOutline[i + 5], _innerOutline[i + 6], x, y);
				else
					_innerShape.close();
			}
		} else {
			float limit = Math.min(w, h) / 2f;
			float[] c = new float[8];
			for (int i = 0; i < 8; i++)
				c[i] = Math.min(_innerCorners[i], limit);
			_innerShape.addRoundRect(rect, c, android.graphics.Path.Direction.CW);
		}
	}

	private void ensureInner(int w, int h) {
		if (_innerBitmap != null && _innerW == w && _innerH == h)
			return;
		dropInnerCache();
		float radius = blurRadius(_innerSigma);
		int pad = (int)Math.ceil(radius * 2) + (int)Math.ceil(Math.max(Math.abs(_innerDx), Math.abs(_innerDy))) + 3;
		buildInnerShape(w, h);
		android.graphics.Bitmap outside = android.graphics.Bitmap.createBitmap(w + 2 * pad, h + 2 * pad, android.graphics.Bitmap.Config.ALPHA_8);
		android.graphics.Canvas canvas = new android.graphics.Canvas(outside);
		canvas.translate(pad, pad);
		android.graphics.Path ring = new android.graphics.Path();
		ring.setFillType(android.graphics.Path.FillType.EVEN_ODD);
		ring.addRect(-pad, -pad, w + pad, h + pad, android.graphics.Path.Direction.CW);
		ring.addPath(_innerShape);
		android.graphics.Paint fill = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
		fill.setColor(0xff000000);
		canvas.drawPath(ring, fill);
		android.graphics.Paint blur = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
		if (radius > 0)
			blur.setMaskFilter(new android.graphics.BlurMaskFilter(radius, android.graphics.BlurMaskFilter.Blur.NORMAL));
		int[] offset = new int[2];
		_innerBitmap = outside.extractAlpha(blur, offset);
		outside.recycle();
		_innerX = offset[0] - pad;
		_innerY = offset[1] - pad;
		_innerW = w;
		_innerH = h;
	}

	private void drawInnerShadow(android.graphics.Canvas canvas, int w, int h) {
		ensureInner(w, h);
		_innerPaint.setColor(_innerColor);
		canvas.save();
		canvas.clipPath(_innerShape);
		canvas.drawBitmap(_innerBitmap, _innerX + _innerDx, _innerY + _innerDy, _innerPaint);
		canvas.restore();
	}

	private void dropShadowCache() {
		if (_shadowAlpha != null) {
			_shadowAlpha.recycle();
			_shadowAlpha = null;
		}
	}

	private void releaseDrawCaches() {
		if (_contentBitmap != null) {
			_contentBitmap.recycle();
			_contentBitmap = null;
			_contentCanvas = null;
		}
		if (_shadowAlpha != null) {
			_shadowAlpha.recycle();
			_shadowAlpha = null;
		}
		if (_regionBitmap != null) {
			_regionBitmap.recycle();
			_regionBitmap = null;
		}
		dropInnerCache();
		if (_softBitmap != null) {
			_softBitmap.recycle();
			_softBitmap = null;
			_softCanvas = null;
		}
		_blurA = null;
		_blurB = null;
	}

	@Override
	protected void onDetachedFromWindow() {
		super.onDetachedFromWindow();
		releaseDrawCaches();
	}

	private boolean _silhouetteDirty = true;

	@Override
	protected void onSizeChanged(int w, int h, int oldw, int oldh) {
		super.onSizeChanged(w, h, oldw, oldh);
		_silhouetteDirty = true;
		dropInnerCache();
	}

	@Override
	protected void onLayout(boolean changed, int left, int top, int right, int bottom) {
		super.onLayout(changed, left, top, right, bottom);
		if (changed)
			_silhouetteDirty = true;
	}

	@Override
	public void onViewAdded(android.view.View child) {
		super.onViewAdded(child);
		_silhouetteDirty = true;
	}

	@Override
	public void onViewRemoved(android.view.View child) {
		super.onViewRemoved(child);
		_silhouetteDirty = true;
	}

	private void renderContent(int w, int h, int pad, boolean applyMask) {
		int bw = w + 2 * pad;
		int bh = h + 2 * pad;
		if (_contentBitmap == null || _contentBitmap.getWidth() != bw || _contentBitmap.getHeight() != bh) {
			if (_contentBitmap != null)
				_contentBitmap.recycle();
			_contentBitmap = android.graphics.Bitmap.createBitmap(bw, bh, android.graphics.Bitmap.Config.ARGB_8888);
			_contentCanvas = new android.graphics.Canvas(_contentBitmap);
		} else {
			_contentBitmap.eraseColor(0);
		}

		_contentCanvas.save();
		_contentCanvas.translate(pad, pad);
		super.draw(_contentCanvas);
		_contentCanvas.restore();

		if (applyMask && _maskBitmap != null) {
			_maskDst.set(pad, pad, pad + w, pad + h);
			_maskPaint.setColorFilter(null);
			if (_maskMode == 2) {
				_maskPaint.setXfermode(new android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.MULTIPLY));
			} else {
				_maskPaint.setXfermode(new android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.DST_IN));
				if (_maskMode == 1) {
					_maskPaint.setColorFilter(new android.graphics.ColorMatrixColorFilter(new float[] {
						0, 0, 0, 0, 0,
						0, 0, 0, 0, 0,
						0, 0, 0, 0, 0,
						1, 0, 0, 0, 0 }));
				}
			}
			_contentCanvas.drawBitmap(_maskBitmap, null, _maskDst, _maskPaint);
		}
	}

	private void ensureShadow(int w, int h, int pad, float radius) {
		if (_shadowAlpha != null && !_silhouetteDirty)
			return;

		renderContent(w, h, pad, true);
		if (_shadowAlpha != null)
			_shadowAlpha.recycle();
		if (_shadowPaint == null) {
			_shadowPaint = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
			if (radius > 0)
				_shadowPaint.setMaskFilter(new android.graphics.BlurMaskFilter(radius, android.graphics.BlurMaskFilter.Blur.NORMAL));
		}
		android.graphics.Bitmap alpha = _contentBitmap.extractAlpha(_shadowPaint, _extractOffset);
		_shadowAlphaX = _extractOffset[0];
		_shadowAlphaY = _extractOffset[1];
		if (_shadowSpread > 1.001f) {
			android.graphics.Bitmap scaled = android.graphics.Bitmap.createBitmap(alpha.getWidth(), alpha.getHeight(), android.graphics.Bitmap.Config.ARGB_8888);
			android.graphics.Paint scalePaint = new android.graphics.Paint();
			scalePaint.setColor(_shadowColor | 0xff000000);
			scalePaint.setColorFilter(new android.graphics.ColorMatrixColorFilter(new float[] {
				1, 0, 0, 0, 0,
				0, 1, 0, 0, 0,
				0, 0, 1, 0, 0,
				0, 0, 0, _shadowSpread, 0 }));
			new android.graphics.Canvas(scaled).drawBitmap(alpha, 0, 0, scalePaint);
			alpha.recycle();
			_shadowAlpha = scaled;
		} else {
			_shadowAlpha = alpha;
		}
		_silhouetteDirty = false;
		if (_contentBitmap != null && _maskBitmap == null && !_useDrawColor) {
			_contentBitmap.recycle();
			_contentBitmap = null;
			_contentCanvas = null;
		}
	}

	private void drawSoftBlurred(android.graphics.Canvas canvas, int pad) {
		int bw = _contentBitmap.getWidth();
		int bh = _contentBitmap.getHeight();
		float scale = _softBlurSigma >= 8f ? 0.25f : 0.5f;
		int sw = Math.max(1, Math.round(bw * scale));
		int sh = Math.max(1, Math.round(bh * scale));
		if (_softBitmap == null || _softBitmap.getWidth() != sw || _softBitmap.getHeight() != sh) {
			if (_softBitmap != null)
				_softBitmap.recycle();
			_softBitmap = android.graphics.Bitmap.createBitmap(sw, sh, android.graphics.Bitmap.Config.ARGB_8888);
			_softCanvas = new android.graphics.Canvas(_softBitmap);
		} else {
			_softBitmap.eraseColor(0);
		}
		_softCanvas.save();
		_softCanvas.scale(sw / (float)bw, sh / (float)bh);
		_softCanvas.drawBitmap(_contentBitmap, 0, 0, _regionPaint);
		_softCanvas.restore();
		gaussianBlur(_softBitmap, Math.max(0.5f, _softBlurSigma * scale));
		_regionDst.set(0, 0, bw, bh);
		canvas.save();
		canvas.translate(-pad, -pad);
		canvas.drawBitmap(_softBitmap, null, _regionDst, _contentPaint);
		canvas.restore();
	}

	@Override
	public void draw(android.graphics.Canvas canvas) {
		drawEffects(canvas);
		int w = getWidth();
		int h = getHeight();
		if (_hasInner && w > 0 && h > 0)
			drawInnerShadow(canvas, w, h);
	}

	private void drawEffects(android.graphics.Canvas canvas) {
		int w = getWidth();
		int h = getHeight();
		if (_backdropView != null && w > 0 && h > 0)
			drawBackdrop(canvas, w, h);
		if ((!_hasShadow && _maskBitmap == null && !_useDrawColor && _softBlurSigma <= 0) || w <= 0 || h <= 0) {
			super.draw(canvas);
			return;
		}

		float radius = _hasShadow ? blurRadius(_shadowSigma) : 0f;
		int pad = _hasShadow ? (int)Math.ceil(radius * 2) + 1 : 0;
		if (_softBlurSigma > 0)
			pad = Math.max(pad, (int)Math.ceil(_softBlurSigma * 3) + 1);

		if (_hasShadow) {
			ensureShadow(w, h, pad, radius);
			float shadowX = _shadowAlphaX - pad + _shadowDx;
			float shadowY = _shadowAlphaY - pad + _shadowDy;
			if (_shadowSpread > 1.001f) {
				_shadowDrawPaint.setColor(0xff000000);
				_shadowDrawPaint.setAlpha(android.graphics.Color.alpha(_shadowColor));
			} else {
				_shadowDrawPaint.setColor(_shadowColor);
			}
			canvas.drawBitmap(_shadowAlpha, shadowX, shadowY, _shadowDrawPaint);
		}

		if (_maskBitmap == null && !_useDrawColor && _softBlurSigma <= 0) {
			super.draw(canvas);
			return;
		}

		renderContent(w, h, pad, true);
		if (_useDrawColor && _colorFilter != null)
			_contentPaint.setColorFilter(_colorFilter);
		else
			_contentPaint.setColorFilter(null);
		if (_softBlurSigma > 0)
			drawSoftBlurred(canvas, pad);
		else
			canvas.drawBitmap(_contentBitmap, -pad, -pad, _contentPaint);
	}

}

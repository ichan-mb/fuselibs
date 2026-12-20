package com.fuse.android.views;

import android.view.animation.Interpolator;
import android.widget.FrameLayout;
import android.view.View;
import android.view.ViewGroup;
import android.view.MotionEvent;

public class FuseScrollView extends FrameLayout implements ScrollEventHandler {

	private VerticalScrollView _verticalScrollView = null;
	private HorizontalScrollView _horizontalScrollView = null;
	private ViewGroup _currentScrollView = null;
	private boolean _isHorizontal = false;
	private boolean isScrolling = true;
	private android.widget.FrameLayout _container;

	public FuseScrollView(android.content.Context context) {
		super(context);
		_currentScrollView = _verticalScrollView = new VerticalScrollView(context);
		_currentScrollView.setClipChildren(false);
		_currentScrollView.setClipToPadding(false);
		_verticalScrollView.setScrollEventHandler(this);
		addView(_currentScrollView);
		setupContainer();
	}

	public void onScrollChanged(int x, int y, int oldX, int oldY) {
		if (_scrollEventHandler != null)
			_scrollEventHandler.onScrollChanged(x, y, oldX, oldY);
	}

	ScrollEventHandler _scrollEventHandler;

	public void setScrollEventHandler(ScrollEventHandler scrollEventHandler) {
		_scrollEventHandler = scrollEventHandler;
	}

	FlingTargetHandler _flingTargetHandler;

	public void setFlingTargetHandler(FlingTargetHandler handler) {
		_flingTargetHandler = handler;
	}

	boolean hasFlingTargetHandler() {
		return _flingTargetHandler != null;
	}

	boolean flingTarget(int velocityX, int velocityY, int proposedX, int proposedY) {
		return _flingTargetHandler != null && _flingTargetHandler.onFling(velocityX, velocityY, proposedX, proposedY);
	}

	int _snapX;
	int _snapY;

	public void setSnapTarget(int x, int y) {
		_snapX = x;
		_snapY = y;
	}

	boolean _snapMarked;

	public void markSnapTarget(boolean marked) {
		_snapMarked = marked;
	}

	public boolean snapTargetMarked() {
		return _snapMarked;
	}

	int snapX() { return _snapX; }
	int snapY() { return _snapY; }

	static double flingDistance(android.content.Context context, int velocity) {
		float density = context.getResources().getDisplayMetrics().density;
		float friction = android.view.ViewConfiguration.getScrollFriction();
		float physicalCoeff = android.hardware.SensorManager.GRAVITY_EARTH * 39.37f * density * 160.0f * 0.84f;
		double decelerationRate = Math.log(0.78) / Math.log(0.9);
		double l = Math.log(0.35f * Math.abs(velocity) / (friction * physicalCoeff));
		return friction * physicalCoeff * Math.exp(decelerationRate / (decelerationRate - 1.0) * l);
	}

	static long flingDuration(int distance, int velocity) {
		double seconds = 2.0 * Math.abs(distance) / Math.max(1.0, Math.abs(velocity));
		return Math.max(120L, Math.min(900L, (long)(seconds * 1000.0)));
	}

	ScrollInteractionEventHandler _scrollInteractionHandler;

	public void setScrollInteractionEventHandler(ScrollInteractionEventHandler scrollInteractionHandler) {
		_scrollInteractionHandler = scrollInteractionHandler;
	}

	public void setIsHorizontal(boolean isHorizontal) {
		if (_isHorizontal == isHorizontal)
			return;

		_isHorizontal = isHorizontal;

		removeView(_currentScrollView);

		View[] content = getContent();
		if (_isHorizontal) {
			if (_horizontalScrollView == null) {
				_horizontalScrollView = new HorizontalScrollView(getContext());
				_horizontalScrollView.setScrollEventHandler(this);
				_horizontalScrollView.setClipChildren(false);
				_horizontalScrollView.setClipToPadding(false);
			}
			_currentScrollView = _horizontalScrollView;
		} else {
			_currentScrollView = _verticalScrollView;
		}

		addView(_currentScrollView);
		setContent(content);
	}

	View[] getContent() {
		int childCount = _currentScrollView.getChildCount();
		View[] content = new View[childCount];
		for (int i = 0; i < childCount; i++) {
			content[i] = _currentScrollView.getChildAt(i);
		}
		_currentScrollView.removeAllViews();
		return content;
	}

	void setContent(View[] content) {
		for (View view : content) {
			_currentScrollView.addView(view);
		}
	}

	@Override
	public void addView(View child, ViewGroup.LayoutParams params) {
		if (child == _currentScrollView) {
			super.addView(child, params);
		} else {
			_container.addView(child, params);
		}
	}

	@Override
	public void addView(View child, int index) {
		if (_currentScrollView == child) {
			super.addView(child, index);
		} else {
			_container.addView(child, index);
		}

	}

	@Override
	public void addView(View child) {
		if (child == _currentScrollView) {
			super.addView(child);
		} else {
			_container.addView(child);
		}
	}

	@Override
	public void addView(View child, int width, int height) {
		if (_currentScrollView == child) {
			super.addView(child, width, height);
		} else {
			_container.addView(child, width, height);
		}
	}

	@Override
	public void removeView(View view) {
		if (_currentScrollView == view) {
			super.removeView(view);
		} else {
			_container.removeView(view);
		}
	}

	/*@Override
	public void removeViewAt(int index) {
		_currentScrollView.removeViewAt(index);
	}*/

	@Override
	public void setScrollX(int value) {
		_currentScrollView.setScrollX(value);
	}

	@Override
	public void setScrollY(int value) {
		_currentScrollView.setScrollY(value);
	}

	@Override
	public void setLayoutParams(ViewGroup.LayoutParams params) {
		super.setLayoutParams(params);
		//_currentScrollView.setLayoutParams(new ViewGroup.LayoutParams(params));
	}

	@Override
	public boolean onInterceptTouchEvent(MotionEvent ev) {
		_currentScrollView.onInterceptTouchEvent(ev);
		return true;
	}

	@Override
	public boolean dispatchTouchEvent(MotionEvent ev) {
		_currentScrollView.dispatchTouchEvent(ev);
		return super.dispatchTouchEvent(ev);
	}

	@Override
	public boolean onTouchEvent(MotionEvent ev) {
		if (this.isScrolling) {
			if (_scrollInteractionHandler != null) {
				if (ev.getAction() == MotionEvent.ACTION_DOWN)
					_scrollInteractionHandler.onInteractionChanged(true);
				else if (ev.getAction() == MotionEvent.ACTION_UP || ev.getAction() == MotionEvent.ACTION_CANCEL)
					_scrollInteractionHandler.onInteractionChanged(false);
			}
			return _currentScrollView.onTouchEvent(ev);
		} else {
			return super.onTouchEvent(ev);
		}
	}

	public void smoothScrollTo(int x, int y) {
		if (_currentScrollView instanceof VerticalScrollView)
			((VerticalScrollView)_currentScrollView).smoothScrollTo(x, y);
		else
			((HorizontalScrollView)_currentScrollView).smoothScrollTo(x, y);
	}

	public void setScrolling(boolean isScrolling) {
        this.isScrolling = isScrolling;
    }

	public void setDisableBounceStart(boolean disableBounceStart) {
		if (_currentScrollView instanceof VerticalScrollView)
			((VerticalScrollView)_currentScrollView).setDisableBounceStart(!disableBounceStart);
		else
			((HorizontalScrollView)_currentScrollView).setDisableBounceStart(!disableBounceStart);
	}

	public void setDisableBounceEnd(boolean disableBounceEnd) {
		if (_currentScrollView instanceof VerticalScrollView)
			((VerticalScrollView)_currentScrollView).setDisableBounceEnd(!disableBounceEnd);
		else
			((HorizontalScrollView)_currentScrollView).setDisableBounceEnd(!disableBounceEnd);
	}

	private void setupContainer() {
		_container = new android.widget.FrameLayout(com.fuse.Activity.getRootActivity());
		_container.setFocusable(true);
		_container.setFocusableInTouchMode(true);
		_container.setClipChildren(false);
		_container.setClipToPadding(false);
		if (_currentScrollView instanceof VerticalScrollView)
			_container.setLayoutParams(new android.widget.LinearLayout.LayoutParams(android.view.ViewGroup.LayoutParams.MATCH_PARENT, android.view.ViewGroup.LayoutParams.WRAP_CONTENT));
		else
			_container.setLayoutParams(new android.widget.LinearLayout.LayoutParams(android.view.ViewGroup.LayoutParams.WRAP_CONTENT, android.view.ViewGroup.LayoutParams.MATCH_PARENT));
		_currentScrollView.addView(_container);
	}

	public static class DefaultQuartOutInterpolator implements Interpolator {

		@Override
		public float getInterpolation(float input) {
			return (float) (1.0f - Math.pow(1 - input, 4));
		}
	}

	public interface OnOverScrollListener {
		/**
		 * @param fromStart LTR, the left is start; RTL, the right is start.
		 */
		void onOverScrolling(boolean fromStart, int overScrolledDistance);
	}
}
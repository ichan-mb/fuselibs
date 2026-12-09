#import "InnerShadowView.h"

@implementation InnerShadowView
{
	CAShapeLayer* _shadowLayer;
	CAShapeLayer* _maskLayer;
}

- (instancetype)init
{
	self = [super initWithFrame:CGRectZero];
	if (self)
	{
		self.userInteractionEnabled = NO;
		self.backgroundColor = [UIColor clearColor];
		self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		_shadowLayer = [CAShapeLayer layer];
		_shadowLayer.fillRule = kCAFillRuleEvenOdd;
		_shadowLayer.fillColor = [UIColor blackColor].CGColor;
		_maskLayer = [CAShapeLayer layer];
		_maskLayer.fillColor = [UIColor blackColor].CGColor;
		[self.layer addSublayer:_shadowLayer];
		self.layer.mask = _maskLayer;
	}
	return self;
}

- (CGPathRef)newShapePath:(CGRect)rect
{
	CGMutablePathRef path = CGPathCreateMutable();
	if (self.outline != nil)
	{
		NSUInteger count = self.outline.count / 7;
		for (NSUInteger i = 0; i < count; i++)
		{
			NSUInteger o = i * 7;
			int type = [self.outline[o] intValue];
			CGPoint to = CGPointMake([self.outline[o + 1] floatValue], [self.outline[o + 2] floatValue]);
			if (type == 0)
				CGPathMoveToPoint(path, NULL, to.x, to.y);
			else if (type == 1)
				CGPathAddLineToPoint(path, NULL, to.x, to.y);
			else if (type == 2)
				CGPathAddCurveToPoint(path, NULL, [self.outline[o + 3] floatValue], [self.outline[o + 4] floatValue], [self.outline[o + 5] floatValue], [self.outline[o + 6] floatValue], to.x, to.y);
			else
				CGPathCloseSubpath(path);
		}
		return path;
	}
	CGFloat limit = MIN(rect.size.width, rect.size.height) / 2;
	CGFloat tl = MIN(self.topLeft, limit), tr = MIN(self.topRight, limit), br = MIN(self.bottomRight, limit), bl = MIN(self.bottomLeft, limit);
	CGFloat minX = CGRectGetMinX(rect), maxX = CGRectGetMaxX(rect), minY = CGRectGetMinY(rect), maxY = CGRectGetMaxY(rect);
	CGPathMoveToPoint(path, NULL, minX + tl, minY);
	CGPathAddLineToPoint(path, NULL, maxX - tr, minY);
	CGPathAddArcToPoint(path, NULL, maxX, minY, maxX, minY + tr, tr);
	CGPathAddLineToPoint(path, NULL, maxX, maxY - br);
	CGPathAddArcToPoint(path, NULL, maxX, maxY, maxX - br, maxY, br);
	CGPathAddLineToPoint(path, NULL, minX + bl, maxY);
	CGPathAddArcToPoint(path, NULL, minX, maxY, minX, maxY - bl, bl);
	CGPathAddLineToPoint(path, NULL, minX, minY + tl);
	CGPathAddArcToPoint(path, NULL, minX, minY, minX + tl, minY, tl);
	CGPathCloseSubpath(path);
	return path;
}

- (void)apply
{
	CGRect bounds = self.bounds;
	CGFloat reach = self.radius * 3 + MAX(fabs(self.shadowOffsetValue.width), fabs(self.shadowOffsetValue.height)) + 8;
	CGPathRef shape = [self newShapePath:bounds];
	CGMutablePathRef ring = CGPathCreateMutable();
	CGPathAddRect(ring, NULL, CGRectInset(bounds, -reach, -reach));
	CGPathAddPath(ring, NULL, shape);

	[CATransaction begin];
	[CATransaction setDisableActions:YES];
	_shadowLayer.frame = bounds;
	_shadowLayer.path = ring;
	_maskLayer.frame = bounds;
	_maskLayer.path = shape;
	CGColorRef color = CGColorCreateSRGB(self.red, self.green, self.blue, 1.0);
	_shadowLayer.shadowColor = color;
	CGColorRelease(color);
	_shadowLayer.shadowOpacity = self.shadowAlpha;
	_shadowLayer.shadowOffset = self.shadowOffsetValue;
	_shadowLayer.shadowRadius = self.radius;
	[CATransaction commit];

	CGPathRelease(ring);
	CGPathRelease(shape);
}

- (void)layoutSubviews
{
	[super layoutSubviews];
	[self apply];
}

@end

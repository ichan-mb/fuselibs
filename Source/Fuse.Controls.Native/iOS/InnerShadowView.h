#import <UIKit/UIKit.h>

@interface InnerShadowView : UIView

@property (nonatomic) CGFloat red;
@property (nonatomic) CGFloat green;
@property (nonatomic) CGFloat blue;
@property (nonatomic) CGFloat shadowAlpha;
@property (nonatomic) CGSize shadowOffsetValue;
@property (nonatomic) CGFloat radius;
@property (nonatomic) CGFloat topLeft;
@property (nonatomic) CGFloat topRight;
@property (nonatomic) CGFloat bottomRight;
@property (nonatomic) CGFloat bottomLeft;
@property (nonatomic) BOOL isCircle;

- (instancetype)init;
- (void)apply;

@end

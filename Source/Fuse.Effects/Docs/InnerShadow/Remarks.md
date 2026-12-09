The shadow is drawn over the element's colour and inside its silhouette. `Angle` is the direction the light comes from, like in @DropShadow: with the default `90` the shadow falls along the top edge.

## Native views

On iOS and Android, which render with native views by default, `InnerShadow` follows the outline of @Rectangle (including `CornerRadius`), @Circle, @Ellipse, @Arc, @Star, @RegularPolygon, @Path and @Curve, and treats @Panel (and the panels built on it, such as @StackPanel and @Grid) as a plain rectangle. The shadow follows the shape's fill, not its stroke. On any other element, such as @Text or @Image, a diagnostic reports that the effect is not supported in native views. In graphic mode it works on any element and follows the element's alpha.

The shadow is drawn above the element's own colour. On a panel with children, children added to the native view later can be drawn over it.

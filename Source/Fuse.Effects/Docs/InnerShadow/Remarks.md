The shadow is drawn over the element's colour and inside its silhouette. `Angle` is the direction the light comes from, like in @DropShadow: with the default `90` the shadow falls along the top edge.

## Native views

On iOS and Android, which render with native views by default, `InnerShadow` works on @Rectangle (including `CornerRadius`) and @Circle. On any other element a diagnostic reports that the effect is not supported in native views. In graphic mode it works on any element and follows the element's alpha.

The shadow is drawn above the element's own colour. On a panel with children, children added to the native view later can be drawn over it.

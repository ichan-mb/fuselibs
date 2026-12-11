`ShaderEffect` runs GLSL ES 1.00 and only renders in graphic mode, so put the element inside a @GraphicsView. In native views it reports that it is not supported.

The shader is the body of a fragment shader. These are already declared:

| Name | Type | Meaning |
|---|---|---|
| `uTexture` | `sampler2D` | The element as it is drawn, premultiplied |
| `uSize` | `vec2` | The size of the element in points |
| `uTime` | `float` | Seconds since the effect was rooted, moving only when `Animated` is true |
| `uParam` | `vec4` | The `Param` property |
| `vUV` | `vec2` | The position in the element, from `0` to `1` |

Define `vec4 effect(vec2 uv)` and return a premultiplied colour. Sampling outside the element gives transparent pixels, so clamp `uv` when you do not want that.

A shader that does not compile is reported once, and the element is then drawn without the effect.

Leave `Animated` off unless the shader uses `uTime`: an animated effect redraws the element on every frame.

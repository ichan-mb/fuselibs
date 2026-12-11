Bend an image with a wave. The shader is written as the content of the effect, and `uParam` carries the numbers.

```xml
<GraphicsView>
	<Image File="photo.png" Width="160" Height="100">
		<ShaderEffect Param="0.04, 18, 0, 0">
			vec4 effect(vec2 uv) {
				uv.x += uParam.x * sin(uv.y * uParam.y);
				return texture2D(uTexture, uv);
			}
		</ShaderEffect>
	</Image>
</GraphicsView>
```

Set `Animated` to use `uTime`, which counts the seconds since the effect was rooted.

```xml
<ShaderEffect Animated="true" Param="0.03, 20, 4, 0">
	vec4 effect(vec2 uv) {
		float t = uTime * uParam.z;
		uv += uParam.x * vec2(sin(uv.y * uParam.y + t), cos(uv.x * uParam.y + t));
		return texture2D(uTexture, uv);
	}
</ShaderEffect>
```

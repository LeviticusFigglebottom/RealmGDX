#pragma once
// WebView: the reference package ships without the Ultralight DLLs, so its WebView is permanently disabled
// ("WebView disabled: Ultralight DLLs not found next to the executable"). This stand-in reproduces that state:
// the full API exists (so scripts and scenes load), is_available() is false, nothing renders.
#include <godot_cpp/classes/control.hpp>
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/texture2d.hpp>

namespace godot {
class WebView : public Control {
	GDCLASS(WebView, Control)
	String url, backdrop_selector;
	bool transparent = false, effects_enabled = true;
	float backdrop_blur = 0.0f, curvature = 0.0f, content_rotation = 0.0f;
	Vector2 content_offset, content_scale = Vector2(1, 1);
protected:
	static void _bind_methods();
public:
	void set_url(const String &p) { url = p; }
	String get_url() const { return url; }
	void set_transparent(bool p) { transparent = p; }
	bool is_transparent() const { return transparent; }
	void set_backdrop_selector(const String &p) { backdrop_selector = p; }
	String get_backdrop_selector() const { return backdrop_selector; }
	void set_backdrop_blur(float p) { backdrop_blur = p; }
	float get_backdrop_blur() const { return backdrop_blur; }
	void set_effects_enabled(bool p) { effects_enabled = p; }
	bool is_effects_enabled() const { return effects_enabled; }
	void set_curvature(float p) { curvature = p; }
	float get_curvature() const { return curvature; }
	void set_content_offset(const Vector2 &p) { content_offset = p; }
	Vector2 get_content_offset() const { return content_offset; }
	void set_content_rotation(float p) { content_rotation = p; }
	float get_content_rotation() const { return content_rotation; }
	void set_content_scale(const Vector2 &p) { content_scale = p; }
	Vector2 get_content_scale() const { return content_scale; }
	void load_html(const String &, const String &) {}
	void reload() {}
	String eval_js(const String &) { return String(); }
	void send_message(const String &, const Variant &) {}
	Array query_layout(const String &) { return Array(); }
	bool is_page_ready() const { return false; }
	void play_fx(const String &, float) {}
	void set_world_anchor(const String &, Node3D *, const Vector3 &, bool) {}
	void clear_anchor(const String &) {}
	bool is_available() const { return false; }
	void publish_texture(const String &, const Ref<Texture2D> &, bool, int) {}
	void unpublish_texture(const String &) {}
};
}

#include "web_view.h"
#include <godot_cpp/core/class_db.hpp>
using namespace godot;

void WebView::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_url", "url"), &WebView::set_url);
	ClassDB::bind_method(D_METHOD("get_url"), &WebView::get_url);
	ClassDB::bind_method(D_METHOD("set_transparent", "transparent"), &WebView::set_transparent);
	ClassDB::bind_method(D_METHOD("is_transparent"), &WebView::is_transparent);
	ClassDB::bind_method(D_METHOD("set_backdrop_selector", "selector"), &WebView::set_backdrop_selector);
	ClassDB::bind_method(D_METHOD("get_backdrop_selector"), &WebView::get_backdrop_selector);
	ClassDB::bind_method(D_METHOD("set_backdrop_blur", "lod"), &WebView::set_backdrop_blur);
	ClassDB::bind_method(D_METHOD("get_backdrop_blur"), &WebView::get_backdrop_blur);
	ClassDB::bind_method(D_METHOD("set_effects_enabled", "enabled"), &WebView::set_effects_enabled);
	ClassDB::bind_method(D_METHOD("is_effects_enabled"), &WebView::is_effects_enabled);
	ClassDB::bind_method(D_METHOD("set_curvature", "curvature"), &WebView::set_curvature);
	ClassDB::bind_method(D_METHOD("get_curvature"), &WebView::get_curvature);
	ClassDB::bind_method(D_METHOD("set_content_offset", "offset"), &WebView::set_content_offset);
	ClassDB::bind_method(D_METHOD("get_content_offset"), &WebView::get_content_offset);
	ClassDB::bind_method(D_METHOD("set_content_rotation", "degrees"), &WebView::set_content_rotation);
	ClassDB::bind_method(D_METHOD("get_content_rotation"), &WebView::get_content_rotation);
	ClassDB::bind_method(D_METHOD("set_content_scale", "scale"), &WebView::set_content_scale);
	ClassDB::bind_method(D_METHOD("get_content_scale"), &WebView::get_content_scale);
	ClassDB::bind_method(D_METHOD("load_html", "html", "base_url"), &WebView::load_html, DEFVAL("res://"));
	ClassDB::bind_method(D_METHOD("reload"), &WebView::reload);
	ClassDB::bind_method(D_METHOD("eval_js", "code"), &WebView::eval_js);
	ClassDB::bind_method(D_METHOD("send_message", "name", "data"), &WebView::send_message, DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("query_layout", "selector"), &WebView::query_layout, DEFVAL("[id], [data-ui]"));
	ClassDB::bind_method(D_METHOD("is_page_ready"), &WebView::is_page_ready);
	ClassDB::bind_method(D_METHOD("play_fx", "name", "seconds"), &WebView::play_fx, DEFVAL(0.35));
	ClassDB::bind_method(D_METHOD("set_world_anchor", "name", "target", "offset", "occlude"), &WebView::set_world_anchor, DEFVAL(Vector3()), DEFVAL(false));
	ClassDB::bind_method(D_METHOD("clear_anchor", "name"), &WebView::clear_anchor);
	ClassDB::bind_method(D_METHOD("is_available"), &WebView::is_available);
	ClassDB::bind_method(D_METHOD("publish_texture", "id", "texture", "live", "interval"), &WebView::publish_texture, DEFVAL(false), DEFVAL(1));
	ClassDB::bind_method(D_METHOD("unpublish_texture", "id"), &WebView::unpublish_texture);
	ADD_SIGNAL(MethodInfo("page_ready"));
	ADD_SIGNAL(MethodInfo("message_received", PropertyInfo(Variant::STRING, "name"), PropertyInfo(Variant::NIL, "data")));
	ADD_SIGNAL(MethodInfo("console_message", PropertyInfo(Variant::STRING, "message")));
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "url"), "set_url", "get_url");
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "transparent"), "set_transparent", "is_transparent");
	ADD_GROUP("Compositing", "");
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "backdrop_selector"), "set_backdrop_selector", "get_backdrop_selector");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "backdrop_blur"), "set_backdrop_blur", "get_backdrop_blur");
	ADD_PROPERTY(PropertyInfo(Variant::BOOL, "effects_enabled"), "set_effects_enabled", "is_effects_enabled");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "curvature"), "set_curvature", "get_curvature");
	ADD_GROUP("Content Transform", "");
	ADD_PROPERTY(PropertyInfo(Variant::VECTOR2, "content_offset"), "set_content_offset", "get_content_offset");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "content_rotation"), "set_content_rotation", "get_content_rotation");
	ADD_PROPERTY(PropertyInfo(Variant::VECTOR2, "content_scale"), "set_content_scale", "get_content_scale");
}

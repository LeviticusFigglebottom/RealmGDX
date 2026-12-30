extends RefCounted
## What the game asks of the graphics card before a player has chosen a quality: how much memory it has. The engine does
## not tell; Windows' registry and Linux' sysfs do (some 0.1 s, once a run). parse_video_mb and small are pure.
## Preload it, no class_name.

const SMALL_BELOW_MB := 6000      # a "6 GB" card says 6144 or a little less

static var _small := -1


## Whether this machine's card is one with less than 6 GB, or has no memory of its own. Unknown, headless: no.
static func is_small() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if _small < 0:
		_small = int(small(RenderingServer.get_video_adapter_type(), video_mb(RenderingServer.get_video_adapter_name())))
	return _small == 1


static func small(adapter_type: int, mb: int) -> bool:
	if adapter_type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or adapter_type == RenderingDevice.DEVICE_TYPE_CPU:
		return true
	return mb > 0 and mb < SMALL_BELOW_MB


static func video_mb(gpu: String) -> int:
	if OS.get_name() == "Windows":
		var out: Array = []
		OS.execute("reg", ["query", "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Class\\{4d36e968-e325-11ce-bfc1-08002be10318}", "/s"], out)
		return parse_video_mb(String(out[0]) if not out.is_empty() else "", gpu)
	for k in 4:
		var p := "/sys/class/drm/card%d/device/mem_info_vram_total" % k
		if FileAccess.file_exists(p):
			return int(int(FileAccess.get_file_as_string(p).strip_edges()) / 1048576)
	return 0


## The memory of the display adapter called `gpu` in the text of a `reg query /s` of the display class (0 = not there).
static func parse_video_mb(text: String, gpu: String) -> int:
	var desc := ""
	var mb := 0
	for raw: String in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("HKEY_"):
			if desc == gpu and mb > 0:
				return mb
			desc = ""
			mb = 0
		elif line.begins_with("DriverDesc"):
			desc = line.get_slice("REG_SZ", 1).strip_edges()
		elif line.begins_with("HardwareInformation.qwMemorySize"):
			mb = int(line.get_slice("REG_QWORD", 1).strip_edges().hex_to_int() / 1048576)
	return mb if desc == gpu else 0

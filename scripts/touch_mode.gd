extends RefCounted

static func enabled() -> bool:
	return OS.has_feature("mobile") or "--touch-controls" in OS.get_cmdline_user_args()

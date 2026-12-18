## Config autoload: the command line (`-- --key=value` user args) for now.
## Saved settings come in a later slice; dev and test runs never write user:// (D-009).
extends Node

const CliUtil = preload("res://core/util/cli.gd")

var cli: Dictionary = {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web"):   # in a browser the flags come from the address: ?gr-room=lz_hall&gr-god (D-150)
		var query := str(JavaScriptBridge.eval("window.location.search", true)).trim_prefix("?")
		for part in query.split("&", false):
			args.append("--" + part.uri_decode())
	cli = CliUtil.parse(args)


func flag(key: String) -> bool:
	return cli.has(key)


func value(key: String, fallback: String = "") -> String:
	return str(cli.get(key, fallback))

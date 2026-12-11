## Config autoload: the command line (`-- --key=value` user args) for now.
## Saved settings come in a later slice; dev and test runs never write user:// (D-009).
extends Node

const CliUtil = preload("res://core/util/cli.gd")

var cli: Dictionary = {}


func _init() -> void:
	cli = CliUtil.parse(OS.get_cmdline_user_args())


func flag(key: String) -> bool:
	return cli.has(key)


func value(key: String, fallback: String = "") -> String:
	return str(cli.get(key, fallback))

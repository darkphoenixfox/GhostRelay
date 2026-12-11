## I18n autoload: loads every CSV in res://core/locale/ into TranslationServer at
## runtime. All visible text goes through tr() with a key (D-006).
extends Node

const CsvI18n = preload("res://core/util/csv_i18n.gd")
const DIR := "res://core/locale"


func _ready() -> void:
	var loaded := 0
	for file_name in DirAccess.get_files_at(DIR):
		if file_name.ends_with(".csv"):
			_load_csv(DIR.path_join(file_name))
			loaded += 1
	# Exported builds may only carry the imported translations, not the CSV.
	if loaded == 0:
		for file_name in DirAccess.get_files_at(DIR):
			if file_name.ends_with(".translation"):
				var t := load(DIR.path_join(file_name)) as Translation
				if t != null:
					TranslationServer.add_translation(t)
	TranslationServer.set_locale(Config.value("lang", "en"))


func _load_csv(path: String) -> void:
	var data := CsvI18n.parse_file(path)
	for loc in data:
		var t := Translation.new()
		t.locale = loc
		for key in data[loc]:
			t.add_message(key, data[loc][key])
		TranslationServer.add_translation(t)

extends GutHookScript

# Avant tous les tests : la sauvegarde et les reglages vont dans des fichiers a part,
# effaces au depart, pour ne jamais lire ni ecrire la vraie progression ni le vrai volume du joueur.

const TEST_SAVE_PATH := "user://test_save.cfg"
const TEST_SETTINGS_PATH := "user://test_settings.cfg"


func run() -> void:
	SaveData.path = TEST_SAVE_PATH
	SaveData.erase()
	SoundSettings.path = TEST_SETTINGS_PATH
	SoundSettings.erase()
	KeyBindings.path = TEST_SETTINGS_PATH

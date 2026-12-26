"""Save an editable copy of the refined character scene."""
import bpy
from pathlib import Path
base = Path(__file__).resolve().parent.parent
exec((base / "sword_lab" / "dual_visual_attachments.py").read_text(encoding="utf-8-sig"))
exec((base / "sword_lab" / "refine_nocturne_character.py").read_text(encoding="utf-8-sig"))
exec((base / "sword_lab" / "articulate_nocturne.py").read_text(encoding="utf-8-sig"))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(base / "sword_lab" / "nocturne" / "character_refined.blend"))


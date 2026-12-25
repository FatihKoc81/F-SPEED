#!/usr/bin/env python3
"""Apply the Test overlay to a separate copy of the latest supplied Godot project.
This known overlay validates source cues; if a newer source changes them, inspect and adapt instead of forcing it.
Do not generate or copy signing secrets into the project.
"""
from pathlib import Path
import re, shutil, sys
overlay = Path(__file__).resolve().parent
project = Path(sys.argv[1]).resolve()
assert (project/"project.godot").is_file()
preset = project/"export_presets.cfg"
s = preset.read_text()
assert 'package/unique_name="com.fatihkoc.fspeed.rivals"' in s or 'package/unique_name="com.fatihkoc.fspeed.rivals.test"' in s
assert int(re.search(r"^version/code=(\d+)$",s,re.M).group(1))>=91
s=re.sub(r'^package/unique_name=.*$', 'package/unique_name="com.fatihkoc.fspeed.rivals.test"',s,flags=re.M)
s=re.sub(r'^package/name=.*$', 'package/name="F-SPEED Test"',s,flags=re.M)
s=re.sub(r'^gradle_build/use_gradle_build=.*$', 'gradle_build/use_gradle_build=true',s,flags=re.M)
s=re.sub(r'^package/signed=.*$', 'package/signed=false',s,flags=re.M)
s=re.sub(r'^permissions/custom_permissions=.*$', 'permissions/custom_permissions=PackedStringArray("android.permission.REQUEST_INSTALL_PACKAGES")',s,flags=re.M)
s=s.replace('tools/*,tests/*,assets/fspeed_logo_source.png','tools/*,tests/*,android_updater/*,assets/fspeed_logo_source.png')
preset.write_text(s)
p=project/"project.godot"
s=p.read_text(); s=re.sub(r'^config/name=.*$', 'config/name="F-SPEED Test"',s,flags=re.M);p.write_text(s)
p=project/"scripts/updater.gd";s=p.read_text()
s=s.replace('_panel.title="F-SPEED Rivals"','_panel.title="F-SPEED Test"')
old='func check_manual() -> void:\n\t_panel.popup_centered(Vector2i(520,180))'
new='func check_manual() -> void:\n\tif OS.get_name() == "Android" and Engine.has_singleton("FSpeedUpdater"):\n\t\tEngine.get_singleton("FSpeedUpdater").check()\n\t\treturn\n\t_panel.popup_centered(Vector2i(520,180))'
assert old in s or new in s,"Review changed updater source first"
p.write_text(s.replace(old,new))
p=project/"scripts/main_menu.gd";s=p.read_text();p.write_text(s.replace("SÜRÜM BİLGİSİ  ·   %s","GÜNCELLEME  ·   %s"))
shutil.copytree(overlay/"android_updater",project/"android_updater",dirs_exist_ok=True)
shutil.copy2(overlay/"build_test_android.sh",project/"build_test_android.sh")
p=project/".gitignore";s=p.read_text() if p.is_file() else ""; p.write_text(s+"\n*.p12\n*.jks\n*.keystore\n*.apk\nandroid/\n")
print("Test overlay applied; retain all supplied gameplay resources and scripts, verify source and export with original Test signer.")

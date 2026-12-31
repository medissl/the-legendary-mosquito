"""Download the original generated SFX using Sound's validation helper.
Signed URLs stay in the local private manifest and are never logged.
"""
from pathlib import Path
import importlib.util
import json
import os

ROOT=Path(__file__).resolve().parents[2]
SCRIPT=Path('C:/Users/media/.codex/plugins/cache/openai-curated-remote/audiogen/1.0.25/skills/generate-audio/scripts/save_track.py')
spec=importlib.util.spec_from_file_location('sound_save',SCRIPT)
helper=importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)
links=json.loads((ROOT/'.runtime/sound-links.json').read_text())
out=ROOT/'assets/source/audio'
out.mkdir(exist_ok=True)
os.chdir(out)
for link in links:
    path=out/link['name']
    if path.exists() and path.stat().st_size==link['size']:
        print('VERIFIED',path.name,path.stat().st_size)
        continue
    try:
        path=helper.save_track(json.dumps(link).encode())
        print('SAVED',path.name,path.stat().st_size)
    except Exception as e:
        print('DOWNLOAD FAILED',link['name'],type(e).__name__)
        raise SystemExit(1)

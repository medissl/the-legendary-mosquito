"""Fast revision of the editable room, preserving the authored exterior."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from generate_models import *
bpy.ops.wm.open_mainfile(filepath=str(SOURCE/'room.blend'))
o=bpy.data.objects.get('Window recess')
if o:bpy.data.objects.remove(o,do_unlink=True)
export('room')

# Чудища без Blender: python3 tools/blender/soft_mobs.py -- <папка> <вид> [движение…]      то же, что render_mobs.py, точка в точку
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
argv = sys.argv[:]; at = argv.index("--"); sys.argv = argv[:at + 2]
import soft
sys.argv = argv
exec(compile(open(os.path.join(here, "render_mobs.py")).read(), os.path.join(here, "render_mobs.py"), "exec"))

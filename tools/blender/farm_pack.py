# python farm_pack.py <папка>: кадры farm_props.py (.npy) в .webp без потерь, как у props.py
import sys, os, glob
import numpy as np
from PIL import Image
for f in glob.glob(os.path.join(sys.argv[1], "*.npy")):
    Image.fromarray(np.load(f)).save(f[:-4] + ".webp", "WEBP", lossless=True, method=6, quality=100, exact=True); os.remove(f)

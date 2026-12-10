import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))  # tools/biome_sheets, for `import bsheets` and `import render`

FIXTURES = os.path.join(HERE, "fixtures")
FIX_BIOMES = os.path.join(FIXTURES, "biomes")
FIX_REF = os.path.join(FIXTURES, "voxel_palette.gd")

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))  # tools/textgen_preview, for `import tgp` and `import preview`

FIXTURE_DATA = os.path.join(HERE, "fixtures", "data")

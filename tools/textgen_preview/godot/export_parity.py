"""Write the parity table from tests/test_game_parity.py as JSON for parity_check.gd.

    python3 tools/textgen_preview/godot/export_parity.py /tmp/parity.json
"""

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "tests"))  # conftest puts tgp on the path

import conftest  # noqa: E402,F401
from test_game_parity import export_cases  # noqa: E402


def main(argv):
    out = argv[1] if len(argv) > 1 else "parity.json"
    with open(out, "w", encoding="utf-8") as f:
        json.dump(export_cases(), f, ensure_ascii=False, indent=1)
    print(out)


if __name__ == "__main__":
    main(sys.argv)

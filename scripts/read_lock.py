#!/usr/bin/env python3
import json, sys
from pathlib import Path
lock = json.loads(Path(sys.argv[1]).read_text())
cur = lock
for key in sys.argv[2].split("."):
    cur = cur[key]
print(cur)

#!/usr/bin/env python3
"""Remove the obsolete stamina paper override on builds from older Expanded Library scenes."""
import sys

SCENE = "maps/library/scenes/expanded_library.tscn"
HEADER = '[node name="StealthHud" type="CanvasLayer" parent="."'


def main():
    dry = "--dry-run" in sys.argv
    text = open(SCENE, encoding="utf-8").read()
    start = text.index(HEADER)
    end = text.find("\n[", start + 1)
    block = text[start:end]
    if "\npaper_style = true" not in block:
        print("fixes_x32: nothing to change")
        return 0
    text = text[:start] + block.replace("\npaper_style = true", "") + text[end:]
    if not dry:
        open(SCENE, "w", encoding="utf-8").write(text)
    print("fixes_x32: StealthHud uses the shared status card%s" % (" (dry run)" if dry else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())

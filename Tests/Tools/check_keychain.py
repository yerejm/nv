import pathlib
import re
import subprocess
import sys


def check_imports(binary):
    imports = subprocess.check_output(['/usr/bin/nm', '-uj', binary], text=True)
    forbidden = sorted(set(re.findall(r'^_Sec(?:Item|Keychain)\w+', imports, re.MULTILINE)))
    if forbidden:
        raise SystemExit(f'error: {pathlib.Path(binary).name} imports macOS Keychain APIs: {", ".join(forbidden)}')


if __name__ == '__main__':
    for path in sys.argv[1:]:
        check_imports(path)

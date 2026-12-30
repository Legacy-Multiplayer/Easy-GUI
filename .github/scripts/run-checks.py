"""Run the example in the real Legacy Server.
python run-checks.py [--server <folder with the server program and its addons>]"""

import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import tarfile
import tempfile
import time
import urllib.request
import zipfile

RELEASE = "https://github.com/Legacy-Multiplayer/Server/releases/download/v1.0.4/"
WINDOWS = os.name == "nt"
PROGRAM = "server.exe" if WINDOWS else "server"


def download(name):
    request = urllib.request.Request(RELEASE + name, headers={"User-Agent": "Legacy-GUI-checks"})
    with urllib.request.urlopen(request, timeout=60) as response:
        return response.read()


def released_server(folder):
    name = "Legacy-Server-Windows-x86.zip" if WINDOWS else "Legacy-Server-Linux-x86.tar.xz"
    data = download(name)
    sums = dict(reversed(line.split()) for line in download("SHA256SUMS").decode().splitlines() if line.strip())
    assert hashlib.sha256(data).hexdigest() == sums[name], "Release checksum mismatch"
    if WINDOWS:
        with zipfile.ZipFile(io.BytesIO(data)) as bundle:
            bundle.extractall(folder)
    else:
        with tarfile.open(fileobj=io.BytesIO(data)) as bundle:
            bundle.extractall(folder, filter="data")
    return next(folder.iterdir())


def run(server, root, marker):
    source = Path(__file__).resolve().parents[2]
    shutil.copytree(server / "addons", root / "addons")
    shutil.copy2(server / PROGRAM, root / PROGRAM)
    shutil.copytree(source / "includes", root / "includes")
    shutil.copytree(source / "assets", root / "assets")
    shutil.copytree(source / "examples", root / "main")
    (root / "resources").mkdir()
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as reservation:
        reservation.bind(("127.0.0.1", 0))
        port = reservation.getsockname()[1]
    (root / "setup.json").write_text(json.dumps({
        "server": {"port": port, "maxplayers": 8, "lanmode": True, "announce_server": False},
        "asset": {"http": False}, "main": "main", "scripts": [],
    }), encoding="utf-8")

    log = ""
    with (root / "console.log").open("w") as output:
        process = subprocess.Popen([str(root / PROGRAM), "--nogui"], cwd=root, stdin=subprocess.DEVNULL,
            stdout=output, stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW if WINDOWS else 0)
        try:
            deadline = time.monotonic() + 45
            while time.monotonic() < deadline and marker not in log:
                time.sleep(0.2)
                path = root / "server.log"
                log = path.read_text(encoding="utf-8", errors="replace") if path.exists() else ""
                if "Lua error" in log or "[GUI]" in log or process.poll() is not None:
                    break
        finally:
            if process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=15)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
    if marker not in log or "Lua error" in log or "[GUI]" in log:
        raise SystemExit(log + (root / "console.log").read_text(errors="replace"))
    print(next(line for line in log.splitlines() if marker in line))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--server", type=Path)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="legacy-gui-checks-", ignore_cleanup_errors=True) as temporary:
        temporary = Path(temporary)
        for name in ("download", "example"):
            (temporary / name).mkdir()
        server = args.server.resolve() if args.server else released_server(temporary / "download")
        run(server, temporary / "example", "Server is now online")


if __name__ == "__main__":
    main()

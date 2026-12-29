#!/usr/bin/env python3
"""Package an already tested/built tree. No third-party Python dependencies."""
from __future__ import annotations
import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parent.parent
EXCLUDE = {".git", ".agents", ".codex", ".aws", "node_modules", "build", "dist", "__pycache__"}
# Working notes and developer helpers that Spices reviewers and users do not need.
INTERNAL_DOCS = ("docs", "internal")
SPICES_EXCLUDED_SCRIPTS = {"install.sh", "package.py", "soak-monitor.py"}
# Manual installation only makes sense on GitHub; Spices does not accept external downloads.
GITHUB_ONLY = re.compile(r"<!-- github-only -->\n.*?<!-- /github-only -->\n\n?", re.DOTALL)
DEFAULT_SOURCE_DATE_EPOCH = 946684800  # 2000-01-01 UTC; stable when the environment does not provide one.

def archive_timestamp() -> tuple[int, int, int, int, int, int]:
    raw = os.environ.get("SOURCE_DATE_EPOCH")
    try:
        epoch = int(raw) if raw is not None else DEFAULT_SOURCE_DATE_EPOCH
    except ValueError as exc:
        raise RuntimeError("SOURCE_DATE_EPOCH must be an integer Unix timestamp") from exc
    dt = datetime.fromtimestamp(max(epoch, 315532800), tz=timezone.utc)  # ZIP cannot represent dates before 1980.
    return (dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second - dt.second % 2)


def spices_readme(text: str) -> str:
    result = GITHUB_ONLY.sub("", text)
    if "github-only" in result:
        raise RuntimeError("Unbalanced github-only markers in README.md")
    return result


def archive(destination: Path, base: Path, prefix: str, *, spices: bool = False) -> None:
    timestamp = archive_timestamp()
    with zipfile.ZipFile(destination, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as out:
        for path in sorted(base.rglob("*")):
            relative = path.relative_to(base)
            if any(part in EXCLUDE for part in relative.parts) or not path.is_file():
                continue
            if path.suffix in {".log", ".pyc", ".zip"} or path.is_symlink():
                continue
            if spices and path.suffix == ".mo":
                continue  # Spices compiles and installs the submitted PO catalogs.
            if spices and (relative.parts[:2] == INTERNAL_DOCS
                           or relative.parts[0] == "scripts" and path.name in SPICES_EXCLUDED_SCRIPTS
                           or relative.parts[0] == "files" and "tools" in relative.parts):
                continue
            info = zipfile.ZipInfo(f"{prefix}/{relative.as_posix()}", date_time=timestamp)
            info.create_system = 3
            info.compress_type = zipfile.ZIP_DEFLATED
            mode = 0o755 if path.suffix in {".sh", ".py"} else 0o644
            info.external_attr = (0o100000 | mode) << 16
            data = path.read_bytes()
            if spices and relative.as_posix() == "README.md":
                data = spices_readme(data.decode("utf-8")).encode("utf-8")
            out.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with zipfile.ZipFile(destination) as check:
        bad = check.testzip()
        if bad is not None:
            raise RuntimeError(f"Bad ZIP entry: {bad}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "dist")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    package = json.loads((ROOT / "package.json").read_text())
    version = package["version"]
    applet_root = ROOT / "files" / "cinnametrics@mykesarria"
    subprocess.run([sys.executable, str(ROOT / "scripts" / "i18n.py"), "--check", "--compile"], check=True)
    metadata = json.loads((applet_root / "metadata.json").read_text())
    if metadata["version"] != version or metadata["uuid"] != "cinnametrics@mykesarria":
        raise RuntimeError("Package and applet versions/UUID disagree")
    if not (applet_root / "applet.js").is_file():
        raise RuntimeError("Run npm run check before packaging")
    applet = output / f"cinnametrics-applet-v{version}.zip"
    source = output / f"cinnametrics-source-v{version}.zip"
    spices = output / f"cinnametrics-spices-v{version}.zip"
    archive(applet, applet_root, "cinnametrics@mykesarria")
    archive(source, ROOT, "cinnametrics")
    archive(spices, ROOT, "cinnametrics@mykesarria", spices=True)
    sums = []
    for path in [applet, source, spices]:
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        sums.append(f"{digest}  {path.name}\n")
        print(f"{path} ({path.stat().st_size} bytes)")
    (output / f"cinnametrics-v{version}-SHA256SUMS.txt").write_text("".join(sums), encoding="utf-8")


if __name__ == "__main__":
    main()

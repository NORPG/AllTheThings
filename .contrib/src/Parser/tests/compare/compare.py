"""Compare Windows Parser runs with Lua 5.1 on a case-sensitive host.

Use the merged Windows artifacts as the only source of db files. Check file
sets and bytes first, then evaluate differing Lua data instead of suppressing
whole files or normalizing numeric values. See README.md for the run layout.
"""

import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[4]
FLAVORS = ("Standard", "Vanilla", "VanillaSOD", "TBC", "Wrath", "Cata", "Mists", "Camelot")
MODES = ("check", "simplify")
# Anchor each comparison in freshly rebuilt Framework output. The second
# sample of each executable measures variation unrelated to the migration.
PAIRS = (
    ("net481-1", "net10-1"),
    ("shipped-1", "net481-1"),
    ("shipped-1", "shipped-2"),
    ("net481-1", "net481-2"),
    ("net10-1", "net10-2"),
)


def digest_tree(db):
    """Hash all files, including unexpected paths, without decoding or reordering data."""
    return {p.relative_to(db).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted(db.rglob("*")) if p.is_file()}


def check_database(db):
    """Compile every Lua chunk and run the existing TOC and translation checks.

    Give the suites the checkout's addon sources with only the generated db.
    The symlinks live in a disposable directory outside the source tree.
    """
    if {p.name for p in db.iterdir()} != set(FLAVORS):
        raise ValueError(f"Unexpected or missing flavor in {db}")
    for flavor in FLAVORS:
        for name in ("Database.xml", "ReferenceDB.lua", "NameDB.lua", "LocalizationDB.lua"):
            if not (db / flavor / name).stat().st_size:
                raise ValueError(f"Empty {flavor}/{name}")
        ET.parse(db / flavor / "Database.xml")
        if not any((db / flavor / "Categories").glob("*.lua")):
            raise ValueError(f"No categories for {flavor}")
    files = [str(p) for p in db.rglob("*.lua")]
    # Feed paths via stdin. Lua's first positional argument would be executed.
    compile_all = 'assert(_VERSION == "Lua 5.1"); for path in io.lines() do assert(loadfile(path)) end'
    subprocess.run(
        ["lua5.1", "-e", compile_all],
        input="\n".join(files) + "\n", text=True, check=True, timeout=120)
    with tempfile.TemporaryDirectory() as temp:
        for path in REPO.iterdir():
            if not path.name.startswith(".") and path.name != "db":
                (Path(temp) / path.name).symlink_to(path)
        (Path(temp) / "db").symlink_to(db)
        for suite in ("toc-files", "localization-files"):
            subprocess.run(
                ["lua5.1", REPO / "tests" / f"{suite}.lua", temp],
                cwd=REPO, check=True, timeout=120)


def xml_structure(path):
    """Ignore only XML formatting, retaining tag, attributes, text and child order."""
    return ET.canonicalize(from_file=path, strip_text=True)


def compare_files(a, b, changed):
    """Return diagnostics for unproven differences. Never skip extra or missing paths."""
    failures = []
    for flavor in FLAVORS:
        lua = []
        for name in changed:
            if not name.startswith(flavor + "/"):
                continue
            if not (a / name).is_file() or not (b / name).is_file():
                failures.append(f"File present on one side only: {name}")
            elif name.endswith(".lua"):
                lua.append(name.split("/", 1)[1])
            elif not name.endswith(".xml") or xml_structure(a / name) != xml_structure(b / name):
                failures.append(f"Content changed: {name}")
        if lua:
            check = subprocess.run(
                ["lua5.1", HERE / "compare.lua", a / flavor, b / flavor, *lua],
                cwd=REPO, capture_output=True, text=True, errors="replace", timeout=180)
            if check.returncode:
                failures.append(f"{flavor}: {check.stderr.strip() or check.returncode}")
    return failures


def compare_mode(directory, summary, table, commit):
    """Verify six complete runs and compare migration, deployment and repeat pairs."""
    hashes = {}
    runs = {}
    checks = []
    for label in sorted({label for pair in PAIRS for label in pair}):
        run = directory / label
        db = run / "db"
        reports = {}
        for flavor in FLAVORS:
            report = json.loads((run / "reports" / f"{flavor}.json").read_text(encoding="utf-8"))
            if report["exitCode"] or report["commit"] != commit:
                raise ValueError(f"Failed parse or wrong commit: {run}/{flavor}")
            reports[flavor] = report
        runs[label] = reports
        files = digest_tree(db)
        # The db-sync convention is two spaces between SHA-256 and relative path.
        manifest = summary / f"{directory.name}-{label}.sha256"
        manifest.write_text("".join(f"{sha}  {path}\n" for path, sha in files.items()), encoding="utf-8")
        if files not in hashes.values():
            print(f"Checking {directory.name} {label} ({len(files)} files)", flush=True)
            check_database(db)
        hashes[label] = files

    for left, right in PAIRS:
        a, b = hashes[left], hashes[right]
        changed = [path for path in sorted(a.keys() | b.keys()) if a.get(path) != b.get(path)]
        issues = compare_files(directory / left / "db", directory / right / "db", changed)
        for flavor in FLAVORS:
            for key in ("arguments", "inputChanges", "culture", "timeZone", "processors", "sdk"):
                if runs[left][flavor][key] != runs[right][flavor][key]:
                    issues.append(f"{flavor}: different {key}")
        status = "Review required" if issues else ("Equivalent in Lua/XML checks" if changed else "Identical")
        row = f"| {directory.name} | {left} | {right} | {len(a)} | {len(changed)} | {status} |"
        table.append(row)
        print(row, flush=True)
        for issue in issues:
            print(issue, file=sys.stderr)
        checks.append(dict(left=left, right=right, differences=changed, issues=issues))
    return dict(runs=runs, checks=checks)


def main(folder):
    """Produce a reviewable summary. Missing artifacts, failed tests or uncertain data fail CI."""
    # Local review of downloaded artifacts has no GITHUB_SHA. Require the
    # matching checkout so the TOCs and test code describe the same commit.
    commit = os.getenv("GITHUB_SHA") or subprocess.check_output(
        ["git", "rev-parse", "HEAD"], cwd=REPO, text=True).strip()
    summary = folder / "summary"
    summary.mkdir(exist_ok=True)
    table = [
        "## Windows Parser comparison", "", f"Commit `{commit}`", "",
        "| Mode | Baseline | Candidate | Files | Files with byte differences | Result |",
        "| --- | --- | --- | ---: | ---: | --- |",
    ]
    results = {mode: compare_mode(folder / mode, summary, table, commit) for mode in MODES}
    table.extend(["", "The Lua 5.1 checks use simulated client APIs and do not run WoW.", ""])
    (summary / "report.json").write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    (summary / "report.md").write_text("\n".join(table), encoding="utf-8")
    if "GITHUB_STEP_SUMMARY" in os.environ:
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as stream:
            stream.write("\n".join(table))
    return int(any(pair["issues"] for mode in results.values() for pair in mode["checks"]))


if __name__ == "__main__":
    sys.exit(main(Path(sys.argv[1]).resolve()))

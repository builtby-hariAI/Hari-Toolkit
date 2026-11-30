# Built by Hari - MIT License
"""Set Ollama app settings in its settings database. Ollama must be stopped.

Only the settings you pass are changed. A backup copy of the database is made first.
Undo: stop Ollama and copy the backup (printed at the end) back over db.sqlite.
Example: python -I ollama-db-set.py --models D:\\AI\\Models --expose 0 --dry-run
"""
import argparse
import datetime
import os
import shutil
import sqlite3
import subprocess
import sys

COLUMNS = {
    "models": "models",
    "expose": "expose",
    "context_length": "context_length",
    "airplane_mode": "airplane_mode",
    "websearch_enabled": "websearch_enabled",
}


def ollama_running():
    try:
        out = subprocess.run(["tasklist", "/FO", "CSV", "/NH"], capture_output=True, text=True, check=False).stdout.lower()
    except OSError:
        return False
    return any(n in out for n in ('"ollama.exe"', '"ollama app.exe"'))


def main(argv=None):
    home = os.path.expanduser("~")
    default_db = os.path.join(os.environ.get("LOCALAPPDATA", os.path.join(home, "AppData", "Local")), "Ollama", "db.sqlite")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--db", default=default_db, help="path to Ollama's db.sqlite")
    ap.add_argument("--log-dir", default=os.path.join(home, "Developer - Hari", "changelog"))
    ap.add_argument("--models", help="model folder")
    ap.add_argument("--expose", type=int, choices=(0, 1), help="1 = listen on the network")
    ap.add_argument("--context-length", type=int)
    ap.add_argument("--airplane-mode", type=int, choices=(0, 1), help="1 = cloud features off")
    ap.add_argument("--websearch", type=int, choices=(0, 1), dest="websearch_enabled")
    ap.add_argument("--dry-run", action="store_true", help="show what would change; write nothing")
    ap.add_argument("--force", action="store_true", help="continue even if Ollama looks like it is running")
    args = ap.parse_args(argv)

    changes = {}
    for key, col in COLUMNS.items():
        val = getattr(args, key)
        if val is not None:
            changes[col] = val
    if not changes:
        ap.error("nothing to change: pass at least one of --models --expose --context-length --airplane-mode --websearch")
    if not os.path.exists(args.db):
        print(f"No database at {args.db}", file=sys.stderr)
        return 1
    if ollama_running() and not args.force:
        print("Ollama appears to be running. Quit it first (or pass --force).", file=sys.stderr)
        return 1

    cols = ", ".join(COLUMNS.values())
    if args.dry_run:
        con = sqlite3.connect("file:" + args.db.replace("\\", "/") + "?mode=ro", uri=True)
        try:
            print("current:", con.execute(f"select {cols} from settings where id=1").fetchone())
        finally:
            con.close()
        print("would set:", changes)
        return 0

    backups = os.path.join(args.log_dir, "reg-backups")
    os.makedirs(backups, exist_ok=True)
    bak = os.path.join(backups, "ollama-db-before-set-" + datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + ".sqlite")
    shutil.copy2(args.db, bak)
    con = sqlite3.connect(args.db)
    try:
        before = con.execute(f"select {cols} from settings where id=1").fetchone()
        if before is None:
            print("No settings row with id=1; nothing changed.", file=sys.stderr)
            return 1
        sets = ", ".join(f"{c}=?" for c in changes)
        con.execute(f"update settings set {sets} where id=1", tuple(changes.values()))
        con.commit()
        after = con.execute(f"select {cols} from settings where id=1").fetchone()
    finally:
        con.close()
    report = f"backup: {bak}\ncols: {cols}\nbefore: {before}\nafter:  {after}\nDONE\n"
    with open(os.path.join(args.log_dir, "ollama-db-set.txt"), "w", encoding="utf-8") as f:
        f.write(report)
    print(report)
    return 0


if __name__ == "__main__":
    sys.exit(main())

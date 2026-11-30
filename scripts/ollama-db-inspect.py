# Built by Hari - MIT License
"""Read-only: back up Ollama's settings database, then print its tables and settings rows.

Run with: python -I ollama-db-inspect.py [--db PATH] [--log-dir DIR]
Changes nothing except writing a backup copy and a text report into --log-dir.
"""
import argparse
import datetime
import os
import shutil
import sqlite3
import sys


def main(argv=None):
    home = os.path.expanduser("~")
    default_db = os.path.join(os.environ.get("LOCALAPPDATA", os.path.join(home, "AppData", "Local")), "Ollama", "db.sqlite")
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--db", default=default_db, help="path to Ollama's db.sqlite")
    ap.add_argument("--log-dir", default=os.path.join(home, "Developer - Hari", "changelog"),
                    help="where the report and the backup copy go")
    args = ap.parse_args(argv)

    backups = os.path.join(args.log_dir, "reg-backups")
    os.makedirs(backups, exist_ok=True)
    out = os.path.join(args.log_dir, "ollama-db-inspect.txt")
    lines = []
    if not os.path.exists(args.db):
        lines.append(f"NO DB at {args.db}")
    else:
        bak = os.path.join(backups, "ollama-db-before-" + datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + ".sqlite")
        shutil.copy2(args.db, bak)
        lines.append(f"backup: {bak}")
        uri = "file:" + args.db.replace("\\", "/").replace("?", "%3f").replace("#", "%23") + "?mode=ro"
        con = sqlite3.connect(uri, uri=True)
        try:
            for name, sql in con.execute("select name, sql from sqlite_master where type='table'"):
                lines.append(f"TABLE {name}: {sql}")
                if name.lower() in ("settings", "setting", "config", "preferences"):
                    cur = con.execute('select * from "{}"'.format(name.replace('"', '""')))
                    cols = [d[0] for d in cur.description]
                    for row in cur.fetchall():
                        lines.append("  ROW " + str(dict(zip(cols, row))))
        finally:
            con.close()
    with open(out, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\nDONE\n")
    print("\n".join(lines))
    print(f"report: {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

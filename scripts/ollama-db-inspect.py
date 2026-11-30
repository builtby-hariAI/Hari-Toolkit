# Read-only: back up Ollama's settings database and print its tables/settings.
import os, shutil, sqlite3, sys, datetime
db = os.path.join(os.environ["LOCALAPPDATA"], "Ollama", "db.sqlite")
out = os.path.join(os.environ["USERPROFILE"], "Developer - Hari", "changelog", "ollama-db-inspect.txt")
lines = []
if not os.path.exists(db):
    lines.append(f"NO DB at {db}")
else:
    bak = os.path.join(os.environ["USERPROFILE"], "Developer - Hari", "changelog", "reg-backups",
                       "ollama-db-before-" + datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + ".sqlite")
    shutil.copy2(db, bak)
    lines.append(f"backup: {bak}")
    con = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
    for (name, sql) in con.execute("select name, sql from sqlite_master where type='table'"):
        lines.append(f"TABLE {name}: {sql}")
        if name.lower() in ("settings", "setting", "config", "preferences"):
            cur = con.execute(f'select * from "{name}"')
            cols = [d[0] for d in cur.description]
            for row in cur.fetchall():
                lines.append("  ROW " + str(dict(zip(cols, row))))
    con.close()
with open(out, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\nDONE\n")

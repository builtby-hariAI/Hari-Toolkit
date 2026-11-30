# Set Ollama app settings (Ollama must be stopped). Backup is made first.
import os, shutil, sqlite3, datetime
db = os.path.join(os.environ["LOCALAPPDATA"], "Ollama", "db.sqlite")
hari = os.path.join(os.environ["USERPROFILE"], "Developer", "Developer - Hari")
out = os.path.join(hari, "Changelog", "ollama-db-set.txt")
bak = os.path.join(hari, "Changelog", "Reg-Backups", "ollama-db-before-set-" + datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + ".sqlite")
shutil.copy2(db, bak)
models = os.path.join(os.environ["USERPROFILE"], "Developer", "AI", "Ollama", "Models")
con = sqlite3.connect(db)
before = con.execute("select models, expose, context_length, airplane_mode, websearch_enabled from settings where id=1").fetchone()
con.execute("update settings set models=?, expose=0, context_length=8192, airplane_mode=1, websearch_enabled=0 where id=1", (models,))
con.commit()
after = con.execute("select models, expose, context_length, airplane_mode, websearch_enabled from settings where id=1").fetchone()
con.close()
with open(out, "w", encoding="utf-8") as f:
    f.write(f"backup: {bak}\ncols: models, expose, context_length, airplane_mode(cloud off), websearch_enabled\nbefore: {before}\nafter:  {after}\nDONE\n")

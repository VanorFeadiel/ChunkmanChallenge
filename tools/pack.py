"""Copies source/ into the mod folder ChunkmanChallenge and checks the texts."""
import pathlib, shutil, json, re
ROOT = pathlib.Path(__file__).parent.parent; SRC, OUT = ROOT / "source", ROOT / "ChunkmanChallenge"
def pack():
    base = OUT / "42"
    if OUT.exists(): shutil.rmtree(OUT)
    shutil.copytree(SRC / "lua", base / "media/lua")
    shutil.copytree(SRC / "media", base / "media", dirs_exist_ok=True)
    for f in ("mod.info", "poster.png"): shutil.copy(SRC / f, base / f)
    texts = {l: json.loads((SRC / "text" / f"{l}.json").read_text("utf8")) for l in ("EN", "FR")}
    for lang, t in texts.items():
        d = base / "media/lua/shared/Translate" / lang; d.mkdir(parents=True)
        for f in t: (d / f"{f}.json").write_text(json.dumps(t[f], ensure_ascii=False, indent=4), "utf8")
    a, b = texts["EN"], texts["FR"]
    for f in a: assert set(a[f]) == set(b[f]), "texts differ: %s" % (set(a[f]) ^ set(b[f]))
    code = "".join(p.read_text("utf8") for p in (SRC / "lua").rglob("*.lua")); used = set(re.findall(r"IGUI_Chunkman_\w+", code))
    assert used == set(a["IG_UI"]), "texts missing or never used: %s" % (used ^ set(a["IG_UI"]))
    for o in re.findall(r"translation = (\w+)", (SRC / "media/sandbox-options.txt").read_text("utf8")): assert "Sandbox_" + o in a["Sandbox"], o
    (OUT / "common").mkdir(); (OUT / "common/readme.txt").write_text("Files for all game versions go here. This mod has none.\n")
if __name__ == "__main__": pack(); print("packed")

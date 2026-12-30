"""Copies source/ into the mod folder SpawnChunkChallenges2 and checks the texts."""
import pathlib, shutil, json, re
ROOT = pathlib.Path(__file__).parent.parent; SRC, OUT = ROOT / "source", ROOT / "SpawnChunkChallenges2"
def pack():
    base = OUT / "42"
    if OUT.exists(): shutil.rmtree(OUT)
    shutil.copytree(SRC / "lua", base / "media/lua")
    shutil.copy(SRC / "media/sandbox-options.txt", base / "media/sandbox-options.txt"); shutil.copy(SRC / "mod.info", base / "mod.info")
    texts = {l: json.loads((SRC / "text" / f"{l}.json").read_text("utf8")) for l in ("EN", "FR")}
    for lang, t in texts.items():
        d = base / "media/lua/shared/Translate" / lang; d.mkdir(parents=True)
        for f in t: (d / f"{f}.json").write_text(json.dumps(t[f], ensure_ascii=False, indent=4), "utf8")
    a, b = texts["EN"], texts["FR"]
    for f in a: assert set(a[f]) == set(b[f]), "texts differ: %s" % (set(a[f]) ^ set(b[f]))
    code = "".join(p.read_text("utf8") for p in (SRC / "lua").rglob("*.lua")); used = set(re.findall(r"IGUI_SC2_\w+", code))
    assert used == set(a["IG_UI"]), "texts missing or never used: %s" % (used ^ set(a["IG_UI"]))
    for o in re.findall(r"translation = (\w+)", (SRC / "media/sandbox-options.txt").read_text("utf8")): assert "Sandbox_" + o in a["Sandbox"], o
    (OUT / "common").mkdir(); (OUT / "common/readme.txt").write_text("Files for all game versions go here. This mod has none.\n")
if __name__ == "__main__": pack(); print("packed")

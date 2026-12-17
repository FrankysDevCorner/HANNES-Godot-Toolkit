"""Run inside an isolated copy. Never edit the user's working project."""
from pathlib import Path
import tempfile, os, shutil, subprocess, sys
base = Path(__file__).resolve().parents[1]
exe = shutil.which(os.getenv("GODOT_BIN", "godot"))
size = sys.argv[1] if len(sys.argv)>1 else "128"
if not exe or size not in ("128","256","512","1024"):
    sys.exit("Set GODOT_BIN to a Godot 4.8 binary and select 128, 256, 512 or 1024.")
env = {**os.environ,"R1_SIZE":size,"R1_CHECK":""}
def gate(marker,*args):
    p = subprocess.run([exe,"--headless",*args],cwd=root,env=env,text=True,
                       stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=300)
    print(p.stdout,flush=True)
    if p.returncode or marker not in p.stdout or any(k in p.stdout for k in ("ERROR:", "FAIL ", "invalid UID")):
        sys.exit("Failed gate "+marker)
with tempfile.TemporaryDirectory() as work, tempfile.TemporaryDirectory() as external:
    root = Path(work)
    source = Path(external)/"External Terrain.glb"
    shutil.copy(base/"examples"/"Valley128.glb", source)
    (Path(external)/"Invalid.glb").write_bytes(b"not a GLB")
    env["R2_EXTERNAL"] = str(source)
    for folder in ("addons","tests"):
        shutil.copytree(base/folder, root/folder)
    (root/"examples").mkdir()
    for name in {"Valley128", "WithCollision", "Valley"+size}:
        shutil.copy(base/"examples"/(name+".glb"),root/"examples")
    cfg = (base/"project.godot").read_text() + '\n[editor]\n\nrun/main_run_args="--headless"\n'
    fixture = root/"addons/check_terrain"
    fixture.mkdir()
    for name in ("plugin.cfg","check.gd"):
        shutil.copy(base/"tests/editor_fixture"/name,fixture)
    (root/"project.godot").write_text(cfg.replace('plugin.cfg")','plugin.cfg", "res://addons/check_terrain/plugin.cfg")'))
    gate("Godot Engine v4.8","--import")
    gate("GEOMETRY_RESULT 0","-s","tests/geometry.gd")
    gate("BENCH "+size,"-s","tests/bench.gd","--",size)
    env["R1_CHECK"]="test"
    gate("EDITOR_RESULT 0","--editor","--quit-after","12000")
    shutil.rmtree(root/"addons")
    (root/"project.godot").write_text(cfg.replace('"res://addons/hannes_terrain_toolkit/plugin.cfg"', ''))
    gate("Jump true look true reset true released true","--fixed-fps","60","-s","tests/play.gd","--","res://examples/Walk"+size+".tscn")
    gate("Jump true look true reset true released true","--fixed-fps","60","-s","tests/play.gd","--","res://examples/Scaled"+size+".tscn")
    output = os.getenv("R2_DEMO_OUTPUT")
    if output and size == "256":
        out = Path(output)
        (out/"examples").mkdir(parents=True, exist_ok=True)
        for name in ("Valley256_Terrain.scn","Scaled256.tscn","Valley256_0.png","Valley256_0.png.import"):
            shutil.copy(root/"examples"/name,out/"examples"/name)
        shutil.copy(base/"LICENSE",out/"LICENSE")
        (out/"project.godot").write_text('''config_version=5
[application]
config/name="HANNES Terrain Toolkit — Valley Walk"
run/main_scene="res://examples/Scaled256.tscn"
config/features=PackedStringArray("4.8", "GL Compatibility")
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
''')
    print("ALL GATES PASSED",size)

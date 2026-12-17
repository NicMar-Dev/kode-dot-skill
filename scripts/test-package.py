"""Check both packages and Codex discovery without calling a model."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import threading

root = Path(__file__).resolve().parents[1]
dist = root / "dist"
name = "kode-dot-" + (root / "VERSION").read_text().strip()


def discover(project, home):
    env = dict(os.environ, CODEX_HOME=str(home))
    with subprocess.Popen(["codex", "app-server"], cwd=project, env=env, text=True,
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL) as proc:
        timer = threading.Timer(45, proc.kill)
        timer.start()
        try:
            def request(number, method, params):
                msg = dict(id=number, method=method, params=params)
                print(json.dumps(msg), file=proc.stdin, flush=True)
                for line in proc.stdout:
                    response = json.loads(line)
                    if response.get("id") == number:
                        if "error" in response:
                            raise RuntimeError(response["error"])
                        return response["result"]
                raise RuntimeError("Codex stopped or timed out during " + method)

            request(1, "initialize", {"clientInfo": {"name": "kode-test", "version": "1"}})
            print('{"method":"initialized"}', file=proc.stdin, flush=True)
            result = request(2, "skills/list", {"cwds": [str(project)], "forceReload": True})
            path = project / ".agents/skills/kode-dot/SKILL.md"
            matches = [s for row in result["data"] for s in row["skills"]
                       if s["name"] == "kode-dot" and Path(s["path"]).resolve() == path.resolve()]
            assert len(matches) == 1 and matches[0]["enabled"], matches
            assert "$kode-dot" in matches[0]["interface"]["defaultPrompt"]
        finally:
            timer.cancel()
            proc.kill()


with tempfile.TemporaryDirectory() as tmp:
    project = Path(tmp).resolve()
    skills = project / ".agents/skills"
    skills.mkdir(parents=True)
    home = project / "codex-home"
    home.mkdir()
    other = project / "tar"
    other.mkdir()
    subprocess.run(["git", "init", "-q", str(project)], check=True)
    subprocess.run(["unzip", "-q", str(dist / (name + ".zip")), "-d", str(skills)], check=True)
    subprocess.run(["tar", "xzf", str(dist / (name + ".tar.gz")), "-C", str(other)], check=True)
    subprocess.run(["diff", "-qr", str(skills), str(other)], check=True)
    subprocess.run(["bash", "scripts/validate.sh"], cwd=skills / "kode-dot", check=True)
    discover(project, home)
    print("Archive parity and Codex discovery passed")

#!/usr/bin/env python3
"""python3 -I tests/release_zips_test.py: the download of a release is one zip, with d8-world and its maps beside it.
Makes a small repository of its own in a temporary folder; GIT says which git to use."""
import os, subprocess, sys, tempfile, zipfile

script = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools", "release_zips.py")
git = os.environ.get("GIT", "git")
good = bad = 0


def check(ok, text):
    global good, bad
    good, bad = good + bool(ok), bad + (not ok)
    print(("ok   " if ok else "FAIL ") + text)


with tempfile.TemporaryDirectory() as t:
    repo, out = os.path.join(t, "repo"), os.path.join(t, "out")
    for n, s in {"README.md": "x\n", "LICENSE": "x\n", "tests/a_test.lua": "x\n", ".github/w.yml": "x\n",
                 "resources/d8-world/resource.lua": "name 'd8-world'\nversion '0.15.0'\n",
                 "resources/d8-world-example/resource.lua": "name 'd8-world-example'\nversion '0.15.0'\n",
                 "resources/d8-world-example/map.lua": "return {}\n"}.items():
        os.makedirs(os.path.dirname(os.path.join(repo, n)), exist_ok=True)
        open(os.path.join(repo, n), "w").write(s)
    for a in (["init", "-q"], ["add", "-A"], ["-c", "user.name=t", "-c", "user.email=t@example.invalid", "commit", "-qm", "t"]):
        subprocess.run([git, "-C", repo] + a, check=True, capture_output=True)
    subprocess.run([sys.executable, "-I", script, repo, "HEAD", out, "d8-world-0.15.0"], check=True, capture_output=True,
                   env=dict(os.environ, GIT=git))
    zips = sorted(n for n in os.listdir(out) if n.endswith(".zip"))
    check(zips == ["d8-world-0.15.0.zip"], "one download: " + ", ".join(zips))
    names = zipfile.ZipFile(os.path.join(out, "d8-world-0.15.0.zip")).namelist() if "d8-world-0.15.0.zip" in zips else []
    check("resources/d8-world/resource.lua" in names and "resources/d8-world-example/map.lua" in names,
          "with d8-world and the map beside it")
    check("README.md" in names and not any(n.startswith(("tests/", ".github/")) for n in names), "and the texts, without tests and hidden files")
    sums = open(os.path.join(out, "SHA256SUMS.txt")).read().splitlines()
    check(len(sums) == 1 and sums[0].endswith("  d8-world-0.15.0.zip"), "SHA256SUMS.txt names it once")
print("ALL PASSED" if bad == 0 else f"{bad} FAILED")
sys.exit(1 if bad else 0)

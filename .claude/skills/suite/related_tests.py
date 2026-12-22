"""Liste les fichiers de test GUT lies aux fichiers modifies de BossHide.

Usage (depuis la racine du projet) :
    python .claude/skills/suite/related_tests.py            # fichiers modifies selon git
    python .claude/skills/suite/related_tests.py a.gd b.tscn

Remonte les dependances : un fichier modifie touche tout fichier du projet qui cite son
chemin res://, son class_name ou son nom d'autoload, et ainsi de suite. Un test est
retenu s'il cite un fichier touche. Affiche les tests, la raison de chacun, puis la
commande run_tests.ps1. Certains fichiers (config, theme, hook) demandent toute la suite.
"""
import os
import re
import subprocess
import sys

ROOT = os.getcwd()
SKIP_DIRS = {".godot", ".git", "addons", "builds", ".claude", ".agents", "tools", "assets", "licenses"}
CODE_EXT = (".gd", ".tscn", ".tres", ".gdshader")
FULL_SUITE = {"project.godot", ".gutconfig.json", "tests/pre_run_hook.gd", "ui/theme.tres"}
# Au-dela de cette part des tests, autant tout lancer
FULL_RATIO = 0.6


def rel(path):
    return os.path.relpath(os.path.abspath(path), ROOT).replace("\\", "/")


def project_files():
    files = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for name in filenames:
            if name.endswith(CODE_EXT):
                files.append(rel(os.path.join(dirpath, name)))
    return files


def read(path):
    try:
        with open(os.path.join(ROOT, path), encoding="utf-8") as f:
            return f.read()
    except OSError:
        return ""


def changed_files():
    out = subprocess.run(["git", "status", "--porcelain", "-uall"], capture_output=True, text=True, cwd=ROOT).stdout
    files = []
    for line in out.splitlines():
        path = line[3:].strip().strip('"')
        if " -> " in path:
            path = path.split(" -> ")[1]
        files.append(path)
    return files


def autoloads():
    names = {}
    for line in read("project.godot").splitlines():
        m = re.match(r'^(\w+)="\*?res://(.+)"', line)
        if m:
            names[m.group(2)] = m.group(1)
    return names


def keys_of(path, auto):
    """Ce qui permet a un autre fichier de citer celui-ci."""
    keys = ["res://" + path]
    if path.endswith(".gd"):
        m = re.search(r"^class_name\s+(\w+)", read(path), re.M)
        if m:
            keys.append(m.group(1))
    if path in auto:
        keys.append(auto[path])
    return keys


def cites(text, key):
    if key.startswith("res://"):
        return key in text
    return re.search(r"\b%s\b" % re.escape(key), text) is not None


def main():
    targets = [rel(a) for a in sys.argv[1:]] or changed_files()
    if not targets:
        print("Aucun fichier modifie.")
        return
    files = project_files()
    texts = {f: read(f) for f in files}
    tests = sorted(f for f in files if f.startswith("tests/unit/test_") and f.endswith(".gd"))
    auto = autoloads()

    full = [t for t in targets if t in FULL_SUITE]
    # fichier touche -> chaine qui y mene
    touched = {}
    queue = []
    for t in targets:
        if t.startswith("tests/unit/test_") and t.endswith(".gd"):
            touched[t] = t
        elif os.path.exists(os.path.join(ROOT, t)):
            # Un fichier hors code (run_tests.ps1, workflow, presets) compte s'il est cite
            touched[t] = t
            queue.append(t)
    while queue:
        current = queue.pop(0)
        keys = keys_of(current, auto)
        for f in files:
            if f in touched or f == current:
                continue
            if any(cites(texts[f], k) for k in keys):
                touched[f] = touched[current] + " <- " + f
                if not f.startswith("tests/"):
                    queue.append(f)

    selected = {}
    for t in tests:
        if t in touched:
            selected[t] = touched[t]
        stem = os.path.basename(t)[len("test_"):-3]
        for target in targets:
            if os.path.splitext(os.path.basename(target))[0] == stem and t not in selected:
                selected[t] = target + " (meme nom)"

    other = [t for t in targets if t not in FULL_SUITE and not t.endswith(CODE_EXT)
             and not any(cites(texts.get(x, read(x)), k) for x in tests for k in keys_of(t, auto))]
    if other:
        print("Sans test (cite par aucun test) : " + ", ".join(other))
    if full:
        print("TOUTE LA SUITE : changement global (%s)" % ", ".join(full))
        print("powershell -NoProfile -ExecutionPolicy Bypass -File run_tests.ps1")
        return
    if not selected:
        print("Aucun test lie trouve : ecris-en un pour cette fonctionnalite.")
        return
    for t, why in sorted(selected.items()):
        print("%-40s %s" % (os.path.basename(t), why))
    if len(selected) > FULL_RATIO * len(tests):
        print("\n%d/%d fichiers : lance toute la suite." % (len(selected), len(tests)))
        print("powershell -NoProfile -ExecutionPolicy Bypass -File run_tests.ps1")
        return
    names = " ".join(os.path.basename(t)[:-3] for t in sorted(selected))
    print("\n%d/%d fichiers :" % (len(selected), len(tests)))
    print("powershell -NoProfile -ExecutionPolicy Bypass -File run_tests.ps1 " + names)


if __name__ == "__main__":
    main()

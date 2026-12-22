"""Hook PreToolUse du sous-agent code-reviewer.

N'autorise que des commandes git en lecture seule (status, diff, log, show,
ls-files), sans enchainement de commandes ni redirection. Toute autre
commande Bash est bloquee (code de sortie 2, message renvoye a l'agent).
"""
import json
import re
import shlex
import sys

ALLOWED_SUBCOMMANDS = {"status", "diff", "log", "show", "ls-files"}
# Options qui ecrivent un fichier ou lancent un programme externe.
FORBIDDEN_OPTIONS = ("--output", "--ext-diff", "--textconv", "--exec")
# Enchainement, redirection, substitution : interdits.
FORBIDDEN_CHARS = re.compile(r"[;&|<>`$\n\r]")


def refuse(reason):
    print(
        "Commande refusee (code-reviewer est en lecture seule) : " + reason
        + ". Seuls 'git status', 'git diff', 'git log', 'git show' et"
        " 'git ls-files' sont autorises, sans redirection ni enchainement.",
        file=sys.stderr,
    )
    sys.exit(2)


def main():
    try:
        data = json.load(sys.stdin)
    except (ValueError, OSError):
        refuse("entree du hook illisible")
    if data.get("tool_name") != "Bash":
        sys.exit(0)
    command = (data.get("tool_input") or {}).get("command", "").strip()
    if FORBIDDEN_CHARS.search(command):
        refuse("caractere de shell interdit")
    try:
        args = shlex.split(command)
    except ValueError:
        refuse("commande mal formee")
    if len(args) < 2 or args[0] != "git":
        refuse("ce n'est pas une commande git")
    if args[1] not in ALLOWED_SUBCOMMANDS:
        refuse("sous-commande git '" + args[1] + "' non autorisee")
    for arg in args[2:]:
        if arg.startswith(FORBIDDEN_OPTIONS):
            refuse("option '" + arg + "' interdite")
    sys.exit(0)


if __name__ == "__main__":
    main()

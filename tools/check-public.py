#!/usr/bin/env python3
"""The scan this folder had to pass before publication.

usage: python3 tools/check-public.py [--deny-file FILE] [ROOT]

It walks ROOT (default: the repository root) and exits 1 if any file holds:

  - a path into a home folder or into a tool's private folder;
  - an email address that is not on example.com;
  - a JWT, unless it is the Supabase CLI's published local demo key
    (the anon key anywhere, the service-role key only in app/.env);
  - a hosted project's host name (a real one, not a placeholder);
  - a Lovable project link with a project id in it;
  - an API key or private key of a known shape;
  - an em dash in a Markdown file that we wrote.

Names and identifiers that must not be published cannot be written into a
public file either. They go in a private deny-list, one regular expression
per line, passed with --deny-file. A line may add, after a tab, file globs
separated by commas and, after another tab, a line pattern: a match in such
a file is allowed, or only on such a line when a line pattern is given.

For each hit it prints the file, the line number, the rule and the matched
word. It never prints the whole line, and it prints only the start of a key.

The patterns below are written so that this file passes its own scan.
"""
import base64, fnmatch, json, os, re, sys

SKIP_DIRS = {".git", "node_modules", "__pycache__", ".work", ".temp", ".branches", "dist"}

# Markdown that is a tool's output, or quotes it, keeps the tool's own punctuation.
# In the two app folders only the README is ours.
EM_DASH_EXEMPT = ("runs/", "grading/packets/", "grading/disagreements.md")
APP_FOLDERS = ("app/", "app-after-lovable-assistant/")


def our_markdown(rel):
    if not rel.endswith(".md") or rel.startswith(EM_DASH_EXEMPT):
        return False
    if rel.startswith(APP_FOLDERS):
        return rel.split("/", 1)[1] == "README.md"
    return True

JWT = re.compile(r"eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}")
EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@([A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+)")

RULES = [
    ("home path", re.compile(r"/Users[/]|/home[/][a-z0-9_.-]+[/]")),
    ("private tool folder", re.compile(r"[.]claude/")),
    ("hosted project host", re.compile(r"(?<!<project-ref>[.])supabase[.]co(?![A-Za-z])")),
    ("hosted project host", re.compile(r"[A-Za-z0-9-]+[.]lovable[.](?:app|cloud)|[A-Za-z0-9-]+[.]lovableproject[.]com")),
    ("project link with an id", re.compile(r"lovable[.]dev/projects/[0-9a-f]{8}-[0-9a-f]{4}")),
    ("key", re.compile(r"sb_(?:publishable|secret)_[A-Za-z0-9_-]{16,}|sk_live_[A-Za-z0-9]{16,}|gh[pousr]_[A-Za-z0-9]{30,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----")),
    ("person with a hardware key", re.compile(r"\b(?:his|her)\b[^.\n]{0,40}hardware key", re.I)),
]


def jwt_ok(token, rel):
    try:
        part = token.split(".")[1]
        claims = json.loads(base64.urlsafe_b64decode(part + "=" * (-len(part) % 4)))
    except Exception:
        return False
    if claims.get("iss") != "supabase-demo":
        return False
    if claims.get("role") == "anon":
        return True
    return claims.get("role") == "service_role" and rel == "app/.env"


def email_ok(match):
    domain = match.group(1).lower()
    if domain == "example.com" or domain.endswith(".example.com") or domain.endswith(".example"):
        return True
    # name@1.2.3 is a package version, user@127.0.0.1 a local address
    return domain[0].isdigit()


def load_deny(path):
    out = []
    for raw in open(path, encoding="utf-8"):
        raw = raw.rstrip("\n")
        if not raw.strip() or raw.startswith("#"):
            continue
        parts = raw.split("\t")
        globs = [g for g in parts[1].split(",") if g] if len(parts) > 1 else []
        out.append((re.compile(parts[0], re.I), globs, re.compile(parts[2]) if len(parts) > 2 else None))
    return out


def scan(root, deny):
    hits, files = [], 0
    for folder, dirs, names in os.walk(root):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
        for name in sorted(names):
            path = os.path.join(folder, name)
            rel = os.path.relpath(path, root).replace(os.sep, "/")
            try:
                text = open(path, encoding="utf-8").read()
            except (UnicodeDecodeError, OSError):
                hits.append((rel, 0, "not readable as UTF-8 text", ""))
                continue
            files += 1
            em = our_markdown(rel)
            for n, line in enumerate(text.split("\n"), 1):
                for label, pattern in RULES:
                    for m in pattern.finditer(line):
                        word = m.group(0)
                        hits.append((rel, n, label, word[:12] + "..." if label == "key" else word[:60]))
                for m in JWT.finditer(line):
                    if not jwt_ok(m.group(0), rel):
                        hits.append((rel, n, "JWT", m.group(0)[:6] + "..."))
                for m in EMAIL.finditer(line):
                    if not email_ok(m):
                        hits.append((rel, n, "email address", "...@" + m.group(1)))
                if em and "—" in line:
                    hits.append((rel, n, "em dash in our Markdown", "U+2014"))
                for pattern, globs, allow in deny:
                    for m in pattern.finditer(line):
                        if any(fnmatch.fnmatch(rel, g) for g in globs) and (allow is None or allow.search(line)):
                            continue
                        hits.append((rel, n, "private deny-list", m.group(0)[:40]))
    return hits, files


def main(argv):
    deny, args = [], list(argv)
    if "--deny-file" in args:
        i = args.index("--deny-file")
        deny = load_deny(args[i + 1])
        del args[i:i + 2]
    root = args[0] if args else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    hits, files = scan(root, deny)
    for rel, n, label, word in hits:
        print("%s:%d: %s: %s" % (rel, n, label, word))
    print("%d files scanned, %d private patterns, %d hits" % (files, len(deny), len(hits)))
    return 1 if hits else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

#!/usr/bin/env python3
"""Rewrite legacy all-uppercase escaped symbol names in Common Lisp source.

Native modern SBCL creates target symbols in lowercase; at build time the
reader lowercases escaped legacy names such as |INTERNAL-CH|.  Source that is
loaded again at run time (for example src/code/brothertree.lisp) would read
those names back in uppercase unless the source itself is modernized.

For an escaped name that is all uppercase, consists only of characters that
are safe in a bare symbol token, and appears as the entire symbol name
(optionally after a package prefix), replace |NAME| with bare lowercase name.
This is equivalent under both readers: the ANSI reader upcases the bare token,
and a modern reader preserves the lowercase spelling.

Strings, comments, character literals, and escaped names containing lowercase
letters or unsafe characters are left untouched.  Use --dry-run to inspect.
"""

import argparse
import sys


DELIMITERS = set("()'`\",;")


def safe_bare(name):
    if not name:
        return False
    if not ("A" <= name[0] <= "Z"):
        return False
    if not any("A" <= ch <= "Z" for ch in name):
        return False
    for ch in name:
        if ch.islower():
            return False
        if ch.isspace() or ch in DELIMITERS:
            return False
        if ch in "|\\#:":
            return False
        if ord(ch) < 33 or ord(ch) > 126:
            return False
    return True


def convert_token(token):
    first = token.find("|")
    if first < 0 or not token.endswith("|"):
        return token
    prefix = token[:first]
    if prefix and not (prefix.endswith(":") or prefix.endswith("::")):
        return token
    name = token[first + 1:-1]
    if "|" in name or "\\" in name:
        return token
    if not safe_bare(name):
        return token
    return prefix + name.lower()


def transform(source):
    out = []
    i = 0
    n = len(source)
    while i < n:
        c = source[i]
        if c == ";":
            j = source.find("\n", i)
            if j < 0:
                out.append(source[i:])
                break
            out.append(source[i:j + 1])
            i = j + 1
            continue
        if c == "#" and i + 1 < n and source[i + 1] == "|":
            depth = 1
            j = i + 2
            while j < n and depth:
                if source[j] == "#" and j + 1 < n and source[j + 1] == "|":
                    depth += 1
                    j += 2
                elif source[j] == "|" and j + 1 < n and source[j + 1] == "#":
                    depth -= 1
                    j += 2
                else:
                    j += 1
            out.append(source[i:j])
            i = j
            continue
        if c == '"':
            j = i + 1
            while j < n:
                if source[j] == "\\":
                    j += 2
                    continue
                if source[j] == '"':
                    j += 1
                    break
                j += 1
            out.append(source[i:j])
            i = j
            continue
        if c == "#" and i + 1 < n and source[i + 1] == "\\":
            j = i + 2
            if j < n and (source[j].isalnum() or source[j] in "+-"):
                while j < n and (source[j].isalnum() or source[j] in "+-_."):
                    j += 1
            elif j < n:
                j += 1
            out.append(source[i:j])
            i = j
            continue
        if c in DELIMITERS or c.isspace():
            out.append(c)
            i += 1
            continue
        # A token: read until a delimiter, handling |...| and backslash escapes.
        j = i
        while j < n:
            ch = source[j]
            if ch.isspace() or ch in DELIMITERS:
                break
            if ch == "\\":
                j += 2
                continue
            if ch == "|":
                k = j + 1
                while k < n:
                    if source[k] == "\\":
                        k += 2
                        continue
                    if source[k] == "|":
                        k += 1
                        break
                    k += 1
                j = k
                continue
            j += 1
        token = source[i:j]
        replacement = convert_token(token)
        out.append(replacement)
        i = j
    return "".join(out)


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="+")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(argv)
    total = 0
    for path in args.files:
        with open(path, encoding="utf-8") as handle:
            source = handle.read()
        result = transform(source)
        if result == source:
            continue
        changed = sum(1 for a, b in zip(source, result) if a != b)
        total += changed
        print(f"{path}: {changed} characters")
        if not args.dry_run:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(result)
    if total:
        print(f"total: {total} characters")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

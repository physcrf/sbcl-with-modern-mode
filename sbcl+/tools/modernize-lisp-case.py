#!/usr/bin/env python3
"""Lowercase unescaped symbol/identifier characters in Common Lisp source.

This is a source modernization helper for the native modern SBCL port.  In an
ANSI readtable the reader upcases unescaped symbol characters, so ANSI-style
source spells symbols in uppercase.  A modern SBCL reads with :preserve, so the
same source must spell those symbols in lowercase.  This tool performs exactly
the transformation that a :downcase readtable would have performed, while
leaving strings, comments, character literals and escaped symbol sections
untouched:

* `;` comments and `#| ... |#` block comments are copied verbatim
* `"..."` strings are copied verbatim
* `#\\X` character literals are copied verbatim
* `|...|` and `\\x` escapes inside symbols are copied verbatim
* all other uppercase characters are lowercased

Because the ANSI reader upcases lowercase symbols too, converted files remain
readable in ANSI builds.  Run with --dry-run to print file statistics.
"""

import argparse
import sys


def transform(source: str) -> str:
    out = []
    i = 0
    n = len(source)
    while i < n:
        c = source[i]

        # Line comment.
        if c == ";":
            j = source.find("\n", i)
            if j < 0:
                out.append(source[i:])
                return "".join(out)
            out.append(source[i:j + 1])
            i = j + 1
            continue

        # String literal.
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

        # Block comment, nestable.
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

        # Character literal: #\x or #\CharName.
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

        # Escaped symbol section.
        if c == "|":
            j = i + 1
            while j < n:
                if source[j] == "\\":
                    j += 2
                    continue
                if source[j] == "|":
                    j += 1
                    break
                j += 1
            out.append(source[i:j])
            i = j
            continue

        # Single escape: the next character keeps its case.
        if c == "\\":
            out.append(source[i:i + 2])
            i += 2
            continue

        if c.isupper():
            out.append(c.lower())
        else:
            out.append(c)
        i += 1
    return "".join(out)


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="+", help="Common Lisp source files")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(argv)

    changed_files = 0
    changed_chars = 0
    for path in args.files:
        with open(path, encoding="utf-8") as handle:
            source = handle.read()
        result = transform(source)
        if result == source:
            continue
        changed = sum(1 for a, b in zip(source, result) if a != b)
        changed_files += 1
        changed_chars += changed
        print(f"{path}: {changed} characters")
        if not args.dry_run:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(result)
    print(f"{changed_files} files, {changed_chars} characters changed")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

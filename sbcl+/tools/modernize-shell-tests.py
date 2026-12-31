#!/usr/bin/env python3
"""Modernize Lisp snippets embedded in shell test scripts.

Shell tests embed Lisp source in heredocs and in --eval arguments.  Apply the
same symbol-token lowercasing as tools/modernize-lisp-case.py to those Lisp
regions, leaving the surrounding shell code untouched.

Regions handled:
* heredoc bodies (the whole body is transformed as one Lisp chunk)
* single-quoted --eval arguments
* single-quoted `echo '(...)'` Lisp forms

Run with --dry-run to report changes.
"""

import argparse
import importlib.util
import pathlib
import re
import sys


def load_transform():
    here = pathlib.Path(__file__).resolve().parent
    spec = importlib.util.spec_from_file_location(
        "modernize_lisp_case", here / "modernize-lisp-case.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.transform


ALWAYS = object()


def protect_expansions(body):
    """Protect shell $ expansions in an unquoted heredoc body."""
    saved = []

    def repl(match):
        saved.append(match.group(0))
        return "\x01%d\x02" % (len(saved) - 1)

    body = re.sub(r"\$(?:\{[^}]*\}|[A-Za-z_][A-Za-z0-9_]*|[0-9?*@#$-])",
                  repl, body)
    return body, saved


def restore_expansions(body, saved):
    for index, value in enumerate(saved):
        body = body.replace("\x01%d\x02" % index, value)
    return body


def convert(text, transform):
    lines = text.splitlines(keepends=True)
    out = []
    i = 0
    n = len(lines)
    while i < n:
        line = lines[i]
        match = re.search(r"<<-?\s*(\\?)(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\2",
                          line)
        if match:
            quoted = bool(match.group(1) or match.group(2))
            delimiter = match.group(3)
            out.append(line)
            i += 1
            body = []
            while i < n and lines[i].rstrip("\n") != delimiter:
                body.append(lines[i])
                i += 1
            chunk = "".join(body)
            if quoted:
                out.append(transform(chunk))
            else:
                chunk, saved = protect_expansions(chunk)
                out.append(restore_expansions(transform(chunk), saved))
            if i < n:
                out.append(lines[i])
                i += 1
            continue
        out.append(line)
        i += 1
    text = "".join(out)

    # Single-quoted --eval arguments.
    def eval_repl(match):
        return match.group(1) + transform(match.group(2)) + match.group(3)

    text = re.sub(r"(--eval\s+')([^']*)(')", eval_repl, text)

    # Single-quoted Lisp forms passed to echo.
    def echo_repl(match):
        prefix, body, suffix = match.group(1), match.group(2), match.group(3)
        if not body.lstrip().startswith("("):
            return match.group(0)
        return prefix + transform(body) + suffix

    text = re.sub(r"(echo\s+')([^']*)(')", echo_repl, text)
    return text


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="+")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(argv)
    transform = load_transform()
    for path in args.files:
        with open(path, encoding="utf-8") as handle:
            source = handle.read()
        result = convert(source, transform)
        if result == source:
            continue
        changed = sum(1 for a, b in zip(source, result) if a != b)
        print(f"{path}: {changed} characters")
        if not args.dry_run:
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(result)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

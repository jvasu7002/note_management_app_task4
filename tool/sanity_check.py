#!/usr/bin/env python3
"""Static sanity checks for the NoteNest Dart sources.

Verifies (without a Dart SDK):
  * balanced () [] {} outside strings/comments in every .dart file
  * every relative import resolves to an existing file
  * every package: import targets a declared dependency
  * no TODO/FIXME/placeholder markers left behind
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB_DIRS = ["lib", "test"]
DECLARED_DEPS = {"flutter", "sqflite", "path", "intl", "flutter_test", "notenest"}


def dart_files():
    for base in LIB_DIRS:
        for dirpath, _dirnames, filenames in os.walk(os.path.join(ROOT, base)):
            for name in filenames:
                if name.endswith(".dart"):
                    yield os.path.join(dirpath, name)


def strip_strings_and_comments(src: str) -> str:
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        # line comment
        if c == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                i += 1
            continue
        # block comment
        if c == "/" and i + 1 < n and src[i + 1] == "*":
            i += 2
            while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            i += 2
            continue
        # raw strings
        if c == "r" and i + 1 < n and src[i + 1] in "'\"":
            quote = src[i + 1]
            i += 2
            while i < n and src[i] != quote:
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            i += 1
            continue
        # strings (with simple ${...} handling: braces inside are tracked)
        if c in "'\"":
            # triple quoted?
            if src.startswith(c * 3, i):
                quote = c * 3
                i += 3
                while i + 2 < n and not src.startswith(quote, i):
                    if src[i] == "$" and i + 1 < n and src[i + 1] == "{":
                        depth = 1
                        i += 2
                        while i < n and depth:
                            if src[i] == "{":
                                depth += 1
                            elif src[i] == "}":
                                depth -= 1
                            elif src[i] == "\n":
                                out.append("\n")
                            i += 1
                        continue
                    if src[i] == "\n":
                        out.append("\n")
                    i += 1
                i += 3
                continue
            quote = c
            i += 1
            while i < n and src[i] != quote:
                if src[i] == "\\":
                    i += 2
                    continue
                if src[i] == "$" and i + 1 < n and src[i + 1] == "{":
                    depth = 1
                    i += 2
                    while i < n and depth:
                        if src[i] == "{":
                            depth += 1
                        elif src[i] == "}":
                            depth -= 1
                        elif src[i] == "\n":
                            out.append("\n")
                        i += 1
                    continue
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            i += 1
            continue
        out.append(c)
        i += 1
    return "".join(out)


def check_balance(path, src, errors):
    stripped = strip_strings_and_comments(src)
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    line = 1
    for ch in stripped:
        if ch == "\n":
            line += 1
        elif ch in "([{":
            stack.append((ch, line))
        elif ch in ")]}":
            if not stack or stack[-1][0] != pairs[ch]:
                errors.append(f"{path}:{line}: unmatched '{ch}'")
                return
            stack.pop()
    if stack:
        ch, ln = stack[-1]
        errors.append(f"{path}:{ln}: unclosed '{ch}'")


def check_imports(path, src, errors):
    rel = os.path.relpath(path, ROOT)
    for match in re.finditer(r"^import\s+'([^']+)';", src, re.M):
        target = match.group(1)
        if target.startswith("dart:"):
            continue
        if target.startswith("package:"):
            pkg = target[len("package:"):].split("/")[0]
            if pkg not in DECLARED_DEPS:
                errors.append(f"{rel}: import of undeclared package '{pkg}'")
            elif pkg == "notenest":
                rest = target[len("package:notenest/"):]
                if not os.path.exists(os.path.join(ROOT, "lib", rest)):
                    errors.append(f"{rel}: package import not found: {target}")
        else:
            resolved = os.path.normpath(os.path.join(os.path.dirname(path), target))
            if not os.path.exists(resolved):
                errors.append(f"{rel}: relative import not found: {target}")


def check_markers(path, src, errors):
    rel = os.path.relpath(path, ROOT)
    for i, line in enumerate(src.splitlines(), 1):
        if re.search(r"\b(TODO|FIXME|XXX|HACK)\b", line):
            errors.append(f"{rel}:{i}: leftover marker: {line.strip()}")
        if "\t" in line:
            errors.append(f"{rel}:{i}: tab character found")


def main():
    errors = []
    count = 0
    for path in dart_files():
        count += 1
        with open(path, encoding="utf-8") as handle:
            src = handle.read()
        check_balance(path, src, errors)
        check_imports(path, src, errors)
        check_markers(path, src, errors)
        if not src.endswith("\n"):
            errors.append(f"{os.path.relpath(path, ROOT)}: missing trailing newline")
    print(f"checked {count} dart files")
    if errors:
        print("PROBLEMS:")
        for err in errors:
            print("  " + err)
        sys.exit(1)
    print("all checks passed")


if __name__ == "__main__":
    main()

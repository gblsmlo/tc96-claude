"""Feature-Sliced Design probes: import, public-API and structure checks (FSD-* IDs).

Prints one finding per line:  ID <TAB> severity <TAB> path:line <TAB> message
then a summary per ID. Exit status is 0 even with findings; read them, do not gate on it.

Usage:
  python3 -I fsd_probes.py [--root DIR] [--usage] [FILE ...]

  --root DIR   the FSD source root (default: src/ or ., whichever has FSD layers)
  --usage      also count consumers per slice (FSD-PLACE-02, FSD-SLICE-02); for audits
  FILE ...     report only findings in these files and in folders that contain them
               (a review passes the files of the diff); default: the whole root

Exceptions: a comment `fsd-allow FSD-XXX-NN: <reason>` on the import line or the line
above turns that finding into severity `info` (documented). See docs/fsd/rules.md.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

LAYERS = ["shared", "entities", "features", "widgets", "pages", "processes", "app"]
RANK = {name: i for i, name in enumerate(LAYERS)}
SLICED = {"entities", "features", "widgets", "pages", "processes"}
SEGMENTS = {"ui", "model", "api", "lib", "config"}
CODE_EXT = (".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs", ".vue", ".svelte", ".astro")
INDEX_NAMES = {"index", "index.server", "index.client"}
SKIP_DIRS = {"node_modules", ".git", "dist", "build", ".output", ".next", ".nuxt", "coverage"}
TECHNICAL_NAMES = {"types", "utils", "helpers", "helper", "util"}
EXCESSIVE_SLICES = 20

IMPORT_RE = re.compile(
    r"""(?:^|[;\s])(?:import|export)\s+(?:type\s+)?[^'"`;]*?\bfrom\s*['"]([^'"]+)['"]"""
    r"""|(?:^|[;\s])import\s*['"]([^'"]+)['"]"""
    r"""|\bimport\(\s*['"]([^'"]+)['"]\s*\)"""
    r"""|\brequire\(\s*['"]([^'"]+)['"]\s*\)""",
    re.M,
)
ALLOW_RE = re.compile(r"fsd-allow\s+(FSD-[A-Z]+-\d{2})\s*:\s*\S")


class Unit:
    """Where a path sits in FSD terms."""

    def __init__(self, layer: str | None, slice_: str | None, segment: str | None, rest: list[str]):
        self.layer, self.slice, self.segment, self.rest = layer, slice_, segment, rest

    @property
    def key(self) -> str:
        return f"{self.layer}/{self.slice}" if self.slice else f"{self.layer}/{self.segment or ''}"


def has_files(d: Path) -> bool:
    return any(p.is_file() for p in d.rglob("*") if not (set(p.parts) & SKIP_DIRS))


def is_slice_dir(d: Path) -> bool:
    if not d.is_dir():
        return False
    if any((d / f"index{ext}").exists() for ext in CODE_EXT):
        return True
    return any((d / s).is_dir() for s in SEGMENTS)


FSD_MARKERS = ("pages", "entities", "widgets", "processes")


def find_root(cwd: Path) -> Path:
    """FSD = shared/ plus a layer only FSD has. features/ + shared/ alone is Feature-Based Architecture."""
    for cand in (cwd / "src", cwd):
        if (cand / "shared").is_dir() and any((cand / m).is_dir() for m in FSD_MARKERS):
            return cand
    sys.exit("no FSD root found: expected shared/ plus pages/, entities/ or widgets/ under src/ or . "
             "(features/ + shared/ alone is Feature-Based Architecture)")


def load_aliases(cwd: Path, root: Path) -> dict[str, Path]:
    aliases: dict[str, Path] = {"@/": root, "~/": root}
    for name in ("tsconfig.json", "tsconfig.app.json", "jsconfig.json"):
        f = cwd / name
        if not f.exists():
            continue
        text = re.sub(r"//[^\n]*|/\*.*?\*/", "", f.read_text(), flags=re.S)
        text = re.sub(r",(\s*[}\]])", r"\1", text)
        try:
            opts = json.loads(text).get("compilerOptions", {})
        except json.JSONDecodeError:
            continue
        base = cwd / opts.get("baseUrl", ".")
        for pattern, targets in (opts.get("paths") or {}).items():
            if pattern.endswith("/*") and targets:
                aliases[pattern[:-1]] = (base / targets[0].rstrip("*").rstrip("/")).resolve()
    return aliases


def classify(path: Path, root: Path) -> Unit | None:
    try:
        parts = list(path.resolve().relative_to(root.resolve()).parts)
    except ValueError:
        return None
    if not parts or parts[0] not in RANK:
        return None
    layer, rest = parts[0], parts[1:]
    if layer not in SLICED:
        return Unit(layer, None, rest[0] if rest else None, rest[1:])
    if not rest:
        return Unit(layer, None, None, [])
    first = root / layer / rest[0]
    if not is_slice_dir(first) and len(rest) > 1 and is_slice_dir(first / rest[1]):
        return Unit(layer, f"{rest[0]}/{rest[1]}", None, rest[2:])  # slice group
    return Unit(layer, rest[0], None, rest[1:])


def resolve(spec: str, src: Path, aliases: dict[str, Path]) -> Path | None:
    for prefix, target in sorted(aliases.items(), key=lambda kv: -len(kv[0])):
        if spec.startswith(prefix):
            return target / spec[len(prefix):]
    if spec.startswith("."):
        return (src.parent / spec).resolve()
    return None  # a package


def strip_ext(name: str) -> str:
    for ext in CODE_EXT:
        if name.endswith(ext):
            return name[: -len(ext)]
    return name


def line_of(text: str, pos: int) -> int:
    return text.count("\n", 0, pos) + 1


def allowed(lines: list[str], lineno: int, rule: str) -> bool:
    for ln in (lineno, lineno - 1):
        if 1 <= ln <= len(lines):
            m = ALLOW_RE.search(lines[ln - 1])
            if m and m.group(1) == rule:
                return True
    return False


def code_files(root: Path):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for f in filenames:
            if f.endswith(CODE_EXT) and not f.endswith(".gen.ts"):
                yield Path(dirpath) / f


def check_imports(root: Path, aliases: dict[str, Path], emit, edges):
    for src in code_files(root):
        su = classify(src, root)
        if su is None:
            continue
        text = src.read_text(errors="replace")
        lines = text.splitlines()
        for m in IMPORT_RE.finditer(text):
            spec = next(g for g in m.groups() if g)
            target = resolve(spec, src, aliases)
            if target is None:
                continue
            tu = classify(target, root)
            if tu is None:
                continue
            ln = line_of(text, m.start(m.lastindex))
            if tu.slice and tu.key != su.key:
                edges[tu.key].add(su.key)

            def flag(rule: str, sev: str, msg: str):
                emit(rule, "info" if allowed(lines, ln, rule) else sev, src, ln,
                     msg + (" (documented with fsd-allow)" if allowed(lines, ln, rule) else ""))

            # FSD-IMP-01: only strictly lower layers (app and shared may import their own segments)
            if RANK[tu.layer] > RANK[su.layer]:
                flag("FSD-IMP-01", "blocker", f"{su.layer} imports upward from {tu.layer}: '{spec}'")
                continue
            if tu.layer == su.layer and tu.layer in SLICED:
                if tu.slice is None or su.slice is None or tu.slice == su.slice:
                    continue
                if tu.rest[:1] == ["@x"]:
                    reader = strip_ext(tu.rest[1]) if len(tu.rest) > 1 else ""
                    if tu.layer != "entities":
                        flag("FSD-X-01", "major", f"@x is for entities only, used in {tu.layer}: '{spec}'")
                    elif reader != su.slice.split("/")[-1]:
                        flag("FSD-X-01", "major", f"@x/{reader} is read by '{su.slice}', not by '{reader}': '{spec}'")
                    else:
                        emit("FSD-X-01", "info", src, ln, f"entity cross-import through @x: '{spec}' (merge impossible? say why)")
                    continue
                flag("FSD-IMP-02", "blocker", f"same-layer cross-import {su.key} -> {tu.key}: '{spec}'")
                continue
            # Public API checks apply to imports that leave the importing unit
            if tu.key == su.key:
                continue
            if tu.layer == "shared" or tu.layer == "app":
                if tu.layer == "shared" and tu.segment is None:
                    flag("FSD-API-02", "major", f"import from top-level shared ('{spec}'): import a segment, e.g. @/shared/ui")
                    continue
                seg_dir = root / tu.layer / (tu.segment or "")
                seg_has_index = any((seg_dir / f"index{e}").exists() for e in CODE_EXT)
                if tu.rest and seg_has_index:
                    flag("FSD-API-02", "major", f"bypasses {tu.layer}/{tu.segment}/index: '{spec}'")
                elif len(tu.rest) > 1 and strip_ext(tu.rest[-1]) not in INDEX_NAMES:
                    folder = seg_dir / tu.rest[0]
                    if folder.is_dir() and any((folder / f"index{e}").exists() for e in CODE_EXT):
                        flag("FSD-API-02", "major", f"reaches past {tu.layer}/{tu.segment}/{tu.rest[0]}/index: '{spec}'")
                continue
            if tu.slice and tu.rest and not (len(tu.rest) == 1 and strip_ext(tu.rest[0]) in INDEX_NAMES):
                flag("FSD-API-01", "major", f"bypasses the public API of {tu.key}: '{spec}'")


def check_structure(root: Path, emit):
    for layer in LAYERS:
        d = root / layer
        if not d.is_dir():
            continue
        if not has_files(d):
            emit("FSD-LAYER-01", "minor", d, 0, f"empty layer folder '{layer}/'")
            continue
        if layer == "widgets":
            emit("FSD-LAYER-02", "info", d, 0, "widgets layer is discouraged; keep it, but place new code in pages/features/shared/app")
        if layer == "processes":
            emit("FSD-LAYER-03", "major", d, 0, "processes layer is deprecated in FSD v2.1")
        if layer == "shared" and any((d / f"index{e}").exists() for e in CODE_EXT):
            emit("FSD-API-02", "major", d / "index.ts", 0, "top-level shared/index exists; give each segment its own public API")
        if layer in SLICED:
            for child in sorted(p for p in d.iterdir() if p.is_dir()):
                if child.name in SEGMENTS:
                    emit("FSD-SEG-01", "major", child, 0, f"segment '{child.name}/' directly under {layer}/: {layer} needs slices first")
                    continue
                slices = [child] if is_slice_dir(child) else [c for c in child.iterdir() if c.is_dir() and is_slice_dir(c)]
                if not slices and has_files(child):
                    slices = [child]
                for s in slices:
                    if not any((s / f"index{e}").exists() for e in CODE_EXT):
                        emit("FSD-API-03", "major", s, 0, f"slice {layer}/{s.relative_to(d)} has no public API (index.ts)")
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [x for x in dirnames if x not in SKIP_DIRS]
        here = Path(dirpath)
        if "assets" in dirnames:
            u = classify(here / "assets", root)
            if u and (u.segment == "assets" or (u.slice and u.rest == ["assets"])):
                emit("FSD-ASSET-01", "minor", here / "assets", 0, "top-level assets/ segment: keep assets next to the code that uses them")
        for f in filenames:
            if f.endswith(CODE_EXT) and strip_ext(f).split(".")[0] in TECHNICAL_NAMES:
                emit("FSD-NAME-01", "minor", here / f, 0, f"technical-role file name '{f}': name it after its domain")


def check_usage(root: Path, edges, emit):
    per_layer = Counter()
    for layer in ("entities", "features", "widgets"):
        d = root / layer
        if not d.is_dir():
            continue
        for child in sorted(p for p in d.iterdir() if p.is_dir() and p.name not in SEGMENTS):
            slices = [child] if is_slice_dir(child) else [c for c in child.iterdir() if c.is_dir() and is_slice_dir(c)]
            for s in slices:
                key = f"{layer}/{s.relative_to(d).as_posix()}"
                per_layer[layer] += 1
                consumers = edges.get(key, set())
                if not consumers:
                    emit("FSD-PLACE-02", "major", s, 0, f"{key} has no consumers: merge it into where it belongs or delete it")
                elif len(consumers) == 1 and not next(iter(consumers)).startswith("app/"):
                    emit("FSD-PLACE-02", "major", s, 0, f"{key} has a single consumer ({next(iter(consumers))}): keep it at the consumer")
    for layer, n in per_layer.items():
        if n > EXCESSIVE_SLICES:
            emit("FSD-SLICE-02", "minor", root / layer, 0, f"{layer}/ has {n} slices: consider merging or slice groups")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root")
    ap.add_argument("--usage", action="store_true")
    ap.add_argument("files", nargs="*")
    a = ap.parse_args()
    cwd = Path.cwd()
    root = (cwd / a.root).resolve() if a.root else find_root(cwd)
    aliases = load_aliases(cwd, root)
    scope = [Path(f).resolve() for f in a.files]

    findings = []

    def in_scope(p: Path) -> bool:
        if not scope:
            return True
        p = p.resolve()
        return any(p == s or s.is_relative_to(p) if p.is_dir() else p == s for s in scope)

    def emit(rule, sev, path: Path, line: int, msg: str):
        if in_scope(path):
            rel = os.path.relpath(path, cwd)
            findings.append((rule, sev, f"{rel}:{line}" if line else rel, msg))

    edges: dict[str, set[str]] = defaultdict(set)
    check_imports(root, aliases, emit, edges)
    check_structure(root, emit)
    if a.usage:
        check_usage(root, edges, emit)

    order = {"blocker": 0, "major": 1, "minor": 2, "info": 3}
    findings.sort(key=lambda f: (order[f[1]], f[0], f[2]))
    for f in findings:
        print("\t".join(f))
    counts = Counter((f[0], f[1]) for f in findings)
    print(f"\n== summary  root={os.path.relpath(root, cwd)}  findings={len(findings)}")
    for (rule, sev), n in sorted(counts.items(), key=lambda kv: (order[kv[0][1]], kv[0][0])):
        print(f"   {n:4d}  {sev:7s}  {rule}")


if __name__ == "__main__":
    main()

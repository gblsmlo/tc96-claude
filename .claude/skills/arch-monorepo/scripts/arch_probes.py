#!/usr/bin/env python3
"""Architecture probes for a TypeScript monorepo cut by capability.

Rules: Feature Architecture (.claude/docs/architecture/feature-architecture.md), ARCH-* and ARCH-APP-*,
plus MONO-03 and MONO-12 from the monorepo note.

Usage:
  python3 -I arch_probes.py [--root DIR] [--app DIR] [--fan-in N]

  --root DIR   the monorepo root, the folder whose package.json declares "workspaces" (default: .)
  --app DIR    run only the app-scale probes, on one app (e.g. apps/admin)
  --fan-in N   lateral fan-in that becomes a finding (default: 3, MONO-12)

Output: one line per finding, tab-separated: severity, rule, file:line, message.
Exit: 1 when a critical or high finding exists, 0 otherwise, 2 on a usage error.

Workspace types come from the `tc96` manifest when a workspace declares one (`"tc96": { "kind": ... }`,
with a `platform` per exports entry), else from the path: packages/core/shared is the shared kernel,
packages/core/* a capability, packages/infra/* infra, apps/* an app (client when it depends on a UI
framework or Vite, server when it depends on an HTTP framework), anything else generic.

What ships to the browser is read, not assumed: tests and config files never do; in a full-stack
client (TanStack Start, Next, Remix, React Router, an Astro server adapter) a file under src/server/,
a *.server.ts file or a file that declares a server function runs on the server; and an entry whose
import closure reaches only schema libraries is isomorphic, so a client may import its values.
Comments are blanked before reading, so an import or an env read quoted in a JSDoc is not a finding.
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import re
import sys
from collections import defaultdict
from dataclasses import dataclass, field
from pathlib import Path

SKIP_DIRS = {"node_modules", "dist", "build", ".output", ".turbo", ".git", "coverage", ".next", "drizzle"}
SOURCE_SUFFIXES = {".ts", ".tsx", ".mts", ".cts"}

CLIENT_DEPS = {"react", "react-dom", "vue", "svelte", "solid-js", "vite", "@tanstack/react-router", "next", "astro"}
# A client whose framework also runs code on the server: some of its files never reach the browser.
FULLSTACK_DEPS = {
    "@tanstack/react-start", "@tanstack/start", "next", "@remix-run/react", "@react-router/dev", "nuxt",
    "@sveltejs/kit", "@astrojs/node", "@astrojs/vercel", "@astrojs/netlify", "@astrojs/cloudflare",
}
SERVER_DEPS = {"elysia", "hono", "express", "fastify", "@nestjs/core", "koa"}

# Specifiers that make a domain package technical (ARCH-04). Prefix match on the package name.
TECHNICAL = (
    "drizzle-orm", "drizzle-zod", "drizzle-kit", "postgres", "pg", "mysql2", "better-sqlite3", "@libsql/",
    "kysely", "prisma", "@prisma/", "typeorm", "mongoose", "ioredis", "redis", "bun:sqlite",
    "elysia", "@elysiajs/", "hono", "express", "fastify", "@nestjs/", "react", "react-dom", "@tanstack/",
    "next", "vue", "svelte", "@aws-sdk/", "stripe", "openai", "@anthropic-ai/", "ai", "@ai-sdk/",
    "resend", "nodemailer", "@sentry/", "@opentelemetry/", "axios", "ky",
)
SCHEMA_LIBS = ("zod", "valibot", "@sinclair/typebox", "arktype", "type-fest", "@standard-schema/")

# The kinds of the `tc96` manifest, as the probe reads them. A family library (`sdk` on the server, `client` in
# the browser) composes in the app by injection and is neither generic nor a capability; a `runner` is tooling,
# an entry point like an app.
TC96_KINDS = {
    "domain": "capability", "infra": "infra", "contract": "contract", "sdk": "library", "client": "library",
    "ui": "generic", "kit": "kit", "runner": "tooling", "app": "app",
}
NODE_BUILTIN = re.compile(r"^(node:|bun$|bun:test$)")

IMPORT_RE = re.compile(
    r"""(?mx)
    ^[ \t]*(?P<kw>import|export)\s+
    (?P<type>type\s+)?
    (?P<clause>[\w\s{},*$]*?)\s*from\s*['"](?P<spec>[^'"]+)['"]
    """
)
SIDE_EFFECT_RE = re.compile(r"""(?m)^[ \t]*import\s+['"](?P<spec>[^'"]+)['"]""")
DYNAMIC_RE = re.compile(r"""\b(?:import|require)\(\s*['"](?P<spec>[^'"]+)['"]\s*\)""")
ENV_RE = re.compile(r"\b(?:process\.env|Bun\.env|import\.meta\.env)\b")
EDEN_RE = re.compile(r"\b(?:treaty|edenTreaty)\s*(?:<[^>]*>)?\s*\(")
SERVER_FILE_RE = re.compile(r"""\bcreateServer(?:Fn|OnlyFn)\s*\(|^[ \t]*['"]use server['"]""", re.M)
CONFIG_FILE_RE = re.compile(r"\.config\.[cm]?[jt]s$")
HTTP_IN_DOMAIN_RE = re.compile(r"\b(?:status|statusCode)\s*:\s*[45]\d\d\b|\bnew\s+Response\(|\bHttpError\b|\bNotFoundError\b")


@dataclass
class Import:
    file: Path
    line: int
    spec: str
    type_only: bool


@dataclass
class Workspace:
    dir: Path
    name: str
    kind: str  # capability | kernel | infra | contract | library | kit | tooling | generic | app-client | app-server | app
    key: str
    deps: set[str] = field(default_factory=set)
    exports: list[str] = field(default_factory=list)
    files: list[Path] = field(default_factory=list)
    manifest: dict = field(default_factory=dict)
    declared: bool = False  # the kind came from a `tc96` manifest
    fullstack: bool = False  # a client whose framework also runs code on the server


@dataclass
class Finding:
    severity: str
    rule: str
    where: str
    message: str


SEVERITY_ORDER = {"critical": 0, "high": 1, "medium": 2, "info": 3}


def read_json(path: Path) -> dict:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}


def expand_workspaces(root: Path) -> list[Path]:
    manifest = read_json(root / "package.json")
    globs = manifest.get("workspaces", [])
    if isinstance(globs, dict):
        globs = globs.get("packages", [])
    dirs: list[Path] = []
    for pattern in globs:
        if pattern.startswith("!"):
            continue
        for candidate in sorted(root.glob(pattern)):
            if candidate.is_dir() and (candidate / "package.json").exists() and "node_modules" not in candidate.parts:
                dirs.append(candidate)
    # nested workspaces (packages/core/* declared as packages/*/*) are found by the globs above
    return dirs


def export_keys(manifest: dict) -> list[str]:
    exports = manifest.get("exports")
    if exports is None:
        return ["."]
    if isinstance(exports, str):
        return ["."]
    if isinstance(exports, dict):
        keys = [k for k in exports if k.startswith(".")]
        return keys or ["."]
    return ["."]


def app_kind(deps: set[str]) -> str:
    if deps & SERVER_DEPS:
        return "app-server"
    if deps & CLIENT_DEPS:
        return "app-client"
    return "app"


def classify(root: Path, ws_dir: Path, deps: set[str], manifest: dict) -> tuple[str, str, bool]:
    rel = ws_dir.relative_to(root).as_posix()
    parts = rel.split("/")
    key = parts[-1]
    declared = (manifest.get("tc96") or {}).get("kind") if isinstance(manifest.get("tc96"), dict) else None
    if declared in TC96_KINDS:
        kind = TC96_KINDS[declared]
        if kind == "capability" and key == "shared":
            kind = "kernel"
        if kind == "app":
            kind = app_kind(deps)
        return kind, key, True
    kind, key = classify_by_path(rel, parts, key, deps)
    return kind, key, False


def classify_by_path(rel: str, parts: list[str], key: str, deps: set[str]) -> tuple[str, str]:
    if rel.startswith("packages/core/"):
        return ("kernel" if key == "shared" else "capability"), key
    if rel.startswith("packages/infra/"):
        return "infra", key
    if parts[0] == "apps":
        return app_kind(deps), key
    return "generic", key


def source_files(ws_dir: Path) -> list[Path]:
    out: list[Path] = []
    stack = [ws_dir]
    while stack:
        current = stack.pop()
        for entry in current.iterdir():
            if entry.is_dir():
                if entry.name in SKIP_DIRS:
                    continue
                if (entry / "package.json").exists() and entry != ws_dir:
                    continue  # a nested workspace is its own unit
                stack.append(entry)
            elif entry.suffix in SOURCE_SUFFIXES and not entry.name.endswith(".d.ts"):
                out.append(entry)
    return sorted(out)


def is_type_only(kw: str, type_kw: str | None, clause: str) -> bool:
    if type_kw:
        return True
    clause = clause.strip()
    if kw == "export" and clause.startswith("*"):
        return False
    if clause.startswith("{") and clause.endswith("}"):
        names = [n.strip() for n in clause[1:-1].split(",") if n.strip()]
        return bool(names) and all(n.startswith("type ") for n in names)
    return False


def strip_comments(text: str) -> str:
    """The text with every comment blanked (newlines kept, so line numbers hold) and strings left as they are."""
    out: list[str] = []
    i, n, quote = 0, len(text), None
    while i < n:
        c = text[i]
        if quote:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(text[i + 1])
                i += 2
                continue
            if c == quote:
                quote = None
            i += 1
            continue
        if c in "'\"`":
            quote = c
        elif text.startswith("//", i):
            end = text.find("\n", i)
            end = n if end == -1 else end
            out.append(" " * (end - i))
            i = end
            continue
        elif text.startswith("/*", i):
            end = text.find("*/", i + 2)
            end = n if end == -1 else end + 2
            out.append("".join(ch if ch == "\n" else " " for ch in text[i:end]))
            i = end
            continue
        out.append(c)
        i += 1
    return "".join(out)


def parse_imports(path: Path) -> tuple[list[Import], str]:
    try:
        text = strip_comments(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError):
        return [], ""
    found: list[Import] = []

    def line_of(pos: int) -> int:
        return text.count("\n", 0, pos) + 1

    for m in IMPORT_RE.finditer(text):
        found.append(Import(path, line_of(m.start()), m["spec"], is_type_only(m["kw"], m["type"], m["clause"])))
    for m in SIDE_EFFECT_RE.finditer(text):
        found.append(Import(path, line_of(m.start()), m["spec"], False))
    for m in DYNAMIC_RE.finditer(text):
        found.append(Import(path, line_of(m.start()), m["spec"], False))
    return found, text


def package_of(spec: str) -> str:
    if spec.startswith("@"):
        return "/".join(spec.split("/")[:2])
    return spec.split("/")[0]


RUNTIME_GLOBALS = ("Bun", "window", "document")


def uses_runtime_global(text: str) -> bool:
    """Whether the code reads a global of one runtime (`Bun.`, `window.`, `document.`). A name the file binds itself,
    as a variable or a parameter (`const document = …`, `(document: string)`), is not that global."""
    for name in RUNTIME_GLOBALS:
        if not re.search(rf"\b{name}\.", text):
            continue
        bound = re.search(rf"\b(?:const|let|var|function)\s+{name}\b|[(,]\s*{name}\s*[:,)=]", text)
        if not bound:
            return True
    return False


def matches_export(subpath: str, keys: list[str]) -> bool:
    target = "./" + subpath if subpath else "."
    for key in keys:
        if key == target:
            return True
        if "*" in key and fnmatch.fnmatchcase(target, key):
            return True
    return False


def is_test(path: Path, ws_dir: Path) -> bool:
    name = path.name
    inner = path.relative_to(ws_dir).parts
    return (
        ".test." in name or ".spec." in name or ".e2e." in name or "boundar" in name
        or "test" in inner or "tests" in inner or "__tests__" in inner
    )


def ships(path: Path, ws_dir: Path) -> bool:
    """Whether the file is product code: not a test, not a tool's config file (`drizzle.config.ts`)."""
    return not is_test(path, ws_dir) and not CONFIG_FILE_RE.search(path.name)


def resolve_relative(path: Path, spec: str) -> Path | None:
    base = (path.parent / spec).resolve()
    for candidate in (base, *(base.with_name(base.name + s) for s in SOURCE_SUFFIXES),
                      *(base / f"index{s}" for s in SOURCE_SUFFIXES)):
        if candidate.is_file():
            return candidate
    return None


class Probe:
    def __init__(self, root: Path, fan_in: int) -> None:
        self.root = root
        self.fan_in = fan_in
        self.findings: list[Finding] = []
        self.workspaces: list[Workspace] = []
        self.by_name: dict[str, Workspace] = {}
        self.imports: dict[Path, list[Import]] = {}
        self.texts: dict[Path, str] = {}

    # ---------- loading ----------
    def load(self) -> None:
        for ws_dir in expand_workspaces(self.root):
            manifest = read_json(ws_dir / "package.json")
            deps: set[str] = set()
            for section in ("dependencies", "devDependencies", "peerDependencies"):
                deps |= set((manifest.get(section) or {}).keys())
            kind, key, declared = classify(self.root, ws_dir, deps, manifest)
            ws = Workspace(ws_dir, manifest.get("name", ws_dir.name), kind, key, deps, export_keys(manifest))
            ws.manifest, ws.declared = manifest, declared
            ws.fullstack = kind == "app-client" and bool(deps & FULLSTACK_DEPS)
            ws.files = source_files(ws_dir)
            self.workspaces.append(ws)
            self.by_name[ws.name] = ws
            for f in ws.files:
                self.imports[f], self.texts[f] = parse_imports(f)

    def where(self, path: Path, line: int = 0) -> str:
        rel = path.relative_to(self.root).as_posix()
        return f"{rel}:{line}" if line else rel

    def add(self, severity: str, rule: str, where: str, message: str) -> None:
        self.findings.append(Finding(severity, rule, where, message))

    def workspace_of_spec(self, spec: str) -> tuple[Workspace | None, str]:
        for name, ws in self.by_name.items():
            if spec == name:
                return ws, ""
            if spec.startswith(name + "/"):
                return ws, spec[len(name) + 1:]
        return None, ""

    def workspace_of_path(self, path: Path) -> Workspace | None:
        best = None
        for ws in self.workspaces:
            try:
                path.relative_to(ws.dir)
            except ValueError:
                continue
            if best is None or len(ws.dir.parts) > len(best.dir.parts):
                best = ws
        return best

    def server_only_module(self, ws: Workspace, path: Path) -> bool:
        inner = path.relative_to(ws.dir).parts
        return "server" in inner[:-1] or ".server." in path.name or bool(SERVER_FILE_RE.search(self.texts.get(path, "")))

    def server_side(self, ws: Workspace, path: Path) -> bool:
        """In a full-stack client, a file that runs on the server only and never reaches the browser bundle: it lives
        under src/server/, is named *.server.ts, declares a server function, or imports one of those directly (a
        server route's handler that reads the server env). One hop only, so a barrel that re-exports a handler does
        not hide the screens that import the barrel."""
        if not ws.fullstack:
            return False
        if self.server_only_module(ws, path):
            return True
        for imp in self.imports.get(path, []):
            if imp.spec.startswith("."):
                resolved = resolve_relative(path, imp.spec)
                if resolved is not None and ws.dir in resolved.parents and self.server_only_module(ws, resolved):
                    return True
        return False

    def entry_file(self, ws: Workspace, sub: str) -> tuple[str, Path | None]:
        key = "./" + sub if sub else "."
        exports = ws.manifest.get("exports")
        target = None
        if isinstance(exports, str) and key == ".":
            target = exports
        elif isinstance(exports, dict):
            value = exports.get(key)
            if value is None:
                # A subpath pattern: "./*": "./src/*.ts" maps "./rich-text" to "./src/rich-text.ts".
                for pattern, mapped in exports.items():
                    head, star, tail = pattern.partition("*")
                    if star and key.startswith(head) and key.endswith(tail) and len(key) >= len(head) + len(tail):
                        middle = key[len(head) : len(key) - len(tail)] if tail else key[len(head) :]
                        if isinstance(mapped, dict):
                            mapped = mapped.get("import") or mapped.get("default") or mapped.get("types")
                        value = mapped.replace("*", middle) if isinstance(mapped, str) else None
                        break
            if isinstance(value, dict):
                value = value.get("import") or value.get("default") or value.get("types")
            target = value if isinstance(value, str) else None
        elif exports is None and key == ".":
            target = ws.manifest.get("module") or ws.manifest.get("main")
        if not target:
            return key, None
        path = (ws.dir / target).resolve()
        return key, path if path.is_file() else None

    def isomorphic(self, ws: Workspace, sub: str) -> bool:
        """Whether the entry runs in the browser as well as on the server: its declared platform says so, or every
        value it reaches, through its relative imports and the entries of this monorepo's workspaces it imports, comes
        from a schema library."""
        key, entry = self.entry_file(ws, sub)
        platform = (ws.manifest.get("tc96") or {}).get("platform") if isinstance(ws.manifest.get("tc96"), dict) else None
        if isinstance(platform, dict) and key in platform:
            return platform[key] in ("isomorphic", "browser")
        if ws.kind == "contract":
            return True
        if entry is None:
            return False
        seen: set[Path] = set()
        stack = [entry]
        while stack:
            current = stack.pop()
            if current in seen:
                continue
            seen.add(current)
            imports = self.imports.get(current)
            if imports is None:
                imports, self.texts[current] = parse_imports(current)
                self.imports[current] = imports
            for imp in imports:
                if imp.type_only:
                    continue
                if imp.spec.startswith("."):
                    resolved = resolve_relative(current, imp.spec)
                    if resolved is not None:
                        stack.append(resolved)
                    continue
                name = package_of(imp.spec)
                if name.startswith(SCHEMA_LIBS):
                    continue
                # A workspace of this monorepo is judged by what its entry reaches, under the same rule.
                inner = self.by_name.get(name)
                inner_entry = self.entry_file(inner, imp.spec[len(name) :].lstrip("/"))[1] if inner else None
                if inner_entry is None:
                    return False
                stack.append(inner_entry)
            if uses_runtime_global(self.texts.get(current, "")):
                return False
        return True

    def other_enforcement(self) -> str | None:
        """A boundary gate that is not Biome: dependency-cruiser, ESLint boundaries, or a workspace of tests."""
        for name in (".dependency-cruiser.js", ".dependency-cruiser.cjs", ".dependency-cruiser.mjs", ".dependency-cruiser.json"):
            if (self.root / name).exists():
                return name
        for config in self.root.glob("eslint.config.*"):
            text = config.read_text(encoding="utf-8", errors="ignore")
            if "boundaries" in text or "no-restricted-imports" in text:
                return config.name
        for ws in self.workspaces:
            if "boundar" in ws.name or "boundar" in ws.dir.name:
                if any(is_test(f, ws.dir) for f in ws.files):
                    return f"the tests of {self.where(ws.dir)}"
        return None

    # ---------- probes ----------
    def p0_enforcement(self) -> None:
        configs = [p for p in (self.root / "biome.json", self.root / "biome.jsonc") if p.exists()]
        text = configs[0].read_text(encoding="utf-8") if configs else ""
        if "noRestrictedImports" in text:
            if "noImportCycles" not in text:
                self.add("medium", "MONO-11", self.where(configs[0]), "noImportCycles is off")
            return
        other = self.other_enforcement()
        if other:
            self.add("info", "MONO-11", other,
                     f"boundaries are enforced by {other}, which this probe does not read: check that it runs in the CI gate")
        elif configs:
            self.add("high", "MONO-11", self.where(configs[0]), "noRestrictedImports is off: ARCH-04, ARCH-09, ARCH-12 have no build gate")
        else:
            self.add("high", "MONO-11", "biome.json", "no Biome config at the root and no other boundary gate: every boundary below returns next PR")

    def p1_domain_purity(self) -> None:
        for ws in self.workspaces:
            if ws.kind not in ("capability", "kernel"):
                continue
            for f in ws.files:
                for imp in self.imports[f]:
                    spec = imp.spec
                    if spec.startswith("."):
                        continue
                    target, _ = self.workspace_of_spec(spec)
                    if target is not None:
                        if target.kind in ("infra",) or target.kind.startswith("app"):
                            self.add("critical", "ARCH-04", self.where(f, imp.line), f"domain imports {target.kind} '{spec}'")
                        continue
                    pkg = package_of(spec)
                    if any(pkg == t.rstrip("/") or (t.endswith("/") and pkg.startswith(t)) for t in TECHNICAL):
                        rule = "ARCH-10" if pkg == "drizzle-zod" else "ARCH-04"
                        self.add("critical", rule, self.where(f, imp.line), f"domain imports technical package '{spec}'")
                    elif not (pkg.startswith(SCHEMA_LIBS) or NODE_BUILTIN.match(spec)):
                        self.add("info", "ARCH-04", self.where(f, imp.line), f"external import in the domain, read it: '{spec}'")
                text = self.texts[f]
                for m in HTTP_IN_DOMAIN_RE.finditer(text):
                    line = text.count("\n", 0, m.start()) + 1
                    self.add("high", "ARCH-APP-05", self.where(f, line), f"HTTP in the domain: '{m.group(0)}'")

    def p2_browser_boundary(self, only: Workspace | None = None) -> None:
        for ws in self.workspaces:
            if ws.kind != "app-client" or (only and ws is not only):
                continue
            for f in ws.files:
                if not ships(f, ws.dir):
                    continue
                on_server = self.server_side(ws, f)
                for imp in self.imports[f]:
                    target, sub = self.workspace_of_spec(imp.spec)
                    if target is not None and target.kind == "app-client" and target is not ws:
                        self.add("high", "ARCH-APP-07", self.where(f, imp.line), f"client imports another client '{imp.spec}'")
                        continue
                    if on_server or imp.type_only:
                        continue
                    if target is None:
                        if package_of(imp.spec) in ("drizzle-orm", "postgres", "pg"):
                            self.add("critical", "ARCH-12", self.where(f, imp.line), f"client imports a database driver '{imp.spec}'")
                        continue
                    if target.kind == "infra":
                        if self.isomorphic(target, sub):
                            self.add("info", "ARCH-12", self.where(f, imp.line),
                                     f"client imports infra '{imp.spec}', whose entry reaches only schema libraries: it is isomorphic, so classify it as a contract or a generic package")
                        else:
                            self.add("critical", "ARCH-12", self.where(f, imp.line), f"client imports infra '{imp.spec}'")
                    elif target.kind == "capability" and not ("contract" in sub and self.isomorphic(target, sub)):
                        self.add("critical", "ARCH-12", self.where(f, imp.line),
                                 f"client imports runtime from the capability '{imp.spec}': only types, or the values of its isomorphic contract entry")
                    elif target.kind == "app-server" or (target.kind in ("kernel", "library") and not self.isomorphic(target, sub)):
                        self.add("critical", "ARCH-12", self.where(f, imp.line),
                                 f"client imports runtime from {target.kind} '{imp.spec}', whose entry reaches more than schema libraries: use import type")

    def p3_cross_capability(self) -> None:
        capabilities = {ws.key for ws in self.workspaces if ws.kind == "capability"}
        for ws in self.workspaces:
            if ws.kind != "infra":
                continue
            src = ws.dir / "src"
            for f in ws.files:
                try:
                    parts = f.relative_to(src).parts
                except ValueError:
                    continue
                if len(parts) < 2 or parts[0] not in capabilities:
                    continue
                owner = parts[0]
                for imp in self.imports[f]:
                    if not imp.spec.startswith("."):
                        continue
                    resolved = (f.parent / imp.spec).resolve()
                    try:
                        rparts = resolved.relative_to(src.resolve()).parts
                    except ValueError:
                        continue
                    if not rparts:
                        continue
                    head = rparts[0]
                    if head in ("schema", "schemas") and len(rparts) > 1:
                        other = Path(rparts[1]).stem
                        if other in capabilities and other != owner:
                            self.add("high", "ARCH-07", self.where(f, imp.line),
                                     f"store of '{owner}' imports the table of '{other}': a read is a recorded tradeoff, a write is ARCH-06")
                    elif head in capabilities and head != owner:
                        self.add("critical", "ARCH-06", self.where(f, imp.line), f"store of '{owner}' imports the store of '{head}'")

    def p4_doors(self, only: Workspace | None = None) -> None:
        for ws in self.workspaces:
            if only and ws is not only:
                continue
            for f in ws.files:
                product = ships(f, ws.dir)
                for imp in self.imports[f]:
                    spec = imp.spec
                    if spec.startswith("."):
                        resolved = (f.parent / spec).resolve()
                        owner = self.workspace_of_path(resolved)
                        if owner is not None and owner is not ws:
                            self.add("critical", "ARCH-08", self.where(f, imp.line),
                                     f"relative path crosses into workspace '{owner.name}': import '{owner.name}' through its exports")
                        continue
                    target, sub = self.workspace_of_spec(spec)
                    if target is None or target is ws:
                        continue
                    if not matches_export(sub, target.exports):
                        self.add("critical", "ARCH-08", self.where(f, imp.line),
                                 f"'{spec}' is not in the exports of {target.name} ({', '.join(target.exports)})")
                    if target.name not in ws.deps:
                        self.add("high", "MONO-06", self.where(f, imp.line), f"{ws.name} imports {target.name} without declaring it")
                    app_source = ws.kind.startswith("app")
                    app_target = target.kind.startswith("app")
                    both_clients = ws.kind == "app-client" and target.kind == "app-client"  # ARCH-APP-07, reported by p2
                    if not product:
                        continue
                    if app_source and app_target and not imp.type_only and not both_clients:
                        self.add("critical", "MONO-03", self.where(f, imp.line), f"runtime import of another app '{spec}'")
                    if ws.kind == "generic" and (target.kind in ("capability", "kernel", "infra") or app_target):
                        self.add("critical", "ARCH-09", self.where(f, imp.line), f"generic package imports {target.kind} '{spec}'")
                    elif not app_source and app_target and ws.kind != "tooling":
                        self.add("critical", "MONO-02", self.where(f, imp.line), f"package imports an app '{spec}'")

    def p5_env(self) -> None:
        for ws in self.workspaces:
            if ws.kind.startswith("app") or ws.kind == "tooling":
                continue
            for f in ws.files:
                if not ships(f, ws.dir):
                    continue
                text = self.texts[f]
                for m in ENV_RE.finditer(text):
                    line = text.count("\n", 0, m.start()) + 1
                    sev = "info" if ws.key == "env" else "high"
                    self.add(sev, "ARCH-11", self.where(f, line), f"package reads the environment ({m.group(0)})")

    def capability_folder(self, ws: Workspace) -> str:
        """`features/` in every app; a server written before that convention may still use `modules/`."""
        if ws.kind == "app-server" and not (ws.dir / "src" / "features").is_dir() and (ws.dir / "src" / "modules").is_dir():
            return "modules"
        return "features"

    def app_keys(self, ws: Workspace) -> tuple[str, set[str]]:
        folder = self.capability_folder(ws)
        base = ws.dir / "src" / folder
        if not base.is_dir():
            return folder, set()
        return folder, {p.name for p in base.iterdir() if p.is_dir()}

    def p6_keys(self, only: Workspace | None = None) -> None:
        domain = {ws.key for ws in self.workspaces if ws.kind == "capability"}
        print("\n== keys (ARCH-01, ARCH-APP-02)")
        print("capabilities in core: " + (", ".join(sorted(domain)) or "(none)"))
        for ws in self.workspaces:
            if not ws.kind.startswith("app") or (only and ws is not only):
                continue
            folder, keys = self.app_keys(ws)
            rel = self.where(ws.dir)
            if not keys:
                if ws.kind in ("app-server", "app-client"):
                    self.add("high", "ARCH-APP-02", f"{rel}/src/{folder}", f"no {folder}/ folder: code is not grouped by capability")
                continue
            print(f"{rel}/src/{folder}: {', '.join(sorted(keys))}")
            for key in sorted(keys - domain - {"core", "shared"}):
                near = [d for d in domain if d.rstrip("s") == key.rstrip("s") or d.replace("-", "") == key.replace("-", "")]
                if near:
                    self.add("high", "ARCH-01", f"{rel}/src/{folder}/{key}", f"key '{key}' differs from the capability '{near[0]}' in core")
                else:
                    self.add("info", "ARCH-01", f"{rel}/src/{folder}/{key}",
                             f"'{key}' has no capability in core: an app-only concern, a capability not yet extracted, or a folder per feature (ARCH-02)")

    def p7_fan_in(self) -> None:
        consumers: dict[str, set[str]] = defaultdict(set)
        for ws in self.workspaces:
            if ws.kind != "capability":
                continue
            for f in ws.files:
                for imp in self.imports[f]:
                    target, _ = self.workspace_of_spec(imp.spec)
                    if target is not None and target.kind == "capability" and target is not ws:
                        consumers[target.name].add(ws.name)
        if consumers:
            print("\n== lateral edges between capabilities (MONO-12)")
        for target, who in sorted(consumers.items()):
            print(f"{target} <- {', '.join(sorted(who))} ({len(who)})")
            if len(who) >= self.fan_in:
                self.add("high", "MONO-12", target, f"{len(who)} capabilities import it: move the shared piece to the kernel or its own package")

    def p8_server_modules(self, only: Workspace | None = None) -> None:
        for ws in self.workspaces:
            if ws.kind != "app-server" or (only and ws is not only):
                continue
            features = ws.dir / "src" / self.capability_folder(ws)
            for f in ws.files:
                inside = features in f.parents
                for imp in self.imports[f]:
                    target, _ = self.workspace_of_spec(imp.spec)
                    pkg = package_of(imp.spec)
                    technical = target is not None and target.kind == "infra"
                    technical = technical or pkg in ("drizzle-orm", "postgres", "pg", "mysql2", "better-sqlite3")
                    if inside and technical and not imp.type_only:
                        self.add("critical", "ARCH-APP-03", self.where(f, imp.line), f"server feature imports storage '{imp.spec}': call a use-case")
                text = self.texts[f]
                if inside:
                    for m in re.finditer(r"\bcreate\w+UseCases\s*\(", text):
                        line = text.count("\n", 0, m.start()) + 1
                        self.add("high", "ARCH-APP-04", self.where(f, line), "server feature builds its use-cases: receive them from the composition root")

    def p9_eden(self, only: Workspace | None = None) -> None:
        for ws in self.workspaces:
            if ws.kind != "app-client" or (only and ws is not only):
                continue
            hits = []
            for f in ws.files:
                if is_test(f, ws.dir):
                    continue
                text = self.texts[f]
                for m in EDEN_RE.finditer(text):
                    hits.append(self.where(f, text.count("\n", 0, m.start()) + 1))
            if len(hits) > 1:
                for h in hits:
                    self.add("critical", "ARCH-APP-06", h, f"{len(hits)} API clients in {ws.name}: keep one")

    # ---------- run ----------
    def run(self, app: str | None) -> int:
        self.load()
        if not self.workspaces:
            print("no workspaces found: is --root the folder whose package.json declares \"workspaces\"?", file=sys.stderr)
            return 2
        print("== workspaces (kind from the tc96 manifest when marked *, else from the path)")
        for ws in self.workspaces:
            kind = ws.kind + ("*" if ws.declared else "") + (" (full-stack)" if ws.fullstack else "")
            print(f"{kind:<24} {self.where(ws.dir):<36} {ws.name}  exports: {', '.join(ws.exports)}")

        only = None
        if app:
            target = (self.root / app).resolve()
            only = next((ws for ws in self.workspaces if ws.dir.resolve() == target), None)
            if only is None or not only.kind.startswith("app"):
                print(f"--app {app} is not an app workspace", file=sys.stderr)
                return 2
            self.p0_enforcement()
            self.p2_browser_boundary(only)
            self.p4_doors(only)
            self.p6_keys(only)
            self.p8_server_modules(only)
            self.p9_eden(only)
        else:
            self.p0_enforcement()
            self.p1_domain_purity()
            self.p2_browser_boundary()
            self.p3_cross_capability()
            self.p4_doors()
            self.p5_env()
            self.p6_keys()
            self.p7_fan_in()
            self.p8_server_modules()
            self.p9_eden()

        print("\n== findings")
        self.findings.sort(key=lambda x: (SEVERITY_ORDER[x.severity], x.rule, x.where))
        for item in self.findings:
            print(f"{item.severity}\t{item.rule}\t{item.where}\t{item.message}")
        counts = defaultdict(int)
        for item in self.findings:
            counts[item.severity] += 1
        summary = ", ".join(f"{counts[s]} {s}" for s in SEVERITY_ORDER if counts[s]) or "none"
        print(f"\n{len(self.findings)} findings: {summary}")
        return 1 if counts["critical"] or counts["high"] else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", default=".")
    parser.add_argument("--app")
    parser.add_argument("--fan-in", type=int, default=3)
    args = parser.parse_args()
    root = Path(args.root).resolve()
    if not (root / "package.json").exists():
        print(f"{root} has no package.json", file=sys.stderr)
        return 2
    return Probe(root, args.fan_in).run(args.app)


if __name__ == "__main__":
    sys.exit(main())

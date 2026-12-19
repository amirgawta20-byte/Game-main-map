#!/usr/bin/env python3
"""Static checks for the Phoenix Godot project. No engine needed.

This is NOT a substitute for `godot --headless --script res://demo/validate.gd`.
It catches a limited set of defects: missing res:// paths, unknown screen ids,
unknown UIManager/UIState members, unbalanced brackets, space indentation,
duplicate functions, and Variant type-inference patterns (`:=` on `.get(`).
Exit code 1 if any ERROR is found.
"""
import os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
errors, warns = [], []

def err(p, ln, msg): errors.append(f"ERROR {os.path.relpath(p, ROOT)}:{ln}: {msg}")
def warn(p, ln, msg): warns.append(f"warn  {os.path.relpath(p, ROOT)}:{ln}: {msg}")

# Resources that are deliberately absent from the repository (git-ignored local config).
OPTIONAL_RES = {"res://config/supabase.cfg"}
SKIP_DIRS = {".git", ".godot", "tools", "docs", "supabase", "screenshots", "android"}
files = []
for d, ds, fs in os.walk(ROOT):
    top = os.path.normpath(d) == os.path.normpath(ROOT)
    ds[:] = [x for x in ds if not (x in SKIP_DIRS and (top or x in {".git", ".godot"}))]
    for f in fs:
        if f.endswith((".gd", ".tscn", ".tres", ".cfg")) or f == "project.godot":
            files.append(os.path.join(d, f))

def read(p):
    with open(p, encoding="utf-8") as fh:
        return fh.read()

def strip_code(line):
    """Remove strings and comments so bracket counting is safe."""
    out, i, q = [], 0, None
    while i < len(line):
        c = line[i]
        if q:
            if c == "\\": i += 2; continue
            if c == q: q = None
        else:
            if c in "\"'": q = c
            elif c == "#": break
            else: out.append(c)
        i += 1
    return "".join(out)

# 1. res:// paths exist
RES = re.compile(r"res://[A-Za-z0-9_./\-]+")
for p in files:
    if p.endswith(".cfg") and "template" in p: continue
    for n, line in enumerate(read(p).splitlines(), 1):
        for m in RES.findall(line):
            m = m.rstrip(".")
            if m in OPTIONAL_RES:
                continue
            path = os.path.join(ROOT, m[6:])
            if not os.path.exists(path):
                err(p, n, f"missing resource {m}")

# 1b. imported asset types need a .import file (created by opening the project once,
#     or by `godot --headless --import`). Missing ones fail only in headless/CI runs.
IMPORTED = re.compile(r"res://[A-Za-z0-9_./\-]+\.(?:jpg|jpeg|png|svg|ttf|otf)")
seen_imports = set()
for p in files:
    for n, line in enumerate(read(p).splitlines(), 1):
        for m in IMPORTED.findall(line):
            if m in seen_imports:
                continue
            seen_imports.add(m)
            if os.path.exists(os.path.join(ROOT, m[6:])) and not os.path.exists(os.path.join(ROOT, m[6:]) + ".import"):
                warn(p, n, f"{m} has no .import file; run `godot --headless --import` once")

# 2. UIManager / UIState members
gd = {p: read(p) for p in files if p.endswith(".gd")}
def members(path):
    src = gd.get(os.path.join(ROOT, path), "")
    sigs = set(re.findall(r"^signal\s+(\w+)", src, re.M))
    funcs = set(re.findall(r"^(?:static\s+)?func\s+(\w+)", src, re.M))
    vars_ = set(re.findall(r"^(?:@export\s+)?var\s+(\w+)", src, re.M))
    consts = set(re.findall(r"^const\s+(\w+)", src, re.M))
    return sigs | funcs | vars_ | consts
mgr = members("ui/scripts/UIManager.gd")
state = members("ui/scripts/UIState.gd")
node_builtin = {"get_tree", "add_child", "queue_free", "name", "get_children", "is_inside_tree"}
for p, src in gd.items():
    for n, line in enumerate(src.splitlines(), 1):
        code = strip_code(line)
        for m in re.finditer(r"\bUIManager\.(\w+)", code):
            if m.group(1) not in mgr | node_builtin:
                err(p, n, f"UIManager has no member '{m.group(1)}'")
        for m in re.finditer(r"\bUIState\.(\w+)", code):
            if m.group(1) not in state | node_builtin:
                err(p, n, f"UIState has no member '{m.group(1)}'")

# 3. screen ids
mgr_src = gd.get(os.path.join(ROOT, "ui/scripts/UIManager.gd"), "")
screens = set(re.findall(r'^\t"(\w+)":\s*"res://', mgr_src, re.M))
for p, src in gd.items():
    for n, line in enumerate(src.splitlines(), 1):
        for m in re.finditer(r'UIManager\.(?:go|open_overlay|debug_force_screen)\("(\w+)"', line):
            if m.group(1) not in screens:
                err(p, n, f"unknown screen id '{m.group(1)}'")

# 4. per-file GDScript hygiene
classes = {}
for p, src in gd.items():
    depth = 0
    funcs = {}
    for n, raw in enumerate(src.splitlines(), 1):
        if re.match(r"^ +\S", raw):
            err(p, n, "space indentation (use tabs)")
        code = strip_code(raw)
        depth += code.count("(") + code.count("[") + code.count("{")
        depth -= code.count(")") + code.count("]") + code.count("}")
        m = re.match(r"^(?:static\s+)?func\s+(\w+)", raw)
        if m:
            if m.group(1) in funcs:
                err(p, n, f"duplicate func {m.group(1)} (first at line {funcs[m.group(1)]})")
            funcs[m.group(1)] = n
        m = re.match(r"^class_name\s+(\w+)", raw)
        if m:
            if m.group(1) in classes:
                err(p, n, f"class_name {m.group(1)} also in {os.path.relpath(classes[m.group(1)], ROOT)}")
            classes[m.group(1)] = p
        # Variant inference: `var x := something.get(...)` fails to compile in GDScript 4
        if re.search(r":=\s*[\w\.\[\]\"']*\.get\(", code) and not re.search(r":=\s*(float|int|str|bool|String|Vector2|Color)\(", code) and " as " not in code:
            err(p, n, "':=' on Variant from .get(): add an explicit type")
    if depth != 0:
        err(p, len(src.splitlines()), f"unbalanced brackets (net {depth})")

# 5. tscn ext_resource ids
for p in files:
    if not p.endswith(".tscn"): continue
    src = read(p)
    ids = set(re.findall(r'\[ext_resource[^\]]*\bid="([^"]+)"', src))
    for n, line in enumerate(src.splitlines(), 1):
        for m in re.finditer(r'ExtResource\("([^"]+)"\)', line):
            if m.group(1) not in ids:
                err(p, n, f"ExtResource '{m.group(1)}' not declared")

# 6. dead private functions (warning)
all_src = "\n".join(gd.values())
for p, src in gd.items():
    for m in re.finditer(r"^func\s+(_\w+)", src, re.M):
        name = m.group(1)
        if name in {"_ready", "_process", "_physics_process", "_input", "_gui_input", "_draw", "_notification", "_build", "_unhandled_input", "_enter_tree", "_exit_tree"}: continue
        if len(re.findall(r"\b" + name + r"\b", all_src)) < 2:
            warn(p, src[:m.start()].count("\n") + 1, f"private func {name} is never referenced")

print(f"files scanned: {len(files)}   screens: {len(screens)}")
for w in warns: print(w)
for e in errors: print(e)
print(f"\n{len(errors)} error(s), {len(warns)} warning(s)")
sys.exit(1 if errors else 0)

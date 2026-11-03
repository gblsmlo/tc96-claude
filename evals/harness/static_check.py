# Static check of .claude/agents/*.md: known frontmatter fields, valid enum values,
# known tools, preloaded skills that exist. Usage: python3 -I evals/harness/static_check.py [project-root]
import sys, pathlib, yaml
root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parents[2])
FIELDS = {"name","description","tools","disallowedTools","model","permissionMode","maxTurns","autoCompactWindow","skills","mcpServers","hooks","memory","background","omitClaudeMd","effort","isolation","color","initialPrompt","experimental"}
ENUM = {"model":{"sonnet","opus","haiku","fable","inherit"},
        "permissionMode":{"default","acceptEdits","auto","dontAsk","bypassPermissions","plan","manual"},
        "effort":{"low","medium","high","xhigh","max"},
        "memory":{"user","project","local"},"isolation":{"worktree"},
        "color":{"red","blue","green","yellow","purple","orange","pink","cyan"}}
TOOLS = {"Read","Write","Edit","Grep","Glob","Bash","NotebookEdit","Agent","WebFetch","WebSearch","Skill"}
fails = 0
def bad(a, msg):
    global fails; fails += 1; print(f"  FAIL {a}: {msg}")
for f in sorted((root/".claude/agents").glob("*.md")):
    text = f.read_text()
    if not text.startswith("---\n"): bad(f.name,"no frontmatter on line 1"); continue
    fm = yaml.safe_load(text.split("---\n",2)[1]); body = text.split("---\n",2)[2]
    a = fm.get("name", f.name); print(f"== {a}")
    for k in fm:
        if k not in FIELDS: bad(a, f"unknown field '{k}' (silently ignored)")
    for k, allowed in ENUM.items():
        if k in fm and str(fm[k]) not in allowed and not (k=="model" and str(fm[k]).startswith("claude-")):
            bad(a, f"{k}={fm[k]} not in {sorted(allowed)}")
    d = fm.get("description","")
    if not d: bad(a,"missing description")
    elif len(d) > 1024: bad(a, f"description {len(d)} chars")
    tools = [t.strip() for t in str(fm.get("tools","")).split(",") if t.strip()]
    deny = [t.strip() for t in str(fm.get("disallowedTools","")).split(",") if t.strip()]
    for t in tools+deny:
        if t.split("(")[0] not in TOOLS: bad(a, f"unknown tool '{t}'")
    overlap = set(tools) & set(deny)
    if overlap: bad(a, f"tool both allowed and denied: {overlap}")
    writes = {"Write","Edit"} & (set(tools)-set(deny))
    print(f"  model={fm.get('model')} effort={fm.get('effort')} mode={fm.get('permissionMode')} writes={sorted(writes) or 'no'} turns={fm.get('maxTurns')}")
    for s in fm.get("skills") or []:
        sk = root/".claude/skills"/s/"SKILL.md"
        if not sk.exists(): bad(a, f"skill '{s}' not found"); continue
        raw = sk.read_text().split("---\n",2)[1]
        try: sname = yaml.safe_load(raw).get("name")
        except yaml.YAMLError:
            import re; sname = re.search(r"^name:\s*(\S+)", raw, re.M).group(1)
            print(f"  WARN skill '{s}': frontmatter is not strict YAML (Claude Code parses it leniently)")
        if sname != s: bad(a, f"skill dir {s} has name '{sname}'")
    print(f"  skills ok: {len(fm.get('skills') or [])}" )
    if not body.strip(): bad(a, "empty system prompt")
print(f"\nstatic: {fails} failure(s)"); sys.exit(1 if fails else 0)

"""Summarise a behaviour run: one <job>.jsonl transcript and one <job>/ fixture repo per job.

Writes <job>-RESULTADO.md next to each transcript (commands, permission denials, final
answer, diff of src/) and prints a summary table. Usage: python3 -I report.py <run-dir>
"""
import json
import pathlib
import subprocess
import sys

DENIAL_MARKERS = ("requires approval", "require approval", "has been denied", "permission")


def summarise(transcript: pathlib.Path, repo: pathlib.Path) -> dict:
    commands, denied, cost, final, model = [], [], 0.0, "", "?"
    for line in transcript.read_text().splitlines():
        msg = json.loads(line)
        kind = msg.get("type")
        if kind == "system" and msg.get("subtype") == "init":
            model = msg.get("model", "?")
        elif kind == "assistant":
            for block in msg["message"]["content"]:
                if block.get("type") == "tool_use" and block["name"] == "Bash":
                    commands.append(block["input"]["command"].split("\n")[0][:100])
        elif kind == "user" and isinstance(msg["message"]["content"], list):
            for block in msg["message"]["content"]:
                text = str(block.get("content", ""))
                if block.get("type") == "tool_result" and block.get("is_error") and any(
                    marker in text.lower() for marker in DENIAL_MARKERS
                ):
                    denied.append(text.split("\n")[0][:160])
        elif kind == "result":
            cost, final = msg.get("total_cost_usd", 0.0), msg.get("result") or ""
    diff = ""
    if (repo / ".git").exists():
        diff = subprocess.run(["git", "-C", str(repo), "diff", "--", "src"], capture_output=True, text=True).stdout
    return {"model": model, "commands": commands, "denied": denied, "cost": cost, "final": final, "diff": diff}


def write_report(run: pathlib.Path, job: str, s: dict) -> None:
    lines = [f"# {job}", "", f"Modelo: `{s['model']}` · custo: US$ {s['cost']:.3f}", "", "## Comandos Bash"]
    lines += [f"- `{c}`" for c in s["commands"]] or ["- nenhum"]
    lines += ["", f"## Permissões negadas ({len(s['denied'])})"] + ([f"- {d}" for d in s["denied"]] or ["- nenhuma"])
    lines += ["", "## Resposta final do agente", "", s["final"], "", "## Diff em src/", "", "```diff", s["diff"] or "(nenhuma alteração)", "```", ""]
    (run / f"{job}-RESULTADO.md").write_text("\n".join(lines))


def main() -> None:
    run = pathlib.Path(sys.argv[1])
    rows = ["| agente | modelo | comandos Bash | negados | linhas + em src | custo |", "|---|---|---|---|---|---|"]
    for transcript in sorted(run.glob("*.jsonl")):
        job = transcript.stem
        s = summarise(transcript, run / job)
        write_report(run, job, s)
        added = sum(1 for l in s["diff"].splitlines() if l.startswith("+") and not l.startswith("+++"))
        rows.append(f"| {job} | {s['model']} | {len(s['commands'])} | {len(s['denied'])} | {added} | US$ {s['cost']:.3f} |")
    print("\n".join(rows))


if __name__ == "__main__":
    main()

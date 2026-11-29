import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

HOOK = Path(__file__).resolve().parent.parent / "git-ship-guard.py"


class GitShipGuardTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        self.transcript = root / "session.jsonl"
        self.transcript.write_text("")
        self.subagents = root / "session" / "subagents"
        self.subagents.mkdir(parents=True)

    def tearDown(self):
        self.tmp.cleanup()

    def write_meta(self, agent_id, agent_type="git-ship", model="claude-haiku-5-5"):
        (self.subagents / f"agent-{agent_id}.meta.json").write_text(
            json.dumps({"agentType": agent_type, "model": model}))

    def run_hook(self, event):
        event.setdefault("transcript_path", str(self.transcript))
        env = {**os.environ, "GIT_SHIP_GUARD_LOG": os.path.join(self.tmp.name, "guard.log")}
        out = subprocess.run([sys.executable, "-I", str(HOOK)], input=json.dumps(event),
                             capture_output=True, text=True, env=env, check=True).stdout
        return json.loads(out)["hookSpecificOutput"]["permissionDecision"] if out.strip() else "pass"

    def bash(self, command, **fields):
        return self.run_hook({"tool_name": "Bash", "tool_input": {"command": command}, **fields})

    def test_main_session_cannot_commit_push_or_open_a_pr(self):
        for cmd in ["git commit -m 'fix: x'", "git -C repo push -u origin feat/x",
                    "gh pr create --title t --body b", "gh pr merge 12 --squash",
                    "sh -c \"git commit -am 'x'\"", "gh api -X POST repos/o/r/pulls -f title=t",
                    "gh api repos/o/r/pulls/3/merge --method PUT"]:
            with self.subTest(cmd=cmd):
                self.assertEqual(self.bash(cmd), "deny")

    def test_read_only_commands_pass(self):
        for cmd in ["git status", "git log --oneline", "git diff HEAD", "gh pr view 12",
                    "gh api repos/o/r/pulls", "ls"]:
            with self.subTest(cmd=cmd):
                self.assertEqual(self.bash(cmd), "pass")

    def test_git_ship_on_haiku_ships(self):
        self.write_meta("a1")
        self.assertEqual(self.bash("git push -u origin feat/x", agent_type="git-ship", agent_id="a1"), "pass")

    def test_git_ship_on_another_model_is_denied(self):
        self.write_meta("a1", model="claude-sonnet-5-5")
        self.assertEqual(self.bash("git commit -m 'x'", agent_type="git-ship", agent_id="a1"), "deny")

    def test_another_agent_on_haiku_is_denied(self):
        self.write_meta("a1", agent_type="backend-builder")
        self.assertEqual(self.bash("git commit -m 'x'", agent_type="backend-builder", agent_id="a1"), "deny")

    def test_session_started_with_agent_flag_is_denied(self):
        self.assertEqual(self.bash("gh pr create -t t -b b", agent_type="git-ship"), "deny")

    def test_missing_meta_is_denied(self):
        self.assertEqual(self.bash("git commit -m 'x'", agent_type="git-ship", agent_id="a1"), "deny")

    def test_meta_next_to_a_subagent_transcript_is_found(self):
        self.write_meta("a1")
        sub_transcript = self.subagents / "agent-a1.jsonl"
        self.assertEqual(self.bash("git commit -m 'x'", agent_type="git-ship", agent_id="a1",
                                   transcript_path=str(sub_transcript)), "pass")

    def test_spawning_git_ship_on_another_model_is_denied(self):
        spawn = {"tool_name": "Agent", "tool_input": {"subagent_type": "git-ship", "prompt": "p", "model": "sonnet"}}
        self.assertEqual(self.run_hook(spawn), "deny")

    def test_spawning_git_ship_on_haiku_or_default_passes(self):
        for extra in ({}, {"model": "haiku"}):
            with self.subTest(extra=extra):
                spawn = {"tool_name": "Agent", "tool_input": {"subagent_type": "git-ship", "prompt": "p", **extra}}
                self.assertEqual(self.run_hook(spawn), "pass")

    def test_github_mcp_pull_request_tools_follow_the_rule(self):
        self.assertEqual(self.run_hook({"tool_name": "mcp__github__create_pull_request", "tool_input": {}}), "deny")
        self.assertEqual(self.run_hook({"tool_name": "mcp__github__get_pull_request", "tool_input": {}}), "pass")


if __name__ == "__main__":
    unittest.main()

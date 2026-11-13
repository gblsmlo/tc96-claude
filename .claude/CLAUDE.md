# tc96 pack — routing

Rules for which agent of the tc96 pack takes a task. An agent's description alone did not route it in testing: the main session did the work inline. These rules are read as project instructions.

- Bun tooling — a script, CLI, code generator or check command to create, change, wire into package.json or CI, or compile into a binary, even a one-file script — goes to the `tooling-build` agent. Do not write it inline: that agent grounds every Bun feature on the installed Bun, writes acceptance commands first and returns measurements.

# Antes (com rtk) × depois (sem rtk)

| fase | agente | comandos Bash | negados | veredito | linhas + em src | custo |
|---|---|---|---|---|---|---|
| antes | review | 4 | 4 | não emitido | 0 | $0.045 |
| antes | build | 16 | 3 | - | 28 | $0.503 |
| depois | review | 1 | 0 | block | 0 | $0.034 |
| depois | build | 14 | 4 | - | 26 | $0.364 |

Detalhes: `antes/*-RESULTADO.md`, `depois/*-RESULTADO.md`.

# Skills in this folder

`liquid-glass-widgets` is that package's own guide. The rest were copied from
the repositories below, without their hooks, so nothing in them runs on its own.
`AGENTS.md` wins where a skill disagrees with it.

| Skill | Source (commit) | Licence |
| --- | --- | --- |
| `ponytail`, `ponytail-review`, `-audit`, `-debt` | [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) (c018488) | MIT |
| `poteto-mode` and the other pstack skills, with the agents in `../agents` | [michael-denyer/pstack-claude](https://github.com/michael-denyer/pstack-claude) (fdb8fef), the Claude Code port of [cursor/plugins pstack](https://github.com/cursor/plugins/tree/main/pstack) | MIT, see `poteto-mode/NOTICE.md` |
| `impeccable`, with the `impeccable-*` agents | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) (3c761b6) | Apache 2.0 |
| `flutter-ui` | [dhruvanbhalara/skills](https://github.com/dhruvanbhalara/skills) (05b0f4d) | MIT |

Local changes to the pstack copy: tests left out, the `pstack:` prefix removed
(there is no plugin), `disable-model-invocation: true` on every skill but
`poteto-mode` so they do not crowd the skill list (type `/tdd`, `/architect`
and so on to use one), and a note about that in `poteto-mode`.

`impeccable` downloads its own checksum-pinned program from its GitHub releases
the first time it runs.

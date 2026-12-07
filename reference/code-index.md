# Code index for large codebases

On a large repo (hundreds of thousands of lines and up), grep and per-folder skeletons stop
finding the right place cheaply. Use a real code index there, served over MCP, instead of
writing one into this plugin.

## Setting one up

Run `/kerrigan:mcp code index` . It already refuses to guess a package name and verifies a real
MCP server exists before configuring it. What to look for: an MCP server that parses the code
with tree-sitter (AST-aware chunks), searches it by symbol and by meaning, and returns
signatures/snippets rather than whole files. `elara-labs/code-context-engine` is the one this
plugin surveyed (`reference/token-economy-prior-art.md`); verify its current install steps at
setup time. Configure it at project scope so every agent in a worktree gets it too.

## Lookup order (every skill, every agent)

1. Code index MCP tools, when they are available in the session: symbol lookup, "where is X
   handled", call sites.
2. `kerrigan-skeleton.sh <dir> [symbol]` (set `KERRIGAN_SKELETON_DEPTH=3` for a subtree), then
   `Read` with offset/limit.
3. `kerrigan-search-compress.sh <path> <pattern>`.
4. Slices, if `slices: on` (`reference/modes.md`).

`init` notes in `PROJECT_MAP.yaml` whether an index is configured (`code_index: <server name>` or
`none`), so dispatch prompts can tell agents which tools to use first.

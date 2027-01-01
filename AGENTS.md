# Shed project guidance

## Project

- Shed is a World of Warcraft: Forever 1.60.1 addon, targeting interface `16001` and Lua 5.1.
- Addon code and manifest live in `Shed/`. Keep client API usage compatible with the target client.
- `README.md` documents installation and behavior; `CURSEFORGE.md` contains listing copy; `artwork/` contains project artwork.
- Tests use simulated client APIs. Run `lua tests/run.lua` and `luacheck Shed tests` when checking code changes.

## Git workflow

- Use Conventional Commit messages: `<type>(optional-scope): <imperative summary>`, such as `fix(ui): clarify minimap tooltip` or `docs: add CurseForge listing copy`.
- Use lowercase, hyphenated topic branches named for the work, with a matching type prefix when useful (for example `feat/filter-presets` or `fix/minimap-tooltip`).
- Make changes on a topic branch and merge them into `main` through a reviewed pull request. Squash-merge with a Conventional Commit title so Release Please records one changelog entry per pull request. Keep commits focused and avoid committing generated or unrelated files.

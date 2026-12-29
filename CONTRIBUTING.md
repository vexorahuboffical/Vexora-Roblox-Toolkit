# Contributing to VRT

Thank you for helping improve the Vexora Roblox Toolkit.

1. Open an issue before large changes.
2. Fork, then create a branch such as `feature/quest-system`.
3. Keep modules small. Put testable logic in Roblox-independent modules.
4. Format with [StyLua](https://github.com/JohnnyMorganz/StyLua): `stylua src examples tests`
5. Run `luau tests/run.luau` and add tests for new logic.
6. Update `docs/` and `CHANGELOG.md`.
7. Open a pull request describing what you tested.

Rules: no obfuscated code, no hidden access, no remote `require`, no new dependencies
without discussion. Only submit code you have the right to license under MIT.

Be respectful and assume good faith. Report security problems as described in
[SECURITY.md](.github/SECURITY.md).

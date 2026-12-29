# Vexora Roblox Toolkit (VRT)

**Free, modular Luau building blocks for Roblox developers, by Vexora Hub.**

VRT gives you the systems most games need, so you can spend your time on the game itself.

> Status: **v0.1.0, early release.** The pure logic has automated tests and the code is
> type-checked, but test it in your own game before relying on it in production.

## Features

| Module | What you get |
| --- | --- |
| Admin system | Ranks, chat commands, kick, teleport, freeze, respawn, ban/unban, custom commands |
| UI framework | Animated buttons, notifications, loading screen, toggle menu, themeable |
| Data saving | Session locking, retries, autosave, shutdown save, migrations |
| Cooldowns | Per-player, per-action cooldowns |
| Inventory | Stacking, slot limits, all-or-nothing add/remove |
| Remote security | Argument validation and token-bucket rate limiting |
| VFX manager | Register and play effects, with an active-effect cap |
| Utilities | Player helpers, pausable timers, checked configuration merging |

No third-party runtime dependencies.

## Quick start

### With Rojo

```bash
git clone https://github.com/YOUR_USERNAME/vexora-roblox-toolkit.git
cd vexora-roblox-toolkit
rojo serve
```

Open a place in Roblox Studio, connect with the Rojo plugin, then press **Play**.

Or build a ready-to-open demo place:

```bash
rojo build default.project.json -o demo.rbxl
```

Full steps, including installing without Rojo: [docs/installation.md](docs/installation.md).

## Usage

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Cooldown = require(ReplicatedStorage.VRT.Cooldown)
local Validator = require(ReplicatedStorage.VRT.Validator)
local RemoteGuard = require(ServerScriptService.VRTServer.RemoteGuard)

local cooldowns = Cooldown.new()

RemoteGuard.event("Dash", { schema = { Validator.integer(1, 3) } }, function(player, direction)
	if cooldowns:try(player, "dash", 3) then
		print(player.Name, "dashed", direction)
	end
end)
```

Admin commands (the experience owner is Owner automatically):

```text
/vrt help
/vrt tp me SomePlayer
/vrt kick SomePlayer spamming
/vrt ban SomePlayer 7 exploiting
```

## Project layout

```text
src/shared    -> ReplicatedStorage.VRT
src/client    -> ReplicatedStorage.VRTClient
src/server    -> ServerScriptService.VRTServer
examples/     -> working demo scripts
tests/        -> unit tests (plain Luau)
docs/         -> guides and API reference
```

## Testing

With the [Luau CLI](https://github.com/luau-lang/luau/releases), from the repository root:

```bash
luau tests/run.luau
```

Tests cover the Roblox-independent logic. UI, VFX, remotes and admin actions need
a manual Studio check: see [the checklist](docs/installation.md#studio-checklist).

## Documentation

- [Installation](docs/installation.md)
- [API reference](docs/api.md)
- [Security model](docs/security.md)
- [Publishing this repository](docs/publishing.md)

## Contributing

Issues and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first.

## License

[MIT](LICENSE) © 2026 Vexora Hub

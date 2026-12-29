# Installation

## Option A: Rojo (recommended)

1. Install Roblox Studio.
2. Install [Rojo](https://rojo.space/docs/v7/getting-started/installation/) (version 7) and its Studio plugin.
3. Clone or download this repository and open a terminal in its folder.
4. Run `rojo serve`.
5. In Studio, open a new Baseplate, open the Rojo plugin and click **Connect**.
6. Press **Play**.

## Option B: Without Rojo

Create these objects by hand. Names must match exactly.

| File | Studio location | Object type |
| --- | --- | --- |
| `src/shared/*.luau` | `ReplicatedStorage/VRT` (Folder) | ModuleScript |
| `src/client/*.luau` | `ReplicatedStorage/VRTClient` (Folder) | ModuleScript |
| `src/server/*.luau` | `ServerScriptService/VRTServer` (Folder) | ModuleScript |
| `examples/server/*.server.luau` | `ServerScriptService` | Script |
| `examples/client/*.client.luau` | `StarterPlayer/StarterPlayerScripts` | LocalScript |

Name each object after the file without its extension (`Game.server.luau` becomes `Game`).

## Saving data in Studio

1. Publish the place (**File > Publish to Roblox**).
2. Enable **Game Settings > Security > Enable Studio Access to API Services**.

Without this, the demo uses a temporary in-memory store and prints a warning.
Studio uses your real DataStores when access is on, so test in a separate experience.

## Configure admins

Edit `src/server/AdminConfig.luau`. In user-owned experiences the creator is Owner.
In group experiences the group owner is Owner.

Bans use `Players:BanAsync`; check that banning is enabled for your experience
in Studio's `Players.BanningEnabled` property.

## Using VRT in your own game

Copy the three `src` folders and write your own scripts. The examples are optional.
`DataService.start` should be called **once**, by one server Script.

## Studio checklist

- [ ] Loading screen appears and closes
- [ ] Menu opens; Claim Gift gives potions and shows a burst effect
- [ ] Claim Gift again within 30 seconds shows the cooldown message
- [ ] Use Potion shows a ring effect
- [ ] `/vrt help` lists commands for the owner
- [ ] A second test player cannot use admin commands
- [ ] With API access on, potions persist after rejoining

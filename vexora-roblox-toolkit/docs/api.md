# API reference

## Shared (`ReplicatedStorage.VRT`)

### Cooldown
`new(clock?)`, `:try(key, action, duration) -> (ok, remaining)`, `:start(key, action, duration)`,
`:isReady(key, action)`, `:getRemaining(key, action)`, `:reset(key, action)`, `:clear(key)`

### RateLimiter
`new(capacity, refillPerSecond, clock?)`, `:allow(key, cost?)`, `:remove(key)`

### Validator
`boolean`, `number(min?, max?)`, `integer(min?, max?)`, `string(maxBytes)`, `oneOf(list)`,
`optional(check)`, `instanceOf(className)`, `checkArgs(schema, table.pack(...))`

### Inventory
`new(catalog, maxSlots, saved?)`, `:add(id, n) -> (ok, reason)`, `:remove(id, n) -> (ok, reason)`,
`:count(id)`, `:spaceFor(id)`, `:serialize()`

Items missing from the catalog are preserved and still use a slot.

### Timer
`new(duration, clock?)`, `:start()`, `:pause()`, `:reset()`, `:getRemaining()`, `:isDone()`,
`Timer.format(seconds)`

### Config
`merge(defaults, overrides?)` rejects unknown keys and wrong types. `deepCopy(value)`

## Server (`ServerScriptService.VRTServer`)

### DataService
`start(options) -> service`, where `service.get(player)` returns the live data table or `nil`.

Options: `storeName`, `template`, `version?`, `migrations?`, `autosaveInterval?`,
`onLoaded(player, data)?`, `onReleasing(player, data)?`

Always check that `get` returned a table before granting anything. Data must be
DataStore safe: strings, numbers, booleans, and tables that are either arrays or
string-keyed dictionaries.

```lua
DataService.start({
	storeName = "PlayerData",
	template = { coins = 0 },
	version = 2,
	migrations = {
		[1] = function(data) -- upgrades 1 -> 2
			data.coins = data.money or 0
			data.money = nil
			return data
		end,
	},
})
```

### RemoteGuard
`event(name, options, handler)`, `func(name, options, handler)`, `notify(player, message, kind?)`,
`playEffect(name, position)`

Options: `schema`, `burst?` (default 5), `perSecond?` (default 2). Rejected `func` calls return `nil`.

### AdminService
`start() -> commands`. Add commands with
`commands:register({ name, rank, usage, target, allowSelf?, run })`.
`target` is `"none"`, `"one"`, `"many"` or `"userId"`. `run(actor, targets, args)` returns a reply.
Filter any player-written text before showing it to others.

### PlayerUtil
`onPlayer(callback)`, `getAlive(player) -> (character, humanoid, root)`

## Client (`ReplicatedStorage.VRTClient`)

### UI
`button(parent, text, onClick)`, `notify(message, kind?, duration?)`,
`loadingScreen(title) -> { setProgress, finish }`, `menu(title, entries)`

### VFXManager
`register(name, factory)`, `play(name, position)`. A factory returns `(instance, lifetimeSeconds)`.
Built in: `Burst`, `Ring`.

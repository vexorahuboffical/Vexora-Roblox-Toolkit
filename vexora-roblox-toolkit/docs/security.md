# Security model

**The client is untrusted.** Exploiters can run any code on their own device and
fire any remote with any arguments.

## What VRT does
- Rate limits and type-checks every remote registered through `RemoteGuard`.
- Keeps admin ranks and data logic on the server.
- Checks admin rank and hierarchy on the server for every command.
- Never saves data that failed to load, and uses session locks.
- Filters moderator-written kick and ban reasons.

## What you must still do
- Check authorization in every handler: ownership, price, distance, cooldown.
- Never let the client send amounts of currency or items to grant.
- Validate the fields of any table a client sends.
- Never use `loadstring` or `require(assetId)` on untrusted input.

## Limits
VRT is not an anti-cheat. It does not detect speed hacks or aimbots.
Session locks expire after 10 minutes so crashed servers do not lock players out forever.

## No backdoors
There are no hard-coded admin IDs, no HTTP requests and no remote `require` calls.

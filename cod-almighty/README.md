# Cod Almighty

A daft British seaside chippy tycoon for Roblox. Start with a rusty chip van, fry your way up to a proper shop, and (soon) fight off the seagulls.

**Status: milestone 2 of 5.** Six plots, 34 upgrades across three stages (Van, Kiosk, Shop), new branches and saving.

## Play it

The game is published (private) to your Roblox place. Open the **Roblox app**, go to **Creations** (or your profile's games), and tap **hobnob143's Place** to play. Only you can join while it's private.

## Owner test menu

Only the game's owner sees the purple **TEST** button on the right edge. The server checks every tap, so nobody else can use it.

- **Give £1,000 / Give £100,000**: adds cash to your bank
- **Show recent errors**: the last 30 server errors and warnings, plus errors from your own device
- **Reset my save**: tap twice to wipe your progress back to a rusty van
- Gull raid and rush buttons get added once those features exist

## How to play

- You start next to your rusty van with £15.
- Customers walk up the promenade, queue at the hatch and pay. Their money goes into the **till**.
- Step on the **golden pad** by the till to bank the money.
- Step on a **green button** to buy that upgrade. Red means you can't afford it yet.
- Buy everything in a stage and the next stage's button appears: Van → Kiosk → Shop.
- Finish the Shop and a gold **Open a New Branch** button appears. It asks first, then starts you again with +25% earnings for good.
- Your progress saves automatically every minute, when you leave and when the server shuts down.

## Changing numbers

Every price, timer and income value is in `src/shared/Config.luau`. Change a number, then rebuild and upload (below).

## For whoever rebuilds it

Tools: [Rojo](https://rojo.space) 7, StyLua, Selene, Lune, luau-lsp.

- `./check.sh`: format, lint, type-check, tests, simulation and build in one go
- `rojo build -o CodAlmighty.rbxlx`: build the place file
- Upload: `PATCH https://apis.roblox.com/assets/v1/assets/{placeId}` with the place file (see Roblox's Open Cloud place publishing guide)
- `lune run tests/run`: economy tests
- `lune run tests/sim`: pacing simulation
- `selene src tests` and `stylua --check src tests`: lint and format

## Folder layout

- `src/shared`: Config, the economy rules and the save logic (used by the server, the client and the tests)
- `src/server`: world, plots, customers, upgrades and the main game logic
- `src/client`: the on-screen display
- `tests`: Lune tests and the economy simulation

All art is built from plain Roblox parts. There are no Toolbox models, brands or borrowed music.

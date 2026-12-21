# Cod Almighty

A daft British seaside chippy tycoon for Roblox. Start with a rusty chip van, fry your way up to a proper shop, and fight off the seagulls.

**Status: version one complete (milestone 5 of 5).** Six plots, 47 upgrades across four stages (Van, Kiosk, Shop, Pier), new branches, saving, seagull raids, Friday Night Rush, a tutorial, a daily reward, a leaderboard, a shop for paid items, settings with music and sound toggles, and some confetti.

**Start here: [GUIDE.md](GUIDE.md)** explains, step by step on an iPad, how to test the game, create the paid items, add sounds, go public, and what to check. It also has the store description and promo ideas.

## Play it

The game is published (private) to your Roblox place. Open the **Roblox app**, go to **Creations** (or your profile's games), and tap **hobnob143's Place** to play. Only you can join while it's private.

## Owner test menu

Only the game's owner sees the purple **TEST** button, the last tile in the menu. The server checks every tap, so nobody else can use it.

- **Give £1,000 / £100,000 / £1,000,000**: adds cash to your bank
- **Show recent errors**: the last 30 server errors and warnings, plus errors from your own device
- **Reset my save**: tap twice to wipe your progress back to a rusty van
- **Start a gull raid**: gulls head for your till after the warning
- **Start a rush**: double cash for the whole server for 3 minutes (adds 3 minutes if one is running)
- **Day / night**: skips to nightfall (or back to the afternoon) to check lamps and glowing windows
- **Start a drizzle**: a short shower with puddles, for checking the rain
- **Coach party / Sunny spell / Boss gull**: starts that event now (the boss gull goes for your own chippy)
- **Passes: REAL / ALL ON / ALL OFF**: each tap moves to the next. ALL OFF lets you play at normal free speed even though Roblox gives you, the creator, every pass. Resets when you rejoin

## How to play

- You start next to your rusty van with £15.
- Customers walk up the promenade, queue at the hatch and pay. Their money goes into the **till**.
- Step on the **golden pad** by the till to bank the money.
- Step on a **green button** to buy that upgrade. Red means you can't afford it yet.
- Buy everything in a stage and the next stage's button appears: Van → Kiosk → Shop → Pier.
- **The Pier**: a walkway out over the sea from your plot, with a platform at the end for a kiosk, candy floss, ice cream, an arcade, a helter skelter, a big wheel and more.
- **Pier rides**: the big wheel turns (tap **Ride** at its step for a full turn; jump to get off), **Slide down** the helter skelter, and play **Catch the Cod** at the arcade: stop the light on the golden fish for a prize worth 12 seconds of earnings (free, skill only, once every 45 seconds).
- **Customers**: surfers with boards, pensioners with walking sticks, and school trips (a teacher in hi-vis leading a line of children).
- **Town**: cars drive along the back street and stop for anyone on the road or a zebra crossing; Belisha beacons blink. Steps down to the beach every few plots.
- **Sounds**: sizzling fryers, waves that get louder near the sea, and a fairground waltz out on the piers (all made by `tools/make_audio.py`).
- Finish the Pier and a gold **Open a New Branch** button appears. It asks first, then starts you again with +25% earnings for good.
- Your progress saves automatically every minute, when you leave and when the server shuts down.
- **Seagulls** raid every 1 to 2 minutes (not in your first 2 minutes). Tap them, press the big **SHOO!** button, or press X on a controller. Ignore them and they nick a little from your uncollected till, never your bank. Help on other people's plots to share the bonus.
- **Friday Night Rush**: every 15 minutes the whole server earns double for 3 minutes, with extra customers.
- **VIP customers**: every minute or two a VIP (gold hat, sparkles) joins your queue. Walk up and tap **Serve** within 12 seconds for a tip. Anyone can serve; helpers share the tip.
- **Goals**: tap **GOALS** for a list of targets. Each pays out by itself when done.
- **Daily reward**: worth 2 minutes of your earnings, plus 20% for each day in a row (up to 7).
- **Leaderboard**: lifetime earnings on the board by the promenade and in the Roblox player list.
- **Cooking**: walk into your kitchen and tap a fryer to drop a basket. Lift it when the chips turn golden (4-7 seconds) for a bonus worth 5 seconds of earnings. Too early is soggy (a little), too late is burnt (nothing). One basket at a time.
- **While you were away**: come back after 5+ minutes and get 25% of your normal earnings for the time away, up to 4 hours.
- **STYLE**: pick colours for your kitchen tiles, floor and awning, and put out decorations (flower bed, fish flag, lobster pots, surfboard, delivery scooter). Some unlock as you grow.
- **Likes**: tap **Like** at someone else's chippy sign, once a day per chippy. Totals show on their sign and on the pink **Best Chippies** board.
- **Events**: every 6-10 minutes (never during a rush): a **coach party** (faster customers, +50% cash for 90s), a **sunny spell** (+25% for 2 min) or a **Boss Gull** that needs 6 shoos and pays 5x the bonus.
- **Badges**: 9 milestone badges (the newest: End of the Pier). They're listed in `Config.Badges`; each needs creating on Roblox and its ID pasting in (0 = not awarded yet).

## Paid items

All optional. Each one's ID is in `src/shared/Config.luau` and starts at 0. An item with ID 0 shows **Coming soon** in the shop and can't be bought.

- **Game passes**: 2x Cash, Auto-collect, Golden Chippy (gold crown, sparkles and a gold chat tag), Seagull Bodyguard (Big Ron chases every gull off within a few seconds)
- **Developer products**: Server Rush, plus three cash packs (Bag of Chips, Fish Supper, Family Feast). Pack sizes grow with your earnings, and the shop shows the exact amount before you buy
- Prices shown in the game come live from Roblox, so whatever you set on the Creator Dashboard is what players see
- Passes work the moment they're bought and every time you rejoin. Each pack purchase is granted once, and only confirmed to Roblox after it's saved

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
  - `Town.luau` and `Scenery.luau` are decoration only (houses, street furniture, parks, countryside, beach dressing): nothing there collides or can be clicked
- `src/client`: the on-screen display, shop, settings, sounds and test menu, plus device-only life (traffic, rides, gulls and butterflies in `Wildlife.luau`)
- `tests`: Lune tests and the economy simulation
- `tests/cloud`: checks that run on a real Roblox server via `tools/cloud_run.sh` (Open Cloud Luau execution; `VERSION=n` picks a saved version from `tools/save_version.sh`)
  - `smoke.luau`: world, 6 plots, every upgrade, customers, weather
  - `walk_in.luau`: a player-sized box walks into the van, kiosk and shop and behind each counter; checks fryers and chefs are indoors
  - `play.luau`: a full playthrough with real data store saves (separate test store), locking, receipts, rate limits
  - `ui_layout.luau` via `tools/ui_test.sh` + `tools/ui_render.cjs`: lays out every screen at 7 sizes and reports overlaps, cut-off text, small taps and thumb-zone clashes
  - `world_dump.luau` + `tools/world_render.cjs`: dumps the map and draws preview pictures (three.js stand-in, not Roblox's renderer)

All art is built from plain Roblox parts. There are no Toolbox models, brands or borrowed music.

# Cod Almighty

A daft British seaside chippy tycoon for Roblox. Start with a rusty chip van, fry your way up to a proper shop, and (soon) fight off the seagulls.

**Status: milestone 1 of 5.** One working plot: van, fryers, customers, till and the first 10 upgrades. Nothing saves yet (that's milestone 2).

## Open it in Roblox Studio

1. Download `CodAlmighty.rbxlx` from this folder.
2. Open Roblox Studio and sign in.
3. Click **File → Open from File…** and pick `CodAlmighty.rbxlx`.
4. The world looks empty at first. That's normal: the seafront is built by the code when the game starts.
5. Click the **Play** button (or press F5).

## How to play (milestone 1)

- You start next to your rusty van with £15.
- Customers walk up the promenade, queue at the hatch and pay. Their money goes into the **till**.
- Step on the **golden pad** by the till to bank the money.
- Step on a **green button** to buy that upgrade. Red means you can't afford it yet.
- Buy all 9 van upgrades, then **Upgrade to Kiosk** appears. The Kiosk itself arrives in milestone 2.

## Changing numbers

Every price, timer and income value is in `src/shared/Config.luau`. Change a number, rebuild (below), and reopen the file.

## For whoever rebuilds it

Tools: [Rojo](https://rojo.space) 7, StyLua, Selene, Lune, luau-lsp.

- `rojo build -o CodAlmighty.rbxlx`: build the place file
- `lune run tests/run`: economy tests
- `lune run tests/sim`: pacing simulation
- `selene src tests` and `stylua --check src tests`: lint and format

## Folder layout

- `src/shared`: Config and the economy rules (used by the server, the client and the tests)
- `src/server`: world, plots, customers, upgrades and the main game logic
- `src/client`: the on-screen display
- `tests`: Lune tests and the economy simulation

All art is built from plain Roblox parts. There are no Toolbox models, brands or borrowed music.

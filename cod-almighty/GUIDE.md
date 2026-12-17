# Cod Almighty: your iPad guide

Everything here works in **Safari** and the **Roblox app** on an iPad. You never need Roblox Studio.

Roblox's website is called the **Creator Hub**: https://create.roblox.com/dashboard/creations

Your game is **hobnob143's Place**, which is still private.

---

## 1. Test the game

1. Open the **Roblox app** and go to your profile, then **Creations**.
2. Tap **hobnob143's Place**, then **Play**.
3. Work through the checklist in section 6.

To try it with a friend while it's still private, invite them as an early tester. In Creator Hub: your game, then **Publish settings → Manage Audience**. You can invite up to 10 friends of a similar age.

---

## 2. Paid items

**Already done.** All 8 were created for you on 16 Dec 2026, priced as below, on sale, with free trials off. Their icons are in `art/icons`, and their IDs are in the game. You can change prices or pictures any time in the Creator Hub under **Monetization**. The game always shows the live price.

The steps below are only for adding **new** items later.


Do this on the Creator Hub in Safari. Roblox says the game must be published first, and it already is.

### Passes (one-off purchases)

Make these four, one at a time:

| Name | Suggested price | Description to paste |
|---|---|---|
| 2x Cash | 199 | Everything you earn is doubled. For good. |
| Auto-collect | 149 | Your till empties into your bank by itself every few seconds. |
| Golden Chippy | 249 | A gold crown and glitter on your chippy, sparkles on you, and a gold chat tag. |
| Seagull Bodyguard | 99 | Big Ron guards your till and sends every gull packing. |

For each one:

1. Open **Creations** and tap your game.
2. Go to **Monetization → Passes**, then tap **Create pass**.
3. Upload a square picture (512×512, PNG or JPG). Keep the important bits inside a circle, because Roblox crops the corners.
4. Type the name and description, pick a category, and tap **Create pass**.
5. Open the pass, find its **sales** settings, switch it **on sale** and set the price.
6. Back on the **Passes** list, tap the **⋯** on the pass and choose **Copy Asset ID**.
7. Paste that number into a note, next to the pass name.

**Free trials** are a new Roblox feature (from December 2026). They're off by default, and the game is fine either way. A trial only lasts for one visit.

### Developer products (can be bought again and again)

| Name | Suggested price | Description to paste |
|---|---|---|
| Server Rush | 49 | Start a Friday Night Rush for everyone now (or add 3 minutes to one). |
| Bag of Chips | 25 | Cash worth 2 minutes of your earnings. |
| Fish Supper | 79 | Cash worth 7 minutes of your earnings. |
| Family Feast | 199 | Cash worth 20 minutes of your earnings. |

For each one:

1. Go to **Monetization → Developer Products**, then tap **Create developer product**.
2. Upload a picture, then type the name and description, pick a category, and set the price.
3. Tap **Save Changes**.
4. Tap the **⋯** on the product, choose **Copy Asset ID**, and paste it into your note.

### Send me the IDs

Paste all eight names and numbers into our chat. I'll put them into the game, check them and upload a new version.

Prices aren't written into the game. The shop reads them live from Roblox, so you can change a price on the Creator Hub any time and the game shows it straight away.

---

## 3. Sounds and pictures

**Sounds are done.** There's an original tune ("Promenade Shuffle") and four sound effects. They were made from scratch by `tools/make_audio.py`, uploaded to your account on 16 Dec 2026 and are in the game. Roblox reviews new audio first, so they stay silent until that's approved.

The steps below are only for replacing or adding sounds later.


The game is silent until you add sounds. Anything left blank stays silent and causes no errors.

| What | When it plays |
|---|---|
| Purchase | you buy an upgrade or item |
| Cash collect | you empty the till |
| Squawk | the seagull warning |
| Rush | a Friday Night Rush starts |
| Music | quiet looping background music |

How to add one:

1. Use only sounds you made yourself, such as a squawk recorded in Voice Memos, or music you have the rights to. No copied songs.
2. In the Creator Hub, go to **Creations → Development Items → Audio** and upload the file (MP3 or OGG). Roblox checks it first, which can take a while.
3. Copy its ID and send it to me with what it's for.

Pictures you'll need: a game **icon** (512×512), a few **thumbnails** (1920×1080), and an image for each pass and product. Ideas are in section 7.

---

## 4. Finishing touches on the Creator Hub

- **Name and description:** your game → **Configurations → Places** (or the game's basic settings). Change "hobnob143's Place" to **Cod Almighty**, then paste the description from section 7.
- **Icon:** **Configurations → Places**, then tap the start place (the one with the star) → **Icon** → **Change**.
- **Thumbnails:** **Configurations → Places**, then tap the place → **Thumbnails**.
- **Max players:** the game is built for **6**. My key isn't allowed to change this. If you see a max players or server size setting for the place, set it to 6. If you leave it, a 7th player just gets a friendly "all the chippies are taken" message.

---

## 5. Go public

Only do this once section 6 all looks good.

What Roblox asks for (the rules changed in 2026):

- Your account must be at least 2 days old, in good standing, and have done Roblox's **age check**.
- You answer the first question of the **content questionnaire** ("does it have age-restricted content?"). For this game the answer is **No**.

What happens:

- At first, the game is open to age-checked players aged 16+.
- To reach **all ages**, Roblox wants extra things, such as:
  - verification
  - 2-step verification turned on
  - either 2 months of Roblox Premium or Plus, or a refundable 1,000 Robux publishing fee
  - the full questionnaire filled in
  - passing their review

  Cod Almighty is built to suit all ages, so it's worth doing when you're ready.

Where to do it: in the Creator Hub, open your game → **Publish settings → Manage Audience** → **Manage access**, and choose **Public**. Roblox may show the questionnaire and the age check here.

After any update, refresh old servers at **Configurations → Server management → Restart Servers**. Tick **Restart only servers with outdated versions**.

---

## 6. Testing checklist

### On your own

- [ ] You join and get a plot. "Opening your chippy..." shows, and then your van appears.
- [ ] Your first fryer is affordable within about 20 seconds.
- [ ] Customers queue and pay, and the till goes up. Standing on the gold pad banks it.
- [ ] The buttons show a name and price, turn green when you can afford them, and buying one adds something you can see.
- [ ] The Kiosk arrives at around 5 minutes and the Shop at around 20 (use TEST → Give cash to skip ahead).
- [ ] A banner and confetti appear when you reach a new stage.
- [ ] Shop complete → gold **Open a New Branch** button → it asks first → you're back to a van with +25%.
- [ ] Gulls: the warning shows, then gulls arrive. Tapping one gives "+£", and ignoring one takes a little from the till only.
- [ ] Rush: the countdown shows, and TEST → Start a rush gives a gold banner and double £/s.
- [ ] VIPs: a "⭐ … is in your queue" message appears, and a VIP with a gold hat walks up. Tapping **Serve** at the hatch gives a tip. Waiting 12 seconds makes them say "Hmph! Too slow."
- [ ] Goals: **GOALS** shows progress bars, and finishing one (e.g. your first upgrade) pops "🎯 Goal done" and adds cash.
- [ ] Daily reward: after TEST → Reset my save, the pop-up shows and Claim adds cash.
- [ ] The tutorial shows after a reset, and Skip works.
- [ ] Settings: Music and Sound switch ON/OFF and stay that way after rejoining.
- [ ] Looks: brick shop walls, painted kiosk boards, a rusty two-tone van, posters, a chalkboard menu and a neon OPEN sign.
- [ ] Upgrade buttons show a little picture next to the name and price.
- [ ] Seafront: benches, bins, a phone box, an ice cream van, a lighthouse, a far-off pier, boats and buoys bobbing, rock pools and shells.
- [ ] The chip tray on the counter fills up as your till does, and empties when you bank it (coins burst out).
- [ ] Shooing a gull puffs feathers; a gull that dives kicks up dust.
- [ ] TEST → Day / night: lamps light up and windows glow. Tap again for daytime.
- [ ] TEST → Start a drizzle: rain, puddles and "Typical British summer!".
- [ ] During a rush: lamps flash party colours and confetti pops.
- [ ] Customers wear hats, glasses, scarves, bags and patterned shirts; they munch chips as they leave. Chefs toss chips; Big Ron folds his arms in hi-vis.
- [ ] Rejoining shows the Cod Almighty loading screen with a tip.
- [ ] TEST → Show recent errors says "No errors" (avatar SurfaceAppearance messages are ignored).

### Phone-sized screen

Borrow a phone if you can, or turn the iPad both ways.

- [ ] The cash panel, rush bar and messages don't overlap.
- [ ] SHOP, SETTINGS and TEST don't cover the thumbstick.
- [ ] SHOO! doesn't cover the jump button.
- [ ] The shop and settings panels fit, scroll, and close.

### Two players

Use a friend added as an early tester.

- [ ] Each of you gets your own plot.
- [ ] You can shoo gulls on your friend's plot, and you both get a share of the bonus.
- [ ] A rush affects both of you, and buying one announces who bought it.
- [ ] The leaderboard shows both of you.

### Rejoining and saving

- [ ] Leave, wait 10 seconds and rejoin. Cash, upgrades and branches are the same.
- [ ] Rejoin straight away. It might say your chippy is open on another server. That's the save lock doing its job; wait a minute and rejoin.
- [ ] Failed saves can't be forced from an iPad. The tests here check this. If it ever happens, you'll see a red banner and your old save is left untouched.

### Every purchase

As the creator, Roblox gives you every pass for free, so they're always on for you. Use **TEST → Passes** to switch between REAL, ALL ON and ALL OFF. Products (rush and cash packs) do cost you real Robux, so a friend's purchase is the best test.

- [ ] Each item shows its live price, or **Coming soon** if it has no ID yet.
- [ ] 2x Cash doubles £/s at once, and still does after rejoining.
- [ ] Auto-collect empties the till every 5 seconds, and still does after rejoining.
- [ ] Golden Chippy gives you a crown, glitter, sparkles and a gold chat tag, and still does after rejoining.
- [ ] Seagull Bodyguard brings Big Ron, and gulls leave without stealing. It still works after rejoining.
- [ ] Server Rush starts a rush, or adds 3 minutes to one, and everyone sees who bought it.
- [ ] Each cash pack shows "You get exactly £…" and you get exactly that, once.

---

## 7. Store page and promotion

### Store description (paste this)

> Welcome to the seaside! You've inherited a rusty chip van on a sunny British seafront. Fry your way from a wobbly Van to a cheerful Kiosk to the finest Fish & Chip Shop on the promenade.
>
> 🐟 34 upgrades: fryers, mushy peas, Big Barry the chef and a Giant Cod Statue
> 🐦 Cheeky seagulls are after your chips! Tap them to shoo them off and help your neighbours too
> 🕗 Friday Night Rush: double cash for the whole server
> 🏪 Finish your shop and open a new branch for a permanent boost
> 🎁 Daily rewards and a leaderboard
>
> Up to 6 chippies per server. Fun for all ages, and you never need to pay to finish the game.

### Five icon and thumbnail ideas

You can take these as screenshots in the Roblox app: hide the UI, line up the shot, and take an iPad screenshot.

1. **Icon:** a big, smug seagull with one chip in its beak, against a bright blue sky. Short title text: "COD ALMIGHTY".
2. **Icon:** a golden fried cod wearing a tiny crown (Golden Chippy), with rays behind it.
3. **Thumbnail:** your fully upgraded Shop at sunset, with fairy lights, bunting, a queue of customers and the sea behind.
4. **Thumbnail:** a before-and-after split. Rusty van on the left, gleaming shop on the right, and an arrow between.
5. **Thumbnail:** chaos shot with three gulls swooping at the till, a player mid-tap, and the "SHOO!" button showing.

### Three YouTube Shorts ideas

1. **"From rusty van to chippy empire"**: a sped-up time-lapse of one plot going Van → Kiosk → Shop, with a "ding" at each stage. Ends on the branch button.
2. **"The seagulls are organised now"**: a gull raid filmed like a nature documentary. Slow zoom, a whispered "they've spotted the till…", then Big Ron the bodyguard steps in.
3. **"Friday Night Rush with friends"**: six players on the promenade as the rush banner drops, customers flooding in and the cash counter spinning, with the caption "when the whole server gets double".

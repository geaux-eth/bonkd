# Play as your Nibble: plan (Dec 1, 2026)

Goal (user): a member buys "Play as your Nibble" in the Waffle Store. Nibble This (NT) generates every asset their Nibble needs, paid with the member's own NT AI credits, and BONKD turns those images into a playable hero. BONKD pays nothing for their art. The same format is used when we add a hero ourselves. It has to be airtight before NT turns the credits feature on, and it has to work for any future game, not just BONKD.

## 1. Two products, one format

| | A. Your Nibble in Todd's world | B. A hero with a whole world (Carlito) |
|---|---|---|
| Who | any member who holds the Nibble | us (creator-made) |
| What changes | only the hero: their Nibble replaces Todd | hero, world, story, items, waffles, music (kit/WORLD_KIT.md) |
| Assets | 49 slots, 48 generations (kit/hero_manifest.json) | 300+ assets |
| Paid by | the member's NT credits | us |

Product A is the paid feature. Product B uses the same hero package plus the world kit.

## 2. The hero package (kit/hero_manifest.json is the checklist)
Machine-readable: every slot has an id, kind (still, 6-frame sheet, derived), the pose, what the game uses it for, the held item, the references to attach and the anchors to measure. Today it holds:
- **Identity (3):** full body (the locked reference for every other prompt), HUD head sticker, profile portrait.
- **Motion and story (15 sheets):** walk, run, bonked, KO, throw, cheer, angry, shock, sit and eat, sit "Huh?", eat beans, smash, eat gum, blow bubble, drink juice.
- **Every item (29):** a standing hold and a 6-frame walking hold for each of the 14 held items, plus the Light-M-Upper firing sheet and the throw wind-up. Paws on the real grips, the same hands in every pose (weapon checklist).
- **Derived (1):** the Noggin Bucket on the head, placed from measured eye anchors (no generation).
- **Total: 48 generations, about 62 with a 30% retry allowance.** This number sets the credit price.

Whenever we add an item, pose or story beat, we add its slot to the manifest in the same change. That keeps every Nibble hero complete.

## 3. End-to-end flow
1. In the arcade, the member opens the Waffle Store. "Play as your Nibble" lists the Nibbles they hold, checked through NT and not trusted from the page.
2. They pick one. NT shows the credit cost and asks them to approve. Nothing is spent without that approval.
3. BONKD's server sends NT a **generation job**: the manifest prompts (spec block + pose line) and the references to attach (our item art; NT adds its own private character sheets for that Nibble).
4. NT generates with the member's credits and sends the images back, tied to the player ID.
5. BONKD's pipeline processes every image (section 5). Slots that fail QA are re-rolled inside the retry allowance.
6. The member sees a **preview page** (walk, throw, KO, a weapon) and taps Accept. If something still looks wrong, they can re-roll that slot or get a refund.
7. The hero bundle is published to their profile. On Play, the hero card offers Todd or their Nibble.

## 4. What Nibble This must provide (ask CD)
1. **A generation job API for games:** we send prompts and reference images, NT generates them with the member's credits and its own faithful character sheets, then returns the images to our server through a signed callback or download URLs.
2. **Consent and cost:** the member approves the total credit cost inside NT before anything runs; it is refunded for jobs NT can't finish.
3. **Proof of ownership:** which Nibble token ids the member holds, signed (a claim in the idToken or a signed message), so nobody can make a hero from a Nibble they don't own.
4. **The member's display name** in the player message (already asked).
5. **The price per generation** in credits, so the store can show an exact cost.

## 5. BONKD pipeline (our side, server)
Every step is automatic. A person never has to fix anything by hand.
1. **Split** sheets into 6 cells on the fixed 2x3 grid.
2. **Cut** the background, then the sticker treatment: the thick black outline topped up to INK, one white sticker edge at EDGE, all sized to how big the frame is drawn in the game (same rules as art/cut.py).
3. **Normalize** every frame to Todd's standing height for that pose (crown to feet), with one baseline. A hero is never bigger or smaller than Todd, whatever the species.
4. **Measure anchors:** feet, crown (lump and stars), eye line (bucket), muzzle, and barrel hole (for loaded ammo). To make the gun anchors reliable, our item references carry color-coded marker spots that the pipeline finds and then paints out.
5. **QA gates.** A slot fails if any of these fail:
   - 6 cells found, and the same character in each (color histogram match against hero_full);
   - facing right;
   - height within 4% across the frames;
   - held item present (its color match);
   - background fully cut and no second outline;
   - the edge weight matches Todd's at in-game size;
   - nothing unsafe (PG-13).
6. **Bundle:** one atlas per pose group (webp) plus hero.json (anchors, scales, name, Nibble id, manifest version), stored in Supabase Storage under the profile.

## 6. Game engine work (we can do this now, before NT is ready)
- **One HERO object:** every place that reads c_todd_*, T2A, CROWN, BKEYE, T2MZK, T2HOLE or WALKSHEET reads the active hero bundle instead. Todd becomes bundle #1, built from today's art, which proves the format on our own hero first.
- **Fairness:** the hitbox, speed and catch areas come from the engine, never from the art, so every hero plays exactly like Todd. Tournaments can allow heroes because they're cosmetic only, or a rule can turn them off.
- **Story text:** lines that name Todd use the hero's name.
- **Loading:** the base game stays one self-contained load (user rule). A member's own hero is the one exception: it's the member's personal art, so it loads by itself after the game starts, and Todd shows until it's ready.

## 7. Phases
0. **Done (Dec 1, preview only; user: backend only, no UI yet):** the hero layer and the tables. Nothing changes for players.
   - preview.html: useHero(bundle) swaps every hero art key (c_todd_*, the barrel masks m_/n_, todd_head) and the anchor tables (T2A, T2MZ, T2MZK, LMU_TANK, CROWN, T2HOLE, T2AMMO, BKEYE, T2S); useHero() puts Todd back. loadHero(url) reads a published hero.json; heroExport() writes Todd's. Visible "Todd" text (how-to lines, chapter cards, How to play) follows the hero's name (heroTxt). A pose that loads late never overwrites an active hero. Nothing calls useHero yet.
   - kit/heroes/todd/hero.json: Todd as bundle #1 (format 1: tables plus the 277 art keys; Todd's art stays embedded in the page).
   - Tested: a test hero (every Todd sprite turned magenta) through the menu, the opening story, every weapon held, walked and fired, Mega Beans and LIGHT-M-UP supers, bonk, KO, four chapter scenes and the ending: 0 Todd sprites drawn, and switching back restores Todd exactly.
   - Supabase (migrations/2026-12-01_nibble_heroes.sql, applied): nibble_heroes (one row per token), hero_jobs (price as credits + waffles + USD cents, one open job per token), private Storage bucket heroes. RLS on, no policies: server code only.
1. **The pipeline and QA,** tested on Todd's own source art (it must rebuild Todd exactly).
2. **A dry run:** one real Nibble hero made by hand through the manifest prompts (ChatGPT/Canva, user's choice), run through the pipeline, played on the test page.
3. **NT credits:** connect the store item to NT's job API once CD ships it.

## 8. Decisions (user, Dec 1)
1. **Price:** NT credits (for the pictures) plus something else, probably a mix of USD and waffles. Not settled yet. Build the store item so its price can hold any combination of credits, waffles and USD.
2. **More than one:** yes. A member can build one hero for each Nibble they hold.
3. **Ownership: the hero goes with the token (user, Dec 1).** A hero belongs to the Nibble (collection + token id), not to the person who built it. Only the current holder can build it or play it, and ownership is checked through NT every time the game starts (never trusted from the page). When the Nibble is sold, the hero moves to the new owner with it, and the seller's hero card disappears. That makes a built hero part of the Nibble's value: an upsell for holders and a perk Nibble This can feature (for example "Playable in BONKD" on the Nibble's page). Players must be told before they buy: on the store item, on the cost screen and on the preview page before Accept ("This hero belongs to Nibble #N. If you sell or send it, the hero goes with it.").
   - One hero per token. If a Nibble already has a hero, the store shows "Already playable" instead of a buy button.
   - The new owner keeps the art and can rename the hero.
   - Storage is keyed by token, not by profile: hero bundles live under heroes/<collection>/<token id>.
4. **Story:** the same picnic story for every hero. Players can rename their hero, and the story lines and cards use that name (Todd's name everywhere it appears in text). Names follow the handle rules (2-14 letters, PG-13 filter).

## 9. Still open
- The "something else" in the price (USD and/or waffles, and how much).
- Can a holder pay to remake a hero that already exists (new art)? Today's plan: no, one hero per token.

## What Nibble This Studio sheets give us (CD, Dec 20)
- One picture per sheet, frames on a grid split by thin grey lines (not separate files). 2 to 16 frames, default 6: up to 5 frames = one row; 6 to 10 = two rows (6 = 3 columns x 2 rows, our layout); 11 to 16 = 4 columns.
- Cells and placement are close, not pixel-exact (AI drawing). Our pipeline already handles that: split on the grey lines, then line every frame up on its anchors (eyes, crown, feet) and match Todd's height, as we do with Canva sheets.
- No transparent background on Studio sheets (only Forge objects). White is workable: we flood-cut from the cell edge to the thick black outline and add our own sticker edge anyway. Nice to have from CD: a flat key colour (magenta #FF00FF) option, so white glints and eyes can never leak.
- Price: 1 sheet = 1 credit + 1 for the tool = 2 credits. Our manifest is 48 generations (about 62 with retries), so about 96 to 124 credits per hero, if the tool credit is charged per sheet (to confirm with CD).
- Two sheets from the same references come out close but not identical, so QA must compare across sheets (head size, colours, outline weight), not just within one.
- Rigged puppet exports (Gamifier): exact cells, scale and baseline, facing right, PNG, no credits; BONKD's come out on white. Our rule is characters drawn whole, never cut and pasted, so puppets are only for moves where the pieces can't be seen to slide, and only after a 2x art check of a real export. AI sheets stay the default.

## CD's answers (Dec 20, evening): how generation will really work
- **No server-to-server jobs.** Every paid picture needs the member's yes in Nibble This's own window, and Nibble This writes the prompt (keeps art on-model and PG-13). The planned path: from our tool's frame, nibbles-plugin:generate with up to 2 of our own reference pictures; the member confirms the price; our server gets the result through a signed link it can fetch for 15 minutes. Coming once credits open for members. This replaces section 3 step 3 and section 4 item 1.
  - So the store flow runs inside the machine, with the member present, slot by slot or in batches. Our server needs an edge function that fetches each signed link at once (well inside 15 minutes) into the private heroes bucket, then runs the pipeline.
  - Max 2 of our references per job: every manifest slot now fits (max_own_refs 2; w_tree dropped h_tree and uses hero_full + the item like every other walk). NT adds the Nibble's own character sheets itself.
  - Because NT writes the prompt, our locked spec block can't go in word for word. Open question for CD: can we pass a pose line (what the character does, frame order, facing) and the art rules (thick black outline, flat colours, 6 frames 3x2, character on the same spot)? Without it, the QA gates have to catch more.
- **Price:** the +1 tool credit is per job. A job with several pictures pays it once (4 panels = 4 + 1). If a job can hold several sheets, a 48-sheet hero costs about 48 + one tool credit per job instead of 96. Open question for CD: how many pictures can one job hold?
- **Magenta background** is now in the Studio's asset Background (with Transparent, Green screen, White). Every hero sheet asks for magenta #FF00FF; the cutter keys it out, so white eyes and glints can't leak.
- **nibbles-puppets?** can take ids (up to 24): {type:"nibbles-puppets?", req, ids:[...]}. It answers with the ones the player holds and has gamified, plus missing (held but never gamified: keep their picture) and notHeld. Without ids it returns the 8 newest. notHeld is a free ownership check for the hero-goes-with-the-token rule (still checked on our server before playing a built hero).

## Pose descriptions (CD, Dec 21)
- A game sends the same fields a member fills in the Studio: action (short text), frame by frame (one line per frame), facing (left/right), frame count and background. Nibble This adds the style rules (Ford's outline and flat colours, the grid such as 6 frames in 3 x 2, the character on the same spot in every cell), writes the final prompt, and runs the same PG-13 check as a member's text.
- Every slot in kit/hero_manifest.json now has its nt_request filled in (action, 6 frame lines for sheets, facing right, magenta background). Facing is always right; the game mirrors for left. Frame lines are plain and PG-13 (no weapons language beyond the toy item names). This answers the open question above.

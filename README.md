# Chicanery

*dont be a fool, be a tool*

A 2D top-down RPG prototype built with **Godot 4.7** (Forward Plus renderer). The player character **Æ** walks a tile grid, bumps into enemies to start turn-based battles, and fights alongside a party of up to four allies.

> Status: early prototype. Scenes under `scenes/test/` are test content.

## Getting started

1. Install [Godot 4.7](https://godotengine.org/download) (the project is configured for 4.7).
2. Clone this repository.
3. Open Godot, click **Import**, and select `project.godot`.
4. Press **F5** (Run Project). The game starts on the first floor of Æ's house.

## Controls

### Overworld

| Action | Keys |
| --- | --- |
| Move (one tile per step) | `W` `A` `S` `D` or arrow keys |
| Sprint | `Shift` |
| Talk to / interact with whoever Æ is facing, or pick up an article Æ is standing on | `Z` |
| Pause menu | `C` |

### Battle

| Action | Keys |
| --- | --- |
| Move selection | `Up` / `Down` |
| Switch column (EXERT / ARTICLE panels) or target (ASSAULT, exertions, articles) | `Left` / `Right` |
| Confirm / close a message | `Enter` or `Z` |
| Back out of a panel | `X` or `Esc` |

Battle messages also close by themselves after 2 seconds (4 for spoken lines).

## Overworld

- **Tile grid.** The world is a grid of 120×120 px tiles, managed by the `TileManager` autoload (`scripts/tile_manager.gd`). Æ, NPCs, enemies and interactables each own the tile they stand on, and nobody can step onto a tile someone else owns. A character's tile is the one under the centre of its collision shape.
- **Encounters.** A battle starts when Æ and an enemy on a neighbouring tile try to step into each other's tile.
- **Talking.** Face an adjacent NPC or interactable (Elizyka, for example) and press `Z`. Walking into one just leaves Æ facing it.
- **Elizyka's conversations.** Her ally resource's `spawnpoints_dialogues` maps spawn coordinates to conversations. Each time the outside scene loads, she spawns at a random one of those spots and has that spot's conversation. A conversation is a dict of `{ {name: portrait}: message }` lines, in order. Each line shows its speaker's portrait and message in the dialogue box, and `Enter` / `Z` moves to the next line.
- **Picking up articles.** Stand on an article on the map (a Hellshroom, for example) and press `Z` to pick it up: that article's quantity goes up by one and "Obtained Hellshrooms" shows in the textbox. Walking onto it alone does nothing, and if Æ is also facing an NPC, `Z` talks to them first. Picked-up articles are remembered in `State.collected_articles`, so they stay gone when the scene reloads.
- **Messages.** Plain messages use the textbox; spoken lines use the dialogue box with a portrait. Æ can't move while either is open, and `Enter` / `Z` closes it.
- **Scene transitions** (house floors ↔ outside, limbo ↔ its rooms) play a blink animation (`TransitionAnimation` autoload). Doors are triggered by actually touching them, not by tiles.
- **Arriving through a door.** Æ comes out next to the matching door in the next room, facing into it: below the stairs on the first floor (from the second floor), above them on the second floor, just inside the front door (from outside), and just below the house door outside. Arriving any other way (starting the game, being sent to limbo after a loss, a devtool teleport, coming back from a battle) uses the scene's usual position.
- **Limbo** (`scenes/test/limbo/`). Where the party goes after a loss: a hall with doors to the transmission room, the recycling room and Revissia's office. The maps mark each door with a blue arrow (the tile that sends Æ through) and a red arrow (the tile Æ arrives on when coming back through it). Each door's trigger covers its blue tile, and the spawn point on its red tile faces the way the red arrow points.

  | Door (blue tile) | Leads to | Æ arrives on (red tile), facing |
  | --- | --- | --- |
  | limbo (−7, 5) | transmission room | (11, 2), left |
  | limbo (−3, 1) | recycling room | (8, 8), up |
  | limbo (12, 1) | Revissia's office | (7, 8), up |
  | transmission room (12, 2) | limbo | (−6, 5), right |
  | recycling room (8, 9) | limbo | (−3, 2), down |
  | Revissia's office (7, 9) | limbo | (12, 2), down |

  Limbo's other arrow pairs (the middle door, where Æ starts, and the exits at the bottom) don't lead anywhere yet.
- **Transmission tower.** The tower in the transmission room (`transmission_tower.gd`) can't be walked into, like an NPC: its collision box claims every tile it covers (`TileManager.tiles_covered_by` and `register_tiles`). Face it and press `Z` to open the **transmission tower selection**, a list of places to travel to: Receptium, Fort Kloze, Contested Hill, Frustum, Hexington and the Land of the Big E. `Up` / `Down` move the white highlight (wrapping around), `Z` / `Enter` travel and `X` / `Esc` close it. Each row's scene is in the selection's `destination_scenes`; only the Receptium has one so far (the house's first floor), so the others do nothing.
- **Recycling machine.** The `RecyclingMachine` in the recycling room (`recycling_machine.gd`) can't be walked into either, the same way. Face it and press `Z` to recycle all the party's DEBRIS: every party member's max WN goes up by the amount of DEBRIS (8 DEBRIS gives each member +8 max WN), and the DEBRIS is used up. The room's textbox says what happened ("Recycled 8 DEBRIS. Each party member's max WN rose by 8.", or "There is no DEBRIS to recycle."); `Z` / `Enter` closes it. The textbox (`recycling_room.gd`) works like the outside scene's: Æ can't walk and the pause menu stays shut while it's open. It's on a `CanvasLayer`, so it stays at the top of the screen.
- **Map edges.** Every overworld scene's camera (`Camera2D` under `AePlaceholder`) has its limits on the edges of the map's tiles, so it never shows past the map. The limbo scenes also have a `Borders` node: four `StaticBody2D` walls, one tile thick, just outside the map.
- **After a battle.**
  - Win: the enemy stays gone. It's remembered by its home tile in the `State` autoload, and Æ takes the tile the enemy stood on.
  - Disengage: Æ steps one tile back from the enemy.
  - Loss: the party is sent to limbo, where Æ stands on the tile it is placed on in `limbo.tscn` (just below the middle door).

## Battle (`scenes/test/battle/battle.gd`)

- **Party and enemies.** The party comes from `State.party` (Æ, Elizyka, Klêtzt, Wilseffn), in `index` order. An ally's `index` (0 Æ, 1 Elizyka, 2 Klêtzt, 3 Wilseffn) picks its HUD container and pause-menu panel, breaks turn-order ties and tells which ally an enemy hits. An encounter has up to 6 enemies, one per slot (`EnemiesController/1` to `6` in `battle.tscn`, listed in `ENEMY_SLOTS`), set by the overworld enemy's `encounter_enemies`. Slots 1, 3 and 5 are at the back (230 px wide) and 2, 4 and 6 up front (300 px). Each enemy's texture is trimmed to its visible part and fitted inside its slot. The enemies so far are Anfugel, Lignolus, the Flying Saucer, the Roughage Vehicle, the Uncivilised Porse and the Dummy, which only uses IDLE.
- **Turn order.** Allies and enemies share one queue ordered by **ERL**, highest first. Only a tie for the highest ERL is broken at random. Once everyone still standing has acted, a new round starts.
- **Extra turns.** A condition with `extra_turns` in its `custom_properties` (*Fleet*: 1) gives an ally or enemy that many extra moves straight after its first one, each turn ("Æ moves again."). Its conditions are processed once per turn, not once per move: those that count down at the start of the turn (`tick_timing`) do so before the first move, the others after the last one, and cooldowns count down then too. `extra_turns` is read after every move, so one gained during the turn counts straight away. A fighter that is unalive, constricted, abducted or disengaged by then, or (an enemy) has nothing left it can use, gets no more moves. See `_end_ally_move` and `enemy_turn`.
- **Enemy targeting.** Enemies attack the standing ally with the highest **AGR**. Only a tie for the highest AGR is broken at random. A condition with an `"AGR"` flat modifier (such as *Targeted*, AGR 3) changes that ally's AGR while it is active. Abducted allies can't be targeted; if every ally left is abducted, the enemy has no one to attack and its turn passes.
- **Enemy repositioning.** Enemies with `can_reposition` (Anfugel, the Flying Saucer) move between slots, all sliding at the same time and growing or shrinking to fit a front or back slot:
  - After each enemy's turn, they are spread at random over the empty slots and the slots they are in, so each may move to an empty slot, swap with another, or stay.
  - After an enemy dies, each moves to a random empty slot (one where no living enemy is).

  A constricted enemy stays where it is.

  Only the slots the battle uses count (a 1–2 enemy battle uses the first 5).
- **Damage.** `DO = (VHM + EB) × EM × pi_ACM × DV`, where DV is a random 0.95–1.05. A Kinetic hit on a fighter with *Debile* is multiplied by its `pi_tDIM` (1.5).
- **Ally actions**
  - **ASSAULT**: pick an enemy and hit it with a basic attack.
  - **EXERT**: opens the exertion panel, with columns for **Standard**, **Mechanics** and **Imageries**.
    - Exertions cost **MT** (a negative price gives MT back) and can have cooldowns and usage limits. A `WN` in `user_metric_changes` works the same way: it is taken from the user, and a negative one gives WN back.
    - The highlighted one's `description` (what it does) shows in the description panel.
    - **Animation.** An exertion or article with an `animation` (a SpriteFrames) plays it right after the "decides to" / "used" message closes, before any dialogue or effect. It plays once, as large as fits the screen, even if it is set to loop.
    - The Mechanics and Imageries lists scroll.
    - **FOREDOOM** kills the whole party, whoever uses it (its `conditions_on_party` gives its UNALIVE to every ally still in the fight), so the battle is lost.
    - **Dialogue.** An exertion's `dialogue` plays in the combat dialogue before it takes effect, one line at a time, with only the speaking ally's panel shown (found by their `index`). It is a dict of conversations, each in the same `{ {name: portrait}: message }` format as Elizyka's spawnpoint conversations (repeated speakers get trailing spaces on their name to keep the keys apart).
      - **INQUIRE** targets an enemy and plays the conversation keyed by that enemy's resource (Anfugel, Lignolus, the Flying Saucer). An enemy with none gets no dialogue.
      - **JEST** needs no target and plays one of its 10 jokes (keys 0–9) at random.
  - **ARTICLE**: opens the article panel, with columns for **Edible** and **Tools** (both scroll). Each article shows its quantity; the highlighted one's `effect` (what it does) shows in the description panel.
    - **Shared inventory.** The party has one inventory, the same for every member: every article in `scripts/res/party_inventory.tres` (a `PartyInventory` resource, edited in the Inspector as article → starting quantity), listed once (`party_inventory` in `article_functions.gd`; if that file is missing, the allies' `articles_list`s are merged instead), sorted by type into Edible and Tools and alphabetically within each. `favoured_by` doesn't decide who has an article; it's kept for later, for extra gains when an ally who favours an article uses it.
    - **Targets.** An article goes on its user (`targets_self`), another ally (`targets_ally`) and/or an enemy (`targets_enemy`). One that only targets its user is used straight away. Otherwise an arrow picks the target: over an enemy, or in the top right corner of an ally's panel, with the target's name in the panel at the top. The active ally's own name panel is hidden meanwhile. With `targets_enemy` the arrow starts at the first enemy; `Left` / `Right` go through the enemies, then the allies (both by index), wrapping around. Abducted, unalive and disengaged allies can't be picked.
    - **Whole groups.** An article with `targets_all_in_group` goes on everyone it can target at once, so there is no one to pick: every target's arrow shows, the name panel lists all their names ("Roughage Vehicle, Lignolus, Flying Saucer"), `Z` / `Enter` confirms and `X` / `Esc` goes back. That is every enemy (`targets_enemy`), every other ally (`targets_ally`), its user too only if `targets_self` is also set, or any mix of these. It still uses up just 1. The Deaf Whistle does this to everyone in the battle. Exertions have the same flag: each target gets the exertion's target effects, while its cost and what it does to its user happen once. None has it ticked yet.
    - **Effects.** An article's `metric_changes` `WN` and `MT` are given to the target (up to its max). Then `condition_remove` takes conditions off the target and `condition_add` puts them on. Enemies only take the WN part.
    - **Using them up.** A `reusable` article keeps its `quantity` when used; one that isn't loses 1 per use. At 0 an article is `disabled` and can't be used ("There is no Drake left"), and its row is dimmed, until the party gets more of it.
  - **BRACE**: applies *Bracing*.
- **Enemy WN bars.** An enemy's WN bar (and its number) only shows while the enemy is below its max WN, so untouched enemies' WN stays hidden at the start of an encounter. Healed back to full, the bar hides again.
- **Floating numbers.** WN lost floats up from an ally's or enemy's `Damage` label, and WN gained (from articles or exertions) from its `Addition` label, as "+N" for what was actually gained. Each rises and fades over a second.
- **Enemy exertions** are rolled from the enemy's `exertions` list. A name listed more than once is more likely to be picked. Exertions on cooldown or past their usage limit are skipped. An enemy exertion's conditions go to the ally it attacks, (`target_condition_add`), or to the enemy itself (`user_condition_add`: the Uncivilised Porse's CAREER puts *Fleet* on itself, once a battle, as its `usage_limit` is 1).
- **Conditions.** Every ally and enemy has two condition slots, a main and a secondary, so two conditions (such as *Conflagrant* and *Empoisoned*) can be on them at once. A new condition takes the main slot, and a different one already there moves to the secondary slot if it's free; with both full, the main one is replaced. The same condition put on again starts over. When the main one ends, the secondary moves up.
  - An ally's conditions are recorded in its `current_condition` (`{name: resource path}`). Its panel's condition label shows their names in alphabetical order, switching to the next every 1.5 seconds.
  - Where an ally's icon goes is set by the condition's `icon_pos`: `side` (next to the portrait), `center` (over it) or `top` (above it). An enemy shows its main condition in `ConditionIcon` and its secondary one in `ConditionIcon2`, just below.
  - Both of an enemy's damage-over-time conditions deal their damage at the start of its turn.
  - When a condition is put on anyone, its name floats up from their panel's `Condition` label and fades out over 3 seconds. Two put on at once stack.
  - A condition with `is_icon_animated` plays its `animated_icon` (a SpriteFrames, such as *Empoisoned*'s) in the icon slot instead of its static `icon`.
  - A condition with `is_portrait` replaces the ally's portrait while it lasts (*Eroding*, *Disengaged*). Its `portrait_replace` holds one portrait per ally index; the one for the ally goes into the ally's `alt_texture`, and the original portrait comes back when the condition ends.

  | Condition | Effect |
  | --- | --- |
  | *Bracing* | The next Kinetic hit deals half damage. Ends on that hit or when the ally's next turn starts. Removes *Debile* when put on. |
  | *Countering* | Blocks the next Kinetic hit and strikes back for half the damage it would have dealt. Ends like Bracing. |
  | *Constricted* | The ally or enemy loses its turns while it lasts ("Flying Saucer misses the beat."): 1 turn by default. The Flying Saucer's ABDUCT puts it on the Saucer itself for 4, starting with its next turn. An enemy can't change slots while it lasts either. |
  | *Conflagrant* | Damage over time: 10% of max WN each turn, at least 8 and at most 25, for 2 turns. |
  | *Empoisoned* | Damage over time: 7.5% of max WN each turn, at least 5 and at most 17, for 6 turns. |
  | *Eroding* | Damage over time: 50% of current WN each turn, for 3 turns. VHM is also lowered by 15% while it lasts. |
  | *Targeted* | Changes AGR to 3, so enemies go for this ally. Lasts until everyone still in the battle has had a turn since it was applied. |
  | *Debile* | Put on by Elizyka's IRRADIATE (on its user too) or PLACEHOLDER 2. Kinetic hits on the fighter deal 1.5× damage (`pi_tDIM`). Ends when the fighter takes any damage, so the Kinetic hit that gets the 1.5× also ends it. |
  | *Exempted* | Put on by EXEMPT, which can go on its user, another ally or an enemy. *Conflagrant*, *Debile*, *Empoisoned* and *Eroding* can't be put on while it lasts (3 turns); ones already there stay. |
  | *Fleet* | Put on the Uncivilised Porse by its own CAREER. One extra move per turn (`extra_turns`: 1) for the whole encounter. See Extra turns. |
  | *Abducted* | Put on by the Flying Saucer's ABDUCT. Every other condition is removed. Like Disengaged, the ally is out of the fight (it can't be targeted and its turns are skipped), and it counts down at the start of those turns. It lasts 4 of them: the ally misses 3, then is returned at the start of the 4th, and a 50/50 roll decides whether it comes back with a random condition from Abducted's `post_abduction_conditions` (*Conflagrant*, *Empoisoned*, *Eroding*, *Constricted* or *Debile*). |
  | *Disengaged* | Put on by the Uncivilised Porse's RECALCITRATE (a 50% chance, for 2 turns; no cooldown, so with *Fleet* it can be used on both moves) or the `\` dev key. Every other condition is removed and the ally keeps its WN, but it is out of the fight: it can't be targeted and its turns are skipped ("Klêtzt is disengaged."). It counts down on those skipped turns, 1 by default, and when it ends the ally rejoins the fight. Shows the ally's disengaged portrait. If every ally still standing is disengaged at once, the battle ends as a disengagement. |
  | *Unalive* | Out of the battle for good (0 WN). |

  **Damage over time.** A condition deals damage if its `stat_multipliers` has either of these:
  - `extra_max_wn_factor`: a share of max WN. If its `custom_properties` has `min_max_edf` `[min, max]`, the damage is kept within that range.
  - `extra_current_wn_factor`: a share of current WN. At 30/50 WN, 0.5 deals 15.

  Allies take the damage each time the condition counts down on their turn, which for *Conflagrant*, *Empoisoned* and *Eroding* is at its start. An ally it leaves unalive then doesn't get to move, and if it was the last one standing the battle is lost. Enemies take the damage at the start of their turn.

  **VHM debuff.** `extra_vhm_factor` (in `stat_multipliers`) lowers VHM once, as `VHM × (1 − factor)`, and restores it as `VHM ÷ (1 − factor)` when the condition ends or the battle does.

  How long a condition lasts is set by its `duration_type`: a number of turns, a round, until damaged, until unalive, until the exertion's target is unalive, linked to another condition, or the whole encounter. A turn-based condition counts down at the start or end of the affected's own turn (`tick_timing`). See `scripts/stats/status_effect.gd`.
- **Ending a battle**

  | Outcome | What happens to the party |
  | --- | --- |
  | Win | Unalive allies come back with 1 WN. The enemies' droppings are collected (see below). |
  | Loss (everyone unalive) | Everyone comes back with 1 WN and full MT. |
  | Disengage (everyone left standing is disengaged) | Disengaged allies keep their WN. Unalive allies come back with 1 WN. |

  **Droppings.** A defeated enemy just fades out, with no message. Once every enemy is down, all their `droppings` are added up and shown in the **reward box**, one row per dropping type, with how many this encounter dropped, credited to a random member of the party: "Klêtzt seized 3 DEBRIS." A dropping key is either:
  - a name: `"DEBRIS"` adds to the DEBRIS article's quantity (`State.debris_article`, `scripts/res/articles/debris.tres`), and any other name is counted in `State.droppings`, or
  - an article resource, which adds to that article's `quantity` (the count the article panels show). Its row uses the article's name.

  The reward box sits where the text box does. Its height fits the rows: each row is a copy of its `IndividualMessages` panel, stacked below the last, with the same gap above the first row and below the last. It only closes with `Z` or `Enter`. Losing or disengaging gives no droppings.

## Pause menu (`scenes/test/pause_menu/`)

- **Kovres.** The overview's `Currency` label shows how many Kovres (money) the party has (`State.kovres`), shortened from a thousand up: "950 Kovres", "1.12M Kovres". It is read again each time the menu opens. Nothing gives or takes Kovres yet, so it starts at 0.
- **Debris.** DEBRIS is an article (`scripts/res/articles/debris.tres`, category `Debris`), so the article panel lists it (as "Debris") with the others while the party has any. It can't be used from there and isn't listed in battle: it is only spent at the recycling machine.
- **Articles.** The article panel lists the party's shared inventory (the same one the battle uses), edibles, tools and DEBRIS together, alphabetically, with their quantities. Articles with none left aren't listed. Using one lowers its quantity, which the battle's article panel shares. The `ArticleDescription` panel shows the highlighted article the same way the battle's description panel does: its `effect` in `Description` (`Articles.show_description`, used by both).
- **Exertions and Equippables.** Both work in two steps: first pick a category (an exertion type, or the Arm/Excessory slot), then a row from its list (exertions, or the equippables). The first category is highlighted as soon as the menu opens, and going back returns to the categories.
  - Exertions: the hovered type has a see-through white background, and pressing Z/Enter turns its text yellow. The hovered exertion gets the same white background.
  - Equippables: the hovered slot (Arm, Excessory) has a see-through white background, like the exertion types, and pressing Z/Enter turns its text yellow; it stays yellow while you browse its equippables. The hovered equippable has yellow text.

## Dev tools (`scripts/devtool.gd`)

`Devtool` is an autoload with testing shortcuts. **Dev mode** is on when running from the editor and off in exported builds; `` ` `` switches it. While it's on:
- A "DEV MODE" label sits in the top-left corner, with the list of dev keys below it (from `KEY_LIST` in `devtool.gd`). It's already up when the game starts in the editor.
- Each action shows a short message.
- Keys do nothing while the pause menu is open or a transition is playing.

| Key | Action | Where |
| --- | --- | --- |
| `5` | Reset the game to its initial state (picked-up articles come back and collected droppings are cleared) | Overworld & combat |
| `6` | Respawn all overworld enemies | Overworld |
| `7` | Teleport to home_1 (the house's first floor) | Overworld |
| `8` | Teleport to the receptium (outside) | Overworld |
| `9` | Party: Æ | Overworld |
| `0` | Party: Æ + Elizyka | Overworld |
| `-` | Party: Æ + Elizyka + Klêtzt | Overworld |
| `=` | Party: Æ + Elizyka + Klêtzt + Wilseffn | Overworld |
| `Backspace` | Test encounter where Æ is standing | Overworld |
| `T` | Fully restore the current party member's WN | Combat |
| `Y` | Fully restore the current party member's MT | Combat |
| `U` | Fully restore every party member's WN | Overworld & combat |
| `I` | Fully restore every party member's MT | Overworld & combat |
| `O` | Set the current party member's WN to 1 | Combat |
| `P` | Restart the current encounter | Combat |
| `[` | Instant victory (every enemy unalive) | Combat |
| `]` | Instant death (every party member unalive) | Combat |
| `\` | Instant disengagement (every party member disengages) | Combat |
| `` ` `` | Dev mode on/off. Turning it off brings all 4 party members back. | Anywhere |
| `R` | Show/hide the dev key list | Anywhere |

- **Test encounter (`Backspace`).** It fights the enemies listed in `scripts/res/test_encounter.tres` (a `TestEncounter` resource, up to 6); edit its `enemies` in the inspector to change them. It is reloaded each time, so changes apply without restarting. After a win or disengage, Æ returns to the exact tile it started from. It never removes a real overworld enemy.

  It currently holds two of each of the three placeholder enemies (`scripts/res/enemies/placeholders/`), copies of the Dummy that each use one placeholder exertion (`scripts/res/exertions/enemies/placeholder/`), for testing how *Debile* and *Conflagrant* interact:

  | Enemy | Exertion | Effect |
  | --- | --- | --- |
  | Placeholder Enemy 1 | PLACEHOLDER 1 | A Kinetic hit, with no condition |
  | Placeholder Enemy 2 | PLACEHOLDER 2 | *Debile*, with no damage |
  | Placeholder Enemy 3 | PLACEHOLDER 3 | A Kinetic hit and *Conflagrant* for 2 turns |

- **Restoring WN.** Restoring an unalive ally's WN in combat brings it back into the fight.

## Project layout

| Path | Contents |
| --- | --- |
| `scenes/characters/` | Æ, NPC and enemy scenes and scripts |
| `scenes/test/act1/` | Overworld test scenes (house first and second floor, outside) |
| `scenes/test/limbo/` | Limbo and its rooms (recycling room, Revissia's office, transmission room) |
| `scenes/test/battle/` | Battle scene and logic |
| `scenes/test/pause_menu/` | Pause menu |
| `scenes/test/transition/` | Blink transition, the shared door script (`transition_node.gd`) and spawn points (`spawn_point.gd`) |
| `scenes/items/articles/` | Article pickups placed on the map (`hellshroom.tscn`) |
| `scripts/tile_manager.gd` | `TileManager` autoload: tile ownership, stepping, encounters, interaction |
| `scripts/devtool.gd` | `Devtool` autoload: dev shortcuts |
| `scripts/stats/` | `State` (global game state) and the resource scripts: allies, enemies, exertions, articles and conditions (`StatusEffect`), plus helpers for sorting exertions and articles |
| `scripts/res/allies/` | Ally resources: `id`, `index`, stats, `exertions_list`, `articles_list` |
| `scripts/res/enemies/` | Enemy resources (`id`, stats, exertions, droppings) |
| `scripts/res/exertions/` | Exertion resources (`allies/`, `enemies/`) |
| `scripts/res/articles/consumables/` | Article resources (`edibles/`, `tools/`), each with a `quantity` |
| `scripts/res/conditions/` | Condition resources |
| `scripts/res/party_inventory.tres` | The party's shared inventory (article `.tres` → starting quantity) |
| `scripts/node_state_machine/` | Generic node-based state machine (idle / walk states) |
| `tilesets/` | Tile sets for the overworld maps (house floors, outside, limbo rooms) |
| `assets/background/` | Map and battle backgrounds: `house/` (the floors), `outdoors/`, `limbo/`, `battle/` |
| `uxui/font/` | Fonts |
| `uxui/misc/` | SpriteFrames for animated condition icons (`empoisoned.tres`) |
| `assets/misc/conditions/` | Condition icons, named `con_<name>_icon` (such as `con_bracing_icon.png`); `con_empoisoned_icon/` holds Empoisoned's animation frames |
| `assets/misc/articles/` | Article sprites (`hellshroom.png`) |
| `assets/characters/npc/allies/Condition Portraits/` | Portraits that conditions swap in (`portrait_replace`) |

## Adding content

### A new enemy
1. Create an enemy resource in `scripts/res/enemies/` (see `anfugel.tres` / `lignolus.tres`). Give it an `id` starting with `ene_` (such as `ene_anfugel`), WN, VHM, ERL, a texture, an `exertions_list` (name → exertion `.tres`) and an `exertions` roll list.
2. Optionally give it `droppings` (`{dropping: quantity}`, where a dropping is a name or an article `.tres`), collected when the battle is won.
3. Optionally turn on `can_reposition` so it moves between slots (see Enemy repositioning).
4. Place an enemy scene (such as `anfugel.tscn`) in an overworld scene. Set its `enemy_id`, and list the enemy resources it brings into battle (up to 6) in `encounter_enemies`.

### A new exertion
1. Create a resource in `scripts/res/exertions/allies/` with the `exertions_allies.gd` script. Its `category` is `Standard`, `Mechanic` or `Imagery`. The file is named after its id without `exe_`.
2. Add it to an ally's `exertions_list` as `"NAME": <the .tres>`.
3. Set its `usage_limit` (use a large number such as `9999999` for no real limit). Without one it is 0, and the exertion can never be used. Enemy exertions (`exertions_enemies.gd`, in `scripts/res/exertions/enemies/`) need one too.
4. Set what it does. Its effects are split by who gets them, the user or the target, and enemy exertions have the same fields (an enemy's target is the ally it attacks):
   - `user_metric_changes`: `MT`, `MT_percent`, `WN` and `WN_percent`. A positive number is a cost, and a negative one gives it back. Enemies have no MT, so only the WN ones count for them.
   - `target_metric_changes`: `EM` deals damage (see Damage). `WN`, `MT`, `WN_percent` and `MT_percent` change the target directly: here a positive number gives, and a negative one takes away.
   - `user_condition_add` / `target_condition_add` and `user_condition_remove` / `target_condition_remove`: the conditions it puts on and takes off. An enemy's conditions go on before its damage, and an ally's after. So an enemy exertion that puts on a condition with `remove_on_damage` (such as Debile) shouldn't deal damage too, or its own hit ends it.
5. An ally exertion also has `targets_self`, `targets_ally` and `targets_enemy` (with none set, it only affects its user), `targets_all_in_group` (it goes on all of those at once), `hits_user` (its damage also lands on the user) and `conditions_on_party` (its target conditions go to every ally still in the fight). Its `animation` (a SpriteFrames) is optional and plays before its effects; enemy exertions don't have one.
6. Each condition to put on is written `<condition .tres>: {"chance": 1.0, "duration": 2}`. Each is rolled on its own with `randf()`: it lands if the roll is below `chance` (1 always lands, 0.5 half the time, 0 never; left out, it always lands). `duration` is the number of the affected's turns the condition lasts, overriding the condition's own `duration_turns` (`null`, or left out, keeps the condition's own). It only changes `TURNS` conditions, so leave it `null` for an exertion that doesn't override, and for other kinds of condition (such as TARGETED or UNALIVE).

### A new article
1. Create a resource in `scripts/res/articles/consumables/edibles/` or `tools/` with the `articles.gd` script. Its `category` is `Edible` or `Tool` (`Debris` is only for the DEBRIS article). The file is named after its id without `art_`.
2. Add it to `articles` in `scripts/res/party_inventory.tres` as `<the .tres>: quantity`, how many the party starts with. That one list is the inventory for the whole party. The starting quantity is applied once per run, so it doesn't undo what the party has used or picked up.
3. Set what it does: `metric_changes` (`"WN"` / `"MT"` given to the target, plus `"WN_percent"` / `"MT_percent"` for a share of the target's max, such as `0.25`), `condition_add`, `condition_remove`, who it can go on (`targets_self`, `targets_ally`, `targets_enemy`, plus `targets_all_in_group` to go on all of them at once) and whether it's `reusable` in a battle. Write an `effect` (what it does) for the description panel. An `animation` (a SpriteFrames) is optional and plays before its effects.
4. To place it on the map, make a scene like `scenes/items/articles/hellshroom.tscn` (a sprite with an `Area2D`) whose script preloads the resource. It's picked up with `Z` while Æ is inside the `Area2D`.

### A new door
1. Add an `Area2D` with a collision shape and the `transition_node.gd` script, and connect its `body_entered` signal to `_on_body_entered`. Set `target_scene`, and set `target_spawn` to the name of a spawn point in that scene (leave it empty for the scene's usual position).
2. In the target scene, add a `Marker2D` with the `spawn_point.gd` script and that name (the house and limbo scenes keep theirs under `SpawnPoints`). Set `facing`, and keep Æ's collision box (60×60, centred on its tile) clear of every door's trigger when Æ stands on the marker's tile, so Æ doesn't go straight back through. A spawn point can sit right next to a door if the trigger stays inside its own tile, as limbo's 100×100 ones do. Æ lands on the tile the marker is on.

### IDs
Each resource has a string `id`, named by its kind:

| Kind | `id` | Example |
| --- | --- | --- |
| Ally | `player_` + name | `player_ae`, `player_elizyka`, `player_kletzt`, `player_wilseffn` |
| Enemy | `ene_` + name | `ene_anfugel` |
| Condition | `con_` + name | `con_bracing` |
| Exertion | `exe_` + name | `exe_inquire` (file `inquire.tres`) |
| Article | `art_` + name | `art_hellshroom` (file `hellshroom.tres`) |

Allies also have a numeric `index` (their place in the party), which is what the battle and pause menu use.

### A new condition
Create a resource in `scripts/res/conditions/` with the `status_effect.gd` script. Give it an `id` starting with `con_` (such as `con_bracing`). Set its `duration_type`, plus `duration_turns` and `tick_timing` if it lasts a number of turns. Set `icon_pos` to `side`, `center` or `top`. Stat changes go in `flat_modifiers` (for example `"AGR": 3`) or `stat_multipliers` (for example the damage-over-time and VHM factors above), and flags and settings in `custom_properties` (such as `extra_turns`, see Extra turns).

A condition can also act on others on the same fighter. Each of these is a list of condition files:

| Field | Effect |
| --- | --- |
| `removes_on_apply` | Taken off when this one is put on (Bracing removes Debile). |
| `applies_on_apply` | Put on along with this one, each lasting on its own. |
| `applies_on_expire` | Put on when this one ends. |
| `afflicts` | Put on along with this one and ending with it. Give them the `duration_type` `LINKED`. |
| `prevents_conditions` | Can't be put on for as long as this one lasts (Exempted prevents Conflagrant, Debile, Empoisoned and Eroding). A blocked condition shows no message. One that is already on stays, and Unalive can't be prevented. |

For its look, give it an `icon`, or tick `is_icon_animated` and set `animated_icon` (a SpriteFrames; the first animation with frames plays). To swap the ally's portrait instead, tick `is_portrait` and fill `portrait_replace` with `{ally index: portrait}` for each ally.

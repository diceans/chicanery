# Chicanery

*dont be a fool, be a tool*

A 2D top-down RPG prototype built with **Godot 4.7** (Forward Plus renderer). The player character **Æ** walks a tile grid, bumps into enemies to start turn-based battles, and fights alongside a party of up to four allies.

> Status: early prototype. Scenes under `scenes/test/` are test content, and articles can be picked in battle but don't do anything yet.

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
| Switch column (EXERT / ARTICLE panels) or target (ASSAULT) | `Left` / `Right` |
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
- **Scene transitions** (house floors ↔ outside) play a blink animation (`TransitionAnimation` autoload). Doors are triggered by actually touching them, not by tiles.
- **Arriving through a door.** Æ comes out next to the matching door in the next room, facing into it: below the stairs on the first floor (from the second floor), above them on the second floor, just inside the front door (from outside), and just below the house door outside. Arriving any other way (starting the game, being sent home after a loss, a devtool teleport, coming back from a battle) uses the scene's usual position.
- **After a battle.**
  - Win: the enemy stays gone. It's remembered by its home tile in the `State` autoload, and Æ takes the tile the enemy stood on.
  - Disengage: Æ steps one tile back from the enemy.
  - Loss: the party is sent home to the first floor.

## Battle (`scenes/test/battle/battle.gd`)

- **Party and enemies.** The party comes from `State.party` (Æ, Elizyka, Klêtzt, Wilseffn), in `index` order. An ally's `index` (0 Æ, 1 Elizyka, 2 Klêtzt, 3 Wilseffn) picks its HUD container and pause-menu panel, breaks turn-order ties and tells which ally an enemy hits. An encounter has up to 4 enemies, set by the overworld enemy's `encounter_enemies`. The enemies so far are Anfugel, Lignolus and the Flying Saucer.
- **Turn order.** Allies and enemies share one queue ordered by **ERL**, highest first. Only a tie for the highest ERL is broken at random. Once everyone still standing has acted, a new round starts.
- **Enemy targeting.** Enemies attack the standing ally with the highest **AGR**. Only a tie for the highest AGR is broken at random. A condition with an `"AGR"` flat modifier (such as *Targeted*, AGR 3) changes that ally's AGR while it is active. Abducted allies can't be targeted; if every ally left is abducted, the enemy has no one to attack and its turn passes.
- **Enemy repositioning.** Enemies with `can_reposition` (Anfugel, the Flying Saucer) move between slots, all sliding at the same time:
  - After each enemy's turn, they are spread at random over the empty slots and the slots they are in, so each may move to an empty slot, swap with another, or stay.
  - After an enemy dies, each moves to a random empty slot (one where no living enemy is).

  Only the slots the battle uses count (a 1–2 enemy battle uses the first 3).
- **Damage.** `DO = (VHM + EB) × EM × pi_ACM × DV`, where DV is a random 0.95–1.05.
- **Ally actions**
  - **ASSAULT**: pick an enemy and hit it with a basic attack.
  - **EXERT**: opens the exertion panel, with columns for **Standard**, **Mechanics** and **Imageries**.
    - Exertions cost **MT** (a negative price gives MT back) and can have cooldowns and usage limits.
    - Their descriptions show in the description panel.
    - The Mechanics and Imageries lists scroll.
    - **FOREDOOM** kills the whole party, whoever uses it (its `conditions_on_party` gives its UNALIVE to every ally still in the fight), so the battle is lost.
  - **ARTICLE**: opens the article panel, with columns for **Edible** and **Tools** (both scroll). Each article shows its quantity, and its description shows in the description panel. Using an article currently only shows its name and ends the turn.
  - **BRACE**: applies *Bracing*.
- **Enemy exertions** are rolled from the enemy's `exertions` list. A name listed more than once is more likely to be picked. Exertions on cooldown or past their usage limit are skipped.
- **Conditions.** Each ally has two condition slots, a main and a secondary. They are recorded in the ally's `current_condition` and show on the ally's panel as a label and icons. Where an icon goes is set by the condition's `icon_pos`: `side` (next to the portrait), `center` (over it) or `top` (above it). Enemies have one condition slot.

  | Condition | Effect |
  | --- | --- |
  | *Bracing* | The next Kinetic hit deals half damage. Ends on that hit or when the ally's next turn starts. |
  | *Countering* | Blocks the next Kinetic hit and strikes back. Ends like Bracing. |
  | *Constricted* | The ally loses its turns until everyone still in the battle has had a turn since it was applied. |
  | *Conflagrant* | Damage over time: 10% of max WN each turn. |
  | *Empoisoned* | Damage over time: a share of max WN each turn, at least 5 and at most 17. |
  | *Eroding* | Damage over time: 50% of current WN each turn. VHM is also lowered by 20% while it lasts. |
  | *Targeted* | Changes AGR to 3, so enemies go for this ally. |
  | *Abducted* | Put on by the Flying Saucer's ABDUCT. Every other condition is removed. Like Disengaged, the ally is out of the fight (it can't be targeted and its turns are skipped), but it counts down on those turns and lasts 2 of them. When it ends the ally is returned, and a 50/50 roll decides whether it comes back with a random condition from Abducted's `post_abduction_conditions`. |
  | *Unalive* / *Disengaged* | Out of the battle for good (0 WN, or left with FORSAKE). |

  **Damage over time.** A condition deals damage if its `stat_multipliers` has either of these:
  - `extra_max_wn_factor`: a share of max WN. If its `custom_properties` has `min_max_edf` `[min, max]`, the damage is kept within that range.
  - `extra_current_wn_factor`: a share of current WN. At 30/50 WN, 0.5 deals 15.

  Allies take the damage each time the condition counts down on their turn. Enemies take it at the start of their turn. Unlike other conditions, these aren't cleared by an exertion that has no conditions of its own.

  **VHM debuff.** `extra_vhm_factor` (in `stat_multipliers`) lowers VHM once, as `VHM × (1 − factor)`, and restores it as `VHM ÷ (1 − factor)` when the condition ends or the battle does.

  How long a condition lasts is set by its `duration_type`: a number of turns, a round, until damaged, until unalive, until the exertion's target is unalive, linked to another condition, or the whole encounter. A turn-based condition counts down at the start or end of the affected's own turn (`tick_timing`). See `scripts/stats/status_effect.gd`.
- **Ending a battle**

  | Outcome | What happens to the party |
  | --- | --- |
  | Win | Unalive allies come back with 1 WN. The enemies' droppings are collected (see below). |
  | Loss (everyone unalive) | Everyone comes back with 1 WN and full MT. |
  | Disengage (everyone left standing uses FORSAKE) | Disengaged allies keep their WN. Unalive allies come back with 1 WN. |

  **Droppings.** A defeated enemy just fades out, with no message. Once every enemy is down, all their `droppings` are added up and shown in the **reward box**, one row per dropping type: "Æ now owns 3 DEBRIS". A dropping key is either:
  - a name (such as `"DEBRIS"`), counted in `State.droppings`, or
  - an article resource, which adds to that article's `quantity` (the count the article panels show). Its row uses the article's name.

  The reward box sits where the text box does. Its height fits the rows: each row is a copy of its `IndividualMessages` panel, stacked below the last, with the same gap above the first row and below the last. It closes with `Enter` or after 2 seconds. Losing or disengaging gives no droppings.

## Pause menu (`scenes/test/pause_menu/`)

- **Articles.** The article panel lists every article the party carries (from each member's `articles_list`), edibles and tools together, alphabetically, with their quantities. Articles with none left aren't listed. Using one lowers its quantity, which the battle's article panel shares.

## Dev tools (`scripts/devtool.gd`)

`Devtool` is an autoload with testing shortcuts. **Dev mode** is on when running from the editor and off in exported builds; `` ` `` switches it. While it's on:
- A "DEV MODE" label sits in the top-left corner.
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

- **Test encounter (`Backspace`).** It fights the enemies in `TEST_ENCOUNTER_ENEMIES` at the top of `devtool.gd`. After a win or disengage, Æ returns to the exact tile it started from. It never removes a real overworld enemy.
- **Restoring WN.** Restoring an unalive ally's WN in combat brings it back into the fight.

## Project layout

| Path | Contents |
| --- | --- |
| `scenes/characters/` | Æ, NPC and enemy scenes and scripts |
| `scenes/test/act1/` | Overworld test scenes (house first and second floor, outside) |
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
| `scripts/node_state_machine/` | Generic node-based state machine (idle / walk states) |
| `uxui/font/` | Fonts |

## Adding content

### A new enemy
1. Create an enemy resource in `scripts/res/enemies/` (see `anfugel.tres` / `lignolus.tres`). Give it an `id` starting with `enemy_` (such as `enemy_anfugel`), WN, VHM, ERL, a texture, an `exertions_list` (name → exertion `.tres`) and an `exertions` roll list.
2. Optionally give it `droppings` (`{dropping: quantity}`, where a dropping is a name or an article `.tres`), collected when the battle is won.
3. Optionally turn on `can_reposition` so it moves between slots (see Enemy repositioning).
4. Place an enemy scene (such as `anfugel.tscn`) in an overworld scene. Set its `enemy_id`, and list the enemy resources it brings into battle (up to 4) in `encounter_enemies`.

### A new exertion
1. Create a resource in `scripts/res/exertions/allies/` with the `exertions_allies.gd` script. Its `category` is `Standard`, `Mechanic` or `Imagery`. The file is named after its id without `exe_`.
2. Add it to an ally's `exertions_list` as `"NAME": <the .tres>`.
3. Set its `usage_limit` (use a large number such as `9999999` for no real limit). Without one it is 0, and the exertion can never be used. Enemy exertions (`exertions_enemies.gd`, in `scripts/res/exertions/enemies/`) need one too.
4. Optional flags: `targets_enemy`, `hits_user`, `conditions_on_user`, and `conditions_on_party` (its conditions go to every ally still in the fight).

### A new article
1. Create a resource in `scripts/res/articles/consumables/edibles/` or `tools/` with the `articles.gd` script. Its `category` is `Edible` or `Tool`, and `quantity` is how many the party starts with. The file is named after its id without `art_`.
2. Add it to each ally's `articles_list` as `"Name": <the .tres>`.
3. To place it on the map, make a scene like `scenes/items/articles/hellshroom.tscn` (a sprite with an `Area2D`) whose script preloads the resource. It's picked up with `Z` while Æ is inside the `Area2D`.

### A new door
1. Add an `Area2D` with a collision shape and the `transition_node.gd` script, and connect its `body_entered` signal to `_on_body_entered`. Set `target_scene`, and set `target_spawn` to the name of a spawn point in that scene (leave it empty for the scene's usual position).
2. In the target scene, add a `Marker2D` with the `spawn_point.gd` script and that name (the house scenes keep theirs under `SpawnPoints`). Set `facing`, and place it at least a tile away from any door's trigger so Æ doesn't go straight back through. Æ lands on the tile the marker is on.

### IDs
Each resource has a string `id`, named by its kind:

| Kind | `id` | Example |
| --- | --- | --- |
| Ally | `player_` + name | `player_ae`, `player_elizyka`, `player_kletzt`, `player_wilseffn` |
| Enemy | `enemy_` + name | `enemy_anfugel` |
| Condition | `con_` + name | `con_bracing` |
| Exertion | `exe_` + name | `exe_inquire` (file `inquire.tres`) |
| Article | `art_` + name | `art_hellshroom` (file `hellshroom.tres`) |

Allies also have a numeric `index` (their place in the party), which is what the battle and pause menu use.

### A new condition
Create a resource in `scripts/res/conditions/` with the `status_effect.gd` script. Give it an `id` starting with `con_` (such as `con_bracing`). Set its `duration_type`, plus `duration_turns` and `tick_timing` if it lasts a number of turns. Set `icon_pos` to `side`, `center` or `top`. Stat changes go in `flat_modifiers` (for example `"AGR": 3`) or `stat_multipliers` (for example the damage-over-time and VHM factors above), and flags and settings in `custom_properties`.

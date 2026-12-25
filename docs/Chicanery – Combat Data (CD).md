**COMBAT FUNDAMENTALS**

**\========================================================================**

# MECHANISMS

## A. Turns

### **I. Definitions**

* **Turn:** A single step in a cycle assigned to one active fighter, involving turn-start checks and encounter events, the fighter's action (making a Combat Move or being skipped), and turn-end condition resolution.  
* **Cycle:** A complete round consisting of turns for all fighters. A cycle finishes once every fighter has taken their turn by either making a Combat Move or being skipped (voluntarily or via conditions).

  ### **II. Turn Breakdown**

**Phase 1:** Turn Start

* **Step 1 – Check Cycle Reset:** If every fighter already has a cycle turn count \> 0, reset all fighters' turn counts to 0 to begin a new Cycle.

* **Step 2 – Determining whose turn it is:**

  * **Filtering eligible fighters:** Exclude any fighter who has already taken a turn in the active cycle (fighter’s turn count \> 0).   
  * **Comparing ERL:** The fighter with the highest current ERL value in the remaining eligible pool is chosen to act. If two or more eligible fighters share the highest ERL value, turn priority is assigned randomly among them.

* **Step 3 – Tick Enemy Repositioning:** Decrement the reposition counter. If it reaches `0`, each living enemy either glides into another enemy slot or stays put, then a new random `1–4` turn interval is rolled.

* **Step 4 – Resolve Start-of-Turn Expirations & Returns:**

  * Remove start-of-turn buffs that were not triggered, such as Bracing and Countering (which expires at the start of the owner's next turn if no kinetic attack was deflected).  
  * Handle Abducted returns on the fighter's third turn (reducing SAN and rolling the 50% chance for a secondary condition).  
  * Trigger any delayed effects scheduled for this fighter's turn (such as IRRADIATE's 2-turn Debile delay or Marked's 1-cycle check).

* **Step 5 – First Encounter Outcome Check:** to see if any delayed damage landed.

* **Step 6 – Check Action Eligibility:** Determine whether the active fighter's turn is:

  * **Skipped:** Due to Unalive, Disengaged, Constricted, Sleepbound, or Posthaste.  
  * **Automatic:** Forced into an involuntary move by Benighted (50% random ASSAULT, 50% FORBEAR), Possessed (random ASSAULT), or Velice (ASSAULT locked target).  
  * **Normal:** Free to open the combat menu (or run enemy AI).

* **Step 7 – Apply Turn-owner’s Sensory & UI Effects:** This step happens only if the active party member either gets a Normal or Automatic turn.  
  * If the active party member has **Bisson**, black out the screen and hide enemy sprites, ally portraits, and fighter names in the Combat Move menus. Otherwise, show these elements as usual.  
  * If they have **Surd**, dampen game audio by 75% *of the current master volume*. Otherwise, return audio to the usual master volume.

**Phase 2:** Combat Move

Even though **Fleet** grants two moves, Steps 11–14 run only **once** per turn.

* **Step 8 – Determine Action Count:** Grant 1 action normally, or 2 consecutive actions if the fighter has **Fleet**.

* **Step 9 – Execute the Move(s):**

  * **If Skipped:** Apply **\-10 SAT** to the active fighter, play the skip feedback, and jump directly to Phase 3 (leaving Elizyka's 2-DRV discount untouched).  
  * **If Automatic or Normal:** Select and execute the Combat Move (ASSAULT, EXERT, ARTICLE, or BRACE) or enemy Exertion.   
    * After a party member’s move resolves, apply **\-20 SAT** for ASSAULT (normal or automatic) or **\-10 SAT** for EXERT, ARTICLE, or BRACE—skipping the decay for that move if the active member consumed an Edible. This is skipped if the party member is Unalive.  
  * **Resolve Actions by Priority:** Execute individual **Actions** inside the move in **Action Priority** order (P1, P2, etc.), resolving each **Hit** individually (damage output, damage input modifiers, Bracing, Countering, and Anaptic damage storage).  
  * **Apply Immediate Effects:** Trigger instant metric/condition changes right away (e.g., Bracing removing Debile, Unalive clearing all other conditions, or Sleepbound breaking upon taking damage). Bracing and Countering are also removed immediately upon absorbing/deflecting a connecting Kinetic hit here. Whenever a fighter becomes Unalive, immediately expire Velice on any fighter locked onto them and inflict Debile on that Velice user.

* **Step 10 – Check Mid-Turn Interrupts:**

  * **Encounter Outcomes:** Immediately end the fight if all enemies are Unalive (**Victory**), all party members are Unalive (**Death**), or all party members/enemies are Disengaged (**Disengagement**).  
  * **Phase Transitions:** If an enemy meets a phase threshold, update its exertion pool, dialogue, and parameters without resetting the active cycle or clearing conditions.  
  * *(If Fleet has a second action remaining and the fighter is still able to act, repeat Steps 9–10 once.)*

**Phase 3:** Turn End

If the active fighter is Unalive, skip Steps 11–12.

* **Step 11 – Process Per-Turn Condition Effects:**

  * Apply Damage Over Time, healing, and resource drains on the active fighter (Conflagrant, Empoisoned, Eroding, Decelsified, Reconstructing, Possessed MT drain, Velice MT drain, Posthaste STA drain, and Wilseffn's Fleet STA drain).  
  * Update threshold states: apply/remove **Insane** (\$\\le 30\\%\$ SAN).

* **Step 12 – Decrement Condition Durations & Trigger Expirations:**

  * Decrease the remaining duration of ordinary turn-based conditions on the active fighter by 1 and remove any that hit 0.  
  * Fire expiration payloads: **Anaptic** deals its stored 70% kinetic damage all at once; **Possessed** drains 50% max MT and deals 50% max WN if the fighter survived; **Posthaste** collapses into Sleepbound; **Fleet** ends if Wilseffn lacks enough STA.

* **Step 13 – Update Cooldowns & Global/Exclusive Metrics:**

  * Decrement active Exertion cooldowns for the active fighter.  
  * Reset Elizyka's **DRV** to 0 if she just completed a non-skipped, non-automatic turn with DRV \= 2.

* **Step 14 – Finalize Turn & Hand Off:**

  * Increment the active fighter's cycle turn count by 1 (still only \+1 under Fleet).  
  * Clear turn-owner sensory/UI overrides (Bisson, Surd).  
  * Run a final **Encounter Outcome Check** (in case DoTs, Anaptic detonation, or Insane ended the fight), then loop back to Phase 1\.

*AI’s note (dev, verify whether this is something big or nah): In Godot, treating those 14 steps as a single sequential async loop (awaiting animations like the enemy glide, attack effects, and DoT popups at each step) guarantees that edge cases—like dying to Anaptic right as Bisson clears, or Fleet running out of STA—always resolve in the exact same predictable order.*

### **III. Special rules & phase transitions**

* **Cycle duration:** If a fighter takes multiple turns before everyone else has acted, the cycle remains active until every fighter has taken at least 1 turn.  
* **Fleet condition:** Certain enemies can apply Fleet to act twice consecutively. Executing both actions still only increments their cycle turn count by 1\.  
* **Phase transitions:** Mid-fight phase changes do not cancel or reset the active cycle, and all active conditions carry over. Phases are strictly used to update exertion pools, dialogues, and enemy parameters.

## B. Combat Moves

During a party member's **Normal** turn (Step 6), the player selects one of four **Combat Moves** from the combat menu: **ASSAULT**, **EXERT**, **ARTICLE**, or **BRACE**. Fighters whose turns are **Skipped** or forced into an **Automatic** move do not open the Combat Move menu, and enemies act via Enemy Exertions rather than the player Combat Move menu.

##### 1\. ASSAULT

* **Function:** Standard single-target physical attack that deals Kinetic damage.  
* **Scaling & Modifiers:** Damage Output (DO) scales with the attacker's Vehemence (VHM), Equippable bonuses (EB), active Conditions, and the target's Damage Input Modifiers (DIM). Certain equipped **Arms** can also modify the user's ASSAULT.  
* **Hit & Defense Rules:** Defaults to a 100% base hit chance and resolves as a Kinetic Hit—meaning it can be dampened by Bracing, stored by Anaptic, deflected by Countering, and clears Debile on hit.  
* **Pressure (PRS) Backfire (Klêtzt):** Each point of Klêtzt's PRS (ranging from 0–4, set to 3 at the start of an encounter) adds a 10% chance that he accidentally hits himself alongside the target during an ASSAULT action, dealing 50% of his DO for that attack to himself.  
* **Automatic Triggers:** Benighted (50% chance against a random fighter other than self), Possessed (100% against a random targetable fighter), and Velice (100% against the locked-on target) force ASSAULT automatically during Step 9\.

##### 2\. EXERT

* **Function:** Opens the Exertion menu to execute an available Exertion.  
* **Exertion Categories:**  
  * **Standard Exertions:** Cost-free exertions available to all party members (FORBEAR, FOREDOOM, and FORSWEAR near the end of the Mindmister's fight).  
  * **Mechanics:** Physical exertions that cost Mentality (MT) for most party members, Stamina (STA) for Wilseffn, or 0 resource.  
  * **Imageries:** Abstract exertions that consume MT.  
* **Execution & Costs:** Deducts required resource costs (applying Elizyka's 80% Drive DRV discount when charged), checks Cooldown and Usage limits, and resolves the Exertion's Actions in Action Priority order (P1, P2, etc.).  
* **Restrictions:**  
  * Grounded disables all Imageries, and Disenchanted disables both Mechanics and Imageries.  
  * Insane disables FORBEAR and BRACE.  
  * Bisson or Insane on Elizyka disables INQUIRE and PERUSE.

##### 3\. ARTICLE

* **Function:** Opens the combat inventory menu to use a Consumable (**Edible** or **Tool**) on valid targets (such as Self, Ally, Enemy, or all fighters, depending on the item) to restore metrics or apply tactical effects.  
* **Consumable Subtypes:** Consuming an Edible skips the move’s SAT decay, whereas using a Tool (or feeding an ally an Edible) still applies the normal SAT drop.  
  * **Edibles:** Food and drinks usable in combat or the overworld; using an Edible in combat increases Satiety (SAT). Any Edible that would raise a fighter's SAT above its upper limit cannot be selected in the ARTICLE menu. These are only applied to the target whom the Edible is used on.  
  * **Tools:** Combat-only consumables that do not affect SAT.  
* **Favourite Articles & Reusability:**  
  * Using a Consumable favoured by the recipient party member replenishes their Sanity (SAN). Using a favourite Edible restores 25% more SAT than the default value for the user.  
  * Non-reusable items (Reusable?: No) are consumed upon use, while reusable items (Reusable?: Yes) remain in inventory (with Decelsifier holding up to 10 portions per encounter and allowing up to 6 portions per turn until refilled in the overworld).  
* **Targeting & Restrictions:** Any present fighter (AGR ≥ 2\) can be targeted by valid Articles regardless of active conditions, while absent fighters at AGR \= 1 (Unalive, Disengaged, Abducted) cannot be targeted. Queasy disables the ARTICLE command for the affected fighter.

##### 4\. BRACE

* **Function:** Defensive move that applies the Bracing condition to the user.  
* **Effects & Resource Gain:** Reduces incoming Kinetic damage by 50% (DIM \= 0.5) and immediately removes Debile upon application. For Wilseffn, bracing also replenishes STA.  
* **Duration & Expiration:** Consumed immediately in Step 9 upon absorbing a connecting Kinetic hit, or expires automatically at the start of the user's next turn (Step 4\) if untriggered.  
* **Restrictions:** Disabled while under Insane.

## C. Damage

Dealing damage follows these formulas:

1\. Damage Output

- For party members:

*DO \= (VHM \+ EB) \* EM \* (∏ Attacker Condition Modifiers) \* DV*

- For enemies:

*DO \= VHM \* EM \* (∏ Attacker Condition Modifiers) \* DV*

* DO: Damage output of the attacker.  
* VHM: The attacker’s current base Vehemence.  
* EB: Equippable bonus, equals to the total flat VHM bonus gained from equippables the attacker has, otherwise fixed at 0\.  
* EM: Exertion modifier, specified for certain exertions, otherwise fixed at 1\.  
* ∏ Attacker Condition Modifiers: The product of all damage output modifiers applied to the attacker by their conditions, fixed at 1 if there are none.  
* DV: Damage variance, chosen randomly between 0.95 and 1.05.

2\. Damage Input  
Final damage dealt to the target is rounded to the nearest integer from the raw damage input (DI) they receive:

*DI \= DO \* (∏ Target DIM)*

* DI: Raw damage input.  
* DO: Damage output from the attacker.  
* *∏* Target DIM: The product of all damage input modifiers applied to the target, fixed at 1 if there are none.

## D. Hit Resolution

By default, all ASSAULTs and Exertions have a 100% base hit chance. When a Hit is executed against a target, resolve it in order:

1. **Immunity Check:** If the target is immune to the move's Delivery Type (e.g., Visual vs. Bisson/Velice, Acoustic vs. Surd/Velice) or exempt by move rules, the Hit automatically fails.

2. **Hit Chance Roll:** Otherwise, calculate final Hit Chance (`HC`) as:

*HC \= Base \* MA \* (1 \- DC)*

* *HC*: Hit chance.  
  * *Base*: 100% by default.  
  * *MA*: The product of any hit-chance modifiers on the attacker (defaults to 1).  
  * *DC*: The target's dodge chance from active Conditions such as Posthaste (defaults to 0).

3. **Secondary Rolls:** Condition infliction chances (e.g., IMPLODE's 36% Constricted) are rolled separately only if the hit connects.

## E. Encounter Outcomes

### **1\. Victory**

* The encounter ends when all enemies are under Unalive.  
* The player receives drops from all enemies.  
* The player is returned to the overworld exactly where the encounter was initiated, and a new encounter can be initiated immediately.  
* Party members who died during the encounter are brought back to life at 1 WN, while other metrics that can be carried over to the overworld remain unchanged.

  ### **2\. Death**

* The encounter ends when all party members are under Unalive, either through being killed or through using FOREDOOM.  
* The player does not receive any drops from enemies, including those already killed, and is returned to Limbo.  
* All party members are brought back to life at 1 WN, while other metrics that can be carried over to the overworld remain unchanged.

  ### **3\. Disengagement**

* The encounter ends when all party members or all enemies are under Disengaged.  
* The player does not receive any drops from enemies, including those already killed  
* The player is returned to the overworld exactly where the encounter was initiated, and a new encounter cannot be initiated for 5 seconds when the player comes in contact with enemy sprites. Additionally, hostile enemies stop chasing them, neutral enemies remain relaxed, and evasive enemies continue to flee from them here.  
* Party members who died during the encounter are brought back to life at 1 WN, while other metrics that can be carried over to the overworld remain unchanged.

# OTHER

## I. Metrics

* ### **Wholeness (WN):** Measures how much health left a fighter has. 

  * **Available to:** Party members & Enemies  
  * **Range:** ≥ 0  
  * **Visibility:**  
    * Can be checked in the overworld, shown as current WN over max WN for each party member.  
    * Can be checked in combat.  
      * Shown as current WN over max WN for each party member. Displayed below the party member’s portrait.  
      * Shown as current WN over max WN for each enemy. Displayed on top of the enemy’s sprite.

* ### **Mentality (MT):** Measures how much resource the fighter has left to perform mechanics and imageries. 

  * **Available to:** Party members  
  * **Range:** ≥ 0  
  * **Visibility:**  
    * Can be checked in the overworld, shown as current MT over max MT for each party member.  
    * Can be checked in combat. Shown as current MT over max MT for each party member. Displayed below the party member’s WN count.

* ### **Vehemence (VHM):** Scales output damage for the fighter's ASSAULT, mechanics, and imageries. 

  * **Available to:** Party members & Enemies  
  * **Range:** ≥ 0  
  * **Visibility:**  
    * Can be checked in the overworld (party members only), shown as current VHM.  
    * Cannot be checked in combat.

* ### **Earlency (ERL):** Determines the fighter's turn order in the current cycle.  

  * **Available to:** Party members & Enemies  
  * **Range:** ≥ 0  
  * **Visibility:**  
    * Can be checked in the overworld (party members only), shown as current ERL.  
    * Cannot be checked in combat.

* ### **Satiety (SAT):** Shows how much capacity the fighter has left to consume edibles. 

  * **Available to:** Party members  
  * **Range:** From 0 to 100% of each party member’s maximum.  
  * **Visibility:**  
    * Can be checked in the overworld, shown as max SAT.  
    * Can be checked in combat. Shown as current SAT over max SAT for each party member. Displayed as number values in the ARTICLE menu.  
  * **Note:**   
    * SAT always starts at its lowest (0) in a fight and can only be changed in combat.  
    * SAT decreases on the active fighter's own turn, processed per move (twice under Fleet): **\-20 SAT** for Normal or Automatic ASSAULT, and **\-10 SAT** for EXERT, ARTICLE, BRACE, or a Skipped turn. This decay is skipped for any move in which the fighter consumes an Edible, in which case SAT is increased.  
    * If consuming a certain edible would make a fighter's SAT exceed its upper limit, they cannot select that edible in the ARTICLE menu.  
    * A 25% boost is applied to SAT gains from consuming favourite Edibles, meaning a party member consuming one of their favourite Edibles gains 1.25 times the amount of default SAT it gives.

* ### **Sanity (SAN):** Determines visuals and whether party members are Insane in combat and affects Party Sanity.

  * **Available to:** Party members  
  * **Range:** ≥ 0  
  * **Visibility:**  
    * Can be checked in the overworld, shown as current SAN over max SAN.  
    * Can be checked in combat. Shown as current SAN over max SAN for each party member. Displayed as number values in the ARTICLE menu.  
  * **Note:** A party member’s SAN is accounted for both in the overworld and in the combat, carrying over between the two. It can be raised for a fighter through using favourite consumables (restores 30% of max SAN each), certain exertions and conditions, etc. It is reduced when they take damage or receive certain conditions; when an ally dies; or simply as the encounter progresses.

* ### **Drive (DRV):** Determines whether Elizyka can use a priced exertion at a reduced cost. 

  * **Available to:** Elizyka  
  * **Range:** 0 \- 2  
  * **Visibility:**  
    * Cannot be checked in the overworld.  
    * Can be checked in combat. Shown as current DRV over max DRV (2). Displayed as a battery icon split into two sections that are filled in green at 1 and cyan at 2 from the leftmost one (0 is empty, 1 is filled by a half, and 2 is filled completely).  
  * **Note:** DRV increases by 1 every time Elizyka uses FORBEAR. When it reaches 2, all her exertions have their costs reduced by 80% for the next turn (excluding skipped or automatic turns), after which DRV is reset to 0\. Starts at 0 in every encounter.

* ### **Pressure (PRS):** Determines how likely Klêtzt hits himself when using ASSAULT. 

  * **Available to:** Klêtzt  
  * **Range:** 0 \- 4  
  * **Visibility:**  
    * Cannot be checked in the overworld.  
    * Can be checked in combat. Shown as current PRS over max PRS. Displayed as what resembles a pressure gauge ranging from 0 to 4\.  
  * **Note:** PRS is always set to 3 at the start of each encounter. 

* ### **Stamina (STA):** Determines whether Wilseffn can use Mechanics. Stamina is consumed by certain Mechanics along with the Condition Posthaste and can be replenished through FORBEAR, ARTICLE, and BRACE.

  * **Available to:** Wilseffn  
  * **Range:** 0 \- 100  
  * **Visibility:**  
    * Can be checked in the overworld, shown as current STA.  
    * Can be checked in combat. Shown as current STA over max STA. Displayed as a simple horizontal bar.

* ### **Aggro (AGR):** Determines a party member's targeting priority for enemies.

  * **Available to:** Party members  
  * **Range:** 1 \- 3  
    * **AGR \= 1 (Untargetable):** The party member is absent from the fight (via Unalive, Disengaged, or Abducted) and cannot be targeted by enemies. If all party members are at 1 AGR due to Unalive or Disengaged, the encounter ends immediately in Death or Disengagement; if any remain absent only via Abducted (or a mix of absent states), enemies have no valid targets and skip their action.   
    * **AGR \= 2 (Normal):** The default AGR value for all present party members at the start of a battle. If no party member is at 3 AGR, enemies choose randomly with equal probability among all party members at 2 AGR.  
    * **AGR \= 3 (Prioritized):** The party member is guaranteed to be targeted by all enemies (via Targeted). All members at 2 AGR are excluded from target selection. If multiple party members are at 3 AGR at the same time, enemies choose randomly with equal probability among those at 3 AGR.  
  * **Visibility:**  
    * Cannot be checked in the overworld.  
    * Cannot be checked in combat.

* ### **Hap (HAP):** Determines trivial hit chance.

  * **Available to:** Party members  
  * **Range:** 0 \- 100  
  * **Visibility:**  
    * Cannot be checked in the overworld.  
    * Cannot be checked in combat.  
  * **Note:** HAP is only used in the Mindmister’s fight. This is coded inside the Mindmister’s encounter script.

* ### **Party Sanity (PSA):** A hidden metric used purely to determine the availability of encounters with Phantasms, Nightshift​ers, and other enemies in the overworld.

  * **Available to:** Party members  
  * **Formula:**  
    $PSA=\frac{1}{n}\sum\limits_{i=1}^{n}\frac{{SAN}_{i}}{{SAN}_{max,\ i}}\times 100$  
    Where:  
    * $n$ \= number of party members.  
    * $SA{N}_{i}$ \= current Sanity of a party member.  
    * $SA{N}_{max,\ i}$ \= that party member's maximum Sanity.  
  * **Range:** 0 \- 100  
  * **Visibility:**  
    * Cannot be checked in the overworld.  
    * Cannot be checked in combat.

* ### **Illumination (ILL):** Tracks player progress within the game's story. 

  * **Range:** Unconfirmed   
  * **Visibility:**  
    * Cannot be checked in the overworld.  
    * Cannot be checked in combat.

## III. Exertions

Refer to the tab “[EXERTIONS]()” for detail.

## IV. Enemies

Refer to the tab “[ENEMIES]()” for detail.

## V. Encounters

Refer to the tab “[ENCOUNTERS]()” for detail.

**EXERTIONS**

**\========================================================================**

# **NOTES**

1\. Example player Exertion entry:

**\[Player Exertion Name\]**

* **In-game Description:**  
  * *Flavour Text*  
  * Description  
* **ID:** Starts with “exe\_”.  
* **Category:** Standard Exertion / Mechanic / Imagery / Enemy Exertion?  
* **Delivery Type:** Kinetic / Visual / Acoustic / Unavoidable / Inoffensive?  
* **User:** Who can use the Exertion?  
* **Target:** Who can the user target with the Exertion?  
* **Ineffective On:** Who can the Exertion not affect?  
* **Metric Changes:** What changes in Metrics does the Exertion make to the user or the target? Priority tags can be assigned here, shared with *Condition Changes*.  
* **Condition Changes:** What Conditions does the Exertion afflict or remove? Priority tags can be assigned here, shared with *Metric Changes*.  
* **Cooldown:** How long does it take for the Exertion to become available again after being used?  
* **Usage:** How many times can the Exertion be used in an encounter?  
* **Animation:** What animation does the Exertion use if it has one?  
* **Note:** Other notes that do not fit above.

2\. Example enemy Exertion entry:

**\[Enemy Exertion Name\]**

* **ID:** Starts with “exe\_”.  
* **Category:** Standard Exertion / Mechanic / Imagery / Enemy Exertion?  
* **Delivery Type:** Kinetic / Visual / Acoustic / Unavoidable / Inoffensive?  
* **User:** Who can use the Exertion?  
* **Target:** Who can the user target with the Exertion?  
* **Execution:** When does the enemy use the Exertion?  
* **Metric Changes:** What changes in Metrics does the Exertion make to the user or the target? Priority tags can be assigned here, shared with *Condition Changes* and *Ruleset Changes*.  
* **Condition Changes:** What Conditions does the Exertion afflict or remove? Priority tags can be assigned here, shared with *Metric Changes* and *Ruleset Changes*.  
* **Ruleset Changes:** What encounter rulesets does the Exertion apply to the encounter? Priority tags can be assigned here, shared with *Metric Changes* and *Condition Changes*.  
* **Cooldown:** How long does it take for the Exertion to become available again after being used?  
* **Usage:** How many times can the Exertion be used in an encounter?  
* **Animation:** What animation does the Exertion use if it has one?  
* **Note:** Other notes that do not fit above.

3\. Entry names’ text formatting and highlight colors:

* Turquoise: only proposed; might be removed. Marked with “/t” alternatively.  
* Yellow: confirmed; needs to be aligned with the example entry’s format. Marked with “/y” alternatively.  
* Green: confirmed and formatted; not fully polished yet. Marked with “/g” alternatively.  
* Pink: all done. Marked with “/p” alternatively.   
* Those without any formatting, highlighting, and marking have not been checked yet and are not confirmed and polished.

4\. Entry content’s text formatting and highlight colors:

* Gray: need confirmation.

5\. SAN and SAT values will be ignored and not specified as of now.

6\. In combat, certain enemies also use filler Exertions that have no real purpose, including: REGRET.

**——————————————————————————————————————————**

# **A – M**

**ABDUCT**

* Afflicts the target with Abducted and the user with Constricted for 2 turns.  
* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Flying Saucer  
* **Target:** Ally / Enemy (≠ Flying Saucer)  
* **Conditions**  
  * **User:** \+ Constricted x2  
* **Conditions:**  
  * **Target:** \+ Abducted  
* **Cooldown:** 5

**ACUPUNCTURE** /g

* **In-game Description:**  
  * *Anesthetise someone for a while.*  
  * Inflicts Anaptic on the target.   
* **ID:** exe\_acupuncture  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Wilseffn  
* **Target:** Party member  
* **Metric Changes:**   
  * **User:** \-40 MT  
* **Condition Changes:**  
  * **Target:** \+ Anaptic  
* **Cooldown:** None  
* **Usage:** 1  
* **Animation:**  
* **Note:**

**ADUMBRATE** /g

* **In-game Description:**  
  * *Cause someone to hallucinate for a while.*   
  * Inflicts the target with Benighted for 2 turns.   
* **From:** Player  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Klêtzt  
* **Target:** Ally / Enemy  
* **Metric Changes:**  
  * **User:** \-35 MT  
* **Conditions:**  
  * **Target:** \+ Benighted x2 (ends at the end of target’s second next turn)  
* **Cooldown:** 3 turns  
* **Usage:** Unlimited  
* **Animation:**  
* **Note:** 

**AFFRIGHT** /g

* **In-game Description:**  
  * *Come up to someone and make intense eye contact with them.*  
  * Inflicts Mortified on the target for 1 turn.   
* **ID:** exe\_affright  
* **Category:** Mechanic  
* **Delivery Type:** Visual  
* **User:** Wilseffn  
* **Target:** Party member / Enemy  
* **Metric Changes:**   
  * **User:** \+ SAN, \-5 STA  
* **Condition Changes:**  
  * **Target:** \+ Mortified  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** Wilseffn looking at the screen close-up, clear for the first 0.5 seconds and fades away over the next 1.5 seconds.  
* **Note:**

**AFFRONT** /g

* **In-game Description:**  
  * *Roast someone and treat them like dregs.*   
  * Inflicts the target either with Mortified or Wroth. Friendlies are unaffected.  
* **ID:** exe\_affront  
* **Category:** Mechanic  
* **Delivery Type:** Acoustic  
* **User:** Klêtzt  
* **Target:** Party member / Enemy  
* **Metric Changes:**  
  * **User:** \-5 MT  
* **Condition Changes:**  
  * **Target:**   
    * **Party Member:** None  
    * **Enemy:** 50% \+ Mortified x1, 50% \+ Wroth x1  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:**   
* **Note:** If AFFRONT is used on an ally, Klêtzt will almost insult them before realising they are friendly and stop himself.

**ASH** /g

* **In-game Description:**  
  * *Send someone to Hell for a fraction of a second.*  
  * Deals damage equal to x1.25 the user’s VHM and inflicts Conflagrant on the target.  
* **ID:** exe\_ash  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Elizyka  
* **Target:** Self / Party member / Enemy  
* **Metric Changes:**  
  * **User:** \-30 MT  
  * **Target:** \- WN (EM \= 1.25)  
* **Condition Changes:**  
  * **Target:** \+ Conflagrant  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** A hand takes out a lighter and ignites it, after which the target starts burning with Conflagrant’s icon.  
* **Note:**

**ASPHYXIATE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Klorof  
* **Target:** All Enemies  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN, \- ERL  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** N/A  
* **Limit:** N/A

**BIFURCATE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Hydra  
* **Target:** Fight  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 1  
* **Limit:** N/A

**BLOOM**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Tessellanth  
* **Target:** Self \+ All Enemies  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- MT  
* **Conditions \- On User:** \+ Constricted \>\|  
* **Conditions \- On Target:** Bisson \>\|, Queasy \>\|  
* **Cooldown:** N/A  
* **Limit:** 1

**BOMBARD**

* **ID:** exe\_bombard  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Sierclov  
* **Target:** All party members  
* **Metric Changes:**   
  * **Party members:** \- 50% WN  
* **Condition Changes:**  
  * **Party members:** \+ Constricted x1  
* **Ruleset Changes:** \+ rule\_bombardment  
* **Cooldown:** None  
* **Limit:** 1  
* **Animation:** A whistling sound, a bomb falling, then a loud explosion.  
* **Note:**

**BURROW**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Cucrumbler  
* **Target:** Self  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** \+ Bracing, Constricted \>\#  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 1  
* **Limit:** N/A

**CAREER**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Uncivilised Porse  
* **Target:** Self  
* **Metric Changes:** None  
* **Conditions \- On User:** \+ Fleet  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 1  
* **Limit:** N/A

**CHAMP**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Limurvyx, Uncivilised Porse  
* **Target:** Ally (5%) / Enemy (95%)  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** N/A  
* **Limit:** N/A

**CHAFF** /g

* **In-game Description:**  
  * *Grab those gold horns.*   
  * Every present fighter becomes Mortified. All party members gain a SAN boost.  
* **ID:** exe\_chaff  
* **Category:** Mechanic  
* **Delivery Type:** Unavoidable  
* **User:** Elizyka  
* **Target:** All fighters  
* **Metric Changes:**  
  * **Party Members:** \+ SAN  
* **Condition Changes:**  
  * **Party Members:** \+ Mortified x1  
  * **Enemies:** \+ Mortified x1  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** Two hands grab a pair of gold horns.  
* **Note:** CHAFF is primarily meant to be a gimmick Exertion exclusive to Elizyka.

**CHASTISE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Acoustic  
* **User:** Blackhorned Knight  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Mortified  
* **Cooldown:** 1  
* **Limit:** N/A

**CHICANE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Mindmister  
* **Target:** All Enemies \+ All Allies  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \[1 WN, \-85% MT\]  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 4  
* **Limit:** N/A

**CHOP**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Klêtzt  
* **Target:** Enemy  
* **Metrics \- On User:** 50% \- WN  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** N/A  
* **Limit:** N/A  
* **Other Requirements:** N/A

**COLONISE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Crylik, Merlotte  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Constricted x1  
* **Cooldown:** 2

**CONCEIVE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Mindmister  
* **Target:** Fight  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** Until \<4 enemies

**DEFENESTRATE (Enemy)**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Klêtzt (Enemy)  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN  
* **Conditions:**  
  * **On User:** \+ Constricted  
  * **On Target:** \+ Constricted  
* **Cooldown:** 3

**DEFENESTRATE (Player)** /g

* **In-game Description:**  
  * *Summon a fully functional window, then launch someone through it.*  
  * Deals damage equal to the user’s Vehemence to the target, inflicting Constricted on the target for 1 turn. Only works on those who know of windows.   
* **ID:** exe\_defenestrate  
* **Category:** Imagery  
* **Delivery Type:** Kinetic  
* **User:** Klêtzt  
* **Target:** Self / Party member / Enemy (except for Cave Limurvyx, Hydra, Mandrake, Scialot, and Sea Cucrumbler)  
* **Metric Changes:**  
  * **User:** \-40 MT  
* **Metric Changes:**  
  * **Target:** \- WN (EM \= 0.8)  
* **Condition Changes:**  
  * **Target:** \+ Constricted x1  
* **Cooldown:** 3 turns  
* **Usage:** N/A  
* **Animation:**  
* **Note:**

**DESUBLIMATE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Klorof  
* **Target:** All Enemies  
* **Metric Changes:** None  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Conflagrant, Constricted  
* **Ruleset Change:** \+ rule\_desublimation  
* **Cooldown:** N/A  
* **Limit:** 1

**DEVOLVE** /g

* **In-game Description:**  
  * *Share your boons and banes with your adversaries.*  
  * Inflicts both the user’s positive and negative conditions on all enemies. Certain conditions are not affected.  
* **ID:** exe\_devolve  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Party member  
* **Target:** Party member / Enemy  
* **Metric Changes:** \-60 MT  
* **Condition Changes:**  
  * **Target:** \+ Conditions affecting the user (except for Hard, Control, Emotional, Stance Conditions, and Abducted)  
* **Cooldown:** N/A  
* **Usage:** Unlimited  
* **Animation:**   
* **Note:** DEVOLVE does not remove any Condition from the user, only affecting the target.

**DISENTHRALL** /g

* **In-game Description:**  
  * *Strip someone of both boons and banes.*  
  * Remove positive and negative conditions from the target. Certain conditions are not affected.  
* **ID:** exe\_disenthrall  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Party member  
* **Target:** Self / Party member / Enemy  
* **Metric Changes:**   
  * **User:** \-40 MT  
* **Condition Changes:**  
  * **Target:** \- All conditions (except for Hard, Control, Emotional, Stance Conditions, and Abducted)  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:**  
* **Note:**

**DOFF** /g

* **In-game Description:**  
  * *Strip off dead weight to gain a speed advantage.*   
  * Inflicts Fleet, allowing the user to make two moves per turn for the rest of the encounter. Temporarily decreases maximum Wholeness.  
* **Category:** Mechanic  
* **Delivery Type:** Inoffensive  
* **User:** Wilseffn  
* **Target:** Self  
* **Metric Changes:** *(see Fleet)*  
* **Condition Changes:**  
  * **User:** \+ Fleet  
* **Cooldown:** None  
* **Usage:** 1  
* **Animation:**  
* **Note:**

**ENKINDLE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Flying Saucer  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Conflagrant  
* **Cooldown:** 2

**EXEMPT** /g

* **In-game Description:**  
  * *Shield yourself from both boons and banes.*  
  * Inflicts the target with Exempted for 3 turns, blocking positive and negative conditions from being inflicted on them. Certain conditions are not affected.  
* **ID:** exe\_exempt  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Party member  
* **Target:** Self / Party member / Enemy  
* **Metric Changes:** \-50 MT  
* **Condition Changes:**  
  * **Target:** \+ Exempted x3 (expires at the end of the target’s third next turn)  
* **Cooldown:**  
* **Usage:** Unlimited  
* **Note:**

**FINGER SALUTE** /g

* **In-game Description:**  
  * *Flash an exquisite gesture of friendship to someone.*  
  * Flip another fighter off—they might be irritated.  
* **ID:** exe\_finger\_salute  
* **Category:** Mechanic  
* **Delivery Type:** Visual  
* **User:** Elizyka  
* **Target:** Party member / Enemy  
* **Metric Changes:** \+ SAN  
* **Condition Changes:**  
  * **Target (Enemy only):** 10% \+ Wroth x2 (ends at the end of target’s second next turn)  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** A hand raises the middle finger at the target.  
* **Note:**

**FEINT**

* **ID:** exe\_feint  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Endir, Merlotte, Termaite  
* **Target:** Enemy  
* **Metric Changes:**  
  * **Target:** \- WN (P2)  
* **Condition Changes:**  
  * **Target:** \- Bracing (P1)

**FLAIL** /g

* **In-game Description:**  
  * *Sometimes, it’s volume over weight.*  
  * Inflicts Countering on the user for 1 turn and increases Pressure by 2\.  
* **ID:** exe\_flail  
* **Category:** Mechanic  
* **Delivery Type:** Inoffensive  
* **User:** Klêtzt  
* **Target:** Self  
* **Metric Changes:**  
  * **User:** \-10 MT, \+2 PRS  
* **Condition Changes:**  
  * **User:** \+ Countering x1s (ends at the start of user’s next turn)  
* **Cooldown:** 2 turns  
* **Usage:** Unlimited  
* **Animation:**  
* **Note:**

**FLUTTER**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Monarch Gutterfly  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** 73% \+ Bisson

**FOIN** /g

* **ID:** exe\_foin  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Endir  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \- WN (EM \= 0.85)  
* **Condition Changes:**  
  * **Target:** \+ Eroding x3  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:**   
* **Note:** 

**FORBEAR** /g

* **In-game Description:**  
  * *Stand by and commit to nothing.*   
  * **Description:**  
    * **For Æ:** Skip the current turn and gain 4 MT.  
    * **For Elizyka:** Skip the current turn and gain 4 MT and 1 Drive.  
    * **For Klêtzt:** Skip the current turn and gain 4 MT and lose 2 PRS.  
    * **For Wilseffn:** Skip the current turn and gain 4 MT and 25 Stamina.  
* **ID:** exe\_forbear  
* **Category:** Standard Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Party member  
* **Target:** Self \+ Encounter  
* **Metric Changes:**  
  * **User:**  
    * **Æ:** \+4 MT, \+ SAN  
    * **Elizyka:** \+4 MT, \+ SAN, \+1 DRV  
    * **Klêtzt:** \+4 MT, \+ SAN, \-2 PRS  
    * **Wilseffn:** \+4 MT, \+ SAN, \+25 STA  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** N/A  
* **Note:**

**FORCEFEED** /g

* **ID:** exe\_forcefeed  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Hoot Fairy  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \+100% SAT  
* **Condition Changes:** None  
* **Ineffective On:** Wilseffn  
* **Note:** The reason the Hoot Fairy cannot use FORCEFEED on Wilseffn is because she is masked, and only she knows how to eat through it.

**FOREDOOM** /g

* **In-game Description:**  
  * *My life is mine to take.*   
  * End your lives and return to Limbo.  
* **ID:** exe\_foredoom  
* **Category:** Standard Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Party member  
* **Target:** All party members  
* **Metrics Changes:**  
  * **User:** \-100% WN  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Usage:** 1  
* **Animation:** A hand salute is made, followed by the eyes closing and all audio temporarily disabled. When the eyes open, the player is in Limbo.  
* **Note:**

**FORSWEAR** /g

* *Deny an enemy's existence.*   
* **ID:** exe\_forswear  
* **Category:** Standard Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Party Members  
* **Target:** Enemy (≠ Mindmister)  
* **Metric Changes:**  
  * **Target:** \-100% WN  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:**   
* **Note:** 

**GAMBIT** /g

* **In-game Description:**  
  * *Look.*  
  * Inflicts Posthaste and Targeted on the user for 3 turns, greatly increasing the chance to dodge incoming attacks while drawing attention to the user and continuously draining Stamina. The user becomes Sleepbound at the end.  
* **ID:** exe\_gambit  
* **Category:** Imagery  
* **Delivery Type:** Inoffensive  
* **User:** Wilseffn  
* **Target:** Self  
* **Metric Changes:**  
  * **User:** (*see Posthaste)*  
* **Condition Changes:**  
  * **User:** \+ Posthaste x3, \+ Targeted x3  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:**  
* **Note:**

**GLORE** /g

* **ID:** exe\_glore  
* **Category:** Enemy Exertion  
* **Delivery Type:** Visual  
* **User:** Nightshifter, Scialot  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \-100% MT  
* **Condition Changes:**  
  * **Target:**   
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Note:** 

**GROUND**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Mindmister  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Grounded  
* **Cooldown:** 1  
* **Limit:** N/A  
* **Other Requirements:** N/A

**HEMATOPHAGISE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Gutterfly, Monarch Gutterfly  
* **Target:** Ally (10%) / Enemy (90%)  
* **Metrics \- On User:** \+ WN  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** 32% \+ Eroding  
* **Cooldown:** 1

**HEW** /g

* **ID:** exe\_hew  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Blackhorned Knight, Fort Guard, Mansion Guard, Merlotte, Sitrian Warrior, Stendartt, Termaite, Tollbooth Guard  
* **Target:** Party member  
* **Metric Changes**:  
  * **Target:** \- WN x2 (EM \= 0.5)  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Animation:**  
* **Note:** 

**IMPLODE** /g

* **In-game Description:**  
  * *Because outward is too conventional.*  
  * Deals base damage equal to the user’s Vehemence. There is a 36% chance for the target to become Constricted for 1 turn.  
* **ID:** exe\_implode  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Elizyka  
* **Target:** Enemy  
* **Metric Changes:**   
  * **User:** \-30 MT  
  * **Target:** \- WN (EM \= 0.5)  
* **Condition Changes:**  
  * **Target:** 36% \+ Constricted  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** Two hands squeeze a target’s sprite.  
* **Note:**

**INQUIRE** /g

* **In-game Description:**  
  * *Consult the wizard about any present fighter to gather information on them.*  
  * Gather available information on any fighter in the battle. Only available if Elizyka is present, conscious, and not Insane or Bisson.  
* **ID:** exe\_inquire  
* **Category:** Mechanic  
* **Delivery Type:** Visual (towards Elizyka)  
* **User:** Æ  
* **Target:** Self / Party member / Enemy  
* **Metric Changes:** None  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** A hand points at the target.  
* **Note:** Only available if Elizyka is present, conscious, and not Insane or Bisson.

**INSCRIBE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Mindmister  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A

**IRRADIATE** /g

* **In-game Description:**  
  * *Shower someone in a generous amount of ionising radiation.*  
  * Inflicts Debile on the user and the target after a delay of 2 turns, causing both the user and target to receive 1.5x the amount of incoming kinetic damage until damaged or Bracing.  
* **ID:** exe\_irradiate  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Elizyka  
* **Target:** Self \+ \[Party member / Enemy\]  
* **Metric Changes:**  
  * **User:** \-50 MT  
* **Conditions:**  
  * **User:** \+ Debile (delayed, applied 2 turns after use oTS)  
  * **Target:** \+ Debile (delayed, applied 2 turns after use oTS)  
* **Cooldown:** None  
* **Usage:** 1  
* **Animation:** Two hands make a triangle shape surrounding the target with the index and middle fingers for 2 seconds, during which the sound of a Geiger counter detecting ionizing radiation particles is played.  
* **Note:**

**JEST** /g

* **In-game Description:**  
  * *Utter a series of words to an ally to lift the mood.*  
  * There is a 50% chance that the user and the target both become Mortified. The user and the target also receive a Sanity increase.  
* **ID:** exe\_jest  
* **Category:** Mechanic  
* **Delivery Type:** Acoustic  
* **User:** Æ  
* **Target:** Self  
* **Metric Changes:**  
  * **User:** \-5 MT, \+ SAN  
  * **Other party members:** \+ SAN  
* **Conditions Changes:**  
  * **All party members:** 50% (shared with target) \+ Mortified  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** None  
* **Note:** JEST is primarily meant to be a gimmick Exertion exclusive to Æ.

**JETTISON**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Sierclov  
* **Target:** Self  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** \+ Fleet \>\|  
* **Conditions \- On Target:** N/A  
* **Cooldown:** N/A  
* **Limit:** 1  
* **Other Requirements:** N/A

**LAPSE** /t

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** ?  
* **Target:** N/A  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** N/A  
* **Limit:** N/A  
* **Other Requirements:** N/A

**MARK**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Merlotte  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Marked \>\*  
* **Cooldown:** \>t\*  
* **Limit:** N/A  
* **Other Requirements:** N/A

**MISTIFY** /g

* **In-game Description:**  
  * *Temporarily intercept someone’s vision.*  
  *  Inflicts Bisson on the target for 1 turn.  
* **ID:** exe\_mistify  
* **Category:** Imagery  
* **Delivery Type:** Unavoidable  
* **User:** Elizyka  
* **Target:** Self / Party member / Enemy  
* **Metric Changes**  
  * **User:** \-30 MT  
* **Condition Changes:**  
  * **Target:** \+ Bisson x1 (ends at the end of target’s next turn)  
* **Cooldown:** N/A  
* **Usage:** Unlimited  
* **Animation:**  
* **Note:**

**MOLT**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Cucrumbler  
* **Target:** Self  
* **Metric Changes:**  
  * **User:** \+25% WN  
* **Conditions \- On User:** \- Bisson, Conflagrant, Empoisoned, Eroding

**————————————————————**

# **N – Z**

**NICTITATE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Scialot  
* **Target:** N/A  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 2  
* **Limit:** N/A  
* **Other Requirements:** N/A

**PALP** /t

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** ?  
* **Target:** Self / Ally / Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** N/A  
* **Limit:** N/A  
* **Other Requirements:** N/A

**PERFORATE** /g

* **In-game Description:**  
  * *Pierce someone multiple times to increase their airflow.*  
  *   
* **ID:** exe\_perforate  
* **Category:** Mechanic  
* **Delivery Type:** Kinetic  
* **User:** Wilseffn  
* **Target:** Party member / Enemy  
* **Metric Changes:**  
  * **User:** \-20 MT, \-20 STA  
  * **Target:** \- WN (EM 0.15) x7  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Limit:** Unlimited  
* **Animation:**  
* **Note:**

**PERUSE** /g

* **In-game Description:**  
  * *Recall available information on any present fighter.*  
  * Gather available information on any fighter in the battle. Only available if Elizyka is not Insane or Bisson.  
* **ID:** exe\_peruse  
* **Category:** Mechanic  
* **Delivery Type:** Inoffensive  
* **User:** Elizyka  
* **Target:** Self / Party member / Enemy  
* **Metric Changes:** None  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** None  
* **Note:** 

**PINK** /g

* **ID:** exe\_pink  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Anfugel  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \- WN (EM \= 1\)  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** None  
* **Note:**

**POISE** /g

* **In-game Description:**  
  * *Wind down so you don’t blow your brains up.*  
  * Reduces Pressure by 4\.  
* **ID:** exe\_poise  
* **Category:** Mechanic  
* **Delivery Type:** Inoffensive  
* **User:** Klêtzt  
* **Target:** Self  
* **Metric Changes:**  
  * **User:** \+ SAN, \-4 PRS.  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:**  
* **Note:**

**POSSESS**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Phantasm  
* **Target:** Enemy  
* **Metrics \- On User:** \- MT  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** \+ Disengaged \>t\*  
* **Conditions \- On Target:** \+ Possessed \>t\*  
* **Cooldown:** N/A  
* **Limit:** 1

**PROJECT** /g

* **ID:** exe\_project  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Lignolus  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \- WN (EM \= 0.8)  
* **Condition Changes:**  
  * **Target:** \+ Mortified x1  
* **Cooldown:** 1 turn  
* **Usage:** Unlimited  
* **Note:**

**PULVERISE** /g

* **In-game Description:**  
  * *Ram into someone at 300 kph.*  
  * Deals kinetic damage equal to 4x the user’s Vehemence to both the target and the user, capped at whoever has less remaining Wholeness. Inflicts Constricted on both the target and the user for 1 turn.  
* **ID:** exe\_pulverise  
* **Category:** Imagery  
* **Delivery Type:** Kinetic  
* **User:** Wilseffn  
* **Target:** User \+ \[Party member / Enemy\]  
* **Metric Changes:**  
  * **User:** \- WN (EM \= 4, capped; see *Note*), \-25 MT, \-25 STA  
  * **Target:** \- WN (EM \= 4, capped; see *Note*)  
* **Condition Changes:**  
  * **User:** \+ Constricted x1e  
  * **Target:** \+ Constricted x1e  
* **Cooldown:** 4  
* **Usage:** Unlimited  
* **Animation:**  
* **Note:** By default, PULVERISE deals 4x the user’s VHM (modifiable; see DO formula) to both sides, though if either Wilseffn's or the target's current WN is lower than this, both take that lower WN value instead.

**QUADRIFURCATE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Hydra  
* **Target:** Fight  
* **Cooldown:** 4

**QUIRITATE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Fort Guard, Mansion Guard  
* **Target:** Fight  
* **Cooldown:** 3

**RALLY**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Acoustic  
* **User:** Merlotte  
* **Target:** All enemies  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Condition Changes:**  
  * **All enemies:** \+ Bracing, \+ Wroth  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 2

**RECALCITRATE** /g

* **ID:** exe\_recalcitrate  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Uncivilised Porse  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \- WN (EM \= 2\)  
* **Condition Changes:**  
  * **Target:** 50% \+ Disengaged x2  
* **Cooldown:** 1

**RECONSTRUCT**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Hydra  
* **Target:** Self  
* **Metrics \- On User:** \+ WN  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** \+ Reconstructing  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 2

**RESCIND** /t

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** TtT  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Constricted

**RIPOSTE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Crylik, Endir, Merlotte, Stendartt, Termaite  
* **Target:** Self  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** \+ Countering x1  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 1

**RIVE** /g

* **ID:** exe\_rive  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Gutterfly, Lignolus, Monarch Gutterfly, Sitrian Expeditioner  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \- WN (EM \= 1\)  
* **Condition Changes:** None  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** None  
* **Note:**

**ROCK** /g

* **ID:** exe\_rock  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Anfugel  
* **Target:** All party members \+ All enemies (except for Anfugels)  
* **Metric Changes:** None  
* **Condition Changes:**  
  * **All party members:** \+ Queasy x1 (expires at the end of the affected’s next turn)  
  * **All enemies (except for Anfugels):** \+ Queasy x1 (expires at the end of the affected’s next turn)  
* **Cooldown:** 1  
* **Usage:** Unlimited  
* **Animation:** The Anfugel dances and the screen shakes slightly.  
* **Note:**

**SAP**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Mindmister  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \-30% MT

**SCREAK**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Acoustic  
* **User:** Mandrake  
* **Target:** All Allies (≠ Mandrake) \+ All Enemies  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Surd x2

**SLAM**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Handleless Door  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** \+ Debile

**STING** /g

* **ID:** exe\_sting  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Hydra  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \- WN (EM \= 1\)  
* **Condition Changes:**  
  * **Target:** \+ Empoisoned   
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:** None  
* **Note:**

**STRAFE**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Sierclov  
* **Target:** All Enemies  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** N/A  
* **Cooldown:** 1  
* **Limit:** 10

**SURVEIL**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Inoffensive  
* **User:** Regalith  
* **Target:** Self  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** N/A  
* **Conditions \- On User:** \+ Countering

**TARGET** /g

* **ID:** exe\_target  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Merlotte  
* **Target:** Party member  
* **Metric Changes:** None  
* **Condition Changes:**  
  * **Target:** \+ Targeted x1s  
* **Cooldown:** \>t\*

**TICK** /y

* **ID:** exe\_tick  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Clock  
* **Target:** Encounter  
* **Metric Changes:** None  
* **Condition Changes:**  
* **Ruleset Changes:** \+ rule\_ticking \[P1\]  
* **Cooldown:** None  
* **Usage:** 1  
* **Animation:**   
* **Note:**

**TRIFURCATE**

* Spawns two copies of the user into the fight.  
* **From:** Enemy Exertion  
* **Category:** Inoffensive  
* **Delivery Type:** Inoffensive  
* **User:** Hydra  
* **Target:** Fight  
* **Cooldown:** 3

**TWENGEN**

* **From:** Enemy  
* **Category:** Enemy Exertion  
* **Delivery Type:** Kinetic  
* **User:** Cucrumbler  
* **Target:** Enemy  
* **Metrics \- On User:** N/A  
* **Metrics \- On Target:** \- WN  
* **Conditions \- On User:** N/A  
* **Conditions \- On Target:** 65% \+ Eroding

**ULULATE** /g

* **ID:** exe\_ululate  
* **Category:** Enemy Exertion  
* **Delivery Type:** Acoustic  
* **User:** Hoot Fairy  
* **Target:** Every fighter (≠ Hoot Fairy)  
* **Execution:** When damaged  
* **Metric Changes:** None  
* **Condition Changes:**  
  * **Target:** \+ Sleepbound  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:**   
* **Note:** 

**WHIRL** /g

* **ID:** exe\_whirl  
* **Category:** Enemy Exertion  
* **Delivery Type:** Unavoidable  
* **User:** Crylik  
* **Target:** Party member  
* **Metric Changes:**  
  * **Target:** \- WN (EM \= 0.8) \[P2\]  
* **Condition Changes:**  
  * **Target:** \- Bracing, Countering \[P1\]  
* **Cooldown:** None  
* **Usage:** Unlimited  
* **Animation:**   
* **Note:** 

**CONDITIONS**

**\========================================================================**

# **NOTES**

1. Example Condition entry:

* **\[Condition Name\]**  
  * **In-game Description:** The Condition’s description, shown in Elizyka’s Pocketbook.  
  * **Indicator:** The Condition’s icon or visual filter, displayed over a party member’s portrait or an enemy’s sprite while they are under its effects. Certain Conditions apply filters over sprites or change them completely.  
  * **ID:** Starts with “con\_”.  
  * **Category:** What categories does the Condition belong to?  
  * **Available To:** Who can the Condition be applied to?  
  * **Metric Changes:** What changes in Metrics does the Condition make to the user or the target? When are those changes made?  
  * **Default Duration:** How long will the Condition last for if an Exertion causing it does not detail the duration, and when does it expire?  
  * **Max Duration:** If the Condition is renewed enough, up to how long can it last?  
  * **Application:** When is the Condition applied?  
  * **Effect Registration:** When do the Condition’s effects take place?  
  * **Action Rules:** What rules does the Condition make to moves and actions made by the affected or other fighters?  
  * **Rules:** Is the Condition stackable (the Condition’s effects are multiplied when it is applied on top of itself) or renewable (the Condition has its duration restored up to the max duration when it is applied on top of itself)?  
  * **Links:** Which Conditions does the source Condition accompany, prevent, or precede?  
  * **Note:** Other notes that do not fit above.

2. Categories of Conditions:

* By technicality:

  * **Hard Conditions:** Conditions that cannot be directly removed by the player or enemies while they are in effect within their duration (excluding via applying Unalive), including: Disenchanted, Disengaged, Exempted, Grounded, Marked, Possessed, Targeted, Unalive, Velice.  
  * **Soft Conditions:** Conditions that can be removed by certain consumables and Exertions while they are in effect within their duration, including: Anaptic, Bisson, Conflagrant, Constricted, Debile, Decelsified, Empoisoned, Eroding, Queasy, Reconstructing, Sleepbound.

3. List of visible Conditions:

Abducted, Anaptic, Benighted, Bisson, Bracing, Conflagrant, Constricted, Countering, Debile, Decelsified, Disenchanted, Disengaged, Empoisoned, Eroding, Exempted, Fleet, Grounded, Insane, Marked, Mortified, Possessed, Posthaste, Queasy, Reconstructing, Sleepbound, Surd, Targeted, Unalive, Velice, Wroth.

4. List of hidden Conditions (Conditions not shown to the player, with their entries only meant for development):

Incorporeal.

**——————————————————————————————————————————**

# **A – M**

* **Abducted** (Incapacitation)

  * **Available For:** Party members / Enemies  
  * **Description:** The affected is removed from battle for 1-2 turns. Upon returning on the third turn, the affected has their SAN reduced, and there is a 50% chance for them to be afflicted with one of the following with equal chances: Anaptic, Bisson, Debile, Empoisoned, Eroding, Queasy, or Surd. Can be removed early through defeating the specific Flying Saucer that used ABDUCT or via DISENTHRALL.  
  * **Metric Changes:** \- SAN; AGR \= 1.  
  * **Action Rules:** Turn skipped.  
  * **Condition Links:** Prevents all conditions while active. Precedes secondary condition roll.  
  * **Indicator:** Upside-down saucer with an upside-down teacup on top.


* **Anaptic** (Sensory Loss)

  * **Available For:** Party members / Enemies  
  * **Description:** 70% of all incoming kinetic damage the affected receives while under Anaptic is set aside and stacked up, registering all at once only when Anaptic wears off; lethal amounts of damage can be accumulated and dealt to the affected. Damage is calculated normally upon each attack landing, with all applicable damage modifiers accounted for before storage. The stored damage is subsequently dealt as calculated, without further modification. Anaptic cannot be stacked or renewed while it is in effect.  
  * **Default Duration:** 2 turns.  
  * **Metric Changes:** DIM \= 0.3; \+SAN.  
  * **Action Rules:** Unstackable; Unrenewable.  
  * **Indicator:** Crossed-out person

* **Benighted** (Incapacitation)

  * **Available For:** Party members / Enemies  
  * **Description:** On the affected’s turn, they have a 50% chance to automatically ASSAULT any random fighter other than themself, otherwise they automatically use FORBEAR. If there are no valid fighters to target, the affected uses FORBEAR.  
  * **Default Duration:** 2 turns.  
  * **Metric Changes:** \- SAN.  
  * **Action Rules:**   
  * **Indicator:** Three persons' shadows

* **Bisson** (Sensory Loss)

  * **Available For:** Party members / Enemies  
  * **Description:** During the affected’s turns, enemy sprites, other party members’ portraits, and all other fighters’ names in the action menus are hidden as the screen becomes black except for fundamental UI elements. Meanwhile, the screen remains normal when it is an unaffected fighters’ turn. Grants immunity to visual exertions. Bisson enemies target randomly.  
  * **Metric Changes:** \- SAN.  
  * **Action Rules:**   
  * **Indicator:** Crossed-out eye  
  * **Note:** Because enemies can reposition at the start of each turn on random intervals, the player cannot reliably memorize their positionings.

* **Bracing** (Buff)

  * **Available For:** Party members / Enemies  
  * **Description:** Reduces incoming kinetic damage by 50%.  
  * **Default Duration:** \>a\#  
  * **Metric Changes:** DIM \= 0.5.  
  * **Action Rules:**   
  * **Condition Links:** Removes Debile.  
  * **Indicator:** Person in crouched bracing position

* **Conflagrant** (Damage Over Time)

  * **Available For:** Party members / Enemies  
  * **Description:** Deals 10% of the affected’s maximum WN as damage each turn for 2 turns. Conflagrant is unstackable; reapplying Conflagrant over a fighter already under it only resets its duration up to a maximum of 2 turns.  
  * **Default Duration:** 2 turns  
  * **Max Duration:** 2 turns  
  * **Metric Changes:** \-10% WN/turn; \-SAN/turn.  
  * **Action Rules:** Unstackable.  
  * **Indicator:** Fire

* **Constricted** (Incapacitation)

  * **Available For:** Party members / Enemies  
  * **Description:** The target's turn is skipped once.  
  * **Default Duration:** 1 turn.  
  * **Application:**   
  * **Effects:**   
  * **Action Rules:** Turn skipped  
  * **Indicator:** Tied rope knot

* **Countering** (Buff)

  * **Available For:** Party members / Enemies  
  * **Description:** Blocks the next incoming kinetic attack (ignoring non-kinetic attacks) and deals 75% of its damage back to the attacker, expiring as soon as it deflects a connecting hit against the affected. If no attack is deflected, it expires after at the beginning of the turn after the one on which it is applied. If the affected receives multiple hits within Countering’s duration, only the first connecting hit is deflected.  
  * **Default Duration:** \>a\#  
  * **Action Rules:**   
  * **Indicator:** Two looping arrows

* **Debile** (Debuff)

  * **Available For:** Party members / Enemies  
  * **Description:** Target receives 1.5x kinetic damage (+50% DI). Debile lasts indefinitely until the affected is dealt damage or afflicted with Bracing.  
  * **Metric Changes:** DIM \= 1.5; \-SAN.  
  * **Action Rules:**   
  * **Indicator:** Broken bone

* **Decelsified** (Omnibuff)

  * **Available For:** Party members  
  * **Description:** Depletes the affected target's WN by 5% per turn and restores MT by 10% per turn. Can last for up to 6 turns (depending on how much of the Decelsifier the affected consumes).  
  * **Metric Changes:** \-5% WN/turn; \+10% MT/turn.  
  * **Action Rules:**   
  * **Indicator:** "–Ce"

* **Disenchanted** (Omnibuff)

  * **Available For:** Party members  
  * **Description:** Instantly clears all conditions except Bracing and Unalive. Remains for the rest of the fight, preventing any new conditions except Bracing and Unalive.  
  * **Metric Changes:** \+VHM, \+ERL.  
  * **Action Rules:** Imageries disabled  
  * **Condition Links:** Prevents all conditions except Bracing and Unalive.  
  * **Indicator:** None (desaturated portrait and combat background undistorted)  
  * **Note:** This Condition is only available near the end of the Mindmister’s encounter and is meant to let the player finish it off, lasting until the Mindmister is dead and the encounter ends.

* **Disengaged** (Incapacitation)

  * **Available For:** Party members / Enemies  
  * **Description:** Removed from battle, preventing turns and targeting. Default duration is 1 turn. If all party members become Disengaged, the fight ends immediately.  
  * **Metric Changes:** AGR \= 1\.  
  * **Action Rules:** Turn skipped  
  * **Condition Links:** Prevents all conditions except Unalive.  
  * **Indicator:** Person drawn with dashed lines

* **Empoisoned** (Damage Over Time)

  * **Available For:** Party members / Enemies  
  * **Description:** Deals 7.5% max WN as damage (minimum 5 WN, maximum 17 WN) to the target each turn.  
  * **Default Duration:** x5e.  
  * **Metric Changes:** \-7.5% WN/turn.  
  * **Action Rules:**  
  * **Indicator:** Biohazard icon

* **Eroding** (Damage Over Time)

  * **Available For:** Party members / Enemies  
  * **Description:** Deals 50% of the affected’s current WN as damage per turn and reduces VHM by 20%.  
  * **Default Duration:** 2 turns.  
  * **Metric Changes:** \- WN/turn; \-VHM.  
  * **Action Rules:**   
  * **Indicator:** None (blurred portrait)

* **Exempted** (Omnibuff)

  * **Available For:** Party members / Enemies  
  * **Description:** Shields the target against a wide range of both positive and negative conditions for 3 turns or until removed through DISENTHRALL.  
  * **Default Duration:** 3 turns.  
  * **Action Rules:**   
  * **Condition Links:** Prevents all Conditions (except for Hard, Control, Emotional, and Stance Conditions).  
  * **Indicator:** Paper torn horizontally in half

* **Fleet** (Buff)

  * **Available For:** Party members / Enemies  
  * **Description:** Allows the target to make two moves consecutively per turn for the rest of the fight. For Wilseffn, it decreases maximum WN by 25% and consumes 40 STA per turn within its duration.  
  * **Indicator:** Speed-up icon (two triangles)  
  * **Note:**  
    * Turn-based Conditions on the fighter are processed only once per turn, not once per action. Therefore, condition durations decrease and damage-over-time effects trigger only once after the pair of moves is made. Natural SAT decay is an exception and is processed per move rather than once per turn.  
    * For Wilseffn, Fleet lasts until her STA is not enough to be consumed by the Condition.

* **Grounded** (Debuff)

  * **Available For:** Party members  
  * **Description:** Disables all imageries, regardless of the target's MT.  
  * **Action Rules:** Imageries disabled  
  * **Indicator:** Ground floor elevator button

* Incorporeal

  * **Available For:** Clock, Nightshifter, Phantasm  
  * **Description:** Makes the affected completely immune to Kinetic, Visual, and Acoustic attacks.  
  * **Action Rules:**   
  * **Indicator:** None   
  * **Note:** This is a hidden Condition.

* **Insane** (Omnibuff)

  * **Available For:** Party members  
  * **Description:** Increases VHM and ERL for as long as the affected’s SAN is ≤ 30%, after which Insane wears off. Disables FORBEAR and BRACE.  
  * **Metric Changes:** None.  
  * **Action Rules:** FORBEAR and BRACE disabled  
  * **Condition Links:**   
  * **Indicator:** Full moon

* **Marked** (Debuff)

  * **Available For:** Party members  
  * **Description:** After 1 cycle, there is a 45% chance the affected takes unavoidable damage equal to 80% of their max WN before being applied Eroding, at which point Marked is removed. If Marked does not hit the affected, it is removed without causing any harm to the affected.  
  * **Metric Changes:** \-80% WN (delayed); \- SAN.  
  * **Action Rules:**   
  * **Condition Links:** Precedes Eroding (if the hit lands)  
  * **Indicator:** Sniper crosshair

* **Mortified** (Debuff)

  * **Available For:** Party members / Enemies  
  * **Description:** Triggered by certain exertions; lasts for 1 turn. Depletes 20% of maximum SAN.  
  * **Metric Changes:** \-10% VHM, \-1 ERL; \-20% SAN.  
  * **Action Rules:**   
  * **Condition Links:**   
  * **Indicator:** Two hands covering the affected’s face

**————————————————————**

# **N – Z**

* **Possessed** (Incapacitation)

  * **Available For:** Party members  
  * **Description:** On the affected’s turn, they ASSAULT a random targetable fighter and get 10% MT drained alongside SAN. Lasts for 3 turns or until the affected is Unalive. If the affected is still alive when Possessed expires at the end of the last turn it is in effect, it drains 50% max MT and deals 50% max WN in damage.  
  * **Default Duration:** 3 turns or \>a\*  
  * **Metric Changes:** \-10% MT/turn; \- SAN/turn.  
  * **Action Rules:**   
  * **Indicator:** None (color-inverted portrait)

* **Posthaste** (Omnibuff)

  * **Available For:** Wilseffn  
  * **Description:** Skips turns, greatly increases dodge chance, drains 35% max STA each turn, and collapses into Sleepbound. Prevents Marked from being applied while active.  
  * **Default Duration:** 2 turns.  
  * **Metric Changes:** \-35% max STA/turn.  
  * **Action Rules:** Turn skipped  
  * **Condition Links:** Prevents Marked; Precedes Sleepbound.  
  * **Indicator:** Skip icon (triangle and bar)

* **Queasy** (Debuff)

  * **Available For:** Party members / Enemies  
  * **Description:** Decreases the affected’s ERL by 50% and prevents them from using ARTICLE.  
  * **Default Duration:** x2e  
  * **Metric Changes:** \-50% ERL, \- SAN/turn  
  * **Action Rules:** Disables ARTICLE  
  * **Condition Links:**  
  * **Indicator:** Full stomach

* **Reconstructing** (Buff)

  * **Available For:** Party members / Enemies  
  * **Description:** Restores 20% of the target's maximum WN each turn. Reconstructing is unstackable; reapplying Reconstructing over a fighter already under it only resets its duration up to a maximum of 2 turns.  
  * **Default Duration:** 2 turns.  
  * **Metric Changes:** \+ WN/turn; \+SAN.  
  * **Action Rules:** Unstackable  
  * **Indicator:** Green cross

* **Sleepbound** (Incapacitation)

  * **Available For:** Party members / Enemies  
  * **Description:** Target cannot act for a few turns or until dealt damage.  
  * **Default Duration:** 3 turns or \>a\#  
  * **Action Rules:** Turn skipped  
  * **Indicator:** White "Zzz"

* **Surd** (Sensory Loss)

  * **Available For:** Party members / Enemies  
  * **Description:** Game audio is dampened by 75% when it is the affected party member's turn. Target becomes immune to acoustic exertions.  
  * **Metric Changes:** \-SAN.  
  * **Action Rules:**   
  * **Indicator:** Crossed-out ear

* **Targeted** (Debuff)

  * **Available For:** Party members  
  * **Description:** The target will solely be targeted by all enemies for 1 turn.  
  * **Metric Changes:** \-SAN; AGR \= 3\.  
  * **Action Rules:**   
  * **Indicator:** Arrow pointing downwards at

* **Unalive** (Incapacitation)

  * **Indicator:**   
    * **Party member:** The affected’s portrait oozes black liquid.  
    * **Enemy:** The affected’s sprite crumbles into debris.  
  * **ID:** con\_unalive  
  * **Available For:** Party members / Enemies  
  * **Metric Changes:** \-100% WN; AGR \= 1\.  
  * **Action Rules:** Turn skipped  
  * **Condition Links:** Removes all conditions; Prevents all conditions.  
  * **Indicator:** None (dead portrait)  
  * **Note:** When the affected’s WN is reduced to 0\.

* **Velice** (Incapacitation)

  * **Available For:** Party members  
  * **Description:** Boosts VHM (+50%) and ERL, but drains 5% MT per turn. Automatically uses ASSAULT on the chosen target each turn. Immune to visual and acoustic exertions. Lasts until the target dies.  
  * **Default Duration:** \>t\* or \>a\*  
  * **Metric Changes:** \-5% MT/turn; \+50% VHM; \+ ERL; \- SAN/turn.  
  * **Action Rules:** ASSAULT 100%/turn  
  * **Condition Links:** Prevents all conditions except for Unalive; Precedes Debile.  
  * **Indicator:** Mannequin head over user’s head on portrait  
  * **Note:** When applied Velice to, the affected is cleared of all Conditions, becomes unavailable, and cannot be controlled by the player whenever it is their turn. During this period, they automatically ASSAULT the chosen target on their turns, with the resulting damage calculated as usual. This lasts until the user or the chosen target is Unalive, at which point Velice expires and afflicts Debile on the user.

* **Wroth** (Buff)

  * **Available For:** Enemies  
  * **Description:** Boosts VHM by 75% for the rest of the fight.  
  * **Metric Changes:** \+75% VHM; \-SAN.  
  * **Action Rules:**   
  * **Indicator:** Four-line anger mark

**ENEMIES**

**\========================================================================**

# **NOTES**

1. Example combat enemy entry:

**\[Enemy Name\]**

* **ID:** Starts with “ene\_”.  
* **Category:** Generic Enemy / Unique Enemy / Boss Enemy / Deterrent Enemy?  
* **Metrics:**   
  * Details shown in a table: WN, VHM, ERL.  
* **Exertions:**  
  * Exertion names shown in a list.  
* **Repositions?:** Whether the enemy can reposition in combat.  
* **Phases:** Does the enemy have multiple phases? If not, don’t list this subentry.  
* **Drops:** What Articles are rewarded to the player upon Victory against the enemy?  
* **Note:** Other notes that do not fit above.

2. Enemies can be fought when the player comes in contact or interacts with enemy sprites in the overworld, which trigger encounters that spawn them. Most overworld enemy sprites prompt a regular effect where they are before going static (e.g. as a hairy mess, a crater, a pile of scrap, etc.), while certain enemies who are the Mindmister’s hosts turn into gore instead.

3. During combat, certain enemies can reposition on random intervals ranging between 1-4 turns; when this happens, each enemy’s sprite either moves into a different enemy slot on the screen or stays at its place. The player can watch the enemies reposition or check their WN values and sprites to distinguish them. Unlike enemies, party members cannot reposition.

**——————————————————————————————————————————**

* **Anfugel**

  * **ID:** ene\_anfugel  
  * **Category:** Generic Enemy  
  * **Locations:** anfugel\_forest  
  * **Metrics:** WN: 25, VHM: 8, ERL: 15  
  * **Exertions:** PINK, ROCK  
  * **Repositions?:** Yes  
  * **Drops:** 1 Debris  
  * **Note:** A type of generic enemy; it is a bird with one leg.

* **Blackhorned Knight**

  * **ID:** ene\_blackhorn  
  * **Category:** Unique Enemy  
  * **Locations:** spant\_bridge  
  * **Exertions:** CHASTISE, HEW, RIPOSTE  
  * **Drops:** Blackhorned Barbute, Plate Armour, Poleaxe

* **Cave Limurvyx**

  * **ID:** ene\_cavelimurvyx  
  * **Category:** Generic Enemy  
  * **Locations:** anomalous\_cave

* **Clock**

  * **ID:** ene\_clock  
  * **Category:** Generic Enemy  
  * **Locations:** freeland  
  * **Metrics:** 0 ERL  
  * **Exertions:** TICK  
  * **Note:**

* **Crylik**

  * **ID:** ene\_crylik  
  * **Category:** Unique Enemy  
  * **Locations:** pente\_dock  
  * **Exertions:** COLONISE, RIPOSTE, WHIRL  
  * **Drops:** 2 Debris, Flail, Kritish Fluted Armour, Kritish Knight Helm

* **Cucrumbler**

  * **ID:** ene\_crab  
  * **Category:** Generic Enemy  
  * **Exertions:** BURROW, MOLT, TWENGEN  
  * **Drops:** 1 Debris

* **Endir**

  * **ID:** ene\_endir  
  * **Category:** Unique Enemy  
  * **Locations:** pente\_dock  
  * **Exertions:** FEINT, FOIN, RIPOSTE  
  * **Drops:** 2 Debris, Halberd, Kritish Fluted Armour, Kritish Knight Helm

* **Flying Saucer**

  * **ID:** ene\_saucer  
  * **Category:** Generic Enemy  
  * **Locations:** frustum  
  * **Exertions:** ABDUCT, ENKINDLE  
  * **Note:** A literal levitating ceramic saucer with a teacup turned upside-down on top of it.

* **Fort Guard**

  * **ID:** ene\_fortguard  
  * **Category:** Generic Enemy  
  * **Locations:** random\_abode  
  * **Exertions:** HEW, QUIRITATE  
  * **Drops:** 1 Debris (Menu Article), Poleaxe (Equippable)

* **Frog**

  * **ID:** ene\_frog  
  * **Category:** Unique Enemy  
  * **Locations:** elizyka\_domain  
  * **Metrics:** 250 WN, 1 VHM, 15 ERL  
  * **Exertions:** None  
  * **Note:** Can only be fought from Act II although the pond is accessible from Act I.

* **Gutterfly**

  * **ID:** ene\_gutterfly  
  * **Category:** Generic Enemy  
  * **Locations:** rea\_lea  
  * **Exertions:** HEMATOPHAGISE, RIVE

* **Handleless Door**

  * **ID:** ene\_handleless\_door  
  * **Category:** Unique Enemy  
  * **Locations:** haxington  
  * **Exertions:** SLAM

* **Hoot Fairy**

  * **ID:** ene\_fairy  
  * **Category:** Generic Enemy  
  * **Locations:** rea\_lea  
  * **Exertions:** FORCEFEED, ULULATE  
  * **Drops:** 1 Debris

* **Hydra**

  * **ID:** ene\_hydra  
  * **Category:** Unique Enemy  
  * **Locations:** moch\_bridge  
  * **Exertions:** BIFURCATE, QUADRIFURCATE, RECONSTRUCT, STING, TRIFURCATE  
  * **Drops:** Hydrogel

* **Klêtzt**  
    
  * **ID:** ene\_kletzt  
  * **Category:** Unique Enemy  
  * **Metrics:** WN: 250, VHM: 30  
  * **Exertions:** ADUMBRATE, AFFRONT, CHOP, DEFENESTRATE, FLAIL

* **Klorof**

  * **ID:** ene\_klorof  
  * **Category:** Unique Enemy  
  * **Locations:** fort\_kloze  
  * **Exertions:** ASPHYXIATE, DESUBLIMATE, FILTER, FUMIGATE

    

* **Lignolus**

  * **ID:** ene\_lignolus  
  * **Category:** Generic Enemy  
  * **Locations:** anfugel\_forest  
  * **Metrics:** ERL: 0  
  * **Exertions:** PROJECT, RIVE  
  * **Repositions?:** No  
  * **Drops:** 1 Debris

* **Limurvyx**  
    
  * **ID:** ene\_limurvyx  
  * **Category:** Generic Enemy  
  * **Locations:** frustum, frustum\_inside

* **Lord Aqed**

  * **ID:** ene\_aqed  
  * **Category:** Unique Enemy  
  * **Locations:** aqed\_mansion  
  * **Exertions:** BOOT, REGRET

    

* **Mandrake**

  * **ID:** ene\_mandrake  
  * **Category:** Generic Enemy  
  * **Locations:** rock\_formation  
  * **Exertions:** FLEE, SCREAK

* **Mansion Guard**

  * **ID:** ene\_mansionguard  
  * **Category:** Generic Enemy  
  * **Locations:** aqed\_mansion  
  * **Exertions:** HEW, QUIRITATE

* **Marmolisk**

  * **ID:** marmolisk  
  * **Category:** Deterrent Enemy  
  * **Locations:** marble\_valley  
  * **Note:** Before Wilseffn is recruited, moves in the overworld only when not looked at, instantly killing the player upon contact. Accelerates over time. Remains immobile once Wilseffn joins the party. Despite being listed as an enemy, the Marmolisk is never spawned inside encounters and thus cannot be fought, only appearing as an overworld enemy that can kill the player.

* **Merlotte**

  * **ID:** ene\_merlotte  
  * **Category:** Unique Enemy  
  * **Locations:** pente\_dock  
  * **Exertions:** COLONISE, HEW, FEINT, MARK, RALLY, RIPOSTE, TARGET  
  * **Drops:** 2 Debris, Double-bladed Scissors, Halberd, Kritish Captain Helm, Kritish Fluted Armour

* **Mindmister**

  * **ID:** ene\_mindmister  
  * **Category:** Boss Enemy  
  * **Locations:** mind  
  * **Exertions:** CHICANE, CONCEIVE, GROUND, INSCRIBE, SAP  
  * **Drops:** 

    

* **Monarch Gutterfly**  
    
  * **ID:** ene\_mongutterfly  
  * **Category:** Generic Enemy  
  * **Exertions:** FLUTTER, HEMATOPHAGISE, RIVE

    

* **Nightshifter**

  * **ID:** ene\_nightshifter  
  * **Category:** Generic Enemy  
  * **Locations:** freeland, halix  
  * **Metrics:** WN: 99999, VHM: 0  
  * **Exertions:** GLORE  
  * **Drops:** Nightmare Juice (Consumable)  
  * **Note:** Appears scattered across the Freeland and Halix at low PSA.

    

* **Phantasm**  
    
  * **ID:** ene\_phantasm  
  * **Category:** Generic Enemy  
  * **Locations:** freeland, halix  
  * **Metrics:** WN: 99999, VHM: 0  
  * **Exertions:** POSSESS  
  * **Drops:** Nightmare Juice (Consumable)  
  * **Note:** Appears scattered across the Freeland and Halix at low PSA.  
      
* **Regalith**

  * **ID:** ene\_regalith  
  * **Category:** Generic Enemy  
  * **Exertions:** BOOT, SURVEIL  
  * **Note:** A bird with three legs whose wings and body feathers resemble regal clothing.

* **Scialot**

  * **ID:** ene\_scialot  
  * **Category:** Generic Enemy  
  * **Locations:** abandoned\_farm  
  * **Exertions:** GLORE, NICTITATE  
  * **Drops:** Jet Lotus (Key Article)  
  * **Note:** A unique enemy that spawns in the Jet Lotus Pond at low PSA.

* **Sea Cucrumbler**  
    
  * **ID:** ene\_seacrab  
  * **Category:** Generic Enemy  
  * **Exertions:** BURROW, MOLT, TWENGEN  
  * **Drops:** 2 Debris  
      
* **Sierclov**

  * **ID:** ene\_sierclov  
  * **Category:** Unique Enemy  
  * **Locations:** rea\_lea  
  * **Exertions:** BOMBARD, JETTISON, STRAFE

* **Sitrian Expeditioner**

  * **ID:** ene\_sitexp  
  * **Category:** Unique Enemy  
  * **Locations:** sitrian\_outpost  
  * **Exertions:** RIVE

* **Sitrian Warrior**

  * **ID:** ene\_sitwar  
  * **Category:** Generic Enemy  
  * **Locations:** sitrian\_outpost  
  * **Exertions:** HEW

    

* **Stendartt**

  * **ID:** ene\_stendartt  
  * **Category:** Unique Enemy  
  * **Locations:** pente\_dock  
  * **Exertions:** RIPOSTE, HEW  
  * **Drops:** 2 Debris, Halberd, Handgonne, Kritish Fluted Armour, Kritish Knight Helm

* **Termaite**

  * **ID:** ene\_termaite  
  * **Category:** Unique Enemy  
  * **Locations:** pente\_dock  
  * **Exertions:** FEINT, HEW, RIPOSTE  
  * **Drops:** 2 Debris, Kritish Fluted Armour, Kritish Knight Helm, Porseman’s Pick

    

* **Tessellanth**

  * **ID:** ene\_tessellanth  
  * **Category:** Generic Enemy  
  * **Locations:** mind  
  * **Exertions:** BLOOM  
  * **Drops:**   
  * **Note:** Only spawned during the Mindmister's fight.

* **Tollbooth Guard**

  * **ID:** ene\_boothguard  
  * **Category:** Unique Enemy  
  * **Locations:** moch\_bridge  
  * **Exertions:** HEW  
  * **Drops:** 1 Debris

* **TtT**

  * **ID:** ene\_tette  
  * **Category:** Unique Enemy  
  * **Locations:** mind  
  * **Exertions:** RESCIND

* **Uncivilised Porse**

  * **ID:** ene\_porse  
  * **Category:** Generic Enemy  
  * **Locations:** rea\_lea  
  * **Exertions:** CAREER, CHAMP, RECALCITRATE  
  * **Drops:** 2 Debris

**ENCOUNTERS**

**\======================================================================**

# **NOTES**

1. Example encounter entry (not finalised yet; pending formatting):

**\[Area Name\] / \[Area ID\] (\[Total Encounter Count\]):**

* **Encounter(s) \[Number / Range\]:** For areas with only 1 encounter, list this bullet and its fields directly under the area’s name.  
  * **ID:** Starts with “enc\_” and ends with the area’s ID (list a range for multiple identical encounters, e.g., enc\_freeland\_1 to enc\_freeland\_10).  
  * **Category:** Standard Exertion / Mechanic / Imagery / Enemy Exertion?  
  * **Enemies:** List of combat enemy IDs normally and their quantities in brackets (e.g., ene\_aqed, ene\_mansionguard (3)).  
  * **Overworld Enemy:** Which enemy’s sprite represents the encounter in the overworld? Should be shown as an image of the overworld sprite.  
  * **Stance:** Hostile / Neutral / Evasive / Unavoidable / Hidden?  
  * **Requirements:** (Optional) Conditions needed for the encounter to spawn or trigger (e.g., Low PSA, specific Act/ILL, or an unfinished Chare).  
  * **Trigger:** What initiates the battle (e.g., contact with the overworld enemy, interaction with an NPC or Interactable, dialogue choice, waiting at a spot, or using an Encounter Article)?  
  * **Cooldown:** How long does it take for the Exertion to become available again after being used?  
  * **Usage:** How many times can the Exertion be used in an encounter?  
  * **Animation:** What animation does the Exertion use if it has one?  
  * **Note:** (Optional) Encounter-wide rules that do not fit above (e.g., spawning reinforcements upon enemy death, starting certain party members under Disengaged, or special combat modifiers).

2. Every encounter has an intro and an outro. The intro starts with a large white “Début” word flickering in the center of the screen before the first fighter to make a move does so. The outro starts immediately after all enemies are Unalive, with the screen blacking out and a large white “Fin” word brightening up, after which the enemy drop list is shown over it.

**——————————————————————————————————————————**

**Abandoned Farm** (1)

* **ID:** enc\_abandoned\_farm  
  * **Enemies:** ene\_scialot  
  * **Stance:** Neutral  
  * **Requirements:** Low PSA


  **Anomalous Cave** (1)


* **ID:** enc\_anomalous\_cave  
* **Enemies:** ene\_cavelimurvyx  
* **Stance:** Hostile  
    
  **Anfugel Forest** (2)  
    
* **Encounter 1:**  
  * **ID:** enc\_anfugel\_forest\_1  
  * **Enemies:** ene\_anfugel  
  * **Stance:** Hostile  
  * **Trigger:** Contact  
* **Encounter 2:**  
  * **ID:** enc\_anfugel\_forest\_2  
  * **Stance:** Hostile


  **Aqed Mansion** (1)


* **ID:** enc\_aqed\_mansion  
* **Enemies:** ene\_aqed, ene\_mansionguard (3)  
* **Stance:** Unavoidable  
* **Trigger:** Interact with npc\_aqed and finish the dialogue  
    
  **Elizyka’s Domain** (1)  
    
* **ID:** enc\_elizyka\_domain  
* **Enemies:** ene\_frog  
* **Stance:** Unavoidable  
* **Requirements:** Act II, Low PSA  
* **Trigger:** Wait for 4 minutes 4 seconds beside the pond  
    
  **Fort Kloze** (1)  
    
* **ID:** enc\_fort\_kloze  
* **Enemies:** ene\_klorof  
* **Stance:** Hidden  
* **Trigger:** Wait for  
    
  **Frustum** (2)  
    
* **Encounter 1:**  
  * **ID:** enc\_frustum\_1  
  * **Enemies:** ene\_saucer  
  * **Stance:** Hostile  
* **Encounter 2:**  
  * **ID:** enc\_frustum\_2  
  * **Enemies:** ene\_saucer  
  * **Stance:** Hostile


  **Halix** (8)


* **Encounter Group 1:**  
  * **IDs:** enc\_halix\_1, enc\_halix\_2  
  * **Enemies:** ene\_clock (1), ene\_nightshifter (2)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact  
* **Encounter Group 2:**  
  * **IDs:** enc\_halix\_3, enc\_halix\_4  
  * **Enemies:** ene\_clock (1), ene\_nighshifter (1), ene\_phantasm (1)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact  
* **Encounter Group 3:**  
  * **IDs:** enc\_halix\_5, enc\_halix\_6  
  * **Enemies:** ene\_clock (1), ene\_phantasm (1)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact  
* **Encounter Group 4:**  
  * **IDs:** enc\_halix\_7, enc\_halix\_8  
  * **Enemies:** ene\_nightshifter (1), ene\_phantasm (1)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact


  **Inside The Frustum** (1)


* **ID:** enc\_frustum\_inside  
* **Enemies:** ene\_limurvyx  
    
  **Mind** (2)  
    
* **Encounter 1:**  
  * **ID:** enc\_mind\_1  
  * **Enemies:** ene\_tette  
  * **Stance:** Unavoidable  
  * **Requirements:** Has not finished TtT's chare yet  
  * **Trigger:** Interact with TtT  
* **Encounter 2:**  
  * **ID:** enc\_mind\_2  
  * **Enemies:** ene\_mindmister, ene\_tessellanth (2)  
  * **Stance:** Unavoidable  
  * **Requirements:** Act III  
  * **Trigger:** Interact with the Mindmister


  **Moch Bridge** (2)


* **Encounter 1:**  
  * **ID:** enc\_moch\_bridge\_1  
  * **Enemies:** ene\_boothguard  
  * **Stance:** Unavoidable  
  * **Trigger:** Step on the tollbooth's red line and refuse to pay the guard  
* **Encounter 2:**  
  * **ID:** enc\_moch\_bridge\_2  
  * **Enemies:** ene\_hydra  
  * **Stance:** Unavoidable  
  * **Trigger:** Have Gold Dust, interact with the fishing rod by the river, and choose "Yes"


  **Pente Dock** (1)


* **ID:** enc\_pente\_dock  
* **Enemies:** ene\_crylik, ene\_endir, ene\_merlotte, ene\_stendartt, ene\_termaite  
* **Stance:** Unavoidable  
* **Trigger:** Interact with Merlotte, then interact with the Kritish ketch and finish Luciette’s minigame.  
    
  **Random Abode** (1)

* **ID:** enc\_random\_abode  
* **Enemies:** ene\_fortguard (4)  
* **Stance:** Unavoidable  
* **Trigger:** Interact with the chest near the wall  
    
  **Rea Lea** (8)  
    
* **Encounter Group 1:**  
  * **IDs:** enc\_rea\_lea\_1 to enc\_rea\_lea\_7  
  * **Stance:** Hostile  
  * **Trigger:** Contact  
* **Encounter 2:**  
  * **ID:** enc\_rea\_lea\_8  
  * **Enemies:** ene\_sierclov  
  * **Stance:** Hostile  
  * **Trigger:** Contact


  **Sitrian Outpost** (1)


* **ID:** enc\_sitrian\_outpost  
* **Enemies:** ene\_sitexp, ene\_sitwar (3)  
* **Stance:** Neutral  
* **Trigger:** Interact with npc\_sitexp  
    
  **Some Rock Formation** (3)  
    
* **Encounter 1:**  
  * **ID:** enc\_rock\_formation\_1  
  * **Enemies:** ene\_mandrake (2)  
  * **Stance:** Evasive  
  * **Trigger:** Contact  
* **Encounter Group 2:**  
  * **IDs:** enc\_rock\_formation\_2, enc\_rock\_formation\_3  
  * **Enemies:** ene\_mandrake (3)  
  * **Stance:** Evasive  
  * **Trigger:** Contact


  **Spant Bridge** (1)


* **ID:** enc\_spant\_bridge  
* **Enemies:** ene\_blackhorn  
* **Stance:** Neutral  
* **Trigger:** Interact with npc\_blackhorn

  **The Freeland** (21)

* **Encounter Group 1:**  
  * **IDs:** enc\_freeland\_1 to enc\_freeland\_6  
  * **Enemies:** ene\_phantasm (2)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact  
* **Encounter Group 2:**  
  * **IDs:** enc\_freeland\_7 to enc\_freeland\_11  
  * **Enemies:** ene\_nighshifter (1), ene\_phantasm (2)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact  
* **Encounter Group 3:**  
  * **IDs:** enc\_freeland\_12 to enc\_freeland\_15  
  * **Enemies:** ene\_phantasm (3)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact  
* **Encounter Group 4:**  
  * **IDs:** enc\_freeland\_16 to enc\_freeland\_18  
  * **Enemies:** ene\_nightshifter (2), ene\_phantasm (2)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact  
* **Encounter Group 5:**  
  * **IDs:** enc\_freeland\_19 to enc\_freeland\_21  
  * **Enemies:** ene\_clock (1), ene\_phantasm (2)  
  * **Stance:** Hostile  
  * **Requirements:** Low PSA  
  * **Trigger:** Contact

**————————————————————**

# **ENCOUNTER RULESETS**

Encounter rulesets are applied to encounters to impose unconventional combat rules. They can be triggered through enemy Exertions or global turn counts. IDs start with “rule\_”.

* **Bombardment**  
  * **ID:**  
  * **Encounters:**  
  * **Initiators:**  
  * **Rules:**  
    * **Condition Changes:**  
      * **Party members:** \+ Conflagrant/turn OTS/OTE, \+ Empoisoned/turn OTS/OTE  
  * **Animation:** The aftermath is lingering flames and toxic fumes on the battlefield. 

* **Desublimation**  
  * **ID:** rule\_desublimation  
  * **Encounters:** enc\_fort\_kloze  
  * **Initiators:** ene\_klorof  
  * **Rules:**  
    * **Metric Changes:**   
      * **Party members:** \-30% WN/turn  
    * **Condition Changes:**   
      * **Party members:** \+ Constricted/turn OTS/OTE

* **Ranidaphobia**  
  * **ID:** rule\_ranidaphobia  
  * **Encounters:** enc\_elizyka\_domain  
  * **Rules:**   
    * All party members become Disengaged \>\| except for Elizyka at the start of the encounter.  
    * ASSAULT is disabled.   
* **Ticking**  
  * **ID:** rule\_ticking  
  * **Encounters:** enc\_halix\_1 to enc\_halix\_6, enc\_freeland\_19 to enc\_freeland\_21  
  * **Initiators:** ene\_clock  
  * **Rules:** After 12 global turns, if the Clock is still alive, every party member becomes Unalive.  
  * **Animation:**

Link to the Glossary: [https\://docs.google.com/document/d/1XkBx91ozXF5XQw9ILTxiRBb6bB7ltqOvj9YauTd7cho/edit?tab=t.l5e7p4h9vf9q](https://docs.google.com/document/d/1XkBx91ozXF5XQw9ILTxiRBb6bB7ltqOvj9YauTd7cho/edit?tab=t.l5e7p4h9vf9q)

[Chicanery – World Data (WD)](https://docs.google.com/document/d/1XkBx91ozXF5XQw9ILTxiRBb6bB7ltqOvj9YauTd7cho/edit?tab=t.l5e7p4h9vf9q)
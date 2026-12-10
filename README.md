Suicide Kings Forever is a WoW Forever loot addon that keeps multiple Suicide Kings lists, reconciles who is in the raid, and runs timed rolls for the officer.

## Features

- Multiple lists, with seeding for raiders who do not have a position yet
- Reconcile: Present, Bench, Absent, No-call/no-show, and Pug/fill
- Bid, MS, OS, hold, and raise
- A loot window for pending and awarded items
- A roll timer, a raider popup, and chat rolls without the addon
- List behavior for a winning Bid, MS, or OS
- The smallest bid beats MS and OS. Inside a tier, unseeded beats seeded
- A pug or Pug/fill starts a roll contest. A position bid rolls 1-100 against pug MS
- Award by master loot or trade
- Disenchant to an assigned disenchanter
- Award history and Discord export
- List import and export
- Gargul compatibility
- A minimap button
- Modern windows by default. Uncheck Modern UI in Settings for the classic windows

## Usage

![How a raid night runs](images/skf-usage.png)

Install the `SuicideKingsForever` folder in `Interface\AddOns` and `/reload`. Commands are `/sk`, `/skf`, and `/suicidekings`.

Windows open in the modern layout. Settings has a Modern UI checkbox. Unchecking it saves that choice and shows the classic windows. Checking it again, or Reset all settings, turns the modern layout back on.

The officer is the master looter when loot is set to master looter. Otherwise the officer is the raid or party leader. Out of a group, you are the officer.

Raiders see List, Loot, History, and Settings. The officer also sees Import and Rolls. The same names are on the window dropdown and on the minimap right-click menu.

- `/sk` or `/sk list` opens List
- `/sk loot` opens Loot
- `/sk rolls` opens Rolls, for the officer
- `/sk history`, `/sk settings`, and `/sk import` open those windows
- `/sk reconcile` opens List

The loot window does not open when a corpse opens. Open it with `/sk loot` or the window menu.

Minimap: left-click opens List, right-click opens the window menu, Alt-left click adds the item on the cursor and opens Rolls. Drag moves the button.

Whisper `sk` to the master looter or the raid leader for your position. Whisper `sk all` for the lists.

Names are the full first name and surname. A first name alone is not a person when more than one raider shares it.

### Starting a raid

`/sk` opens List. A new team starts on the setup page. Type the raid team name and press Enter, or click Rename. Paste the roster, or click Auto Roster. One name per line. Position and class are optional, with a normal space before the class. Continue saves that roster box as the team and drops people who were only on the previous team. Auto Roster fills the box. Continue still reads the box.

The default is one list for every item. Add another list, such as Weapons, before Continue if that gear needs its own order. In the modern layout, Continue is at the lower right until More lists is open, and then it sits under Raid teams. New list is there too.

After Continue, the officer sets status on the same window and clicks Lock raid.

### List and reconcile

Before the raid is locked, the officer sees reconcile controls on List. After lock, or for anyone who is not the officer, it is the read-only list. A raider only receives the teams and lists they are on. Lock raid sends that update in short batches, so a long raid does not dump every addon message at once.

Set a status for each person before Lock raid. Status sets the default rolls and whether a later bid can raise them. Rolls and the raise/hold checkbox can still be changed before lock. Changing status resets those defaults. Changing rolls or the checkbox does not change status.

- Present: Bid, MS, OS, and allow raise
- Bench: cannot roll, and allow raise
- Absent: cannot roll, and hold
- No-call/no-show: cannot roll, move down the number of positions set in Settings, then hold. Last place stays last
- Pug/fill on a core raider: MS and OS, hold, and they keep their stored position

Add with the Pug/fill checkbox for a true fill. They sit at the bottom for this raid and leave the list at End raid. History keeps their events.

Current Pos is the position when this reconcile pass started. New Pos is the live position and turns gold when it differs. Lock raid fills names and classes from the raid roster, then writes one history row per person. A raider in the raid who is not on the list is added as a pug.

A core raider who joins after lock gets an officer-only popup. Yes lets them bid and roll. No leaves them ineligible. Someone who was in the raid at lock and reconnects is not a late join.

### Import and export

Import takes Position, Name, and Class. Tabs, commas, semicolons, or pipes all work. A blank position is unseeded. A fully numbered list skips seeding. Merge with blank positions adds new names at the bottom of a list that already has positions. Replace with no positions starts seeding.

Export selects a Discord code block, including the ` ``` ` lines. Ctrl+C copies it. `sample-roster.csv` is a numbered 20-person example.

### Loot

Loot shows this raid only. Pending is the Waiting list, the live item, and corpse slots that meet the master looter's loot threshold. Awarded rows are the items given out this raid. Both are real item links. Mouse over a row for the tooltip.

On a pending row, pick Bid, Roll, MS, OS, or Pass before the roll starts. The roll popup uses that choice. You can change it until the roll ends.

The master looter's loot menu has SKF - Loot All and SKF - Roll.

SKF - Loot All gives the corpse to the master looter, except a slot that is already on a roll. Items at or above the loot threshold go on Waiting and stay pending until they are awarded. They stay in the loot window after the corpse closes. Items below the threshold stay off Waiting and off the pending list. Money is not listed.

SKF - Roll puts that slot on Waiting, leaves it on the corpse, and starts the roll.

Opening the same corpse again does not add another row for an item that is already waiting. A second copy in another slot is another row. Award gives the exact item that is still in a loot slot. A different suffix, or the item that later sits in that slot on the next corpse, is not given in its place.

### Rolls

Open Rolls with `/sk rolls`, the dropdown, or Alt-left click an item in loot, a bag, a chat link, or the minimap button. Shift-click an item link into the add box. Select a Waiting item and press Start. One item is live at a time. Start uses the timer from Settings. Changing the timer does not change an item that is already live.

Raiders with the addon get a popup for the choices their locked rolls allow. The popup shows the current winning line, such as `Winning: Garth, Bid`. Anyone can say `bid` in chat, `/roll 100` for MS, or `/roll 99` for OS. A popup choice replaces chat from the same person. A bid is announced as that person's position. You can change a choice until the roll ends.

A chat bid or addon roll is recorded for the person who sent it. Naming someone else in the line does not give that person the roll. A position written in chat is not applied.

The smallest bid position wins, and a bid beats MS and OS. If nobody bid, the highest MS roll wins and beats OS. If nobody bid and nobody rolled MS, the highest OS roll wins. Inside one tier, an unseeded roll beats a seeded roll, even with a worse number. Unseeded means a core raider with no list position. After that, the number decides: smallest bid position, highest MS roll, highest OS roll. List Behavior, set in Settings, decides where a winning Bid, MS, or OS moves. People set to hold keep their position.

A tie on the winning number says `Tie: ..., Re-roll.` and those people roll again. After three tied re-rolls, the officer picks the winner. An unseeded win inserts the winner at the bottom.

When the roll closes, raid chat names the same winner the Rolls window shows, such as `Winner: Garth, Bid position 1.`

Right-click a Waiting row and choose Award or Remove. Remove drops that row. Award lists everyone in the raid. Choosing a name gives that waiting item to them.

Award, Disenchant, and Cancel are on the live item. Award gives the item with master loot when that method is on and the item is still in a loot slot. Otherwise it goes to Needs Trade and the winner is asked to open trade. Canceling that trade does not deliver the item. It stays in Needs Trade. If the master looter wins an item that is already in their bags, it is not put in Needs Trade. Group loot and free-for-all do not call master loot. The award stays in Needs Trade.

Disenchant goes to Needs Trade for the assigned disenchanter and whispers them. The list does not move.

The book button on Rolls opens Award history beside that window. Click it again to close.

### List behavior

Settings has a row for Bid, MS, and OS. Each one is independent.

- Last Place goes to the bottom and does not leave an empty position. People below move up. A holder stops that move. A sole bidder goes last
- -1 swaps with the next person. Last place stays last
- Below lowest bidder sits under the lowest other bidder on that item. With no other bidder, they go last
- No Change leaves their position alone

A holder stays put. Defaults are Bid = Last Place, MS = No Change, and OS = No Change.

### Pugs

When a pug or a raider set to Pug/fill is in the raid, a high-roll contest runs before Suicide Kings. A position bid still rolls 1-100, and that roll is compared to pug MS. The higher roll wins. A plus-zero pug does not win while a position bid's roll is still missing. A pug cannot bid. Off spec stays `/roll 99` and stays out of that contest. If the pug rolls highest, the pug wins the item and gains one plus. If a core raider rolls highest, or wins a tie in a roll-off against the pug, Suicide Kings chooses which core raider gets it, and that raider also gains a plus. A pug who already has a plus sits out while anyone at plus zero, or any core bid or main spec, is on the item. Plus counts clear at the end of the raid.

A true pug does not join the list. A core raider set to Pug/fill stays a core raider and enters the same pug roll contest.

### History

History appends loot, reconcile, and late-join events, and that history stays on this character. Award history shows bid position or the winning MS, OS, or unseeded roll. The Loot window shows the same awards as item links, with who won and how. Export selects every event as a Discord code block. Import / Merge adds events whose id is not already saved and deletes nothing. It does not send those old events to the raid. Clear history is local to this character.

### Gargul

If Gargul is also installed and you are made master looter, SKF asks which one should run loot. Raiders who have both follow that choice. Starting a roll while that prompt is still up chooses SKF.

When the master looter uses SKF, Gargul's own roll announcements stay quiet, its roller is hidden, and its item clicks are blocked. A raider who only has Gargul still gets Gargul's roll window. MS and OS from that window show on the officer's Rolls window. Gargul's Pass button only closes its own window, so it does not appear as a pass. SKF does not auto-add or master-loot while Gargul is the engine.

Leaving master loot closes the prompt and stops auto-add.

Check Block Gargul roll window on Rolls so Alt-left click adds the item to SKF without opening Gargul. That block clears at the end of the raid.

### Settings

Settings is on the dropdown for everyone, after History. `/sk settings` opens it. List Behavior is at the top, then Bench, Absent, and No-call, then the rest.

List behavior, the timer, end raid, the disenchanter, auto add, boss loot announce, status defaults, and clear list stay with the officer. History, background opacity, the minimap button, and window positions stay on this character.

- List behavior for Bid, MS, and OS, as above
- Bench, Absent, and No-call: Hold, Raise, or Demote by a number of positions
- Roll timer, default 15 seconds, and countdown, default 5 seconds
- Disenchanter, saved across sessions
- Auto add items when you are master looter. This follows the game's loot threshold. There is no separate quality picker. If the game does not report a threshold, uncommon is used. An item whose quality cannot be read stays off the list
- Announce Boss Loot in Raid Chat, one item per line, for a world boss only, using that same threshold
- End raid when you have been out of the group and out of the instance for the set number of minutes. The default is 10
- Show minimap button
- Modern UI, on unless the checkbox has been saved off
- Background opacity for every SKF window on this character. It is not sent to the raid
- Reset all settings restores those values and window positions. It does not clear the list or history
- Clear list asks for confirmation and is refused while the raid is locked
- Clear history asks for confirmation and stays on this character

## Releasing

Pushing a `v*` tag builds `SuicideKingsForever-<version>.zip`, attaches it to the GitHub release, and uploads that same zip to CurseForge.

Create a CurseForge API token at https://authors.curseforge.com/#/settings/api-tokens and add it as the repository secret `CF_API_KEY`. Set `## Version:` in all three `.toc` files to the version without the `v`, then tag. The CurseForge changelog is the GitHub release notes, or the annotated tag message when the release does not exist yet. The steps are in [RELEASING.md](RELEASING.md).

# Reforged UI

**Your WoW: Forever UI, rebuilt as a Warcraft III console.**

Reforged UI replaces the bottom of your screen with the Warcraft III command console: minimap block, portrait, hero screen, action grid, inventory and chat, all set into one stone (or wood, bone, iron…) wall. A top bar adds a Warcraft III day/night clock, Blizzard's menu buttons and slots for data feeds. Every playable race gets its own console.

It works on 16:9, 16:10, 21:9 and 32:9 screens. On wide screens the console stays centred and leaves the sides free. On 16:10 it scales down to a 16:9 screen's width, so the chat area stays as wide as on 16:9.

---

## A console for every race

The theme follows your character's race automatically, and you can pick any theme yourself.

- **Human**: Warcraft III's stone and gold console
- **Orc**: Warcraft III's wood and iron console
- **Undead**: the Forsaken console (purple and green, banshee crest), or the classic Scourge console if you prefer
- **Night Elf**: Warcraft III's living wood and vines
- **Dwarf**: dark granite and riveted iron, with a forge glow ("Great Forge")
- **Gnome**: Gnomeregan machinery: steel housing, brass cogs, copper pipes and gauges
- **Tauren**: Thunder Bluff timber, coral tent hides, hexagon-painted totem posts and a kodo-head totem
- **Troll**: Darkspear poles bound in crimson rope, tiki masks, tusks and straw cones
- **Skyborne**: the Night Elf console reworked with blossom-laden foliage, wind-swirl roundels and floating wind-pylons, in one theme per faction, coloured by its class. Skyborne characters get their faction's theme, and picking **Skyborne** follows your faction.
  - **High Order** (Alliance mages): arcane violet leaves, frost-white blossoms, silver-lilac stone and pale silvered wood
  - **Windshapers** (Horde shamans): deep storm-blue leaves, ember-gold blossoms, slate stone and dark warm wood

Each theme has its own top bar, clock frame, target plate, end caps, and the frame around the damage meter, tooltips, bags and Spoken's narrator.

---

## What's on the console

**Minimap block**
- Square minimap with mouse-wheel zoom, and the zone name on its edge.
- Tracking button and mail slot.
- Three extra action slots: Reforged UI's own little bar, so every Blizzard action bar stays free for you. Bind them under Options > Keybindings > AddOns ("Minimap action slot 1-3"), or open **Quick Keybind Mode**, hover a slot and press a key.
- Addon minimap buttons are tucked into a compartment: click the bag above the map to open a flyout of them.
- A calendar button on the map's top edge shows today's date; a letter pulses on it when calendar invitations are waiting. Click it to open the calendar, hover it for what's on this week.

**Portrait and hero screen**
- Animated 3D portrait with health and power bars.
- Rest, combat, leader and PvP icons. The portrait pulses red when your health is low.
- Incoming heals show on every health bar (yours, your target's, its target's and your pet's), just like Blizzard's own frames: your own heals in bright teal, everyone else's in a darker teal, right after the current health.
- Name, level and class, plus an experience bar showing rested XP. Right-click the bar to choose its colour.
- A thin reputation bar under the experience bar for the faction you've ticked "Show as Experience Bar", in its standing's colour. Hover it for your standing and progress, click it to open the reputation panel. Don't want it? Untick **Reputation bar** in the options (or `/rui repbar off`) and the experience bar gets its full height back.
- Four stat icons, each showing main hand, off hand (block chance and value with a shield), ranged, ammo, attack power, crit chance, spell power, healing, armour, dodge chance, parry chance, resistances (all five schools in their colours), weapon skill of the main hand, off hand or ranged weapon (such as Swords 45/50; the tooltip lists all your weapon skills and Defense), defense skill, strength, agility, stamina, intellect, spirit or nothing. Pick them per class from each icon's right-click menu or the options. Hover an icon for the details of that slot.

**Target**
- By default the hero screen switches to your target, just like selecting a unit in Warcraft III: portrait, name coloured by reaction, level and type, health and power, combo points and cast bar.
- Prefer seeing both at once? Switch to **wall plate** mode. A small portrait arch with the target's details then stands on the console wall, fully solid so the world never shows through it.
- Want the wall plate somewhere else? Hold Shift and drag it (out of combat), or drag it in **Edit Mode**, where it shows even without a target. Its cast bar and combo points go with it, the target of target stands beside it, and the target's buffs and debuffs move above it after a reload. **Wall plate size** in the options (or `/rui plate size 120`) makes it 50-150% as big, **Mirror wall plate** (or `/rui plate mirror on`) turns it round so its portrait is on the right, and `/rui plate reset` puts it back on the wall.
- Rare, elite and boss targets stand out: a dragon wraps around the portrait, its claws gripping the frame and the end of the health bar. Gold with wings for elite, silver for rare, silver with wings for rare elite, and the gold one for a boss along with a red **Boss** tag. The same word is coloured in the level line. Prefer the old small **Elite** / **Rare** tag over the portrait? Untick **Dragon on rare and elite targets** (or `/rui dragon off`). The target bars carry the tag on their top edge and a coloured mark after the level (R, +, R+).
- Your threat on the target at a glance, the same percentage as in its tooltip: a small number at the top of the portrait (and on the target bar's top edge) while you're on its threat list, grey, yellow, orange or red like the game's threat warnings, red when you have aggro. It goes away when you leave combat. Don't want it? Untick **Show threat on target** in the options (or `/rui threat off`).
- The target's cast bar works on players and creatures alike: gold while it casts, a draining green bar while it channels, with the spell's name inside.
- The target's target appears as a small Warcraft III unit icon in your theme's frame. A gem on its corner shows who it is: red, yellow or green by reaction, blue when it's you, and crossed swords when an enemy has you targeted.
- The target's buffs and debuffs show next to it (above the plate in wall plate mode). They work in combat too: they're Blizzard's own aura icons, placed for you through the **Reforged UI** Edit Mode layout. After switching between swap and wall plate, reload when asked so they move along. If they ever sit in the wrong spot, the chat tells you why a few seconds after login (usually another Edit Mode layout is active, or a reload is due), and `/rui auras` shows where they are.
- Want them somewhere else? Open **Edit Mode** and drag the **Target Frame**: the buffs and debuffs stay wherever you put them. Switching between swap and wall plate puts them back in that display's place (move them again if you like), and `/rui auras reset` does too.
- Icons too small? Drag **Target aura size** in the options (or type `/rui aurasize 150`) to make them up to twice as big. They grow only as far as still fits on the wall beside the target's target.
- Want the buffs first? Tick **Target buffs first** in the options (or type `/rui buffsfirst on`): the target's buffs sit on the bottom rows, right on top of its portrait, and its debuffs come after them, on every target. Normally the game puts an enemy's debuffs first. With it on you also see other players' debuffs on enemies, not just yours.
- Want the target's health closer to the action? Turn on the **target bar** in the options (or `/rui targetbar on`): a small bar with the target's name, level, health and power, and its cast bar just underneath while it casts. Hold Shift and drag it anywhere (out of combat), or move it in Edit Mode. Its health turns red at your HP warning threshold. It works alongside either target display.
- Want the target's target in a window like that too? Turn on the **target of target bar** (or `/rui totbar on`): the same window with its name, level, health and power, placed on its own. Put both wherever suits you, for example on the right over your bags, together with the buffs and debuffs (the **Target Frame** in Edit Mode).
- Hard to read? Drag **Target bar size** in the options (or type `/rui barsize 150`) to make both bars up to twice as big. Each stays where you put it.

**Pet**
- Your pet gets its own unit icon beside the target's target, in your theme's frame: name, portrait, health and power (focus, mana or energy).
- Hunters see their pet's happiness on the portrait. Hover it for the details: damage, whether it's gaining or losing loyalty, and its diet.
- The pet's buffs and debuffs stand above its name, debuffs nearest.
- Left-click targets your pet, right-click opens its menu. **Shift-drag** moves the icon anywhere (out of combat); `/rui pet reset` puts it back.

**Action grid**
- Action bars 1–3, twelve slots each.
- These are Blizzard's own buttons, so bindings, paging, cooldowns and proc glows all work as normal. Icons show in full, in Warcraft III's steel button frame.
- Rather arrange the bars yourself? Turn on **Let Edit Mode place action bars 1-3**: they start over the grid and you can then move, resize and reflow them in Edit Mode like any bar.
- Stance, aura and form buttons stand on the wall above the grid. Want them elsewhere? Open **Edit Mode** and drag the row by its outline; `/rui stance reset` puts it back. Using another action bar addon for them? Tick **Leave stance buttons to my bar addon** in the options (or `/rui stance off`, then reload) and that addon, or Blizzard's own stance bar in Edit Mode, places them. With Dominos this happens by itself. Never click them (say, a warrior on key bindings)? Tick **Hide stance buttons** (or `/rui stance hide`): they turn invisible and click-through, and their key bindings still work.
- **Totem timers** stand at the other end of that wall: each active totem's icon with a countdown sweep and the time it has left (in combat, where the game keeps totem timings hidden from addons, the time still counts down, in plain seconds). No timer on a totem? `/rui totems` shows what the game reports for each slot. Hover one for its tooltip, **right-click to cancel it**, in combat too, no macro or extra spell needed. Want them elsewhere? **Shift-drag** a totem (out of combat) or drag the row in Edit Mode; `/rui totems reset` puts them back.
- The pet bar starts just above them (in their place, for classes without stances), clear of the chat. Move and resize it in Edit Mode.

**Inventory**
- Your bags in the 2×3 inventory, each with its free slots, plus the classic key ring button on the wall beside them.
- Clicks go through Blizzard's bag buttons, so bag addons like **BetterBags** open as usual.

**Chat area**
- Your main chat window sits in the black panel at the right end of the console.
- Two sliders in the options size it: **Chat height** raises the chat area, and **Chat width** makes it wider on screens too narrow for the full chat area by scaling the console down a little more.
- Prefer it elsewhere? Turn on **Let me move and resize the chat window**, then drag and resize it as you like.

**Top bar**
- The **day/night clock** in the middle, with Blizzard's menu buttons either side of it. A capsule under it shows the time, so you can read it without hovering: server or local time, on a 24 or 12 hour clock, or hidden, from the options.
- Rather not have it? Tick **Hide top bar** in the options (or type `/rui topbar off`): the menu buttons move to just above the minimap, beside the addon button drawer, with the time capsule on top of them (move it wherever you like in Edit Mode, or Shift-drag it), and your buffs move up to the top edge of the screen.
- **Data broker slots** (LibDataBroker) out to the screen edges. Gold (in gold, silver and copper coins), bag space and durability are filled in by default; hover the gold to see every character's gold, with Horde and Alliance listed and totalled apart (gold can't cross factions). Characters aren't grouped by realm or ruleset any more: Forever no longer tells addons which server you're on, so each character shows once under its faction (characters saved twice by older versions are merged). Deleted or renamed an old character? Take it out of the list on the **Top bar and minimap** options page (pick it under Gold tooltip, press Forget), or type `/rui gold` to see them numbered and `/rui gold forget <number or name>`. A **Ping & FPS** feed shows your world latency on the left of its slot (green, yellow or red) and your framerate on the right; hover it for home latency and bandwidth. A **Zone** feed shows where you are, coloured by PvP status like the minimap's. A **Calendar** feed shows what's on now (holidays, events) or the next thing coming up, and any invitations waiting; hover it for the whole week, click it to open the calendar. A **Reputation** feed follows the faction you've ticked "Show as Experience Bar" and shows your progress through its standing (2,300 / 6,000); right-click it to show the faction's name, your standing or what's left to the next standing instead (it remembers your choice). Hover it for all of that plus what you've gained this session, click it to open the reputation panel. A **Loot** feed shows your group's loot method (Free for All, Round Robin, Group Loot, Need before Greed, Master Looter) and, where it matters, the loot threshold in its rarity colour (Group Loot Uncommon); hover it for what the method means, the threshold and who the master looter is. If you lead the group, right-click it to change the method, the master looter or the threshold. Out of a group it just says Solo. Right-click an empty slot (Alt-right-click a filled one) to show any feed from your other addons, or one of the game's own panels: character, spellbook, talents, skills, quest log, social, guild, world map, game menu and the rest your client has. Panels show by name in the theme's menu font; click one to open it, in combat too.

**Damage meter**
- The game's built-in damage meter wears your theme: the top bar's trim around each window, a dark inset, the theme's rail under the header and every bar, and Warcraft III's bar texture and font. The breakdown window that opens on click matches.
- It follows your theme as you switch, and you still move and size the meter in Edit Mode.
- It comes as a separate addon in the same download, **Reforged UI: Damage Meter**. Untick it in the addon list if you'd rather keep Blizzard's look or use another meter.

**Tooltips**
- The game's tooltips wear the same frame as the damage meter: the top bar's trim all round and a dark inset in your theme's colour, with a unit's health bar tucked inside. Item links you click open in a matching frame, and so do the comparison tooltips beside them. They follow your theme as you switch.
- Prefer Blizzard's tooltips, or another tooltip addon? Untick **Themed tooltips** in the options (or `/rui tooltips off`).

**Bags**
- Your bag windows wear your theme too: the top bar's trim around each bag, a dark inset, the theme's rail under the title, and the bag's icon in Warcraft III's steel button frame on the corner. Click the icon for Blizzard's bag menu as before.
- Using **BetterBags**? Pick the **Reforged UI** theme in BetterBags' settings and its bag, bank and option windows match, following your theme as you switch. Without BetterBags installed, that part simply stays off.
- On **BetterBags Next**, BetterBags' new full-height bags? Pick **Reforged UI** in its theme list too: your bags in the theme's dark inset, its trim down the side facing the middle of the screen (all round a small bag), gold titles and your race's own particles (gold stars of the Light, orc embers, night elf wisps, forge sparks and more), following your theme as you switch.
- It comes as a separate addon in the same download, **Reforged UI: Bags**. Untick it in the addon list to keep your bags as they were.

**Spoken narrator**
- Using **Spoken**, the addon that reads quests, gossip, places and books aloud? Pick the **Reforged UI** narrator style in Spoken's settings (Spoken offers it the first time you have both): the narrator window wears your theme, with the top bar's trim around it, the speaker's name in the theme's colours, Spoken's captions and controls inside and a reading bar along the bottom.
- Tick **Frame follows the speaker's race** in Spoken's settings and every line is framed in its speaker's race's theme instead: an orc's in the Orc theme, a night elf's in the Night Elf theme, whatever theme you wear. Lines with no speaker keep yours.
- Drag the window anywhere; Spoken's settings also size it and lock it in place.
- It comes as a separate addon in the same download, **Reforged UI: Spoken**. Without Spoken installed it does nothing; untick it in the addon list to keep Spoken's own narrator windows.

---

## Works with your other addons

Reforged UI themes or makes room for these addons. None of them is needed; each part simply stays off without its addon.

- **Spoken**: a Reforged UI narrator style, in your theme or your speaker's (Reforged UI: Spoken).
- **BetterBags** and **BetterBags Next**: a Reforged UI theme in BetterBags' theme lists for the bag, bank and option windows (Reforged UI: Bags).
- **Dominos**: with Dominos loaded, it places the stance buttons and Reforged UI leaves them to it.
- **LibDataBroker** feeds: any addon's data broker feed can go in a top bar slot, and Reforged UI's own feeds (gold, bag space, durability, ping and FPS, zone, calendar, reputation, loot) show in other broker displays too.
- **Minimap button addons**: their buttons are tucked into the addon button drawer above the minimap, while map pins from addons like HandyNotes, GatherMate and TomTom stay on the map.
- **BugSack** and **BugGrabber**: catch Reforged UI's errors for bug reports.
- The game's own **damage meter**, **tooltips** and **bags** wear your theme too (Reforged UI: Damage Meter, Reforged UI: Bags, and Reforged UI itself).

---

## Edit Mode

The first time each character logs in, Reforged UI creates an Edit Mode layout called **"Reforged UI"** and switches to it. It's a copy of your current layout with these changes:
- The cast bar is above the console.
- Party frames use the raid-style frames, with class colours, power bars, debuffs, aggro highlight and incoming heals turned on.
- The target frame is placed so its buff and debuff icons sit next to the target display.
- Your buffs and debuffs start in the top-right corner, just below the top bar (or at the very top with the top bar hidden).
- The pet bar starts on the console wall, just above the stance buttons (in your other layouts too, unless you've moved it).
- The leave vehicle button (also the flight path "request stop" button) starts just above the minimap's top-left corner (in your other layouts too, unless you've moved it). It's the same spot for all your characters, so switching characters or relogging doesn't move it again.
- The durability figure (the armour man that shows when your gear is damaged or broken) starts just above the right end of the console, above the chat, instead of out at the screen's right edge (in your other layouts too, unless you've moved it). Move it in Edit Mode as you like.

When Reforged UI changes the layout it offers a quick reload, so Blizzard's frames pick the change up cleanly. It moves each frame out of its default place only once per layout, so if you put one back, it stays there and you won't be asked again at every login.

Frames that Edit Mode manages (buffs and debuffs, pet bar, cast bar, focus, party, quest tracker…) stay wherever Edit Mode puts them. Move them in Edit Mode, and switch layouts any time. On a layout other than **"Reforged UI"**, though, Reforged UI doesn't place the target's buffs and debuffs for you, and only moves the others out of their default place: anything else sits wherever that layout has it, so move it yourself in Edit Mode. The chat reminds you a few seconds after login and when you close Edit Mode on another layout. In gamepad mode it stays quiet, since Edit Mode only offers gamepad layouts there.

---

## Getting started

1. Install the addon, then **fully restart the game** the first time. A `/reload` isn't enough for new addon files.
2. That's it. Your race's theme, the action bars and the Edit Mode layout are set up automatically.
3. Optional: arrange the focus frame and anything else around the console in Edit Mode.

## Options

All options live in the game's own options, under **Options → AddOns → Reforged UI**, laid out on tidy pages like the game's: click the **cogwheel** in the bottom-right corner of the chat area or type `/rui config` to open them. Every page has a **Defaults** button.
- **Reforged UI**: theme, UI size (70-100%, also `/rui size 85`), UI scale, console transparency (fades the console's art so the world shows through while buttons, icons, text and the portrait stay solid), themed tooltips and hiding the options cogwheel (also `/rui cog off`)
- **Hero screen**: health and power as percentages, low-health warning threshold, portrait position and zoom, the four stat icons and the reputation bar
- **Target**: hero screen or wall plate, target aura size (100-200%, also `/rui aurasize 150`), target buffs first (also `/rui buffsfirst on`), your threat on the target (also `/rui threat off`), the rare and elite dragon (also `/rui dragon off`), the target of target icon (also `/rui tot off`), wall plate size (50-150%, also `/rui plate size 120`) and a mirrored wall plate (also `/rui plate mirror on`), and movable target and target of target bars with their size (100-200%, also `/rui barsize 150`)
- **Action bars**: hiding the grid texture, letting Edit Mode place action bars 1-3, and the stance buttons
- **Chat**: chat width and height, input above the chat, moving and resizing the chat window yourself
- **Top bar and minimap**: hiding the top bar, the time under the clock (server, local or hidden, 24 or 12 hour) and the zone text position

## Commands

```
/rui config                      open the options
/rui cog on|off                   show or hide the options cogwheel in the chat area
/rui theme <name>|auto           pick a theme (auto follows your race)
/rui target swap|plate           target on the hero screen, or a plate on the wall
/rui plate reset                 put the wall plate back on the wall (Shift-drag or Edit Mode moves it)
/rui plate size 50-150           the wall plate's size, in %
/rui plate mirror on|off         turn the wall plate round, portrait on the right
/rui pet reset                   put the pet icon back beside the target's target
/rui totems reset                put the totem timers back on the wall
/rui totems                      show what each totem slot reports, if a timer doesn't show
/rui repbar on|off               the reputation bar under the experience bar
/rui tooltips on|off             tooltips in the theme's frame, like the damage meter
/rui targetbar on|off|reset      a movable target health bar (reset puts it back in place)
/rui totbar on|off|reset         the same for the target's target
/rui barsize 100-200             both bars' size, in %
/rui aurasize 100-200            target buff and debuff icon size, in %
/rui auras reset                 put the target's buffs and debuffs back after moving them in Edit Mode
/rui buffsfirst on|off           target buffs first, debuffs after them
/rui threat on|off               your threat on the target, over its portrait
/rui dragon on|off               a dragon around rare and elite targets' portraits, or their tag
/rui feeds                       list data feeds, game panels and top bar slots
/rui slot <number> <feed>|none   put a feed or game panel ("quests", "map") in a top bar slot
/rui size 70-100                 console and top bar size, in %
/rui scale 0.5-1.5               top bar scale
/rui layout auto|16:9|21:9|32:9  top bar layout
/rui topbar on|off               show or hide the top bar
/rui clock reset                 put the time back above the minimap
/rui status                      show current settings
/rui reset                       reset settings
```

Theme names: `human`, `dwarf`, `gnome`, `nightelf`, `highorder`, `windshapers`, `skyborne`, `orc`, `tauren`, `troll`, `forsaken`, `undead`.

---

## Good to know

- Blizzard's player and target frames are replaced by the console. The focus frame is left to Edit Mode.
- In combat this client doesn't let any addon read a target's auras. That's why Reforged UI uses Blizzard's own aura icons for the target: they keep working when the fighting starts.
- Names in Korean, Chinese or Cyrillic show properly. The console's font only has Latin letters, so the game's own fonts fill in the rest.
- The three slots beside the minimap use action slots 109-111 (133-135 on druids): pages only druids (moonkin form) or shamans (totem bar) use. If another bar addon shows those pages, you'll see the same actions there.
- Updating from 1.11 or older: those slots used to be Action Bar 8. On each character's first login, their actions and keys move to the new slots and Action Bar 8 goes back to off, ready for your own use.

## Bugs and suggestions

Found something off? Please report it with a screenshot, your screen resolution and theme, and any error text (BugSack makes this easy).

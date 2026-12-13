# LeanPad controller bindings, slash commands and troubleshooting

[LeanPad](../README.md) · [Player guide](player-guide.md) · [Settings](settings.md) · [Button map and help](reference.md)

[Default layout](#default-layout) · [Common actions](#common-actions) · [Commands](#commands) · [WoW Forever](#wow-forever) · [Troubleshooting](#troubleshooting)

## Default layout

![Default layout · Xbox and PlayStation](images/label-map.png)

![The default layout on an Xbox pad. The table below lists the same buttons.](images/default-layout.png)

Slots in the first action column use Bar 1. On a PlayStation pad, A, B, X and Y are Cross, Circle, Square and Triangle. LB, LT, RB and RT are L1, L2, R1 and R2. View and Menu correspond to Create and Options.

| Button | On its own | With LT | With RT | With LT + RT |
| --- | --- | --- | --- | --- |
| D-pad up | Slot 5 | Bar 2, slot 1 | Bar 3, slot 1 | Bar 4, slot 1 |
| D-pad right | Nearest enemy | Bar 2, slot 2 | Bar 3, slot 2 | Bar 4, slot 2 |
| D-pad down | Slot 6 | Bar 2, slot 3 | Bar 3, slot 3 | Bar 4, slot 3 |
| D-pad left | Previous enemy | Bar 2, slot 4 | Bar 3, slot 4 | Bar 4, slot 4 |
| Y | Slot 2 | Bar 2, slot 5 | Bar 3, slot 5 | Bar 4, slot 5 |
| B | Interact | Bar 2, slot 6 | Bar 3, slot 6 | Bar 4, slot 6 |
| A | Jump | Bar 2, slot 7 | Bar 3, slot 7 | Bar 4, slot 7 |
| X | Slot 1 | Bar 2, slot 8 | Bar 3, slot 8 | Bar 4, slot 8 |
| LB, RB | Slots 3, 4 | Bar 2, slots 9, 10 | Bar 3, slots 9, 10 | Bar 4, slots 9, 10 |
| Left stick click | Auto-run | Bar 2, slot 11 | Bar 3, slot 11 | Bar 4, slot 11 |
| Right stick click | Gamepad cursor | Bar 2, slot 12 | Bar 3, slot 12 | Bar 4, slot 12 |
| View | Bags | World map | Character | Collections |
| Menu | Game menu | Spellbook | Talents | Quest log |

## Common actions

These use the default layout. The NPC and pop-up rows need the *Dialogue* settings on.

| To | Press |
| --- | --- |
| Talk, loot, or open a door or chest | B, on the nearest one |
| Click something on screen | Right stick click for the cursor, then A or B for left or right click. Click the stick again to hide it |
| Close everything that's open, like Esc | Menu. Press it again for the game menu |
| Answer an NPC or a quest | A to select or accept, B to leave or decline, the D-pad to choose, LB and RB to scroll |
| Pick a quest reward | D-pad to it, then A |
| Answer a pop-up, the dungeon queue or a ready check | Follow the displayed A, B, X and Y prompts from left to right |
| Release your spirit | A. Recap is on B |
| Change a button | `/lp`, press the button, then *Change action*. Hold a layer button first for its layer |
| Go back to the layout before the last reset | `/lp undo` |
| Go back to the controls from before LeanPad | `/lp restore`. Play style settings can remain |

## Commands

| Command | What it does |
| --- | --- |
| `/lp` | Open or close the controller editor |
| `/lp settings` | Open the settings |
| `/lp setup` | Check input, bindings and required bars |
| `/lp practice` | Inspect combinations with editing locked |
| `/lp sba` | Preview suggestions for empty controller buttons and undo individual placements |
| `/lp edit` | Preview layouts and arrange the crossbar |
| `/lp profile <name>` | Switch to a profile |
| `/lp party ring`, `/lp party dpad` or `/lp party off` | Party targeting on the right stick or D-pad, or off |
| `/lp undo` | Bring back the layout from before the last reset |
| `/lp restore` | Bring back the controls from before LeanPad |
| `/lp perf` | Print LeanPad's CPU cost |

You can use `/leanpad` instead of `/lp`. For example, `/lp profile Controller 1` switches to a saved profile named Controller 1. Review [profile switching and recovery](settings.md#profiles-and-recovery) before changing layouts.

## WoW Forever

Install under `World of Warcraft/_forever_/Interface/AddOns/LeanPad/`. Retail uses `_retail_` instead. Settings and profiles are separate.

In **Options → Gameplay → Gamepad (Alpha)**, choose whether to keep **Enable Gamepad UI**. B or Circle on LeanPad's reminder keeps Blizzard's UI on and dismisses future reminders. If you turn it off, LeanPad offers its standard layout.

| | Gamepad UI off | Gamepad UI on |
| --- | --- | --- |
| Spells on A, B, X and Y on the Base layer | Yes | No, Blizzard keeps those four |
| Spells on the bumpers, stick clicks, View and Menu | Yes | No, commands only |
| Commands such as map or bags on the LT and RT layers | Yes | No, spells and macros only |
| Clicking the crossbar with the mouse | Every view | The Base layer only in views that swap as you hold a layer button |
| Answering quests with the pad | LeanPad's dialogue window | Blizzard's own |
| Blizzard's radial menus, controller menu navigation and group targeting | No, use the cursor for windows | Yes |

With the Gamepad UI on, the Base, LT, RT and LT + RT layers are Blizzard's top, left, right and bottom gamepad bars, and LeanPad's crossbar stands in for them. Use the page selector to edit another gamepad page. Resetting gamepad buttons in this mode restores the buttons LeanPad changed and leaves bar contents in place.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| No prompt or no response | Open `/lp setup`. In **Device**, check input and active pad. Reconnect the controller. To reopen the layout choice, use **Choose layout** on standard bars. |
| Buttons keep changing | Disable ConsolePort and other addons managing the same bindings. Check account versus character bindings in WoW. |
| WoW says bindings changed | **Use saved bindings** puts back LeanPad's last known layout. **Keep WoW bindings** accepts the current one. Check the binding set before choosing. |
| Wrong symbols | Set **Device → Button labels** to Xbox or PlayStation. |
| A button is empty | **Empty slot** means there is a destination but no action. Fill it in **Review buttons**. **Not bound** means you need a binding in `/lp`. |
| A spell works on one bar but not another | Inspect the layer and slot in `/lp`. Check [required bars and ElvUI numbering](player-guide.md#action-bars-and-layers). Leave vehicle or temporary bars before editing. |
| No suggestion for a button | The assistant needs a free, enabled, unshared slot and an eligible spell. Check for assigned or skipped spells. Use the editor for macros. |
| No form selector | Retail shows the picker after learning another action page. Enter a form that changes bars once. Characters without alternate pages do not need it. |
| Cursor stays hidden or clicks fail | Check the cursor toggle, automatic display and distinct left and right clicks in [Cursor](settings.md#cursor). |
| A layout change went wrong | See [the recovery table](settings.md#profiles-and-recovery). Crossbar Cancel, spell Undo and `/lp undo` affect different things. |
| Blizzard opens a quest window | Enable LeanPad conversations in Dialogue. Combat and Forever's native Gamepad UI use Blizzard's windows. |
| A confirmation disappeared | Combat closes editing. A controller change or spec switch refreshes the assistant. Recheck the destination out of combat. |

[Report a problem](https://github.com/tamuir/LeanPad/issues/new/choose) with your game edition, LeanPad version, controller, action bar addon, button combination, expected action and actual result. Include the first Lua error if available. Crop chat and identifying details from screenshots.

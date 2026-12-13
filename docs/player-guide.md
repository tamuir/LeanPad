# Set up a controller in World of Warcraft with LeanPad

[LeanPad](../README.md) · [Player guide](player-guide.md) · [Settings](settings.md) · [Button map and help](reference.md)

Start out of combat. If you're new to LeanPad, [install the addon](../README.md#set-up-your-controller-in-wow) and connect a controller that WoW recognizes. On [WoW Forever](reference.md#wow-forever), decide whether to keep Blizzard's Gamepad UI before choosing a layout.

## First login or returning character

Open `/lp setup`. The guide reads your current character, specialization, controller and bindings. You can also assign **Open LeanPad setup** in WoW Key Bindings. A returning character may go straight into the game without a setup prompt.

![Character check showing input on, required action bars enabled and the empty slots on each layer](images/character-setup.png)

**Already have bindings?** Choose **Keep my layout** to enable input and leave them in place. For a fresh start, choose **Choose layout** and select LeanPad defaults. Defaults replace your gamepad bindings, set up the triggers, cursor clicks and soft targeting. Check the editor footer for account or character scope. Use `/lp undo` to restore the previous layout after a reset.

## Action bars and layers

A **binding** connects a button to a command or bar slot. A **layer** is the set of bindings you get while holding a modifier. The **crossbar** shows those actions on screen. Hiding the crossbar is safe if you use another HUD. Disabling a required WoW bar can stop a button working.

| Default layer | Xbox | PlayStation | WoW bar for spells |
| --- | --- | --- | --- |
| Base | No trigger | No trigger | Action Bar 1 |
| Layer 1 | LT | L2 | Action Bar 2 |
| Layer 2 | RT | R2 | Action Bar 3 |
| Both | LT + RT | L2 + R2 | Action Bar 4 |

For example, **LT + A** on Xbox and **L2 + Cross** on PlayStation both point to Bar 2, slot 7 on the [default layout](reference.md#default-layout). A custom layout can spread one layer across several bars. The screenshot above uses L1 and L2, so follow your own **Button layers** table.

- **Blizzard bars.** Choose **Review fix**, read the proposed changes and enable the listed bars. Cancel is selected first. If you see **Open Action Bars**, go to **Options → Gameplay → Action Bars** and enable the listed bars manually. Return to Setup to check again.
- **ElvUI, Dominos or Bartender4.** Check visibility in that addon. With ElvUI's usual numbering, Blizzard Bars 2, 3 and 4 correspond to ElvUI Bars 6, 5 and 3. Verify the underlying slot in `/lp`, especially if you've changed paging.
- **Undo bar setup.** This offers to turn off bars the guide enabled for this character. A bar you later disable yourself drops out of the undo list. Turning a bar off can disable its buttons.
- **Ready to play.** Empty positions, cursor shortcuts and a different targeting preference are optional. If a spell is unknown, select **Review buttons** and inspect it in the editor.

## Controller navigation

| Task | Xbox | PlayStation |
| --- | --- | --- |
| Move through a list | D-pad Up or Down | D-pad Up or Down |
| Select or go back | A or B | Cross or Circle |
| Enter a submenu or return | D-pad Right or Left | D-pad Right or Left |
| Open Actions in the editor | View | Create |
| Switch Settings sections | LB or RB | L1 or R1 |
| Check cursor from Setup on Retail | X | Square |
| Start practice from Setup | Y | Triangle |
| Close the window | Menu | Options |

The D-pad switches from the gamepad cursor to button navigation. In Setup, B or Circle opens bindings. Blizzard panels and text entry may require the cursor or a keyboard.

## Smart Binding Assistant

**Start with a button.** In Setup choose **Review buttons** and select an empty slot, or open `/lp sba` and choose **Find empty buttons**. Search by layer, key, bar or slot, for example `slot 4`. Select a spell for that exact position. **Inspect in editor** opens other types of actions. Unbound buttons and positions the assistant cannot fill open in the editor.

**Start with a spell.** In `/lp sba`, select an ability or open **General abilities**. Search by part of its name. The center shows the recommended combination and bar slot. Move right or select the spell to enter the placement controls.

![Mind Freeze offered on an empty Triangle position with the placement controls beside the controller](images/binding-assistant.png)

1. **Choose a position.** In placement, use X and Y or Square and Triangle to cycle through open positions. You can also select **Choose another button** or click a free position on the drawing.
2. **Adjust suggestions.** *Use frequently* favors face buttons and fewer held buttons. *Use occasionally* leaves simpler combinations free. The initial choice uses spellbook category, targeting type and spec role. LeanPad does not record casts. Choices last for this UI session on the same spec, profile, binding set and page. [Easy reach](settings.md#accessibility) applies to all spells.
3. **Check the destination.** Choose **Review placement**. Cancel goes back. **Add spell** changes that WoW slot for every shortcut that uses it. LeanPad checks the destination again before placing anything.
4. **Continue or stop.** Read the result beneath the controller. **Next** previews another spell while suggestions and slots remain. **Skip** hides a spell until **Show skipped spells** or a reload. **Finish and practice** lets you try the buttons with editing locked.
5. **Undo a placement.** Choose **Undo** beside the spell and then **Undo placement**. You can reopen the assistant during the same UI session. The profile, specialization, binding set, page and destination must still match.

![Review placement showing the exact action bar and slot with Cancel selected before Add spell](images/placement-review.png)

### Find a spell you already use

Choose **Find assigned spells**. Search by spell, button or layer. In the assigned and empty lists, X and Y or Square and Triangle filter by exact layer. The search stays active as you switch. The shoulders page through long lists. **Review duplicate spells** shows multiple direct mappings of the same spell, which can be intentional.

The assigned count includes each directly mapped spell ID once. LeanPad does not inspect macro contents. Suggestions skip occupied slots, shared controller slots, disabled bars, layer keys and temporary action bars. Switching specialization or reconnecting a controller refreshes the list and dismisses an open review.

## Controller editor

![Controller editor · /lp](images/label-editor.png)

![A custom DualSense binding with Circle selected and other layers listed below](images/controller-editor.png)

`/lp` opens a drawing of your pad. Press a button or click its label to trace the connection in gold. Hover over another button or label to preview its assignment without changing the selection. The bottom panel shows your selected action, its location and up to three other layers.

Click another layer in the bottom panel to inspect that same button on the new layer. With a controller, press View or Create and choose *Compare layers*. The list opens on the current layer. Use the D-pad to highlight a layer and A or Cross to switch to it. Switching layers leaves bindings unchanged. In Practice, the rows are read-only.

If you want the pointer back after navigating with the D-pad, press View or Create and choose *Use cursor*. This only affects the current session in the editor. Closing the editor outside combat restores the previous cursor mode.

Choose *Change action* to browse spells, macros, bar slots or commands. The button, layer and current action stay visible while you browse.

In *Spells*, choose a spellbook tab or use the D-pad to browse *Assigned* and *Unassigned*. Each list is alphabetical. To search across tabs, click *Find spell* and type part of a name. Clear the field to return to the categories.

The right column shows one controller combination for each directly assigned spell. *Current* marks the spell on the selected button. The picker checks the controller layers on the page you are editing. It skips passive and off-spec spells and does not look inside macros.

Review the destination before choosing *Apply change*. *Back* returns to the same results and *Cancel* closes the picker. Dragging a spell directly onto the controller skips the review.

On Retail, Base follows your current action page. The held layers normally stay the same. Switch into a form once to teach LeanPad its action page. The *Base* picker appears when you have a form page to edit and lets you set it up without shifting again.

<details>
<summary>Which bar slot does a spell go to?</summary>

In the regular editor, a button that already has a slot keeps it. For an unassigned button, LeanPad looks for an empty slot on the layer's own bar first, then Bars 5–8, then the remaining bars. It skips disabled bars and slots another pad button uses. If every enabled bar is full, enable another in *Options > Gameplay > Action Bars* or pick a slot yourself under *Change action > Bar slots*.

</details>

To inspect Menu, Options, View or Create without triggering the editor shortcut, open **Actions** and choose **Select** for that button. **Edit layers** changes which buttons you hold. Review any conflicts first.

## Arrange actions

In `/lp`, select a button with a spell, item or macro, then choose *Arrange actions* on the right or from View / Create. **Move** leaves the original slot empty. **Copy** keeps the original. Both offer empty destinations only. **Swap** exchanges two different actions. Select a destination to review the before and after for both slots. Cancel is selected first.

These changes affect the underlying WoW action slots wherever they appear, including keyboard shortcuts and other bar displays. They leave key bindings alone. LeanPad excludes disabled Blizzard bars, slots shared by several controller combinations, temporary bars and unidentified actions.

Open *Arrange actions* again to undo the most recent change during this UI session. The same specialization, profile, page, binding set and unchanged slot contents are required. If WoW declines a change, check both slots and the cursor before trying again.

## Practice

![Practice mode · /lp practice](images/label-practice.png)

![Practice mode showing one press of Circle and Death Grip on Action Bar 1, slot 5](images/practice-mode.png)

Open `/lp practice` out of combat or press Y or Triangle from the setup guide. Try a face button, then hold a layer button and press it again. Check the highlighted button, press count, combination and action. The last combination stays visible after release. Practice locks editing and uses your current action page. Menu or Options returns to setup if you started there, or closes standalone practice. Combat, a detected pop-up or a LeanPad conversation interrupts practice.

[Configure the crossbar, targeting and accessibility →](settings.md)

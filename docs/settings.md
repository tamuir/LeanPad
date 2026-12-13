# LeanPad settings and crossbar customization

[LeanPad](../README.md) · [Player guide](player-guide.md) · [Settings](settings.md) · [Button map and help](reference.md)

Open `/lp settings` outside combat. Use LB and RB or L1 and R1 to switch sections. D-pad Up and Down highlight controls and show help on the left. Select with A or Cross. Most changes apply immediately. The shoulder buttons remember your place in each section until you leave Settings.

[Device](#device) · [Targeting](#targeting) · [Cursor](#cursor) · [Crossbar](#crossbar) · [Dialogue](#dialogue) · [Accessibility](#accessibility) · [Recovery](#profiles-and-recovery)

## Device

![Device settings showing PlayStation labels and custom L1 and L2 layer buttons](images/settings-device.png)

- **Gamepad input** turns WoW controller support on or off. **Active pad** limits input to one device or accepts all connected controllers.
- **Button labels** normally follows the active device. Choose Xbox or PlayStation if the symbols look wrong. This changes the labels without rebinding buttons.
- **Layer buttons** act as Shift, Ctrl and optionally Alt. A layer button switches the actions on other buttons. It loses its own bindings, so review conflicts before accepting. Layer 3 is optional. Check [your action bars](player-guide.md#action-bars-and-layers) after changing layers.

## Targeting

![Targeting settings with the Tank preset and independent enemy, friend, interaction and party controls](images/settings-targeting.png)

Choose **Keep my own settings** to stop applying presets. This leaves your current values in place. **Auto** follows specialization changes. On Forever, choose Tank or Healer manually if Auto doesn't match your role.

| Preset | When to use it |
| --- | --- |
| Tank | Face the camera direction while moving in combat. |
| Melee | Turn to run when pulling back and aim in a narrower arc. |
| Ranged | Use a wider enemy targeting arc. |
| Healer | Move freely and enable friendly soft targeting. |

**Enemies**, **Friends** and **Interact** control when WoW can aim at nearby targets or objects. If you want to adjust these by hand, select **Keep my own settings** first so a preset won't reapply on login.

### Party targeting

Hold a button and push a direction to target a party member, on the right stick or the D-pad. A ring names who is where. It needs a third layer button, which is unset by default:

1. In `/lp settings` under *Device*, choose a button for *Layer 3, acts as Alt*.
2. Under *Targeting*, set *Party targeting* to the right stick or D-pad. If a required button already has a different binding, the preset stops before making changes.

Up, right, down and left correspond to party members 1–4. Click the right stick in ring mode or press A or Cross in D-pad mode to target yourself. Choose **Off** to remove the preset.

## Cursor

![Cursor setup showing missing click bindings and the Use cursor defaults shortcut](images/settings-cursor.png)

With the default layout, click the right stick to toggle the cursor. A or Cross left-clicks and B or Circle right-clicks. If you kept a custom layout, bind **Toggle gamepad cursor** in Key Bindings or enable **Show when windows open**. Choose different buttons for left and right clicks.

- **Speed** changes pointer movement. **Start position** sets an offset from the screen center. Use **Pick** to select a point or clear both fields for the default.
- **Hide cursor** controls whether character movement or either stick dismisses the pointer. **Use touchpad** enables supported touchpads.
- On Retail, X or Square in Setup opens Cursor. With the cursor off, press it again to run the shortcut shown. **Test cursor** uses your existing choices. **Use cursor defaults** replaces click settings and enables automatic display. It leaves gameplay bindings alone.

## Crossbar

![Crossbar options for layout, size, opacity, placement, the utility wheel and range feedback](images/settings-crossbar.png)

Choose **View** to switch layouts. Try **Diamond** for one active layer, **All diamonds** to see several sets, **Single row** or **Fading row** for a narrow HUD, **Grid** or **Layer rows** for square buttons, or **Stacked rows** for multiple rows of round buttons. **Off** hides LeanPad's HUD. Keep the underlying action bars enabled.

**Size** and **Opacity** affect the HUD. **Show empty buttons** marks unused slots. Enable **Mouse and cursor interaction** for tooltips, clicks and drag-and-drop.

Open `/lp settings` and go to **Crossbar → Out of range**. Choose *Red tint* (default), *Red tint and marker*, or *Marker only*. The small **>>** in the upper-left corner of a button means your target is out of range for that action. If WoW can’t determine range, LeanPad shows neither warning. Each profile remembers its own choice.

Type `/lp edit` to preview seven layouts. Drag the handle above the crossbar to move it all at once, or drag a set or a single button. Moving a button changes its position across sets. Scroll over a set to resize it. Hold Shift to move freely without snapping.

![Crossbar editor with the whole bar selected, Standard spacing and controls for undo, cancel and done](images/crossbar-editor.png)

**Controller placement** works in `/lp edit`. Use the shoulders to cycle through the whole bar, visible sets and individual buttons. A gold outline marks the selection. Move with the D-pad. A button moves across every set in that layout. When a set is selected, the triggers resize it in 5% steps.

| Action | PlayStation | Xbox |
| --- | --- | --- |
| Switch between 8-unit and 1-unit steps | Square | X |
| Undo the last move, resize, spacing change or placement reset | Triangle | Y |
| Choose view | Create | View |
| Choose spacing or restore button positions | Options | Menu |
| Done / Cancel | Cross / Circle | A / B |

Switching views clears single-step undo. Cancel still restores the entire editing session. If the gamepad cursor is active, use the D-pad to return to placement controls.

**Spacing** in the diamond views restores the button template without moving or resizing the bar or its sets. In either diamond view, choose *Compact*, *Standard* (the default) or *Wide* to change horizontal spacing while keeping the same height. When L1 and L2 switch layers, the diamond views centre R1 and R2 side by side. The empty space on each side of that pair is twice the gap between the two buttons. You can preview the spacing and choose *Cancel* to get your custom positions back.

In row and grid views, choose *Button positions* and then *Restore button positions* to clear individual offsets. With three layer buttons, the fourth set in multi-layer views normally shows the first two together. Holding Layer 3 switches that set to the current Layer 3 combination. With mouse interaction on, All diamonds keeps the sets at a fixed scale so click targets stay aligned in combat.

Each view remembers where you put the whole bar. On upgrade, the previous position stays with your active view. *Reset placement* restores the current view's starting position and clears custom button positions and set sizes. The two diamond views share button and set adjustments. *Cancel* restores the layout from the start of the edit session, including a hidden crossbar. *Done* keeps the changes.

**Interrupted edits** keep your changes visible. If you enter combat, leave Blizzard Edit Mode or open another LeanPad screen, return with `/lp edit` or choose *Resume placement* in Setup or Crossbar settings once combat ends. LeanPad remembers the selected control, step size and last undo. *Cancel* still takes you back to the layout you started with.

Recovery lasts until you reload the UI, log out, switch profiles or change the crossbar view in Settings. These actions keep the current changes and clear the recovery snapshot.

### Utility wheel

Under *Settings → Crossbar → Utility wheel*, choose *Hold Layer 1* or *Hold Layer 2*. Check *Device* for the corresponding button. Hold that layer alone outside combat to see the four face buttons around the layer key. Press a face button normally to use its action. Release the layer to dismiss the wheel.

The wheel is off by default and uses the standard Shift or Ctrl layer. On Forever use this feature with Blizzard's Gamepad UI off. It displays the actions already on that layer and leaves your bindings alone. Put a mount, consumable or macro on the corresponding action bar slot to make it available there. The party ring takes priority when the same layer targets your group.

## Dialogue

![Quests and dialogue](images/label-dialogue.png)

![Dialogue settings showing NPC portrait, text, zoom, pop-up and preview controls](images/settings-dialogue.png)

Enable **Use LeanPad for conversations** for NPC dialogue and quest rewards. **Answer pop-ups with controller** is a separate switch for supported prompts, including dungeon queues and ready checks. Use **Toggle preview** to try the window without accepting a quest.

Choose a position and window size, then set the text size independently. You can turn off the animated NPC portrait, gradual text and camera zoom individually.

![A quest with reward tiles and PlayStation prompts to accept or decline](images/dialogue-quest.png)

- Use the D-pad to choose a response or reward. Shoulders scroll long text. A or Cross reveals unfinished text, then selects. B or Circle backs out or declines.
- With multiple rewards, pick one before completing the quest. PvP quests and quests that cost gold require a second confirmation.
- On supported pop-ups the face buttons correspond to the choices from left to right. Read the prompts before pressing. In combat, new conversations use Blizzard's windows and pop-ups require the cursor.
- With [Forever's Gamepad UI](reference.md#wow-forever) on, Blizzard handles conversations.

## Accessibility

![Accessibility settings for window size, contrast, highlight color, reduced motion and easy reach](images/settings-accessibility.png)

| Need | Setting |
| --- | --- |
| Read from a couch or handheld | Increase **Window size** up to 150%. LeanPad caps it to fit the display. Adjust Crossbar size and Dialogue text separately. |
| See the selected action more clearly | **Higher contrast** brightens labels and thickens the selected line. Pick gold, cyan or lime for **Highlight color**. |
| Avoid relying on red alone | In Crossbar choose **Red tint and marker** or **Marker only**. |
| Reduce animations | **Reduce motion** draws connections immediately, skips press flashes, keeps spell alerts steady and uses still portraits and instant dialogue without camera zoom. Your Dialogue choices stay saved. |
| Hold fewer buttons | **Easy reach suggestions** prioritizes simpler combinations for all assistant suggestions. You can still choose another free position. |

## Profiles and recovery

Open **Profile** at the top of Settings. **Save as Controller 1** makes a copy without typing and suggests the next available number on later saves. You stay on the current profile. Use **Save current setup as** for a custom name. The menu also includes rename, delete and specialization links.

Profiles are shared across the account within a game edition. Each character remembers its active profile and specialization links. Switching manually saves the current profile and can restore action slots, settings and controller bindings from another profile. A specialization-linked switch leaves the bar contents to WoW. Check the active profile before changing a shared layout.

![Recovery settings with distinct options for defaults, the previous layout and the original setup](images/settings-recovery.png)

| What changed? | How to reverse it |
| --- | --- |
| Crossbar position or spacing | Cancel the current edit. After an interruption choose **Resume placement** first. |
| Spell added by the assistant | Open `/lp sba`, choose the matching **Undo**, then **Undo placement**. |
| Move, copy or swap | Reopen **Arrange actions** and undo the most recent eligible change. |
| Blizzard bars enabled through Setup | Open **Undo bar setup** in the guide. |
| Controller bindings replaced by defaults | **Undo binding reset** or `/lp undo` restores the last pre-reset snapshot. |
| Return to the original controller setup | **Restore original settings** or `/lp restore` uses the original backup and clears both reset snapshots. |

Restore from the same account or character binding set used for the backup. Layout resets do not undo spell placements or all targeting preset changes. If no backup exists, there is nothing to restore.

[See all commands and troubleshooting →](reference.md)

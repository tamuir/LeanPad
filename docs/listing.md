# LeanPad listing and gallery

## Project copy

**CurseForge summary**

Play WoW with an Xbox or PlayStation controller. Map spells to buttons, customize your crossbar and practice your layout on each character.

**GitHub About**

World of Warcraft controller addon with a visual binding editor, Smart Binding Assistant, customizable crossbar and gamepad controls for quests and targeting.

**Suggested GitHub topics**

`world-of-warcraft` · `wow-addon` · `gamepad` · `controller` · `action-bars` · `accessibility` · `lua`

Use **Action Bars** as the primary category where available. Choose secondary categories that describe the controller interface and accessibility features. Keep the project name **LeanPad**.

## Artwork

Use the [square logo](../tools/preview/Logo.png) for the project icon and the [1280 × 640 social preview](images/leanpad-wow-controller.png) for GitHub. The [1280 × 560 banner](images/leanpad-banner.png) belongs in the description.

## Gallery order and captions

| Image | Caption |
| --- | --- |
| [Controller editor](images/controller-editor.png) | Follow a button to its spell and compare all four layers on a Blood Death Knight. |
| [Crossbar](images/diamond-crossbar.png) | See D-pad, shoulder and face-button actions in a diamond layout. |
| [Character check](images/character-setup.png) | Check which action bars your character needs before changing anything. |
| [Smart Binding Assistant](images/binding-assistant.png) | Trace Mind Freeze to a suggested empty slot on Triangle. |
| [Placement review](images/placement-review.png) | Verify the button, layer and action bar slot before adding the spell. |
| [Crossbar editor](images/crossbar-editor.png) | Adjust the spacing and move individual buttons. |
| [Practice](images/practice-mode.png) | Check a combination with editing locked. |
| [Accessibility](images/settings-accessibility.png) | Adjust window scale, contrast and motion. |
| [Quest dialogue](images/dialogue-quest.png) | Review quest rewards with controller prompts. |

## Publication checklist

1. Run `node tools/check-docs.js`. Review the [player guide](player-guide.md) and [settings](settings.md) against the build.
2. When ready to publish, merge the docs and images to `main` first. Check the raw image URLs in a signed-out browser.
3. Preview the [description](curseforge.md) on [CurseForge](https://www.curseforge.com/wow/addons/leanpad). Check the banner, command labels, links and gallery at narrow and wide widths.
4. Coordinate the summary, gallery and description with the matching addon version. The release workflow uploads the addon and release notes separately.

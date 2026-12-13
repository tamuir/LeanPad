![LeanPad for World of Warcraft · Bind, customize and practice with a controller](docs/images/leanpad-banner.png)

# LeanPad · World of Warcraft controller addon

Play WoW with an Xbox or PlayStation controller. LeanPad shows which spell each button fires, helps you fill empty action bar slots and lets you practice a combination before you take it into a fight.

**[Install from CurseForge](https://www.curseforge.com/wow/addons/leanpad)** · [Download ZIP](https://github.com/tamuir/LeanPad/releases/latest) · [Player guide](docs/player-guide.md) · [Settings](docs/settings.md) · [Commands and help](docs/reference.md) · [Changelog](CHANGELOG.md)

![LeanPad’s PlayStation controller editor tracing Circle to Death Grip and comparing the same button across four layers](docs/images/controller-editor.png)

*An example from a Blood Death Knight with custom bindings. The gold line connects Circle to Death Grip. The panel below shows what changes when you hold a layer button.*

## Set up your controller in WoW

![Setup guide · /lp setup](docs/images/label-setup.png)

1. **Install LeanPad** for Retail or [WoW Forever](docs/reference.md#wow-forever). For a manual install, unzip the release so `Interface/AddOns/LeanPad/LeanPad.toc` sits inside the correct game folder. Disable ConsolePort first. Both addons manage controller bindings.
2. **Connect your controller and log in.** Choose **Keep my layout** to enable input with existing bindings. LeanPad defaults replace controller bindings and set up trigger layers. If you missed the prompt, open `/lp setup` and choose **Choose layout**.
3. **Check your action bars.** In `/lp setup`, use **Review fix** to see which disabled bars your layout needs. With ElvUI, Bartender4 or Dominos, check the bar addon's settings. [Why the bars matter](docs/player-guide.md#action-bars-and-layers)
4. **Fill one empty button.** Open **Review buttons**, pick a free combination and choose a spell. Check the button, layer and slot before **Add spell**. Empty buttons are optional.
5. **Try it in `/lp practice`.** Press the button alone, then with each layer button held. Editing is locked. Menu or Options exits practice or returns to Setup.

## Find a home for a spell

![Smart Binding Assistant · /lp sba](docs/images/label-assistant.png)

![Smart Binding Assistant suggesting Triangle for Mind Freeze on Action Bar 1, slot 4](docs/images/binding-assistant.png)

Open `/lp sba` and select a spell, or start with **Find empty buttons**. The Smart Binding Assistant checks your current bars and suggests an available position. Choose another button, skip the spell or confirm the placement. **Next** previews another suggestion. **Undo** reverses an eligible placement during this session.

**Your WoW action bars are shared.** Adding a spell changes that slot wherever it appears, including keyboard shortcuts. The assistant leaves existing controller bindings in place. [See how placement and undo work](docs/player-guide.md#smart-binding-assistant)

## Build a crossbar you can read

![Crossbar editor · /lp edit](docs/images/label-crossbar.png)

![Diamond crossbar with D-pad actions on the left, two shoulder actions in the middle and face buttons on the right](docs/images/diamond-crossbar.png)

Open `/lp edit` to preview seven layouts, adjust spacing or move one button at a time. Choose **Done** to keep changes or **Cancel** to restore your starting layout. [Crossbar editing controls](docs/settings.md#crossbar)

## What would you like to do?

![Help and recovery · /lp setup](docs/images/label-help.png)

| Goal | Start here |
| --- | --- |
| Check a returning character or an unfamiliar specialization | [Setup and practice](docs/player-guide.md) |
| Look up an Xbox or PlayStation combination | [Default button map](docs/reference.md#default-layout) |
| Change a spell, compare layers or move a macro | [Controller editor](docs/player-guide.md#controller-editor) |
| Aim at enemies or target party members | [Targeting](docs/settings.md#targeting) |
| Click menus with a gamepad | [Cursor](docs/settings.md#cursor) |
| Answer quests, choose rewards or handle invites | [Dialogue and pop-ups](docs/settings.md#dialogue) |
| Make text larger or reduce simultaneous button presses | [Accessibility](docs/settings.md#accessibility) |
| Save a profile, switch specs or undo changes | [Profiles and recovery](docs/settings.md#profiles-and-recovery) |
| Fix missing actions or unexpected controls | [Troubleshooting](docs/reference.md#troubleshooting) |

[Report a bug](https://github.com/tamuir/LeanPad/issues/new/choose) · [Contribute](CONTRIBUTING.md) · [GNU GPL v2 or later](LICENSE)

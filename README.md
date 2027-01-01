# Shed

Shed is a focused quest-abandonment addon for World of Warcraft: Forever
1.60.1. It uses the client's quest log and native interface components.

## Install

Copy the `Shed` folder into the Forever client's `Interface/AddOns` directory,
for example `World of Warcraft/_forever_/Interface/AddOns/Shed`, then enable
Shed at character selection and reload the UI. The folder must be named `Shed`.
The manifest targets Interface `16001`.

Open Shed with `/shed` or the draggable icon beside the minimap. The icon
shows how many quests are selected when you hover over it.

## Use

Check quests manually, or set filters to automatically check matching quests.
Selection updates as filters and the quest log change. Filters combine across
categories; selected values within a category are alternatives. Manually
checked quests remain selected even if they do not match. Unchecking a match
excludes it until you change the filters or click **Reselect matches**. Clear
selection also excludes current matches until then. All quests stay visible; an
asterisk marks a filter match. The zone filter uses the quest-log category, not
objective location. An invalid level range pauses automatic selection and
disables abandonment until corrected.

Click **Abandon selected** to abandon the checked quests. The confirmation lists
the quests it will remove and warns that progress and associated quest items may be lost. You can turn the warning
off or on in the window; this preference is saved per character. Quest selection
and filters are not saved across reloads.

Shed cannot abandon quests in combat. It stops on an unexpected error, timeout,
or combat; it reports the outcome and does not automatically retry. Closing the
window stops additional requests, although a request already sent may finish.
Some quests cannot be abandoned and their checkboxes are disabled.

## Verification and limitations

The implementation targets the 1.60.1 API and Blizzard UI source for build
71091. Automated tests use simulated client APIs; **the native UI and batch
abandonment have not yet been verified in the live client**. The client may
restrict automated sequential abandonment. Test with disposable quests before
relying on it; never use it on quests you cannot afford to lose.

Run the focused tests from the repository root with Lua 5.1:

```sh
lua tests/run.lua
luacheck Shed tests
```

## License

Shed is distributed under the MIT License. See [LICENSE](LICENSE).

## Releases

Shed uses Release Please to prepare version bumps and GitHub releases from
Conventional Commits. See [docs/releasing.md](docs/releasing.md) for the
release workflow and repository settings.

# Plagueborn Chest Runner
**Public beta 0.8.6** · Kaineng Center to Bukdek Byway

Run the chest route, track Plagueborn weapon rolls, and review loot in town. Automatic purchases, merchant sales and storage transfers start off. Tome deposits are experimental.

## Installation

1. Install 32-bit AutoIt 3 and use a compatible GWAu3 checkout with API and Utilities/ImGui, including ImGui.au3 and imgui.dll. These dependencies are separate.
2. Extract the folder into Scripts. The main file should be at Scripts/GWAT - Plagueborn Chest Runner/PlaguebornChestRunner.au3.
3. To explore the controls offline, run Preview.au3. Preview skips client discovery and attachment but can save local preferences.
4. For a live run, prepare an Assassin and heroes using [RouteNotes.txt](RouteNotes.txt). Start in Kaineng Center with lockpicks, identification kit uses and at least three free inventory slots.
5. Run PlaguebornChestRunner.au3 with 32-bit AutoIt. It requests administrator access. Select a logged-in character, click **Attach Client**, review your settings, then click **Start Run**.

When upgrading, close the runner and back up Config first. Replace program files, assets and RuneCatalog.ini. Keep your own settings, collection and ledger. Restart the game after a client crash.

## First run

Normal Mode, build loading, identification and regular and elite tome pickup are enabled on a clean install. Select Hard Mode if unlocked and desired. **Stop Runner** interrupts a run. **Finish Current Run** returns to town and completes enabled cleanup before stopping.

**Collection** starts with 23 Q9 targets on a fresh install. Turn off **Show kept targets only** to see the other rolls. **Keep** protects a match from merchant cleanup, **Owned** tracks progress, and **Max** also checks base stats. **Restore Q9 draft** replaces Keep choices while retaining Owned flags. Existing collections retain their choices on upgrade.

The Q9 preset covers axes, swords, Hornbows and mauls with 15^50, +5 energy, dual vampiric or dual zealous rolls. Daggers use 15^50 or +5 energy. Scepters and focuses use generic or matching 10/10 and matching 20/20. Shields require two recognized maximum modifiers. Review unfamiliar shield rolls manually.

## Town services

- **Runes & Armor** lets you select rune matches and store intact armor. Rune selections start empty.
- **Tomes & Storage** uses the Xunlai Chest. With the runner stopped in town and a tome in your bags, use **Open and scan only** first. Check the tab, slot and quantity in Activity. **Deposit carried tomes** includes all carried tomes. Automatic deposits use newly collected quantities. Only matching profession and tier stacks with room are used. Full or missing stacks leave the remainder in your bags.
- **Merchant Cleanup** can sell tracked gear. Review candidates before enabling automatic sales. Check reserves, funding source and price limits before enabling supply or ectoplasm purchases.

**Beta limitation.** Earlier storage code caused a reported game crash. The revised tome workflow has passed simulated inventory tests and still needs live verification. If a transfer is unconfirmed, stop and check both inventories before trying again. Client updates can affect compatibility.

## Privacy and support

The character picker reads logged-in character names locally. This archive contains the rune catalog and no saved player state. Running the program can create Settings.ini, Collection.ini, LootLedger.ini, backups, imgui.ini, Activity.log and GUI-timing.log. Keep these private. Review screenshots and logs for identifying information before sharing. Distribute the clean release ZIP instead of your working folder.

If the character list is empty, log in and restart the runner. For route issues, check party leadership, skills and the quest list in RouteNotes.txt. For full bags, review protected loot and available storage space.

## Credits

Route and survival logic adapted from BubbleTea's chest runner. The GUI uses ImGui and artwork generated for this project. GWAu3 is required. Pathfinder is optional and unused.

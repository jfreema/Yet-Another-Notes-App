<p align="center"><img src="docs/icon.png" width="128" alt="YANA icon"></p>

<h1 align="center">YANA</h1>

<p align="center">Yet Another Notes App: quick notes and to-do lists that live in your Mac's menu bar.</p>

<p align="center"><a href="https://github.com/jfreema/Yet-Another-Notes-App/releases/latest/download/YANA.zip"><b>Download YANA</b></a></p>

<p align="center">Version 1.10.2 · macOS 14 or later · Apple silicon or Intel</p>

<p align="center">
  <img src="docs/screenshot-note.png" width="340" alt="A note with line numbers and three tabs">
  &nbsp;&nbsp;
  <img src="docs/screenshot-sticky-list.png" width="340" alt="A to-do list in sticky note mode">
</p>

- **One click away.** Click the menu bar icon to show your note and again to put it away. Everything saves as you type.
- **Or one shortcut away.** Press ⌃⌥N (Control-Option-N) in any app to open your note and bring it to the front. To turn the shortcut off, untick **Show Note with ⌃⌥N** in the **…** menu.
- **Notes and to-do lists.** Keep up to four tabs. Check tasks off and clear them away with **Clear Checked**, press Return in one to add a task below it, paste several lines to add a task for each, drag them into order (a task glows while you hold it), or turn a note into a list with ⇧⌘L. A long task wraps onto as many lines as it needs.
- **Highlight tasks.** Right-click a task to shade its line yellow, green, blue, purple, pink or orange, like a highlighter, so a list can be color coded. **Remove Highlight** takes it off. The colors sync with the list.
- **Undo, and Recently Deleted.** ⌘Z puts back a task you deleted, and each tab keeps its own Undo while you're on another. A note you turned into a list can be turned back with ⌘Z until you change the list. A deleted tab's note or list stays in **Recently Deleted**, in the **…** menu, for 30 days: choose it there to put it back.
- **Name your lists.** A tab is named after its first task or line until you give it a name: double-click the tab, or right-click it and choose **Rename List…** (also in the **…** menu). Clear the name to go back. A synced list's name goes to your other Macs and your iPhone.
- **Sticky note mode.** Post-it yellow with hand-lettered text, from the **…** menu.
- **Stays where you want it.** Pin it above other windows, and slide its transparency to see through it.
- **Plain text files.** Open and save .txt files with ⌘O and ⌘S. A to-do list saves with a `[ ]` or `[x]` in front of each task, and a file like that opens as a list again. If another app changed the file since YANA opened it, ⌘S asks before writing over it. Notes and lists have line numbers.
- **Sync lists with your other Macs.** Pick which lists sync and which of your devices each one goes to, through iCloud Drive or any folder your Macs share. See [Syncing lists](#syncing-lists).
- **Your lists on your iPhone.** YANA for iPhone opens the same synced lists, through the same folder. See [YANA for iPhone](#yana-for-iphone).
- **Updates itself.** **Check for Updates…** installs the latest version in place, and your notes stay put.

## Install

Unzip **YANA.zip**, drag **YANA.app** into **Applications** and open it. Then right-click its menu bar icon and turn on **Open at Login**.

## Syncing lists

A to-do list can sync with YANA on your other Macs. Each list syncs on its own, through a folder all those Macs can reach, and only to the Macs you tick.

1. On the Mac with the list, right-click its tab (or open the **…** menu) and choose **Sync This List…**.
2. Pick a folder. **YANA Sync (iCloud Drive)** is made for you the first time. To sync with a Mac signed in to a different Apple ID, such as a work Mac, make a folder in iCloud Drive, share it with that Apple ID with edit access (in Finder: right-click it, **Share** › **Share Folder**), and pick it here.
3. Tick the Macs the list should go to, and click **Sync**. A Mac shows up to tick once YANA on it has added the folder: on that Mac, choose **Add Sync Folder…** from YANA's menu and pick the folder (a shared folder appears in its iCloud Drive once the invite is accepted).

Adding the folder on the other Mac is often all it takes. YANA there shows the lists already in the folder, each with a tick to bring it to that Mac. And YANA on the Mac that has the lists notices the new Mac, and offers to send them to it the next time you open the note.

The list appears on the other Macs within seconds, as its own tab, with a sync mark. Changes on any of them merge task by task: two Macs can change different tasks at once, and when both change the same task, the later change wins. Renaming the list renames it everywhere, though a Mac still on YANA 1.7 keeps naming it after its first task. Highlights sync too; a Mac on a version before them still syncs the list, without showing the colors, and doesn't take them away. Lists sent from other Macs get a tab even when you already have four.

**Sync Settings for This List…** changes which Macs get it, or stops it syncing (each Mac keeps its own copy). Unticking a Mac takes the list off that Mac, which says so the next time its note is open and keeps what it had in **Recently Deleted** for 30 days. Deleting a synced list's tab removes it from this Mac only: to bring it back, choose **Add Sync Folder…** and pick the folder again. Under each Mac it says when YANA last heard from it, which is the last time that Mac had a change to pass on.

If YANA can't open a list's sync folder, say because the folder was moved or iCloud Drive is turned off, the sync mark on the list's tab turns into an orange warning. Rest the mouse on the tab to see when the list last synced.

Only to-do lists sync, not notes. Any folder that syncs between your Macs works, such as Dropbox or Syncthing. Saving a list as a text file in that folder doesn't sync it: that's a separate copy, and **Sync This List…** is what keeps the Macs together. YANA writes small files in it: one per Mac in `devices`, and one per Mac per list in `lists`.

## YANA for iPhone

YANA for iPhone shows and edits your synced to-do lists. Add the sync folder in it (**Add Sync Folder…**, then pick the folder in iCloud Drive), and it shows the lists in that folder to bring over. Check tasks off, change them, press Return in one to start a new one below it, touch and hold one to drag it into order, swipe one right to give it a highlighter color, and clear the checked ones. Name a list with **Rename…** in its **…** menu, or touch and hold it in your lists. A list started on the iPhone goes to your Macs with **Sync This List…**. A swiped-away task can be put back with **Undo**, and a deleted list stays in **Recently Deleted** for 30 days. A list whose sync folder can't be opened says **Not syncing**. When another device takes a list off the iPhone, it says which device did, and the list waits in **Recently Deleted**. It syncs while it's open, and catches up when you open it.

It's installed through TestFlight. Setting that up, once, is in [docs/iphone.md](docs/iphone.md).

Developers: see [AGENTS.md](AGENTS.md) for building and [docs/signing.md](docs/signing.md) for releases.

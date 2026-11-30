# mimeopen-gui
Graphical "Open with..." application chooser for Freedesktop compatible environments

## Screenshots

![screenshot 1](img/screenshot-1.jpg)

## Usage

- `mimeopen-gui [<FILE> | <URL>]` shows a list of applications in a normal Gtk2 window which claim to be able to open the given file or URL.
- default apps are sorted to the top: first the ones ticked in the first column, in the order of your `mimeapps.list`, then the ones ticked in the second column only, then all the others
- an application is identified by its desktop file ID, as `mimeapps.list` names it: the path of its `.desktop` file under an `applications` directory, with the slashes turned into dashes (`kde4/foo.desktop` is `kde4-foo.desktop`, not `foo.desktop`). The same ID in more directories is one application: the file in the first directory (`$XDG_DATA_HOME`, then `$XDG_DATA_DIRS`) shadows the others, even if it does not claim the MIME type itself. An entry with `Hidden=true` is not listed, which is how a user deletes a system entry. Entries are never merged by their `Exec` line: two IDs are two rows. A desktop file which is not shown because a file of the same ID shadows it is reported on stderr (once per file). The applications directories which are scanned, and what pointed to each of them (`$XDG_DATA_HOME`, or an entry of `$XDG_DATA_DIRS`, or their defaults when they are not set), are listed on stderr at start; a directory which does not exist is told not to be scanned. The apps of a MIME type are looked up in the `mimeinfo.cache` of each applications directory while it can be trusted. It is not trusted, and the `.desktop` files of the directory are read instead (the way `update-desktop-database` indexes them: below subdirectories too, without the ones with `Hidden=true` or without a `MimeType`), if it is missing, unreadable, dated more than 5 minutes in the future, or stale: the directory, a directory below it or any `.desktop` file in it was modified more than 3 seconds after the cache was written (the mtime of a directory tells of a file added or removed, whatever mtime the file itself keeps). The newest of the entries which made the cache stale are told on stderr. Example of a duplicate report: `mimeopen-gui: duplicate desktop file ID foo.desktop: /usr/share/applications/foo.desktop is shadowed by ~/.local/share/applications/foo.desktop`.
- more than one application can be selected (Ctrl+click, Shift+click). The Open button starts all the selected applications in parallel, each with all the given files. A failure to start one is reported on its own. Double-clicking a row starts only the application of that row; holding Shift while double-clicking keeps the window open (see below).
- the second Open button ("application chooser stays open") does the same, but the window stays open (and the program does not exit), so more applications can be started later. Failures are still reported.
- right click on an application pops up a context menu: "Open with this app" opens the files with this application only, like the second Open button (the window stays open), "Start empty" starts the application without any file or URL (the window stays open), "Edit" opens its `.desktop` file.
- the name and the description of the applications are shown in your language if their `.desktop` file has it (`Name[hu]=`, `Comment[hu]=`, ...), otherwise the unlocalized `Name` and `Comment` are shown; each of them separately. Your language is taken from `LC_ALL`, `LC_MESSAGES` or `LANG` (the first one set), and `LANGUAGE` (a colon-separated priority list) if the locale is not `C`/`POSIX`, as the Desktop Entry Specification and GNU gettext define.
- the first column of checkboxes shows the per-user settings: all the `mimeapps.list` (and legacy `defaults.list`) files of yours, under `$XDG_CONFIG_HOME`, `$XDG_DATA_HOME` (`~/.config`, `~/.local/share/applications`) or elsewhere in your home directory. Tick an application's row to make it a default opener, in `$XDG_CONFIG_HOME/mimeapps.list`. Multiple default apps are allowed.
- the second column of checkboxes shows the system-wide settings (`$XDG_CONFIG_DIRS`, `$XDG_DATA_DIRS`; `/etc/xdg`, `/usr/share/applications`, ...). A checkbox is changeable only if you can write the file(s) involved. Hover over a checkbox to see the file where the setting comes from.
- when the files to open have only one MIME type, drag and drop the rows to reorder them: the upper a ticked application is, the more preferred it is in your `mimeapps.list`. Unticking all applications removes the MIME type from it. Entries of not installed applications are kept.
- only the `[Default Applications]` section of the `mimeapps.list` files is read and written, `[Added Associations]` and the others are left alone.
- `mimeopen-gui --mime <MIME type>` (eg. `--mime text/plain`) opens nothing: no file can be given, and only the associations of that MIME type are managed. The ticking and the reordering of the applications are not written to the `mimeapps.list` files at once, but when the Save button (window stays open) or the Save & Close button is pressed. Cancel (or closing the window) drops the changes, and the Revert button discards them without closing the window. The changes which are not saved yet are marked: an asterisk next to each changed checkbox (hover over it for details), and a bar in the gutter at the left of each ticked row whose place among the ticked ones differs from the saved one (so ticking or unticking an application marks the ticked rows below it too). The Save, Save & Close and Revert buttons are usable only while there is such a change. There is no command line and no custom application, since there is no file to open. Double-clicking an application starts it without any file (and the window stays open).

# Project issues, bugs, feature requests, ideas

1. clone the repo
2. use [git-bug](https://github.com/git-bug/git-bug) to open a new ticket in this repo
3. find one or more person in the commit history to make contact with, then either

   a. send the URL of your git clone to the other contributor(s), via E-mail or other channel, 
   requesting them to pull (`git-bug` issues and/or branches as well) from you.
   This is the preferred way, since it's easier to update your ticket, amend changes, and/or contibute later on.
   
   b. or, if you don't provide your repo's location, send your newly created `git-bug` ticket (or patch if you already propose a code change) via E-mail.

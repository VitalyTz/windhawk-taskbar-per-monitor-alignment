# Per-monitor taskbar icon alignment

A [Windhawk](https://windhawk.net) mod for the native **Windows 10 and 11
taskbar**. Every monitor gets its own look:

* **Icons:** Left, Center, Right, or Windows' default.
* **Start button:** at the left edge, the right edge, or with the icons (Windows 11 only).

Windows itself offers a single alignment for all taskbars, and only Left or Center.

[![Support on Ko-fi](docs/support_me_on_kofi_150.png)](https://ko-fi.com/vtools)

Like this mod? You can [support its development on Ko-fi](https://ko-fi.com/vtools).

![Two monitors with different alignments: centered icons on one, left on the other](docs/two-monitors.png)

On Windows 11 the Start button can be placed separately too:

![A monitor with centered icons and the Start button at the left edge](docs/monitor2-overview.jpg)

| Icons | Start button | Result |
| --- | --- | --- |
| Left | with the icons | ![](docs/icons-left.jpg) |
| Center | with the icons | ![](docs/icons-center.jpg) |
| Right | with the icons | ![](docs/icons-right.jpg) |
| Center | left edge | ![](docs/icons-center-start-left.jpg) |
| Left | right edge | ![](docs/icons-left-start-right.jpg) |

## Install

From the Windhawk catalog: search for **Per-monitor taskbar icon alignment** and
install it. To use this source directly instead, choose **Create a new mod** in
Windhawk, replace the editor contents with
[`taskbar-per-monitor-alignment.wh.cpp`](taskbar-per-monitor-alignment.wh.cpp), then
compile and enable it.

The mod takes over the running taskbars straight away, including after an update or
when you disable and enable it, and settings changes apply immediately. If a taskbar
doesn't change, for instance after a Windows update has changed the taskbar's
internals, restart Windows Explorer once (Task Manager > Windows Explorer > Restart).

Enable Windows' **Show my taskbar on all displays** if secondary taskbars are absent.
Disabling the mod puts every taskbar back to Windows' own layout.

## Configure

![Mod settings](docs/settings-v2.jpg)

**Primary monitor / Other monitors** set the icon alignment and the Start button
placement for every monitor of that kind. Defaults: the primary monitor keeps
*Windows default*, others Left, Start button following the icons. *Windows default*
keeps Windows' own alignment.

**Per-monitor overrides** target single displays. Add one row per monitor and pick it
from the **Monitor** dropdown: *1st* to *6th from the left*, or *Rightmost*. Windhawk's
settings can only show a fixed list, so it can't list the displays it detects;
positions follow the arrangement in Windows display settings, which makes them keep
working when displays are renumbered or reconnected. Choose *Custom* to type an
identifier instead, any one of:

| Identifier | Example | Matching | Stability |
| --- | --- | --- | --- |
| Display device name | `DISPLAY2` or `\\.\DISPLAY2` | whole value | changes when displays or graphics hardware are reconfigured |
| Monitor friendly name | `DELL U2719D` | whole value | per model, so identical monitors are indistinguishable |
| Monitor device path | `DISPLAY#DELA0C1` | substring of the full path, for any value containing `#` | encodes the hardware id and connector, so it survives reconnection |

Matching ignores case and surrounding spaces, the first matching row wins, and up to
256 rows are read. A row's icon alignment of *Windows default* keeps Windows'
alignment rather than the primary/other default. `list-monitors.ps1` prints the
device name, friendly name and device path of every active display.

**Start button.** *Follow the icons* (the default) leaves it in the icon group, where
Windows puts it. *Left edge* and *Right edge (next to the tray)* take its slot out of
the group, so the icons close the gap, and place it independently. Choosing the edge
the icons already gather at changes nothing. There is deliberately no center option.

**Right** is this mod's own option. Windows' alignment setting has only Left and
Center, so a Right taskbar is told Left and its icon area is aligned right in the
taskbar's layout, with the tray's width reserved so the icons stop at the tray. The
tray itself never moves.

## Compatibility and limits

Windows 11 and Windows 10, x64, native taskbar. Developed and tested on Windows 11 26H2
(build 26300) with Windhawk 1.7.3, on three displays with different resolutions and
scales, and on Windows 10 22H2 (build 19045) with Windhawk 2.0 beta 1 on two displays.
On Windows 10 only the icon alignment is available (Left, Center, Right): its
Start button is a fixed window, so the Start button settings are ignored there.
Not supported: ARM64, vertical taskbars, right-to-left display languages on Windows 10, and tools that replace the
taskbar or change its alignment or layout (ExplorerPatcher, StartAllBack, Start11's
taskbar features and other Windhawk taskbar-layout mods), see the next section. Start menu and search
flyouts keep using Windows' own placement. No registry values are changed, and the mod
doesn't inject input or restart Explorer. On Windows 11 it doesn't poll either; the
Windows 10 path rechecks the button widths four times a second while Center or Right is
in use, because the classic taskbar reports no event when buttons come and go.

Checked once without problems: a display being removed while the mod was running.
Not yet checked: many pinned apps on a Right taskbar, auto-hide, and the Widgets
button, which the Start button's *Left edge* may overlap when Widgets is shown.

The mod depends on private `taskbar.dll` symbols and XAML element names, so a Windows
update can break it. If the core hooks can't be found, the mod refuses to start. The
XAML-based features (Right icons, Start button placement) are optional: if their
symbols or elements are missing they stay off and Left/Center still work.

## Windows 10

![Centered icons on a Windows 10 taskbar](docs/windows10-center.png)

Windows 10's taskbar is a classic window tree, so none of the Windows 11 hooks apply and
no `taskbar.dll` symbol is needed; the mod detects Windows 10 at startup and takes this
path instead.

The icons are moved by shifting the window that holds the task buttons to the right
without resizing it; its parent clips it where the tray begins. Narrowing it would make
Windows squeeze the buttons, which would shrink the next measurement. Which window that
is matters: a window the taskbar lays out itself puts itself straight back,
so the mod moves the one a level below that — the task band (`MSTaskSwWClass`) inside
the rebar on the primary taskbar, and the task list (`MSTaskListWClass`) inside the
`WorkerW` on the others. The move is applied in that window's `WM_WINDOWPOSCHANGING`,
*after* its original window procedure has run, because that procedure overwrites a
position set before it.

The buttons' extent is measured through MSAA, which can't be used on a window from
that window's own thread, so a helper thread measures and posts the result back. The room the container has is read from its siblings — the
nearest one to its right is where the tray starts — rather than remembered, so nothing
the mod does can feed back into it.

Center centers the buttons on the whole taskbar as far as that room allows, Right pushes
them to the tray, and Left and *Windows default* leave the taskbar untouched. The extent
is rechecked on a 250 ms timer while Center or Right is in use, because buttons come and
go without a window message, and the same tick puts the container back if the taskbar
has moved it. A display change rescans the taskbars, and because Explorer loads the mod
before it creates them, the first search is retried for a minute. Disabling the mod
restores each container's own position.

## Other taskbar tools can interfere

Apps and mods that add their own taskbar features, such as Start11, StartAllBack,
ExplorerPatcher or other Windhawk taskbar mods, can take over how the taskbar buttons
are drawn and laid out. Center, Right and the Start button placement can then look
wrong or not apply, whatever this mod does.

A known case is **Start11's "Let Start11 enhance the taskbar"**. It draws the taskbar
buttons itself, in its own window laid over the taskbar, so the buttons this mod
positions are not the ones you see. With Right, for example, only some of the buttons
may show up, cut off on the left:

![Right alignment with Start11's taskbar enhancement on: only some buttons are visible](docs/start11-symptom-right.png)

If you see this, open Start11, go to **Taskbar** and turn **Let Start11 enhance the
taskbar** off (or use the option below it, *Disable all taskbar features for
compatibility with other taskbar mods*), then restart Explorer. The page should look
like this:

![Start11's Taskbar page with Let Start11 enhance the taskbar switched off](docs/start11-setting-v2.png)

For any other tool, switch its taskbar features off for a moment to check whether they
are the cause.

## How it works

The mod hooks `TaskbarSettings`' constructor, destructor and both alignment getters in
`taskbar.dll`. The constructor's `ITaskListWndSite` identifies the taskbar's window,
whose monitor is looked up again on every read, so moving a taskbar or changing the
primary display is handled. Settings objects that already existed when the mod loaded
are adopted on their first alignment read: the mod finds each taskbar's band and site
from its window, and looks for them in the settings object. The site is never kept
alive by the mod. The COM interface is located by matching its symbol-resolved
vtable, and the XAML-based features reach the taskbar through
`ITaskListWndSite::GetTaskbarHost` and `TaskbarHost::FrameHeight`, whose first
instructions yield the element offset at runtime rather than it being hard-coded.

Right icons set the horizontal alignment and right margin of `TaskbarFrameRepeater`.
The Start button (`Taskbar.ExperienceToggleButton`, automation id `StartButton`) gets a
negative right margin equal to its width, which removes its slot from the icon group,
and a render transform, which doesn't affect layout, moves it to its edge. Positions
are recomputed on every layout pass, writing a property only when its value changes.
All XAML access happens on the taskbar's own thread, retried while the taskbar is
still being built. Margins are tracked rather than saved and written back, because
Windows changes them itself when the alignment flips. Everything is restored on the
taskbar's thread when the mod is disabled, and the references to XAML objects are
released there too.

Windhawk finds a mod's entry points by their C++-mangled names, so `Wh_ModInit`,
`Wh_ModSettingsChanged` and `Wh_ModBeforeUninit` must be plain functions. Declaring them
`extern "C"` exports different names, the engine never calls init, and the mod loads
but silently does nothing.

## Build and test

```powershell
.\build.ps1
# Nonstandard Windhawk location:
.\build.ps1 -WindhawkPath 'D:\Windhawk'
```

The script compiles the mod and `tests.cpp` with Windhawk's own compiler, headers and
import library, then runs the tests. They cover defaults, name and path
normalization, identifier and position matching (including the near misses that must
not match), rule precedence, Start button placement, the layout request packing, the
interface vtable lookup, the fallbacks for untracked taskbars and invalid windows, and
a live display-configuration lookup. They can't exercise Explorer itself; the layout
behaviour was verified by hand on a running desktop. The DLL in `build` is a
compilation artifact: install through Windhawk's source editor so it handles
metadata, settings, hooks and dependencies.

## License

MIT, see [LICENSE](LICENSE).

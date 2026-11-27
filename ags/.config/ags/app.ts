import app from "ags/gtk4/app"
import { Gdk, Gtk } from "ags/gtk4"
import latte from "./latte.scss"
import mocha from "./mocha.scss"
import Bar from "./widget/Bar"
import Launcher from "./widget/Launcher"
import Notifications from "./widget/Notifications"
import QuickSettings from "./widget/QuickSettings"
import OSD from "./widget/OSD"
import Wallpapers from "./widget/Wallpapers"
import Overview from "./widget/Overview"
import Cheatsheet from "./widget/Cheatsheet"
import EmojiPicker from "./widget/Emoji"
import Clipboard from "./widget/Clipboard"
import { setting } from "./lib/util"

// Theme is chosen by `nightdots-theme`, which restarts AGS after switching
const css = setting("theme", "latte") === "mocha" ? mocha : latte

// One bar per monitor, kept in sync when monitors are plugged in or removed
function syncBars() {
  const bars = new Map<Gdk.Monitor, Gtk.Window>()
  const monitors = Gdk.Display.get_default()!.get_monitors()

  const sync = () => {
    const present = new Set<Gdk.Monitor>()
    for (let i = 0; i < monitors.get_n_items(); i++) {
      const m = monitors.get_item(i) as Gdk.Monitor
      present.add(m)
      if (!bars.has(m)) bars.set(m, Bar(m) as unknown as Gtk.Window)
    }
    for (const [m, win] of bars) {
      if (!present.has(m)) {
        win.destroy()
        bars.delete(m)
      }
    }
  }

  monitors.connect("items-changed", sync)
  sync()
}

app.start({
  css,
  main() {
    syncBars()
    Notifications()   // popups on the focused monitor
    OSD()             // volume / brightness pop-up on the focused monitor
    // Hidden until toggled (`ags toggle <name>` / keybinds)
    Launcher()
    QuickSettings()
    Wallpapers()
    Overview()
    Cheatsheet()
    EmojiPicker()
    Clipboard()
  },
})

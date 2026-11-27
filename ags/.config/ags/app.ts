import app from "ags/gtk4/app"
import GLib from "gi://GLib"
import latte from "./latte.scss"
import mocha from "./mocha.scss"
import Bar from "./widget/Bar"
import Launcher from "./widget/Launcher"
import Notifications from "./widget/Notifications"
import QuickSettings from "./widget/QuickSettings"

// Theme is chosen by `nightdots-theme`, which restarts AGS after switching
function theme() {
  try {
    const [ok, bytes] = GLib.file_get_contents(`${GLib.get_home_dir()}/.config/nightdots/theme`)
    return ok && new TextDecoder().decode(bytes).trim() === "mocha" ? "mocha" : "latte"
  } catch {
    return "latte"
  }
}

app.start({
  css: theme() === "mocha" ? mocha : latte,
  main() {
    const monitors = app.get_monitors()
    monitors.map(Bar)          // one bar per monitor
    Launcher()                 // hidden until `ags toggle launcher`
    Notifications(monitors[0]) // popups on the primary monitor
    QuickSettings()            // hidden until `ags toggle quicksettings`
  },
})

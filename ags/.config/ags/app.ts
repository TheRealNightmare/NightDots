import app from "ags/gtk4/app"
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

app.start({
  css,
  main() {
    const monitors = app.get_monitors()
    monitors.map(Bar)              // one bar per monitor
    Notifications(monitors[0])     // popups on the primary monitor
    OSD(monitors[0])               // volume / brightness pop-up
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

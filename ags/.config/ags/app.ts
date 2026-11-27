import app from "ags/gtk4/app"
import style from "./style.scss"
import Bar from "./widget/Bar"
import Launcher from "./widget/Launcher"
import Notifications from "./widget/Notifications"

app.start({
  css: style,
  main() {
    const monitors = app.get_monitors()
    monitors.map(Bar)          // one bar per monitor
    Launcher()                 // hidden until `ags toggle launcher`
    Notifications(monitors[0]) // popups on the primary monitor
  },
})

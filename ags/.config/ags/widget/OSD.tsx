import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createState } from "ags"
import { timeout } from "ags/time"
import { monitorFile, writeFile } from "ags/file"
import AstalWp from "gi://AstalWp"
import { CACHE, readText, fileExists } from "../lib/util"

// Volume / brightness pop-up at the bottom of the screen.
// Volume is watched directly; brightness comes from nightdots-brightness,
// which writes "brightness <pct>" to ~/.cache/nightdots/osd.
// No fixed monitor: shows on the monitor you are using.
export default function OSD() {
  const [visible, setVisible] = createState(false)
  const [icon, setIcon] = createState("audio-volume-high-symbolic")
  const [level, setLevel] = createState(0)

  let hideTimer: ReturnType<typeof timeout> | null = null
  let ready = false
  timeout(2000, () => (ready = true)) // ignore the burst of changes at startup

  function show(i: string, v: number) {
    if (!ready) return
    setIcon(i)
    setLevel(Math.max(0, Math.min(1, v)))
    setVisible(true)
    hideTimer?.cancel()
    hideTimer = timeout(1600, () => setVisible(false))
  }

  const speaker = AstalWp.get_default()?.defaultSpeaker
  if (speaker) {
    const update = () => show(speaker.volumeIcon || "audio-volume-high-symbolic", speaker.mute ? 0 : speaker.volume)
    speaker.connect("notify::volume", update)
    speaker.connect("notify::mute", update)
  }

  const osdFile = `${CACHE}/osd`
  if (!fileExists(osdFile)) writeFile(osdFile, "")
  monitorFile(osdFile, () => {
    const [kind, value] = readText(osdFile).split(" ")
    if (kind === "brightness") show("display-brightness-symbolic", Number(value) / 100)
  })

  const { BOTTOM } = Astal.WindowAnchor

  return (
    <window
      name="osd"
      namespace="osd"
      class="OSD"
      visible={visible}
      anchor={BOTTOM}
      marginBottom={120}
      exclusivity={Astal.Exclusivity.IGNORE}
      layer={Astal.Layer.OVERLAY}
      application={app}
    >
      <box class="osd-box" spacing={14}>
        <image iconName={icon} pixelSize={22} />
        <levelbar hexpand widthRequest={220} valign={Gtk.Align.CENTER} value={level} />
        <label class="pct" widthChars={4} label={level.as((v) => `${Math.round(v * 100)}%`)} />
      </box>
    </window>
  )
}

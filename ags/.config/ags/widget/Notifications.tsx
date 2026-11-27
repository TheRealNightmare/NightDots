import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createState, For } from "ags"
import { timeout } from "ags/time"
import Pango from "gi://Pango"
import GLib from "gi://GLib"
import AstalNotifd from "gi://AstalNotifd"

const DEFAULT_TIMEOUT = 6000

function urgencyClass(n: AstalNotifd.Notification) {
  switch (n.urgency) {
    case AstalNotifd.Urgency.LOW: return "low"
    case AstalNotifd.Urgency.CRITICAL: return "critical"
    default: return "normal"
  }
}

function timeLabel(unix: number) {
  return GLib.DateTime.new_from_unix_local(unix).format("%H:%M") ?? ""
}

export function Card({ n }: { n: AstalNotifd.Notification }) {
  const icon = n.appIcon || n.desktopEntry || "dialog-information-symbolic"

  return (
    <box class={`notification ${urgencyClass(n)}`} orientation={Gtk.Orientation.VERTICAL} widthRequest={380}>
      <box class="header" spacing={8}>
        <image iconName={icon} pixelSize={16} />
        <label class="app-name" label={n.appName || "Notification"} hexpand xalign={0} />
        <label class="time" label={timeLabel(n.time)} />
        <button class="close" onClicked={() => n.dismiss()}>
          <image iconName="window-close-symbolic" />
        </button>
      </box>
      <box class="content" spacing={12}>
        {n.image && GLib.file_test(n.image, GLib.FileTest.EXISTS) && (
          <image class="image" file={n.image} pixelSize={48} valign={Gtk.Align.START} />
        )}
        <box orientation={Gtk.Orientation.VERTICAL} hexpand>
          <label class="summary" xalign={0} label={n.summary} wrap
                 maxWidthChars={40} ellipsize={Pango.EllipsizeMode.END} lines={2} />
          {n.body && (
            <label class="body" xalign={0} label={n.body} wrap useMarkup
                   maxWidthChars={44} lines={4} ellipsize={Pango.EllipsizeMode.END} />
          )}
        </box>
      </box>
      {n.actions.length > 0 && (
        <box class="actions" spacing={6} homogeneous>
          {n.actions.map((a) => (
            <button onClicked={() => n.invoke(a.id)}>
              <label label={a.label} />
            </button>
          ))}
        </box>
      )}
    </box>
  )
}

// Notification popups in the top-right corner (replaces mako).
// No fixed monitor: popups appear on the monitor you are using.
export default function Notifications() {
  const notifd = AstalNotifd.get_default()
  const [list, setList] = createState<AstalNotifd.Notification[]>([])

  // Removing a popup only hides it; the notification stays in the
  // quick-settings history until dismissed there.
  const remove = (id: number) => setList((ns) => ns.filter((n) => n.id !== id))

  notifd.connect("notified", (_, id) => {
    const n = notifd.get_notification(id)
    if (!n || notifd.dontDisturb) return   // DND: kept in history, no popup
    setList((ns) => [n, ...ns.filter((x) => x.id !== id)])

    // Critical notifications stay until dismissed
    if (n.urgency !== AstalNotifd.Urgency.CRITICAL) {
      const ms = n.expireTimeout > 0 ? n.expireTimeout : DEFAULT_TIMEOUT
      timeout(ms, () => remove(id))
    }
  })
  notifd.connect("resolved", (_, id) => remove(id))

  const { TOP, RIGHT } = Astal.WindowAnchor

  return (
    <window
      name="notifications"
      namespace="notifications"
      class="Notifications"
      visible={list.as((ns) => ns.length > 0)}
      anchor={TOP | RIGHT}
      exclusivity={Astal.Exclusivity.NORMAL}
      layer={Astal.Layer.OVERLAY}
      application={app}
    >
      <box orientation={Gtk.Orientation.VERTICAL} spacing={8}>
        <For each={list}>{(n) => <Card n={n} />}</For>
      </box>
    </window>
  )
}

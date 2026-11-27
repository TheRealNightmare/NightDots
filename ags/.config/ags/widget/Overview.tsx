import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createBinding, For } from "ags"
import Pango from "gi://Pango"
import AstalHyprland from "gi://AstalHyprland"
import { run } from "../lib/util"

const WORKSPACES = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const MAX_ROWS = 5

// Hyprland 0.55+ dispatchers are Lua expressions
const goTo = (id: number) => run(["hyprctl", "dispatch", `hl.dsp.focus({ workspace = ${id} })`])

function iconFor(c: AstalHyprland.Client) {
  const cls = (c.class || c.initialClass || "").toLowerCase()
  const theme = Gtk.IconTheme.get_for_display(Gdk.Display.get_default()!)
  for (const name of [cls, cls.split(".").pop() ?? "", `${cls}-desktop`]) {
    if (name && theme.has_icon(name)) return name
  }
  return "application-x-executable"
}

// Workspace overview — Super+W. Every workspace with its windows; click to jump.
export default function Overview() {
  const hypr = AstalHyprland.get_default()
  const clients = createBinding(hypr, "clients")
  const focused = createBinding(hypr, "focusedWorkspace")
  let win: Astal.Window

  function Card({ id }: { id: number }) {
    const mine = clients.as((cs) =>
      cs.filter((c) => c.workspace?.id === id).sort((a, b) => a.x - b.x || a.y - b.y),
    )
    const cls = focused.as((fw) => (fw?.id === id ? "ws-card focused" : "ws-card"))

    return (
      <button
        class={mine.as((m) => (m.length === 0 ? "ws-card empty" : "ws-card"))}
        onClicked={() => {
          win.visible = false
          goTo(id)
        }}
      >
        <box class={cls} orientation={Gtk.Orientation.VERTICAL} spacing={6} widthRequest={230} heightRequest={150}>
          <box>
            <label class="ws-num" label={String(id)} hexpand xalign={0} />
            <label class="ws-count" label={mine.as((m) => (m.length ? `${m.length} window${m.length > 1 ? "s" : ""}` : "empty"))} />
          </box>
          <For each={mine.as((m) => m.slice(0, MAX_ROWS))}>
            {(c) => (
              <box class="ws-client" spacing={8}>
                <image iconName={iconFor(c)} pixelSize={18} />
                <label
                  xalign={0}
                  hexpand
                  label={createBinding(c, "title")}
                  maxWidthChars={24}
                  ellipsize={Pango.EllipsizeMode.END}
                />
              </box>
            )}
          </For>
          <label
            class="ws-more"
            xalign={0}
            visible={mine.as((m) => m.length > MAX_ROWS)}
            label={mine.as((m) => `+${m.length - MAX_ROWS} more`)}
          />
        </box>
      </button>
    )
  }

  return (
    <window
      $={(self) => (win = self)}
      name="overview"
      namespace="overview"
      class="Picker Overview"
      visible={false}
      exclusivity={Astal.Exclusivity.IGNORE}
      keymode={Astal.Keymode.EXCLUSIVE}
      layer={Astal.Layer.OVERLAY}
      application={app}
    >
      <Gtk.EventControllerKey
        onKeyPressed={(_c, keyval) => {
          if (keyval === Gdk.KEY_Escape) {
            win.visible = false
            return true
          }
          // 1-9, 0 jump straight to a workspace
          const n = keyval >= Gdk.KEY_0 && keyval <= Gdk.KEY_9 ? keyval - Gdk.KEY_0 : -1
          if (n >= 0) {
            win.visible = false
            goTo(n === 0 ? 10 : n)
            return true
          }
          return false
        }}
      />
      <box class="picker-box" orientation={Gtk.Orientation.VERTICAL} spacing={12}>
        <label class="title" xalign={0} label="Workspaces   ·   click or press 1–0, Esc to close" />
        <box spacing={12} homogeneous>
          {WORKSPACES.slice(0, 5).map((id) => <Card id={id} />)}
        </box>
        <box spacing={12} homogeneous>
          {WORKSPACES.slice(5).map((id) => <Card id={id} />)}
        </box>
      </box>
    </window>
  )
}

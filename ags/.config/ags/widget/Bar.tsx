import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createBinding, For, With } from "ags"
import { createPoll } from "ags/time"
import GLib from "gi://GLib"
import Pango from "gi://Pango"
import AstalHyprland from "gi://AstalHyprland"
import AstalWp from "gi://AstalWp"
import AstalBattery from "gi://AstalBattery"
import AstalTray from "gi://AstalTray"

// ── Left: workspaces + focused window title ──────────────────
function Workspaces() {
  const hypr = AstalHyprland.get_default()
  const focused = createBinding(hypr, "focusedWorkspace")
  const workspaces = createBinding(hypr, "workspaces").as((wss) =>
    wss.filter((ws) => ws.id > 0).sort((a, b) => a.id - b.id),
  )

  return (
    <box class="workspaces">
      <For each={workspaces}>
        {(ws) => (
          <button
            class={focused.as((fw) => (fw === ws ? "focused" : ""))}
            onClicked={() => ws.focus()}
          >
            <label label={String(ws.id)} />
          </button>
        )}
      </For>
    </box>
  )
}

function WindowTitle() {
  const hypr = AstalHyprland.get_default()
  const client = createBinding(hypr, "focusedClient")

  return (
    <box class="title">
      <With value={client}>
        {(c) =>
          c && (
            <label
              maxWidthChars={48}
              ellipsize={Pango.EllipsizeMode.END}
              label={createBinding(c, "title")}
            />
          )
        }
      </With>
    </box>
  )
}

// ── Center: clock with calendar popover ──────────────────────
function Clock() {
  const time = createPoll("", 1000, () =>
    GLib.DateTime.new_now_local().format("%a %d %b   %H:%M")!,
  )

  return (
    <menubutton class="clock">
      <label label={time} />
      <popover>
        <Gtk.Calendar />
      </popover>
    </menubutton>
  )
}

// ── Right: tray, volume, battery ─────────────────────────────
function Tray() {
  const tray = AstalTray.get_default()
  const items = createBinding(tray, "items")

  const init = (btn: Gtk.MenuButton, item: AstalTray.TrayItem) => {
    btn.menuModel = item.menuModel
    btn.insert_action_group("dbusmenu", item.actionGroup)
    item.connect("notify::action-group", () => {
      btn.insert_action_group("dbusmenu", item.actionGroup)
    })
  }

  return (
    <box class="tray">
      <For each={items}>
        {(item) => (
          <menubutton $={(self) => init(self, item)}>
            <image gicon={createBinding(item, "gicon")} />
          </menubutton>
        )}
      </For>
    </box>
  )
}

function Volume() {
  const speaker = AstalWp.get_default()!.defaultSpeaker

  return (
    <button
      class="pill volume"
      onClicked={() => GLib.spawn_command_line_async("pavucontrol")}
    >
      <box spacing={6}>
        <image iconName={createBinding(speaker, "volumeIcon")} />
        <label
          label={createBinding(speaker, "volume").as(
            (v) => `${Math.round(v * 100)}%`,
          )}
        />
      </box>
    </button>
  )
}

function Battery() {
  const bat = AstalBattery.get_default()

  return (
    <box class="pill battery" spacing={6} visible={createBinding(bat, "isPresent")}>
      <image iconName={createBinding(bat, "iconName")} />
      <label
        label={createBinding(bat, "percentage").as(
          (p) => `${Math.round(p * 100)}%`,
        )}
      />
    </box>
  )
}

// ── The bar window ───────────────────────────────────────────
export default function Bar(gdkmonitor: Gdk.Monitor) {
  const { TOP, LEFT, RIGHT } = Astal.WindowAnchor

  return (
    <window
      visible
      name="bar"
      namespace="bar"
      class="Bar"
      gdkmonitor={gdkmonitor}
      exclusivity={Astal.Exclusivity.EXCLUSIVE}
      anchor={TOP | LEFT | RIGHT}
      application={app}
    >
      <centerbox class="bar-inner">
        <box $type="start" spacing={8}>
          <Workspaces />
          <WindowTitle />
        </box>
        <box $type="center">
          <Clock />
        </box>
        <box $type="end" spacing={8}>
          <Tray />
          <Volume />
          <Battery />
        </box>
      </centerbox>
    </window>
  )
}

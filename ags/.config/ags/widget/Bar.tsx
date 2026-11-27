import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createBinding, For, With } from "ags"
import { createPoll } from "ags/time"
import { CACHE, fileExists, sh } from "../lib/util"
import GLib from "gi://GLib"
import Pango from "gi://Pango"
import AstalHyprland from "gi://AstalHyprland"
import AstalWp from "gi://AstalWp"
import AstalBattery from "gi://AstalBattery"
import AstalTray from "gi://AstalTray"
import AstalNetwork from "gi://AstalNetwork"
import AstalNotifd from "gi://AstalNotifd"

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

// Opens the quick-settings panel; shows network + DND state at a glance
function SystemButton() {
  const net = AstalNetwork.get_default()
  const notifd = AstalNotifd.get_default()
  const netIcon = net.wifi
    ? createBinding(net.wifi, "iconName")
    : net.wired
      ? createBinding(net.wired, "iconName")
      : "network-offline-symbolic"

  return (
    <button class="pill system" onClicked={() => app.toggle_window("quicksettings")}>
      <box spacing={8}>
        <image iconName={netIcon} />
        <image
          iconName="notifications-disabled-symbolic"
          visible={createBinding(notifd, "dontDisturb")}
        />
        <label
          class="notif-count"
          visible={createBinding(notifd, "notifications").as((ns) => ns.length > 0)}
          label={createBinding(notifd, "notifications").as((ns) => String(ns.length))}
        />
        <image iconName="system-shutdown-symbolic" />
      </box>
    </button>
  )
}

// Red "REC" pill while nightdots-record is running; click to stop
function Recording() {
  const recording = createPoll(false, 1000, () => fileExists(`${CACHE}/recording`))
  return (
    <button class="pill recording" visible={recording} onClicked={() => sh("nightdots-record stop")}>
      <box spacing={6}>
        <image iconName="media-record-symbolic" />
        <label label="REC" />
      </box>
    </button>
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
          <Recording />
          <Tray />
          <Volume />
          <Battery />
          <SystemButton />
        </box>
      </centerbox>
    </window>
  )
}

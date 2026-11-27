import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createBinding, createState, For, With } from "ags"
import { execAsync, exec } from "ags/process"
import GLib from "gi://GLib"
import Pango from "gi://Pango"
import AstalWp from "gi://AstalWp"
import AstalNetwork from "gi://AstalNetwork"
import AstalBluetooth from "gi://AstalBluetooth"
import AstalMpris from "gi://AstalMpris"
import AstalNotifd from "gi://AstalNotifd"
import { Card } from "./Notifications"
import { CACHE, fileExists, setting } from "../lib/util"

const sh = (cmd: string) => execAsync(["bash", "-c", cmd]).catch(print)

let win: Astal.Window
const hide = () => (win.visible = false)
// Widgets register refresh callbacks that run each time the panel opens
const onOpen: (() => void)[] = []

// ── Header: user, theme toggle, lock, power ─────────────────
function Header() {
  const [powerOpen, setPowerOpen] = createState(false)
  let dark = false
  try {
    const [ok, bytes] = GLib.file_get_contents(`${GLib.get_home_dir()}/.config/nightdots/theme`)
    dark = ok && new TextDecoder().decode(bytes).trim() === "mocha"
  } catch {}

  const power: [string, string, string][] = [
    ["system-lock-screen-symbolic", "Lock", "loginctl lock-session"],
    ["weather-clear-night-symbolic", "Suspend", "systemctl suspend"],
    ["system-log-out-symbolic", "Log out", "hyprctl dispatch 'hl.dsp.exit()'"],
    ["system-reboot-symbolic", "Restart", "systemctl reboot"],
    ["system-shutdown-symbolic", "Shut down", "systemctl poweroff"],
  ]

  return (
    <box orientation={Gtk.Orientation.VERTICAL}>
      <box class="header" spacing={8}>
        {fileExists(`${CACHE}/avatar-round.png`) ? (
          <image class="avatar" file={`${CACHE}/avatar-round.png`} pixelSize={40} />
        ) : (
          <image iconName="avatar-default-symbolic" pixelSize={28} />
        )}
        <box orientation={Gtk.Orientation.VERTICAL} hexpand valign={Gtk.Align.CENTER}>
          <label class="user" xalign={0} label={GLib.get_real_name() || GLib.get_user_name()} />
          <label class="host" xalign={0} label={GLib.get_host_name()} />
        </box>
        <button
          class="icon-btn"
          tooltipText={dark ? "Switch to light" : "Switch to dark"}
          onClicked={() => { hide(); sh("nightdots-theme toggle") }}
        >
          <image iconName={dark ? "weather-clear-symbolic" : "weather-clear-night-symbolic"} />
        </button>
        <button class="icon-btn" tooltipText="Lock" onClicked={() => { hide(); sh("loginctl lock-session") }}>
          <image iconName="system-lock-screen-symbolic" />
        </button>
        <button
          class={powerOpen.as((o) => (o ? "icon-btn danger active" : "icon-btn danger"))}
          tooltipText="Power"
          onClicked={() => setPowerOpen((o) => !o)}
        >
          <image iconName="system-shutdown-symbolic" />
        </button>
      </box>
      <revealer revealChild={powerOpen} transitionType={Gtk.RevealerTransitionType.SLIDE_DOWN}>
        <box class="power-row" spacing={6} homogeneous>
          {power.map(([icon, label, cmd]) => (
            <button onClicked={() => { hide(); sh(cmd) }}>
              <box orientation={Gtk.Orientation.VERTICAL} spacing={4}>
                <image iconName={icon} pixelSize={20} />
                <label label={label} />
              </box>
            </button>
          ))}
        </box>
      </revealer>
    </box>
  )
}

// ── Toggle tiles: network, bluetooth, do-not-disturb ────────
function Tile(props: {
  icon: any
  title: string
  subtitle: any
  active: any
  onToggle: () => void
  onSettings?: () => void
}) {
  return (
    <box class={props.active.as((a: boolean) => (a ? "tile active" : "tile"))} hexpand>
      <button class="tile-main" hexpand onClicked={props.onToggle}>
        <box spacing={10}>
          <image iconName={props.icon} pixelSize={18} />
          <box orientation={Gtk.Orientation.VERTICAL} valign={Gtk.Align.CENTER}>
            <label class="title" xalign={0} label={props.title} />
            <label class="subtitle" xalign={0} label={props.subtitle}
                   maxWidthChars={14} ellipsize={Pango.EllipsizeMode.END} />
          </box>
        </box>
      </button>
      {props.onSettings && (
        <button class="tile-more" onClicked={props.onSettings}>
          <image iconName="go-next-symbolic" />
        </button>
      )}
    </box>
  )
}

function NetworkTile() {
  const net = AstalNetwork.get_default()
  const wifi = net.wifi
  const settings = () => { hide(); sh("nm-connection-editor") }

  if (wifi) {
    return (
      <Tile
        icon={createBinding(wifi, "iconName")}
        title="Wi-Fi"
        subtitle={createBinding(wifi, "ssid").as((s) => s || "Not connected")}
        active={createBinding(wifi, "enabled")}
        onToggle={() => (wifi.enabled = !wifi.enabled)}
        onSettings={settings}
      />
    )
  }

  const wired = net.wired
  return (
    <Tile
      icon={wired ? createBinding(wired, "iconName") : "network-offline-symbolic"}
      title="Ethernet"
      subtitle={wired ? createBinding(wired, "internet").as((i) =>
        i === AstalNetwork.Internet.CONNECTED ? "Connected" : "Disconnected") : "No device"}
      active={wired ? createBinding(wired, "internet").as((i) => i === AstalNetwork.Internet.CONNECTED) : createState(false)[0]}
      onToggle={settings}
      onSettings={settings}
    />
  )
}

function BluetoothTile() {
  const bt = AstalBluetooth.get_default()
  const adapter = bt.adapter
  if (!adapter) return <box visible={false} />

  return (
    <Tile
      icon={createBinding(bt, "isPowered").as((p) => (p ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"))}
      title="Bluetooth"
      subtitle={createBinding(bt, "isConnected").as((c) => (c ? "Connected" : "No devices"))}
      active={createBinding(bt, "isPowered")}
      onToggle={() => (adapter.powered = !adapter.powered)}
      onSettings={() => { hide(); sh("blueman-manager") }}
    />
  )
}

function DndTile() {
  const notifd = AstalNotifd.get_default()
  const dnd = createBinding(notifd, "dontDisturb")
  return (
    <Tile
      icon={dnd.as((d) => (d ? "notifications-disabled-symbolic" : "preferences-system-notifications-symbolic"))}
      title="Do not disturb"
      subtitle={dnd.as((d) => (d ? "On" : "Off"))}
      active={dnd}
      onToggle={() => (notifd.dontDisturb = !notifd.dontDisturb)}
    />
  )
}

// Night light: auto (sunset→sunrise) / on / off
function NightLightTile() {
  const read = () => ({ mode: setting("nightlight", "auto"), active: setting("nightlight-active", "off") === "on" })
  const [state, setState] = createState(read())
  onOpen.push(() => setState(read()))

  return (
    <Tile
      icon="night-light-symbolic"
      title="Night light"
      subtitle={state.as((s) => (s.mode === "auto" ? `Auto · ${s.active ? "on" : "off"}` : s.mode === "on" ? "On" : "Off"))}
      active={state.as((s) => s.active)}
      onToggle={async () => {
        await sh("nightdots-nightlight cycle --quiet")
        setState(read())
      }}
    />
  )
}

// Performance: auto / normal / saver / gaming
function PerfTile() {
  const read = () => ({ mode: setting("perf", "auto"), active: setting("perf-active", "normal") })
  const [state, setState] = createState(read())
  onOpen.push(() => setState(read()))
  const icons: Record<string, string> = {
    normal: "power-profile-balanced-symbolic",
    lite: "power-profile-balanced-symbolic",
    saver: "power-profile-power-saver-symbolic",
    ultralight: "power-profile-power-saver-symbolic",
    gaming: "power-profile-performance-symbolic",
  }

  return (
    <Tile
      icon={state.as((s) => icons[s.active] ?? icons.normal)}
      title="Performance"
      subtitle={state.as((s) => (s.mode === "auto" ? `Auto · ${s.active}` : s.mode[0].toUpperCase() + s.mode.slice(1)))}
      active={state.as((s) => s.active !== "normal")}
      onToggle={async () => {
        await sh("nightdots-perf cycle --quiet")
        setState(read())
      }}
    />
  )
}

// One-tap actions (each closes the panel first)
function Actions() {
  const actions: [string, string, string][] = [
    ["camera-photo-symbolic", "Screenshot", "sleep 0.4; nightdots-shot region"],
    ["media-record-symbolic", "Record", "sleep 0.4; nightdots-record region"],
    ["preferences-desktop-wallpaper-symbolic", "Wallpaper", "ags toggle wallpapers"],
    ["face-smile-symbolic", "Emoji", "ags toggle emoji"],
    ["view-grid-symbolic", "Overview", "ags toggle overview"],
    ["input-keyboard-symbolic", "Keys", "ags toggle cheatsheet"],
  ]
  return (
    <box class="actions-row" spacing={6} homogeneous>
      {actions.map(([icon, label, cmd]) => (
        <button tooltipText={label} onClicked={() => { hide(); sh(cmd) }}>
          <box orientation={Gtk.Orientation.VERTICAL} spacing={4}>
            <image iconName={icon} pixelSize={18} />
            <label label={label} />
          </box>
        </button>
      ))}
    </box>
  )
}

// ── Sliders: volume, microphone, brightness ─────────────────
function VolumeSlider({ endpoint, fallbackIcon }: { endpoint: AstalWp.Endpoint; fallbackIcon: string }) {
  return (
    <box class="slider-row" spacing={10}>
      <button class="icon-btn" onClicked={() => (endpoint.mute = !endpoint.mute)}>
        <image iconName={createBinding(endpoint, "volumeIcon").as((i) => i || fallbackIcon)} />
      </button>
      <slider
        hexpand
        value={createBinding(endpoint, "volume")}
        onChangeValue={({ value }) => endpoint.set_volume(value)}
      />
    </box>
  )
}

function hasBacklight() {
  try {
    const dir = GLib.Dir.open("/sys/class/backlight", 0)
    const first = dir.read_name()
    dir.close()
    return first !== null
  } catch {
    return false
  }
}

function BrightnessSlider() {
  if (!hasBacklight()) return <box visible={false} />

  const read = () => {
    try {
      return Number(exec("brightnessctl get")) / Number(exec("brightnessctl max"))
    } catch {
      return 0.5
    }
  }
  const [level, setLevel] = createState(read())

  return (
    <box class="slider-row" spacing={10} $={() => onOpen.push(() => setLevel(read()))}>
      <image class="slider-icon" iconName="display-brightness-symbolic" />
      <slider
        hexpand
        value={level}
        onChangeValue={({ value }) => {
          setLevel(value)
          sh(`brightnessctl -q set ${Math.max(1, Math.round(value * 100))}%`)
        }}
      />
    </box>
  )
}

// ── Media player ────────────────────────────────────────────
function Media() {
  const mpris = AstalMpris.get_default()
  const player = createBinding(mpris, "players").as((ps) => ps[0] ?? null)

  return (
    <With value={player}>
      {(p) =>
        p && (
          <box class="media" spacing={10}>
            <image class="cover" iconName="audio-x-generic-symbolic" pixelSize={36} />
            <box orientation={Gtk.Orientation.VERTICAL} hexpand valign={Gtk.Align.CENTER}>
              <label class="title" xalign={0} maxWidthChars={24} ellipsize={Pango.EllipsizeMode.END}
                     label={createBinding(p, "title").as((t) => t || "Unknown")} />
              <label class="artist" xalign={0} maxWidthChars={24} ellipsize={Pango.EllipsizeMode.END}
                     label={createBinding(p, "artist").as((a) => a || p.identity || "")} />
            </box>
            <button class="icon-btn" onClicked={() => p.previous()}>
              <image iconName="media-skip-backward-symbolic" />
            </button>
            <button class="icon-btn" onClicked={() => p.play_pause()}>
              <image iconName={createBinding(p, "playbackStatus").as((s) =>
                s === AstalMpris.PlaybackStatus.PLAYING ? "media-playback-pause-symbolic" : "media-playback-start-symbolic")} />
            </button>
            <button class="icon-btn" onClicked={() => p.next()}>
              <image iconName="media-skip-forward-symbolic" />
            </button>
          </box>
        )
      }
    </With>
  )
}

// ── Notification history ────────────────────────────────────
function NotificationCenter() {
  const notifd = AstalNotifd.get_default()
  const notifications = createBinding(notifd, "notifications").as((ns) =>
    [...ns].sort((a, b) => b.time - a.time),
  )

  return (
    <box class="notif-center" orientation={Gtk.Orientation.VERTICAL} spacing={8}>
      <box>
        <label class="section" label="Notifications" hexpand xalign={0} />
        <button
          class="clear"
          visible={notifications.as((ns) => ns.length > 0)}
          onClicked={() => notifd.notifications.forEach((n) => n.dismiss())}
        >
          <label label="Clear all" />
        </button>
      </box>
      <label class="empty" label="No notifications" visible={notifications.as((ns) => ns.length === 0)} />
      <Gtk.ScrolledWindow
        propagateNaturalHeight
        maxContentHeight={360}
        hscrollbarPolicy={Gtk.PolicyType.NEVER}
        visible={notifications.as((ns) => ns.length > 0)}
      >
        <box orientation={Gtk.Orientation.VERTICAL} spacing={8}>
          <For each={notifications}>{(n) => <Card n={n} />}</For>
        </box>
      </Gtk.ScrolledWindow>
    </box>
  )
}

// ── The panel window ────────────────────────────────────────
// Toggle with `ags toggle quicksettings` (Super+A) or the bar button.
export default function QuickSettings() {
  const wp = AstalWp.get_default()!
  const { TOP, RIGHT } = Astal.WindowAnchor

  return (
    <window
      $={(self) => (win = self)}
      name="quicksettings"
      namespace="quicksettings"
      class="QuickSettings"
      visible={false}
      anchor={TOP | RIGHT}
      exclusivity={Astal.Exclusivity.NORMAL}
      keymode={Astal.Keymode.ON_DEMAND}
      layer={Astal.Layer.OVERLAY}
      application={app}
      onNotifyVisible={({ visible }) => visible && onOpen.forEach((fn) => fn())}
    >
      <Gtk.EventControllerKey
        onKeyPressed={(_c, keyval) => {
          if (keyval === Gdk.KEY_Escape) {
            hide()
            return true
          }
          return false
        }}
      />
      <box class="qs" orientation={Gtk.Orientation.VERTICAL} spacing={12} widthRequest={400}>
        <Header />
        <box spacing={8} homogeneous>
          <NetworkTile />
          <BluetoothTile />
        </box>
        <box spacing={8} homogeneous>
          <DndTile />
          <NightLightTile />
        </box>
        <box spacing={8} homogeneous>
          <PerfTile />
        </box>
        <Actions />
        <box class="sliders" orientation={Gtk.Orientation.VERTICAL} spacing={4}>
          {wp.defaultSpeaker && <VolumeSlider endpoint={wp.defaultSpeaker} fallbackIcon="audio-volume-high-symbolic" />}
          {wp.defaultMicrophone && <VolumeSlider endpoint={wp.defaultMicrophone} fallbackIcon="audio-input-microphone-symbolic" />}
          <BrightnessSlider />
        </box>
        <Media />
        <NotificationCenter />
      </box>
    </window>
  )
}

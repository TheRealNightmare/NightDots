import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createState, For } from "ags"
import { sh, chunk } from "../lib/util"

type Bind = { keys: string[]; desc: string }

const MODS: [number, string][] = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]]
const PRETTY: Record<string, string> = {
  Return: "Enter", slash: "/", period: ".", Escape: "Esc", Print: "PrtSc", Space: "Space",
  left: "←", right: "→", up: "↑", down: "↓", Tab: "Tab",
  "mouse:272": "Left drag", "mouse:273": "Right drag", mouse_down: "Scroll ↓", mouse_up: "Scroll ↑",
}

function prettyKey(modmask: number, key: string) {
  const mods = MODS.filter(([bit]) => modmask & bit).map(([, n]) => n)
  const k = PRETTY[key] ?? key.replace(/^XF86/, "").replace(/^Audio|^MonBrightness/, (m) => (m === "Audio" ? "Media " : "Brightness "))
  return [...mods, k].join(" + ")
}

// Hide the repetitive rows: arrows duplicate HJKL, workspaces 1–10 collapse to one line each.
function collapse(binds: Bind[]): Bind[] {
  const out: Bind[] = []
  let wsDone = false
  for (const b of binds) {
    if (/^(Workspace|Move to workspace) \d+$/.test(b.desc)) {
      if (!wsDone) {
        out.push({ keys: ["Super + 1 … 0"], desc: "Workspace 1–10" })
        out.push({ keys: ["Super + Shift + 1 … 0"], desc: "Move window to workspace 1–10" })
        wsDone = true
      }
      continue
    }
    out.push(b)
  }
  return out
}

async function loadBinds(): Promise<Bind[]> {
  const raw = await sh("hyprctl binds -j")
  let list: any[] = []
  try {
    list = JSON.parse(raw)
  } catch {
    return []
  }
  const byDesc = new Map<string, Bind>()
  for (const b of list) {
    if (b.submap && b.submap !== "") continue
    const desc: string = b.description || `${b.dispatcher ?? ""} ${b.arg ?? ""}`.trim()
    if (!desc) continue
    const keys = prettyKey(b.modmask ?? 0, b.key || (b.keycode ? `code:${b.keycode}` : "?"))
    const entry = byDesc.get(desc)
    if (entry) {
      if (!entry.keys.includes(keys) && entry.keys.length < 2) entry.keys.push(keys)
    } else {
      byDesc.set(desc, { keys: [keys], desc })
    }
  }
  return collapse([...byDesc.values()])
}

// Keybind cheatsheet — Super+/. Built live from `hyprctl binds`, so it never goes stale.
export default function Cheatsheet() {
  const [all, setAll] = createState<Bind[]>([])
  const [columns, setColumns] = createState<Bind[][]>([])
  let win: Astal.Window
  let entry: Gtk.Entry

  const layout = (q: string) => {
    const f = all.get().filter((b) =>
      (b.desc + " " + b.keys.join(" ")).toLowerCase().includes(q.toLowerCase()),
    )
    setColumns(chunk(f, Math.max(1, Math.ceil(f.length / 3))))
  }

  return (
    <window
      $={(self) => (win = self)}
      name="cheatsheet"
      namespace="cheatsheet"
      class="Picker Cheatsheet"
      visible={false}
      exclusivity={Astal.Exclusivity.IGNORE}
      keymode={Astal.Keymode.EXCLUSIVE}
      layer={Astal.Layer.OVERLAY}
      application={app}
      onNotifyVisible={async ({ visible }) => {
        if (!visible) return
        entry.set_text("")
        entry.grab_focus()
        setAll(await loadBinds())
        layout("")
      }}
    >
      <Gtk.EventControllerKey
        onKeyPressed={(_c, keyval) => {
          if (keyval === Gdk.KEY_Escape) {
            win.visible = false
            return true
          }
          return false
        }}
      />
      <box class="picker-box" orientation={Gtk.Orientation.VERTICAL} spacing={12}>
        <box spacing={12}>
          <label class="title" label="Keybinds" />
          <entry
            $={(self) => (entry = self)}
            class="search"
            hexpand
            placeholderText="Search…"
            primaryIconName="input-keyboard-symbolic"
            onNotifyText={({ text }) => layout(text)}
          />
        </box>
        <box spacing={24} homogeneous>
          <For each={columns}>
            {(col) => (
              <box orientation={Gtk.Orientation.VERTICAL} spacing={4} valign={Gtk.Align.START}>
                {col.map((b) => (
                  <box class="bind-row" spacing={12}>
                    <label class="keys" xalign={0} widthChars={22} label={b.keys.join("  /  ")} />
                    <label class="desc" xalign={0} hexpand label={b.desc} />
                  </box>
                ))}
              </box>
            )}
          </For>
        </box>
      </box>
    </window>
  )
}

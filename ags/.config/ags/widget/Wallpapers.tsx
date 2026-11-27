import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createState, For } from "ags"
import Gio from "gi://Gio"
import GLib from "gi://GLib"
import Pango from "gi://Pango"
import { sh, run, chunk, HOME } from "../lib/util"

type Wall = { type: "image" | "video"; path: string; thumb: string; name: string }

const COLS = 4
const WALL_DIR = GLib.getenv("NIGHTDOTS_WALL_DIR") || `${HOME}/Pictures/Wallpapers`

// Wallpaper picker — Super+Shift+W. Images and videos from ~/Pictures/Wallpapers.
export default function Wallpapers() {
  const [items, setItems] = createState<Wall[]>([])
  const [query, setQuery] = createState("")
  const [loading, setLoading] = createState(false)
  let win: Astal.Window
  let entry: Gtk.Entry

  const filtered = (all: Wall[], q: string) =>
    all.filter((w) => w.name.toLowerCase().includes(q.toLowerCase()))

  const [view, setView] = createState<Wall[][]>([])
  const refreshView = () => setView(chunk(filtered(items.get(), query.get()), COLS))

  async function load() {
    setLoading(true)
    const out = await sh("nightdots-wall list")
    const list: Wall[] = out
      .split("\n")
      .filter((l) => l.includes("\t"))
      .map((l) => {
        const [type, path, thumb] = l.split("\t")
        const base = GLib.path_get_basename(path)
        // built-in loops: "mocha-lofi-rain.mp4" -> "Lofi rain · dark"
        const m = base.match(/^(latte|mocha)-(.+)\.mp4$/)
        const name = m ? `${m[2].replace(/-/g, " ").replace(/^./, (c) => c.toUpperCase())} · ${m[1] === "mocha" ? "dark" : "light"}` : base
        return { type: type as Wall["type"], path, thumb, name }
      })
    setItems(list)
    setLoading(false)
    refreshView()
  }

  function pick(w: Wall) {
    win.visible = false
    run(["nightdots-wall", "set", w.path])
  }

  const { TOP } = Astal.WindowAnchor

  return (
    <window
      $={(self) => (win = self)}
      name="wallpapers"
      namespace="wallpapers"
      class="Picker Wallpapers"
      visible={false}
      anchor={TOP}
      marginTop={90}
      exclusivity={Astal.Exclusivity.IGNORE}
      keymode={Astal.Keymode.EXCLUSIVE}
      layer={Astal.Layer.OVERLAY}
      application={app}
      onNotifyVisible={({ visible }) => {
        if (visible) {
          entry.set_text("")
          entry.grab_focus()
          load()
        }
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
        <box spacing={8}>
          <entry
            $={(self) => (entry = self)}
            class="search"
            hexpand
            placeholderText="Filter wallpapers…"
            primaryIconName="image-x-generic-symbolic"
            onNotifyText={({ text }) => {
              setQuery(text)
              refreshView()
            }}
          />
          <button class="chip" tooltipText="Random" onClicked={() => { win.visible = false; sh("nightdots-wall random") }}>
            <image iconName="media-playlist-shuffle-symbolic" />
          </button>
          <button class="chip" tooltipText="Theme default" onClicked={() => { win.visible = false; sh("nightdots-wall default") }}>
            <image iconName="edit-undo-symbolic" />
          </button>
          <button class="chip" tooltipText="Open folder" onClicked={() => { win.visible = false; run(["bash", "-c", `mkdir -p "${WALL_DIR}" && xdg-open "${WALL_DIR}"`]) }}>
            <image iconName="folder-pictures-symbolic" />
          </button>
        </box>
        <label class="hint" visible={loading} label="Loading thumbnails…" />
        <label
          class="hint"
          visible={view.as((v) => v.length === 0)}
          label={`Put images or videos (mp4/webm) in ${WALL_DIR.replace(HOME, "~")}`}
        />
        <Gtk.ScrolledWindow
          propagateNaturalHeight
          maxContentHeight={560}
          hscrollbarPolicy={Gtk.PolicyType.NEVER}
        >
          <box orientation={Gtk.Orientation.VERTICAL} spacing={10}>
            <For each={view}>
              {(row) => (
                <box spacing={10}>
                  {row.map((w) => (
                    <button class="wall" tooltipText={w.name} onClicked={() => pick(w)}>
                      <box orientation={Gtk.Orientation.VERTICAL} spacing={4}>
                        <Gtk.Picture
                          file={Gio.File.new_for_path(w.thumb)}
                          contentFit={Gtk.ContentFit.COVER}
                          widthRequest={208}
                          heightRequest={117}
                        />
                        <box spacing={6}>
                          <label class="name" hexpand xalign={0} label={w.name} maxWidthChars={20} ellipsize={Pango.EllipsizeMode.END} />
                          {w.type === "video" && <label class="badge" label="LIVE" />}
                        </box>
                      </box>
                    </button>
                  ))}
                </box>
              )}
            </For>
          </box>
        </Gtk.ScrolledWindow>
      </box>
    </window>
  )
}

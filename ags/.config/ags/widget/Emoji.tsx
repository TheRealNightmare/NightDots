import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createState, For } from "ags"
import { readFile } from "ags/file"
import { run, chunk } from "../lib/util"

type Emoji = { ch: string; name: string; group: string }

const COLS = 10
const MAX = 120

function loadEmoji(): Emoji[] {
  try {
    return readFile(`${SRC}/data/emoji.tsv`)
      .split("\n")
      .filter(Boolean)
      .map((l) => {
        const [ch, name, group] = l.split("\t")
        return { ch, name, group }
      })
  } catch {
    return []
  }
}

// Emoji picker — Super+. Click (or Enter for the first result) to type it into
// the focused window; it's also copied to the clipboard.
export default function EmojiPicker() {
  const all = loadEmoji()
  const [rows, setRows] = createState<Emoji[][]>([])
  const [current, setCurrent] = createState<Emoji[]>([])
  let win: Astal.Window
  let entry: Gtk.Entry

  function search(q: string) {
    const words = q.toLowerCase().split(/\s+/).filter(Boolean)
    const hits = words.length
      ? all.filter((e) => words.every((w) => e.name.includes(w) || e.group.toLowerCase().includes(w)))
      : all
    const shown = hits.slice(0, MAX)
    setCurrent(shown)
    setRows(chunk(shown, COLS))
  }

  function pick(e?: Emoji) {
    if (!e) return
    win.visible = false
    run(["wl-copy", e.ch])
    // Type it into the window that had focus (needs wtype)
    run(["bash", "-c", 'command -v wtype >/dev/null && sleep 0.2 && wtype "$1"', "_", e.ch])
  }

  const { TOP } = Astal.WindowAnchor

  return (
    <window
      $={(self) => (win = self)}
      name="emoji"
      namespace="emoji"
      class="Picker Emoji"
      visible={false}
      anchor={TOP}
      marginTop={140}
      exclusivity={Astal.Exclusivity.IGNORE}
      keymode={Astal.Keymode.EXCLUSIVE}
      layer={Astal.Layer.OVERLAY}
      application={app}
      onNotifyVisible={({ visible }) => {
        if (!visible) return
        entry.set_text("")
        search("")
        entry.grab_focus()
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
      <box class="picker-box" orientation={Gtk.Orientation.VERTICAL} spacing={10} widthRequest={560}>
        <entry
          $={(self) => (entry = self)}
          class="search"
          placeholderText="Search emoji… (e.g. heart, smile, fire)"
          primaryIconName="face-smile-symbolic"
          onNotifyText={({ text }) => search(text)}
          onActivate={() => pick(current.get()[0])}
        />
        <Gtk.ScrolledWindow propagateNaturalHeight maxContentHeight={380} hscrollbarPolicy={Gtk.PolicyType.NEVER}>
          <box orientation={Gtk.Orientation.VERTICAL} spacing={2}>
            <For each={rows}>
              {(row) => (
                <box spacing={2} homogeneous>
                  {row.map((e) => (
                    <button class="emoji" tooltipText={e.name} onClicked={() => pick(e)}>
                      <label label={e.ch} />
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

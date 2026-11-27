import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createState, For } from "ags"
import Pango from "gi://Pango"
import { run, sh } from "../lib/util"

type Clip = { line: string; text: string; image: boolean }

const MAX = 60

// Clipboard history — Super+Shift+V (cliphist). Enter or click to copy again.
export default function Clipboard() {
  const [all, setAll] = createState<Clip[]>([])
  const [shown, setShown] = createState<Clip[]>([])
  let win: Astal.Window
  let entry: Gtk.Entry

  const filter = (q: string) =>
    setShown(all.get().filter((c) => c.text.toLowerCase().includes(q.toLowerCase())).slice(0, MAX))

  async function load() {
    const out = await sh("cliphist list")
    const clips = out
      .split("\n")
      .filter((l) => l.includes("\t"))
      .map((line) => {
        const text = line.slice(line.indexOf("\t") + 1)
        return { line, text, image: text.startsWith("[[ binary data") }
      })
    setAll(clips)
    filter(entry.get_text())
  }

  function pick(c?: Clip) {
    if (!c) return
    win.visible = false
    run(["bash", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "_", c.line])
  }

  const { TOP } = Astal.WindowAnchor

  return (
    <window
      $={(self) => (win = self)}
      name="clipboard"
      namespace="clipboard"
      class="Picker Clipboard"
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
        entry.grab_focus()
        load()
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
      <box class="picker-box" orientation={Gtk.Orientation.VERTICAL} spacing={10} widthRequest={600}>
        <box spacing={8}>
          <entry
            $={(self) => (entry = self)}
            class="search"
            hexpand
            placeholderText="Search clipboard…"
            primaryIconName="edit-paste-symbolic"
            onNotifyText={({ text }) => filter(text)}
            onActivate={() => pick(shown.get()[0])}
          />
          <button
            class="chip"
            tooltipText="Clear history"
            onClicked={async () => {
              await sh("cliphist wipe")
              load()
            }}
          >
            <image iconName="user-trash-symbolic" />
          </button>
        </box>
        <label class="hint" label="Clipboard is empty" visible={shown.as((s) => s.length === 0)} />
        <Gtk.ScrolledWindow propagateNaturalHeight maxContentHeight={440} hscrollbarPolicy={Gtk.PolicyType.NEVER}>
          <box orientation={Gtk.Orientation.VERTICAL} spacing={4}>
            <For each={shown}>
              {(c) => (
                <button class="clip" onClicked={() => pick(c)}>
                  <box spacing={10}>
                    <image iconName={c.image ? "image-x-generic-symbolic" : "edit-copy-symbolic"} />
                    <label
                      xalign={0}
                      hexpand
                      label={c.image ? c.text.replace(/^\[\[ binary data /, "Image · ").replace(/ \]\]$/, "") : c.text}
                      maxWidthChars={60}
                      ellipsize={Pango.EllipsizeMode.END}
                    />
                  </box>
                </button>
              )}
            </For>
          </box>
        </Gtk.ScrolledWindow>
      </box>
    </window>
  )
}

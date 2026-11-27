import app from "ags/gtk4/app"
import { Astal, Gtk, Gdk } from "ags/gtk4"
import { createState, For } from "ags"
import Pango from "gi://Pango"
import AstalApps from "gi://AstalApps"

const MAX_RESULTS = 8

// App launcher — toggle with `ags toggle launcher` (Super+Space).
// Type to fuzzy-search, Enter launches the top result, Esc closes.
export default function Launcher() {
  const apps = new AstalApps.Apps()
  const [results, setResults] = createState<AstalApps.Application[]>([])

  let win: Astal.Window
  let entry: Gtk.Entry

  const defaultList = () =>
    apps.get_list()
      .sort((a, b) => b.frequency - a.frequency || a.name.localeCompare(b.name))
      .slice(0, MAX_RESULTS)

  function search(text: string) {
    setResults(text === "" ? defaultList() : apps.fuzzy_query(text).slice(0, MAX_RESULTS))
  }

  function launch(target?: AstalApps.Application) {
    if (!target) return
    win.visible = false
    target.launch()
  }

  function onKey(_c: Gtk.EventControllerKey, keyval: number) {
    if (keyval === Gdk.KEY_Escape) {
      win.visible = false
      return true
    }
    return false
  }

  const { TOP } = Astal.WindowAnchor

  return (
    <window
      $={(self) => (win = self)}
      name="launcher"
      namespace="launcher"
      class="Launcher"
      visible={false}
      anchor={TOP}
      marginTop={140}
      exclusivity={Astal.Exclusivity.IGNORE}
      keymode={Astal.Keymode.EXCLUSIVE}
      layer={Astal.Layer.OVERLAY}
      application={app}
      onNotifyVisible={({ visible }) => {
        if (visible) {
          entry.set_text("")
          search("")
          entry.grab_focus()
        }
      }}
    >
      <Gtk.EventControllerKey onKeyPressed={onKey} />
      <box class="launcher-box" orientation={Gtk.Orientation.VERTICAL} widthRequest={520}>
        <entry
          $={(self) => (entry = self)}
          class="search"
          placeholderText="Search apps…"
          primaryIconName="system-search-symbolic"
          onNotifyText={({ text }) => search(text)}
          onActivate={() => launch(results.get()[0])}
        />
        <box class="results" orientation={Gtk.Orientation.VERTICAL}>
          <For each={results}>
            {(item) => (
              <button class="app" onClicked={() => launch(item)}>
                <box spacing={12}>
                  <image iconName={item.iconName || "application-x-executable"} pixelSize={32} />
                  <box orientation={Gtk.Orientation.VERTICAL} valign={Gtk.Align.CENTER}>
                    <label class="name" xalign={0} label={item.name} />
                    <label
                      class="desc"
                      xalign={0}
                      visible={!!item.description}
                      label={item.description || ""}
                      maxWidthChars={50}
                      ellipsize={Pango.EllipsizeMode.END}
                    />
                  </box>
                </box>
              </button>
            )}
          </For>
        </box>
      </box>
    </window>
  )
}

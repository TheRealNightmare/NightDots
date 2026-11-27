import GLib from "gi://GLib"
import { execAsync } from "ags/process"

export const HOME = GLib.get_home_dir()
export const CACHE = `${GLib.get_user_cache_dir()}/nightdots`
export const STATE = `${HOME}/.config/nightdots`

GLib.mkdir_with_parents(CACHE, 0o755)
GLib.mkdir_with_parents(STATE, 0o755)

/** Run a shell command (PATH includes ~/.local/bin via hyprland env). */
export function sh(cmd: string) {
  return execAsync(["bash", "-c", cmd]).catch((e) => {
    printerr(`[nightdots] ${cmd}: ${e}`)
    return ""
  })
}

/** Run a command with arguments, no shell parsing (safe for user text). */
export function run(argv: string[]) {
  return execAsync(argv).catch((e) => {
    printerr(`[nightdots] ${argv.join(" ")}: ${e}`)
    return ""
  })
}

/** First line of a text file, or a fallback. */
export function readText(path: string, fallback = ""): string {
  try {
    const [ok, bytes] = GLib.file_get_contents(path)
    if (!ok) return fallback
    const t = new TextDecoder().decode(bytes).trim()
    return t.length ? t : fallback
  } catch {
    return fallback
  }
}

/** A NightDots setting from ~/.config/nightdots/<name>. */
export const setting = (name: string, fallback: string) =>
  readText(`${STATE}/${name}`, fallback).split("\n")[0]

export const fileExists = (path: string) => GLib.file_test(path, GLib.FileTest.EXISTS)

/** Split an array into rows of n. */
export function chunk<T>(items: T[], n: number): T[][] {
  const rows: T[][] = []
  for (let i = 0; i < items.length; i += n) rows.push(items.slice(i, i + n))
  return rows
}

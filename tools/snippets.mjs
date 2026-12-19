// Shared logic for code snippets in the book.
//
// Each chapter has a full code snapshot in code/chNN/. Source files mark regions:
//
//   //> region-name
//   ...code...
//   //< region-name
//
// A chapter page refers to a region with a line `@code region-name` or to a whole file with
// `@code path/to/File.swift`. The snippet is compared with the previous snapshot, so the book can
// show which lines are new (++) and which were removed (--).

import fs from 'node:fs'
import path from 'node:path'
import { diffArrays } from 'diff'

export const repoRoot = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..')
export const codeRoot = path.join(repoRoot, 'code')

const MARKER_RE = /^\s*\/\/([<>])\s*([A-Za-z0-9_.-]+)\s*$/
// Files that take part in snippets and coverage checks.
export const SOURCE_EXT = new Set(['.swift', '.metal'])

export function chapterDir(chapter) {
  return path.join(codeRoot, chapter)
}

export function previousChapter(chapter) {
  const n = Number(chapter.replace(/^ch/, ''))
  for (let i = n - 1; i >= 0; i--) {
    const name = `ch${String(i).padStart(2, '0')}`
    if (fs.existsSync(chapterDir(name))) return name
  }
  return null
}

// Parses a file: returns stripped lines (markers removed) and regions in stripped coordinates.
export function parseFile(text, fileLabel = '') {
  const raw = text.replace(/\r\n/g, '\n').split('\n')
  if (raw.length && raw[raw.length - 1] === '') raw.pop()
  const lines = []
  const raw1 = [] // 1-based line number in the source file for each stripped line
  const regions = new Map()
  const open = []
  const errors = []
  raw.forEach((line, i) => {
    const m = MARKER_RE.exec(line)
    if (!m) {
      lines.push(line)
      raw1.push(i + 1)
      return
    }
    const [, kind, name] = m
    if (kind === '>') {
      if (regions.has(name) || open.some((o) => o.name === name)) {
        errors.push(`${fileLabel}:${i + 1}: duplicate region '${name}'`)
      }
      open.push({ name, start: lines.length, line: i + 1 })
    } else {
      const idx = open.map((o) => o.name).lastIndexOf(name)
      if (idx < 0) {
        errors.push(`${fileLabel}:${i + 1}: closing marker for unknown region '${name}'`)
        return
      }
      const [o] = open.splice(idx, 1)
      regions.set(name, { name, start: o.start, end: lines.length })
    }
  })
  for (const o of open) errors.push(`${fileLabel}:${o.line}: region '${o.name}' is not closed`)
  // Source line number (with markers) of stripped line `i`; past the end — after the last code line.
  const rawLine = (i) => (i < raw1.length ? raw1[i] : (raw1.at(-1) ?? 0) + 1)
  return { lines, regions, errors, rawLine }
}

export function listSourceFiles(dir) {
  const out = []
  const walk = (d) => {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      if (e.name.startsWith('.') || e.name === 'build' || e.name === 'DerivedData') continue
      const p = path.join(d, e.name)
      if (e.isDirectory()) walk(p)
      else if (SOURCE_EXT.has(path.extname(e.name))) out.push(path.relative(dir, p))
    }
  }
  if (fs.existsSync(dir)) walk(dir)
  return out.sort()
}

const snapshotCache = new Map()

// Loads all source files of a snapshot. Not cached in dev mode, so edits show up.
export function loadSnapshot(chapter, { cache = false } = {}) {
  if (cache && snapshotCache.has(chapter)) return snapshotCache.get(chapter)
  const dir = chapterDir(chapter)
  const files = new Map()
  const errors = []
  for (const rel of listSourceFiles(dir)) {
    const parsed = parseFile(fs.readFileSync(path.join(dir, rel), 'utf8'), `code/${chapter}/${rel}`)
    files.set(rel, parsed)
    errors.push(...parsed.errors)
  }
  const snap = { chapter, files, errors }
  if (cache) snapshotCache.set(chapter, snap)
  return snap
}

// Finds a region by name in a snapshot. Region names must be unique per snapshot.
export function findRegion(snap, name) {
  const hits = []
  for (const [file, parsed] of snap.files) {
    if (parsed.regions.has(name)) hits.push({ file, region: parsed.regions.get(name) })
  }
  return hits
}

// For each line of `cur`, returns 'same' or 'added'; and removed lines grouped by the index of the
// current line before which they were removed.
export function lineStatus(prevLines, curLines) {
  const status = new Array(curLines.length).fill('added')
  const removedBefore = new Map()
  if (!prevLines) return { status, removedBefore }
  const parts = diffArrays(prevLines, curLines)
  let ci = 0
  for (const part of parts) {
    if (part.added) {
      ci += part.value.length
    } else if (part.removed) {
      const list = removedBefore.get(ci) ?? []
      list.push(...part.value)
      removedBefore.set(ci, list)
    } else {
      for (let k = 0; k < part.value.length; k++) status[ci + k] = 'same'
      ci += part.value.length
    }
  }
  return { status, removedBefore }
}

const CONTEXT = 2

// Builds the snippet: code lines, the kind of each line, and a caption.
// `action` overrides the computed caption action, e.g. «заменить содержимое».
export function buildSnippet(chapter, ref, action = null) {
  const snap = loadSnapshot(chapter)
  let file
  let start
  let end
  let wholeFile = false
  if (ref.includes('/') || SOURCE_EXT.has(path.extname(ref))) {
    file = ref
    const parsed = snap.files.get(file)
    if (!parsed) throw new Error(`@code ${ref}: file not found in code/${chapter}`)
    start = 0
    end = parsed.lines.length
    wholeFile = true
  } else {
    const hits = findRegion(snap, ref)
    if (hits.length === 0) throw new Error(`@code ${ref}: region not found in code/${chapter}`)
    if (hits.length > 1) {
      throw new Error(`@code ${ref}: region is defined in several files: ${hits.map((h) => h.file).join(', ')}`)
    }
    file = hits[0].file
    start = hits[0].region.start
    end = hits[0].region.end
  }
  const cur = snap.files.get(file).lines
  const prevChapter = previousChapter(chapter)
  const prevParsed = prevChapter ? loadSnapshot(prevChapter).files.get(file) : null
  const prevLines = prevParsed ? prevParsed.lines : null
  const { status, removedBefore } = lineStatus(prevLines, cur)

  // A region that is added in the middle of a file includes the new blank lines before it, so the
  // reader sees that the new code is separated by an empty line.
  if (!wholeFile) {
    while (
      start > 0 &&
      cur[start - 1].trim() === '' &&
      (prevLines === null || status[start - 1] === 'added') &&
      !(removedBefore.get(start - 1) ?? []).some((l) => l.trim() !== '')
    ) {
      start--
    }
  }

  // Each output line gets a kind: 'a' added, 'r' removed, 'c' context, '.' unchanged.
  const out = []
  const kinds = []
  const push = (line, kind) => {
    out.push(line)
    kinds.push(kind)
  }
  let added = 0
  let removed = 0
  let same = 0
  const showDiff = prevLines !== null
  const shownRemovals = []
  const emitRemoved = (k) => {
    // Removed blank lines are not shown: there is nothing to look for in the file.
    for (const l of removedBefore.get(k) ?? []) {
      if (l.trim() === '') continue
      push(l, 'r')
      removed++
      if (shownRemovals.at(-1) !== k) shownRemovals.push(k)
    }
  }
  // Context lines locate the change, so they must be lines the reader already has: only lines that
  // existed in the previous snapshot, right next to the region.
  // Stop context at removed lines too: the reader's file still has them between the context lines.
  const removedAt = (i) => (removedBefore.get(i) ?? []).some((l) => l.trim() !== '')
  if (showDiff && !wholeFile) {
    let from = start
    while (from > 0 && start - from < CONTEXT && status[from - 1] === 'same' && (from === start || !removedAt(from))) from--
    for (let i = from; i < start; i++) push(cur[i], 'c')
  }
  for (let i = start; i < end; i++) {
    if (showDiff) emitRemoved(i)
    if (showDiff && status[i] === 'added') {
      push(cur[i], 'a')
      if (cur[i].trim() !== '') added++
    } else {
      push(cur[i], '.')
      if (cur[i].trim() !== '') same++
    }
  }
  if (showDiff) emitRemoved(end)
  if (showDiff && !wholeFile) {
    let to = end
    while (to < cur.length && to - end < CONTEXT && status[to] === 'same' && (to === end || !removedAt(to))) to++
    for (let i = end; i < to; i++) push(cur[i], 'c')
  }

  if (action) {
    // keep the override
  } else if (!prevLines) action = start === 0 ? 'новый файл' : 'добавить в файл'
  else if (added === 0 && removed === 0) action = 'без изменений'
  else if (removed === 0 && same === 0) action = 'добавить'
  else if (added === 0) action = 'удалить'
  else action = 'изменить'

  return { file, action, code: out.join('\n'), kinds: kinds.join(''), lang: langFor(file), shownRemovals }
}

function langFor(file) {
  if (file.endsWith('.metal')) return 'cpp'
  return 'swift'
}

// Lines added in `chapter` compared to its previous snapshot, per file. Used by the coverage check.
export function changedLines(chapter) {
  const snap = loadSnapshot(chapter)
  const prevChapter = previousChapter(chapter)
  const prev = prevChapter ? loadSnapshot(prevChapter) : null
  const result = []
  for (const [file, parsed] of snap.files) {
    const prevLines = prev?.files.get(file)?.lines ?? null
    const { status, removedBefore } = lineStatus(prevLines, parsed.lines)
    const lines = []
    status.forEach((s, i) => {
      if (s === 'added' && parsed.lines[i].trim() !== '') lines.push(i)
    })
    // Places (current line index) before which non-blank lines were removed.
    const removals = [...removedBefore.entries()]
      .filter(([, ls]) => ls.some((l) => l.trim() !== ''))
      .map(([k, ls]) => ({ at: k, lines: ls.filter((l) => l.trim() !== '') }))
    if (lines.length || removals.length) result.push({ file, lines, removals, parsed })
  }
  const removedFiles = prev ? [...prev.files.keys()].filter((f) => !snap.files.has(f)) : []
  return { result, removedFiles, errors: snap.errors }
}

// ---------------------------------------------------------------------------------------------
// `@code` directives in Markdown. The site plugin and check-book both use this function on
// markdown-it tokens, so they agree on what is a directive.

// Actions a chapter may set by hand after `@code <ref>`.
export const KNOWN_ACTIONS = new Set([
  'новый файл',
  'заменить содержимое',
  'перенести файл',
  'добавить',
  'добавить в файл',
  'изменить',
  'удалить',
  'без изменений',
])

const CODE_RE = /^@code[^\S\n]+(\S+)(?:[^\S\n]+([^\n]+?))?[^\S\n]*$/
const MENTION_RE = /^\s*@code(\s|$)/

// Returns `@code` directives: { index, line (1-based, in the parsed text), ref, action, error }.
// `index` is the paragraph_open token when the mention is in a paragraph (its 3 tokens may be
// replaced: by the snippet or by an error box), and null for a mention in a heading, a table cell
// or an HTML block, where replacing tokens would break the page. A valid directive is a paragraph that consists of the single `@code` line.
// A mention of `@code` at the start of a line anywhere else (inside a longer paragraph, a heading,
// a table, an HTML block) is an error: the site would show it as plain text.
export function findDirectives(tokens) {
  const result = []
  tokens.forEach((t, i) => {
    let content
    if (t.type === 'inline') content = t.content
    else if (t.type === 'html_block') content = t.content
    else return
    const lines = content.split('\n')
    const at = lines.findIndex((l) => MENTION_RE.test(l))
    if (at < 0) return
    const block = t.type === 'inline' ? tokens[i - 1] : t
    const isParagraph = t.type === 'inline' && block?.type === 'paragraph_open'
    // Table cells have no line map: take it from the nearest token before that has one.
    let k = t.type === 'inline' ? i - 1 : i
    while (k > 0 && !tokens[k].map) k--
    const line = (tokens[k]?.map?.[0] ?? 0) + (tokens[k] === block ? at : 0) + 1
    const m = isParagraph ? CODE_RE.exec(content.trim()) : null
    if (!m) {
      const error = `'@code' must be a paragraph of its own: ${lines[at].trim().slice(0, 60)}`
      result.push({ index: isParagraph ? i - 1 : null, line, error })
    } else if (m[2] && !KNOWN_ACTIONS.has(m[2])) {
      result.push({ index: i - 1, line, ref: m[1], error: `@code ${m[1]}: unknown action '${m[2]}'` })
    } else {
      result.push({ index: i - 1, line, ref: m[1], action: m[2] ?? null })
    }
  })
  return result
}

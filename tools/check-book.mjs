#!/usr/bin/env node
// Checks that the book and the code snapshots agree:
//  - every `@code` reference in a chapter resolves; the line stands alone (blank lines around it),
//    and a hand-written caption action is one of KNOWN_ACTIONS;
//  - every line added in a chapter's snapshot (compared with the previous snapshot) is shown in the
//    chapter, i.e. lies inside a referenced region or file;
//  - every removal of non-blank lines is shown in at least one snippet;
//  - region markers are well-formed, and every region is used by its chapter.
// Line numbers in messages are those of the source file, with region markers.
// Usage: node tools/check-book.mjs [chNN ...]

import fs from 'node:fs'
import path from 'node:path'
import { repoRoot, buildSnippet, changedLines, loadSnapshot, SOURCE_EXT } from './snippets.mjs'

const bookDir = path.join(repoRoot, 'book')
// Actions a chapter may set by hand after `@code <ref>`.
const KNOWN_ACTIONS = new Set(['новый файл', 'заменить содержимое', 'добавить', 'добавить в файл', 'изменить', 'удалить', 'без изменений'])
const only = new Set(process.argv.slice(2))
let failures = 0
let warnings = 0

const fail = (msg) => {
  failures++
  console.log(`  ✗ ${msg}`)
}
const warn = (msg) => {
  warnings++
  console.log(`  ! ${msg}`)
}

function frontmatter(text) {
  const m = /^---\n([\s\S]*?)\n---/.exec(text)
  const data = {}
  if (m) {
    for (const line of m[1].split('\n')) {
      const kv = /^(\w+):\s*(.*)$/.exec(line)
      if (kv) data[kv[1]] = kv[2].replace(/^['"]|['"]$/g, '')
    }
  }
  return data
}

const chapters = fs
  .readdirSync(bookDir)
  .filter((f) => /^\d\d-.*\.md$/.test(f))
  .sort()
  .map((f) => {
    const text = fs.readFileSync(path.join(bookDir, f), 'utf8')
    return { file: f, text, fm: frontmatter(text) }
  })
  .filter((c) => c.fm.code && (only.size === 0 || only.has(c.fm.code)))

for (const ch of chapters) {
  const chapter = ch.fm.code
  console.log(`${ch.file} → code/${chapter}`)
  const snap = loadSnapshot(chapter)
  for (const e of snap.errors) fail(e)

  // Refs used by the chapter (outside fenced code blocks).
  const refs = []
  let fence = null // the opening fence marker while inside a fenced block
  const textLines = ch.text.split('\n')
  for (const [n, line] of textLines.entries()) {
    if (fence) {
      // A closing fence has the same character, at least the same length, and no info string.
      const close = /^\s*(`{3,}|~{3,})\s*$/.exec(line)?.[1]
      if (close && close[0] === fence[0] && close.length >= fence.length) fence = null
      continue
    }
    const open = /^\s*(`{3,}|~{3,})/.exec(line)?.[1]
    if (open) {
      fence = open
      continue
    }
    // Like Markdown: up to 3 spaces of indentation, more is an indented code block.
    if (!/^ {0,3}@code(\s|$)/.test(line)) continue
    const m = /^@code[^\S\n]+(\S+)(?:[^\S\n]+([^\n]+?))?[^\S\n]*$/.exec(line.trim())
    if (!m) {
      fail(`malformed @code line: ${line.trim()}`)
      continue
    }
    refs.push(m[1])
    if (m[2] && !KNOWN_ACTIONS.has(m[2])) fail(`@code ${m[1]}: unknown action '${m[2]}'`)
    const next = (textLines[n + 1] ?? '').trim()
    if (next !== '' && !/^:{3,}$/.test(next)) fail(`@code ${m[1]}: the next line must be blank`)
    const prev = (textLines[n - 1] ?? '').trim()
    if (prev !== '' && !/^:{3,}/.test(prev) && !/^#/.test(prev)) fail(`@code ${m[1]}: the previous line must be blank`)
  }

  const covered = new Map() // file -> Set(line)
  const shownRemovals = new Map() // file -> Set(index)
  const usedRegions = new Set()
  for (const ref of refs) {
    try {
      const s = buildSnippet(chapter, ref)
      if (!shownRemovals.has(s.file)) shownRemovals.set(s.file, new Set())
      for (const k of s.shownRemovals) shownRemovals.get(s.file).add(k)
    } catch (e) {
      fail(e.message)
      continue
    }
    const isFile = ref.includes('/') || SOURCE_EXT.has(path.extname(ref))
    for (const [file, parsed] of snap.files) {
      let range = null
      if (isFile && file === ref) range = [0, parsed.lines.length]
      if (!isFile && parsed.regions.has(ref)) {
        const r = parsed.regions.get(ref)
        range = [r.start, r.end]
        usedRegions.add(`${file}#${ref}`)
      }
      if (!range) continue
      if (!covered.has(file)) covered.set(file, new Set())
      for (let i = range[0]; i < range[1]; i++) covered.get(file).add(i)
    }
  }

  const given = new Set((ch.fm.given ?? '').split(/[\s,]+/).filter(Boolean))
  const { result, removedFiles } = changedLines(chapter)
  for (const { file, lines, removals, parsed } of result) {
    if (given.has(file)) continue
    for (const r of removals) {
      if (!shownRemovals.get(file)?.has(r.at)) {
        fail(`${file}: ${r.lines.length} removed line(s) before line ${parsed.rawLine(r.at)} are not shown\n      - ${r.lines[0].trim()}`)
      }
    }
    const missing = lines.filter((i) => !covered.get(file)?.has(i))
    if (missing.length) {
      const preview = missing
        .slice(0, 5)
        .map((i) => `      ${parsed.rawLine(i)}: ${parsed.lines[i].trim()}`)
        .join('\n')
      fail(`${file}: ${missing.length} new line(s) are not shown in the chapter\n${preview}`)
    }
  }
  for (const f of removedFiles) warn(`file removed in this chapter: ${f} (mention it in the text)`)

  for (const [file, parsed] of snap.files) {
    for (const name of parsed.regions.keys()) {
      if (!usedRegions.has(`${file}#${name}`)) warn(`region '${name}' in ${file} is not used`)
    }
  }
}

console.log(`\n${chapters.length} chapter(s), ${failures} error(s), ${warnings} warning(s)`)
process.exit(failures ? 1 : 0)

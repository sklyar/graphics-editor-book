#!/usr/bin/env node
// Checks that the book and the code snapshots agree:
//  - every `@code` reference in a chapter resolves; the line stands alone (blank lines around it),
//    and a hand-written caption action is one of KNOWN_ACTIONS. Directives are found with
//    markdown-it and the same function as the site plugin (findDirectives).
//  - every line added in a chapter's snapshot (compared with the previous snapshot) is shown in the
//    chapter, i.e. lies inside a referenced region or file;
//  - every removal of non-blank lines is shown in at least one snippet;
//  - region markers are well-formed, and every region is used by its chapter.
// Line numbers in messages are those of the source file, with region markers.
// Usage: node tools/check-book.mjs [chNN ...]

import fs from 'node:fs'
import path from 'node:path'
import MarkdownIt from 'markdown-it'
import container from 'markdown-it-container'
import { repoRoot, buildSnippet, changedLines, loadSnapshot, findDirectives, SOURCE_EXT } from './snippets.mjs'

const bookDir = path.join(repoRoot, 'book')
const only = new Set(process.argv.slice(2))

// The same block structure as the site: any `::: name` container, so paragraphs inside containers
// are split the same way as in VitePress.
const md = new MarkdownIt({ html: true }).use(container, 'any', { validate: () => true })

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

  // Directives, found exactly as the site plugin finds them. Frontmatter is blanked, keeping lines.
  const body = ch.text.replace(/^---\n[\s\S]*?\n---/, (fm) => fm.replace(/[^\n]/g, ''))
  const refs = []
  for (const d of findDirectives(md.parse(body, {}))) {
    if (d.error) fail(`${ch.file}:${d.line}: ${d.error}`)
    if (d.ref) refs.push(d.ref)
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

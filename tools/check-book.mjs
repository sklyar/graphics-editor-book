#!/usr/bin/env node
// Checks that the book and the code snapshots agree:
//  - every `@code` reference in a chapter resolves; the directive is a paragraph of its own, and a
//    hand-written caption action is one of KNOWN_ACTIONS. Directives are found by the site's own
//    renderer (VitePress createMarkdownRenderer with book/.vitepress/markdown.mjs).
//  - every line added in a chapter's snapshot (compared with the previous snapshot) is shown in the
//    chapter, i.e. lies inside a referenced region or file;
//  - every removal of non-blank lines is shown in at least one snippet;
//  - region markers are well-formed, and every region is used by its chapter.
// Line numbers in messages are those of the source file, with region markers.
// Usage: node tools/check-book.mjs [chNN ...]

import fs from 'node:fs'
import path from 'node:path'
import { createMarkdownRenderer } from 'vitepress'
import { markdownOptions } from '../book/.vitepress/markdown.mjs'
import { repoRoot, buildSnippet, changedLines, loadSnapshot, SOURCE_EXT } from './snippets.mjs'

const bookDir = path.join(repoRoot, 'book')
const only = new Set(process.argv.slice(2))

// The site's own Markdown renderer with the site's options. The snippets plugin runs in collect
// mode (env.kraskaDirectives), so the check sees exactly the directives the site sees.
const md = await createMarkdownRenderer(bookDir, markdownOptions, '/', { warn() {}, info() {}, error: console.error })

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

  // Directives, found by the site's renderer. VitePress removes the frontmatter before parsing,
  // so line numbers are shifted by its length.
  const env = { kraskaDirectives: [], relativePath: ch.file }
  md.render(ch.text, env)
  // VitePress puts the text without frontmatter into env.content.
  const fmLines = ch.text.split('\n').length - (env.content ?? ch.text).split('\n').length
  const refs = []
  for (const d of env.kraskaDirectives) {
    d.line += fmLines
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
  // A deleted file must be listed in the frontmatter `removed:` — a sign that the text tells the reader.
  const removedListed = new Set((ch.fm.removed ?? '').split(/[\s,]+/).filter(Boolean))
  for (const f of removedFiles) {
    if (!removedListed.has(f)) warn(`file removed in this chapter: ${f} (say it in the text, then list it in frontmatter 'removed:')`)
  }
  for (const f of removedListed) {
    if (!removedFiles.includes(f)) fail(`frontmatter 'removed:' lists ${f}, but the file was not removed`)
  }

  for (const [file, parsed] of snap.files) {
    for (const name of parsed.regions.keys()) {
      if (!usedRegions.has(`${file}#${name}`)) warn(`region '${name}' in ${file} is not used`)
    }
  }
}

console.log(`\n${chapters.length} chapter(s), ${failures} error(s), ${warnings} warning(s)`)
process.exit(failures ? 1 : 0)

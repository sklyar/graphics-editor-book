#!/usr/bin/env node
// Prints a chapter as plain Markdown with `@code` lines expanded into code blocks, the way the
// reader sees them: `+` new line, `-` removed line, `~` context line (not to be typed).
// Used to give reviewers the exact chapter text. Usage: node tools/render-chapter.mjs book/03-lines.md

import fs from 'node:fs'
import { buildSnippet } from './snippets.mjs'

const file = process.argv[2]
const text = fs.readFileSync(file, 'utf8')
const chapter = /^code:\s*(\S+)/m.exec(text)?.[1]
const marks = { a: '+ ', r: '- ', c: '~ ', '.': '  ' }
const out = text.split('\n').map((line) => {
  const m = /^@code[^\S\n]+(\S+)(?:[^\S\n]+([^\n]+?))?[^\S\n]*$/.exec(line.trim())
  if (!m) return line
  const s = buildSnippet(chapter, m[1], m[2] ?? null)
  const lines = s.code.split('\n').map((l, i) => marks[s.kinds[i]] + l)
  return `[${s.file} — ${s.action}]\n\`\`\`${s.lang}\n${lines.join('\n')}\n\`\`\``
})
process.stdout.write(out.join('\n'))

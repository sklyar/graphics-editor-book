// markdown-it plugin: replaces a paragraph `@code <region-or-file>` with a code block taken from the
// chapter's code snapshot. The snapshot is set in the page frontmatter: `code: ch03`.

import fs from 'node:fs'
import { buildSnippet, findDirectives } from '../../tools/snippets.mjs'

function escapeHtml(s) {
  return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
}

export function snippetsPlugin(md) {
  md.core.ruler.after('block', 'kraska-snippets', (state) => {
    const tokens = state.tokens
    const chapter = state.env.frontmatter?.code
    // Collect mode (tools/check-book.mjs): record the directives, render nothing, never throw.
    const collected = state.env.kraskaDirectives
    if (Array.isArray(collected)) {
      collected.push(...findDirectives(tokens))
      return
    }
    // Lines in tokens are counted without the frontmatter; report source file lines.
    const src = state.env.relativePath ?? ''
    // VitePress parses the text without frontmatter; the original file is at env.path.
    const original = state.env.path && fs.existsSync(state.env.path) ? fs.readFileSync(state.env.path, 'utf8') : state.src
    const fmLines = original.split('\n').length - state.src.split('\n').length
    const where = (d) => `${src}:${d.line + Math.max(0, fmLines)}`
    // From the end, so that replacing a paragraph does not shift the indexes still to process.
    for (const d of findDirectives(tokens).reverse()) {
      if (d.index === null) {
        // A heading, a table cell or an HTML block: report, but leave the tokens alone.
        const msg = `${where(d)}: ${d.error}`
        if (process.env.KRASKA_STRICT) throw new Error(msg)
        console.error(`[snippets] ${msg}`)
        continue
      }
      let replacement
      try {
        if (d.error) throw new Error(d.error)
        if (!chapter) throw new Error('page has no `code:` frontmatter')
        const s = buildSnippet(chapter, d.ref, d.action)
        const caption = new state.Token('html_block', '', 0)
        caption.content =
          `<div class="snippet-caption"><span class="snippet-file">${escapeHtml(s.file)}</span>` +
          `<span class="snippet-action">${escapeHtml(s.action)}</span></div>\n`
        const fence = new state.Token('fence', 'code', 0)
        fence.info = `${s.lang} kl=${s.kinds}`
        fence.content = s.code + '\n'
        fence.markup = '```'
        fence.map = tokens[d.index].map
        replacement = [caption, fence]
      } catch (e) {
        const msg = `${where(d)}: ${e.message}`
        if (process.env.KRASKA_STRICT) throw new Error(msg)
        console.error(`[snippets] ${msg}`)
        const err = new state.Token('html_block', '', 0)
        err.content = `<div class="snippet-error">Ошибка фрагмента: ${escapeHtml(e.message)}</div>\n`
        replacement = [err]
      }
      tokens.splice(d.index, 3, ...replacement)
    }
  })
}

// Shiki transformer: reads line kinds from the code block meta (`kl=...`, set by the plugin above)
// and sets line classes. The classes match VitePress styles for diffs: `diff add`, `diff remove`.
export const lineKindsTransformer = {
  name: 'kraska:line-kinds',
  pre(node) {
    const kinds = /\bkl=([.acr]+)/.exec(this.options.meta?.__raw ?? '')?.[1]
    if (kinds && /[ar]/.test(kinds)) this.addClassToHast(node, 'has-diff')
  },
  line(node, line) {
    const kinds = /\bkl=([.acr]+)/.exec(this.options.meta?.__raw ?? '')?.[1]
    const kind = kinds?.[line - 1]
    if (kind === 'a') this.addClassToHast(node, ['diff', 'add'])
    else if (kind === 'r') this.addClassToHast(node, ['diff', 'remove'])
    else if (kind === 'c') this.addClassToHast(node, 'ctx')
  },
}

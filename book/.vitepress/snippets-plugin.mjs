// markdown-it plugin: replaces a paragraph `@code <region-or-file>` with a code block taken from the
// chapter's code snapshot. The snapshot is set in the page frontmatter: `code: ch03`.

import { buildSnippet } from '../../tools/snippets.mjs'

const CODE_RE = /^@code[^\S\n]+(\S+)(?:[^\S\n]+([^\n]+?))?[^\S\n]*$/

function escapeHtml(s) {
  return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
}

export function snippetsPlugin(md) {
  md.core.ruler.after('block', 'kraska-snippets', (state) => {
    const tokens = state.tokens
    for (let i = 0; i < tokens.length - 2; i++) {
      if (tokens[i].type !== 'paragraph_open' || tokens[i + 1].type !== 'inline') continue
      const content = tokens[i + 1].content.trim()
      // Any line of the paragraph may hold a directive; only a lone single line is valid.
      if (!content.split('\n').some((l) => /^\s*@code(\s|$)/.test(l))) continue
      const m = CODE_RE.exec(content)
      if (!m) {
        const msg = `${state.env.relativePath ?? ''}: '@code' must stand alone, with blank lines before and after: ${content.slice(0, 60)}`
        if (process.env.KRASKA_STRICT) throw new Error(msg)
        console.error(`[snippets] ${msg}`)
        continue
      }
      const chapter = state.env.frontmatter?.code
      let replacement
      try {
        if (!chapter) throw new Error('page has no `code:` frontmatter')
        const s = buildSnippet(chapter, m[1], m[2] ?? null)
        const caption = new state.Token('html_block', '', 0)
        caption.content =
          `<div class="snippet-caption"><span class="snippet-file">${escapeHtml(s.file)}</span>` +
          `<span class="snippet-action">${escapeHtml(s.action)}</span></div>\n`
        const fence = new state.Token('fence', 'code', 0)
        fence.info = `${s.lang} kl=${s.kinds}`
        fence.content = s.code + '\n'
        fence.markup = '```'
        fence.map = tokens[i].map
        replacement = [caption, fence]
      } catch (e) {
        const msg = `${state.env.relativePath ?? ''}: ${e.message}`
        if (process.env.KRASKA_STRICT) throw new Error(msg)
        console.error(`[snippets] ${msg}`)
        const err = new state.Token('html_block', '', 0)
        err.content = `<div class="snippet-error">Ошибка фрагмента: ${escapeHtml(e.message)}</div>\n`
        replacement = [err]
      }
      tokens.splice(i, 3, ...replacement)
      i += replacement.length - 1
    }
  })
}

// Shiki transformer: reads line kinds from the code block meta (`kl=...`) and sets line classes.
// The classes match VitePress styles for diffs: `diff add`, `diff remove`.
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

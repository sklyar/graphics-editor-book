// markdown-it plugin: replaces a paragraph `@code <region-or-file>` with a code block taken from the
// chapter's code snapshot. The snapshot is set in the page frontmatter: `code: ch03`.

import { buildSnippet } from '../../tools/snippets.mjs'

const CODE_RE = /^@code\s+(\S+)\s*$/

function escapeHtml(s) {
  return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
}

export function snippetsPlugin(md) {
  md.core.ruler.after('block', 'kraska-snippets', (state) => {
    const tokens = state.tokens
    for (let i = 0; i < tokens.length - 2; i++) {
      if (tokens[i].type !== 'paragraph_open' || tokens[i + 1].type !== 'inline') continue
      const m = CODE_RE.exec(tokens[i + 1].content.trim())
      if (!m) continue
      const chapter = state.env.frontmatter?.code
      let replacement
      try {
        if (!chapter) throw new Error('page has no `code:` frontmatter')
        const s = buildSnippet(chapter, m[1])
        const caption = new state.Token('html_block', '', 0)
        caption.content =
          `<div class="snippet-caption"><span class="snippet-file">${escapeHtml(s.file)}</span>` +
          `<span class="snippet-action">${escapeHtml(s.action)}</span></div>\n`
        const fence = new state.Token('fence', 'code', 0)
        fence.info = s.lang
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

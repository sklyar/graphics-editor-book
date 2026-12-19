// Markdown settings of the book. Shared by the site config (config.mts) and tools/check-book.mjs,
// so the check parses chapters exactly as the site does.

import container from 'markdown-it-container'
import { snippetsPlugin, lineKindsTransformer } from './snippets-plugin.mjs'

// Boxes in the text: `::: name [own title]`.
export const containers = {
  'swift-go': 'Swift для гоферов',
  math: 'Математика',
  platform: 'Платформа',
  aside: 'Заметка на полях',
}

export const markdownOptions = {
  math: true,
  theme: { light: 'github-light', dark: 'github-dark' },
  codeTransformers: [lineKindsTransformer],
  config: (md) => {
    md.use(snippetsPlugin)
    for (const [name, title] of Object.entries(containers)) {
      md.use(container, name, {
        render(tokens, idx) {
          const token = tokens[idx]
          if (token.nesting === 1) {
            const custom = token.info.trim().slice(name.length).trim()
            const heading = custom || title
            return `<div class="kbox kbox-${name}"><p class="kbox-title">${md.renderInline(heading)}</p>\n`
          }
          return '</div>\n'
        },
      })
    }
  },
}

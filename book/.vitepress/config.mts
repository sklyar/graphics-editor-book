import fs from 'node:fs'
import path from 'node:path'
import { defineConfig, type DefaultTheme } from 'vitepress'
import { transformerNotationMap } from '@shikijs/transformers'
import container from 'markdown-it-container'
import { snippetsPlugin } from './snippets-plugin.mjs'

const bookDir = path.resolve(__dirname, '..')

const PARTS: Record<string, string> = {
  '1': 'Часть I. Пиксели',
  '2': 'Часть II. Цвет и кисть',
  '3': 'Часть III. Фигуры и заливка',
  '4': 'Часть IV. Документ',
  '5': 'Часть V. Выделение и преобразования',
  '6': 'Часть VI. Текст и фильтры',
  '7': 'Часть VII. GPU',
}

// The sidebar is built from chapter files `NN-slug.md`; frontmatter gives `title` and `part`.
function readFrontmatter(file: string): Record<string, string> {
  const text = fs.readFileSync(file, 'utf8')
  const m = /^---\n([\s\S]*?)\n---/.exec(text)
  const data: Record<string, string> = {}
  if (!m) return data
  for (const line of m[1].split('\n')) {
    const kv = /^(\w+):\s*(.*)$/.exec(line)
    if (kv) data[kv[1]] = kv[2].replace(/^['"]|['"]$/g, '')
  }
  return data
}

function sidebar(): DefaultTheme.SidebarItem[] {
  const files = fs
    .readdirSync(bookDir)
    .filter((f) => /^\d\d-.*\.md$/.test(f))
    .sort()
  const groups = new Map<string, DefaultTheme.SidebarItem[]>()
  for (const f of files) {
    const fm = readFrontmatter(path.join(bookDir, f))
    const n = Number(f.slice(0, 2))
    const item = { text: `${n}. ${fm.title ?? f}`, link: `/${f.replace(/\.md$/, '')}` }
    const part = fm.part ?? '0'
    if (!groups.has(part)) groups.set(part, [])
    groups.get(part)!.push(item)
  }
  const items: DefaultTheme.SidebarItem[] = [
    { text: 'О книге', link: '/' },
    { text: 'Введение', link: '/intro' },
  ]
  for (const [part, chapters] of [...groups.entries()].sort()) {
    if (part === '0') items.push(...chapters)
    else items.push({ text: PARTS[part] ?? `Часть ${part}`, items: chapters })
  }
  items.push({ text: 'План книги', link: '/plan' })
  return items
}

const containers: Record<string, string> = {
  'swift-go': 'Swift для гоферов',
  math: 'Математика',
  platform: 'Платформа',
  aside: 'Заметка на полях',
  exercises: 'Упражнения',
}

export default defineConfig({
  lang: 'ru-RU',
  title: 'Краска',
  description: 'Компьютерная графика на практике: пишем растровый редактор для macOS на Swift',
  cleanUrls: true,
  lastUpdated: false,
  markdown: {
    math: true,
    theme: { light: 'github-light', dark: 'github-dark' },
    codeTransformers: [transformerNotationMap({ classMap: { ctx: 'ctx' }, matchAlgorithm: 'v3' })],
    config: (md) => {
      md.use(snippetsPlugin)
      for (const [name, title] of Object.entries(containers)) {
        md.use(container, name, {
          render(tokens: any[], idx: number) {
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
  },
  themeConfig: {
    sidebar: sidebar(),
    outline: { level: [2, 3], label: 'В этой главе' },
    docFooter: { prev: 'Назад', next: 'Дальше' },
    darkModeSwitchLabel: 'Тема',
    sidebarMenuLabel: 'Оглавление',
    returnToTopLabel: 'Наверх',
    lightModeSwitchTitle: 'Светлая тема',
    darkModeSwitchTitle: 'Тёмная тема',
    notFound: { title: 'Страница не найдена', quote: 'Этой главы пока нет.', linkText: 'На главную' },
    search: {
      provider: 'local',
      options: {
        translations: {
          button: { buttonText: 'Поиск', buttonAriaLabel: 'Поиск' },
          modal: {
            noResultsText: 'Ничего не найдено',
            resetButtonTitle: 'Сбросить',
            footer: { selectText: 'выбрать', navigateText: 'перейти', closeText: 'закрыть' },
          },
        },
      },
    },
  },
})

import DefaultTheme from 'vitepress/theme'
import type { Theme } from 'vitepress'
import '@fontsource/literata/400.css'
import '@fontsource/literata/400-italic.css'
import '@fontsource/literata/600.css'
import '@fontsource/jetbrains-mono/400.css'
import './book.css'

// Book figures and interactive visualizations. Registered globally so chapters can use them directly.
const components = import.meta.glob('./components/*.vue', { eager: true }) as Record<string, any>

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    for (const [file, mod] of Object.entries(components)) {
      const name = file.split('/').pop()!.replace(/\.vue$/, '')
      app.component(name, mod.default)
    }
  },
} satisfies Theme

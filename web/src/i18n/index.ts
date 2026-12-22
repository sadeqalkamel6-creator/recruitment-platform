import { createI18n } from 'vue-i18n'
import ar from './ar.json'
import en from './en.json'

export type Locale = 'ar' | 'en'

export const i18n = createI18n({
  legacy: false,
  locale: 'ar',
  fallbackLocale: 'en',
  messages: { ar, en },
})

export function applyDirection(locale: Locale) {
  document.documentElement.lang = locale
  document.documentElement.dir = locale === 'ar' ? 'rtl' : 'ltr'
}

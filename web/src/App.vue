<script setup lang="ts">
import { ref, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import { applyDirection, type Locale } from './i18n'

const { t, locale } = useI18n()
const current = ref<Locale>(locale.value as Locale)

applyDirection(current.value)
watch(current, (value) => {
  locale.value = value
  applyDirection(value)
})

function toggleLocale() {
  current.value = current.value === 'ar' ? 'en' : 'ar'
}
</script>

<template>
  <div class="min-h-dvh bg-slate-50 text-slate-900">
    <header class="flex items-center justify-between border-b border-slate-200 bg-white px-6 py-4">
      <span class="text-lg font-semibold">{{ t('app.name') }}</span>
      <button
        type="button"
        class="min-h-11 rounded-md border border-slate-300 px-4 text-sm font-medium hover:bg-slate-100 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600"
        @click="toggleLocale"
      >
        {{ t('lang.switch') }}
      </button>
    </header>

    <main class="mx-auto flex max-w-3xl flex-col gap-6 px-6 py-16">
      <h1 class="text-3xl font-bold tracking-tight">{{ t('home.title') }}</h1>
      <p class="text-lg text-slate-600">{{ t('home.subtitle') }}</p>

      <div class="flex flex-wrap gap-3">
        <button type="button" class="min-h-11 rounded-md bg-indigo-600 px-5 text-sm font-semibold text-white hover:bg-indigo-700 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600">
          {{ t('home.candidate') }}
        </button>
        <button type="button" class="min-h-11 rounded-md border border-slate-300 bg-white px-5 text-sm font-semibold hover:bg-slate-100 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600">
          {{ t('home.employer') }}
        </button>
      </div>

      <p class="rounded-md border border-amber-300 bg-amber-50 p-4 text-sm text-amber-900">
        {{ t('home.status') }}
      </p>
    </main>
  </div>
</template>

import { createRequire } from 'module'

const require = createRequire(import.meta.url)

/** @type {import('tailwindcss').Config} */
export default {
  presets: [require('@mriqbox/ui-kit/tailwind-preset')],
  content: ['./index.html', './src/**/*.{ts,tsx}', './node_modules/@mriqbox/ui-kit/dist/**/*.{js,mjs}'],
  plugins: [],
}

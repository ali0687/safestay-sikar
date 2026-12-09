import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'
import { defineConfig } from 'vite'
import { VitePWA } from 'vite-plugin-pwa'

export default defineConfig({
  base: './',
  plugins: [
    react(),
    tailwindcss(),
    VitePWA({
      registerType: 'autoUpdate',
      includeAssets: ['favicon.svg', 'demo/*.webp'],
      workbox: { globPatterns: ['**/*.{js,css,html,svg,png,webp}'], navigateFallback: 'index.html' },
      manifest: {
        name: 'SafeStay Sikar',
        short_name: 'SafeStay',
        description: 'Find hostels, PGs, rooms and flats near your coaching in Sikar',
        theme_color: '#0F1B3D',
        background_color: '#FFFFFF',
        display: 'standalone',
        start_url: './',
        icons: [
          { src: 'icon-192.png', sizes: '192x192', type: 'image/png' },
          { src: 'icon-512.png', sizes: '512x512', type: 'image/png' },
          { src: 'icon-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
        ],
      },
    }),
  ],
  build: { chunkSizeWarningLimit: 900 },
})

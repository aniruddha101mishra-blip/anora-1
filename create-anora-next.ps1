$root = "C:\Users\ewwan\Downloads\anora-next"

# Create all directories
$dirs = @(
    "$root\src\lib",
    "$root\src\types",
    "$root\src\data",
    "$root\src\hooks",
    "$root\src\app\checkout",
    "$root\src\app\api\cashfree\create-order",
    "$root\src\app\api\cashfree\verify-order",
    "$root\src\app\api\cashfree\webhook",
    "$root\src\app\payment\result",
    "$root\src\app\payment\failed",
    "$root\src\components"
)
foreach ($d in $dirs) { New-Item -ItemType Directory -Force -Path $d | Out-Null }

# ── FILE 1: package.json ──────────────────────────────────────────────────────
Set-Content "$root\package.json" -Encoding UTF8 -Value @'
{
  "name": "anora-next",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start",
    "lint": "next lint"
  },
  "dependencies": {
    "next": "14.2.3",
    "react": "^18",
    "react-dom": "^18",
    "firebase": "^10.12.0",
    "firebase-admin": "^12.1.0",
    "cashfree-pg": "^4.0.4",
    "uuid": "^9.0.1",
    "clsx": "^2.1.1"
  },
  "devDependencies": {
    "@types/node": "^20",
    "@types/react": "^18",
    "@types/react-dom": "^18",
    "@types/uuid": "^9",
    "autoprefixer": "^10.0.1",
    "postcss": "^8",
    "tailwindcss": "^3.4.1",
    "typescript": "^5"
  }
}
'@

# ── FILE 2: tsconfig.json ─────────────────────────────────────────────────────
Set-Content "$root\tsconfig.json" -Encoding UTF8 -Value @'
{
  "compilerOptions": {
    "lib": ["dom", "dom.iterable", "esnext"],
    "allowJs": true,
    "skipLibCheck": true,
    "strict": true,
    "noEmit": true,
    "esModuleInterop": true,
    "module": "esnext",
    "moduleResolution": "bundler",
    "resolveJsonModule": true,
    "isolatedModules": true,
    "jsx": "preserve",
    "incremental": true,
    "plugins": [{ "name": "next" }],
    "paths": { "@/*": ["./src/*"] }
  },
  "include": ["next-env.d.ts", "**/*.ts", "**/*.tsx", ".next/types/**/*.ts"],
  "exclude": ["node_modules"]
}
'@

# ── FILE 3: tailwind.config.ts ────────────────────────────────────────────────
Set-Content "$root\tailwind.config.ts" -Encoding UTF8 -Value @'
import type { Config } from 'tailwindcss'

const config: Config = {
  content: [
    './src/pages/**/*.{js,ts,jsx,tsx,mdx}',
    './src/components/**/*.{js,ts,jsx,tsx,mdx}',
    './src/app/**/*.{js,ts,jsx,tsx,mdx}',
  ],
  theme: {
    extend: {
      colors: {
        gold: {
          DEFAULT: '#C8A46A',
          light: '#dbb87a',
          dark: '#b8904a',
          muted: 'rgba(200,164,106,0.5)',
        },
        anora: {
          bg: '#0e0a05',
          card: '#160f07',
          espresso: '#2A1F1A',
          vanilla: '#E5D3B3',
        },
      },
      fontFamily: {
        serif: ['var(--font-cormorant)', 'Georgia', 'serif'],
        sans: ['var(--font-jost)', 'system-ui', 'sans-serif'],
      },
    },
  },
  plugins: [],
}
export default config
'@

# ── FILE 4: postcss.config.js ─────────────────────────────────────────────────
Set-Content "$root\postcss.config.js" -Encoding UTF8 -Value @'
module.exports = {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  },
}
'@

# ── FILE 5: next.config.ts ────────────────────────────────────────────────────
Set-Content "$root\next.config.ts" -Encoding UTF8 -Value @'
import type { NextConfig } from 'next'

const nextConfig: NextConfig = {
  images: {
    remotePatterns: [
      { protocol: 'https', hostname: 'res.cloudinary.com' },
    ],
  },
  experimental: {
    serverComponentsExternalPackages: ['firebase-admin'],
  },
}

export default nextConfig
'@

# ── FILE 6: .env.local ────────────────────────────────────────────────────────
Set-Content "$root\.env.local" -Encoding UTF8 -Value @'
# Cashfree - get from https://merchant.cashfree.com
CASHFREE_APP_ID=your_cashfree_app_id
CASHFREE_SECRET_KEY=your_cashfree_secret_key
CASHFREE_ENV=sandbox

# Firebase Client
NEXT_PUBLIC_FIREBASE_API_KEY=your_api_key
NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=your_project.firebaseapp.com
NEXT_PUBLIC_FIREBASE_PROJECT_ID=your_project_id
NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET=your_project.appspot.com
NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=your_sender_id
NEXT_PUBLIC_FIREBASE_APP_ID=your_app_id

# Firebase Admin (service account JSON as string)
FIREBASE_SERVICE_ACCOUNT={"type":"service_account","project_id":"..."}

# App
NEXT_PUBLIC_APP_URL=http://localhost:3000
NEXT_PUBLIC_CASHFREE_ENV=sandbox
'@

# ── FILE 7: src/lib/firebase-client.ts ────────────────────────────────────────
Set-Content "$root\src\lib\firebase-client.ts" -Encoding UTF8 -Value @'
import { initializeApp, getApps, getApp } from 'firebase/app'
import { getFirestore } from 'firebase/firestore'

const firebaseConfig = {
  apiKey:            process.env.NEXT_PUBLIC_FIREBASE_API_KEY!,
  authDomain:        process.env.NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN!,
  projectId:         process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID!,
  storageBucket:     process.env.NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET!,
  messagingSenderId: process.env.NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID!,
  appId:             process.env.NEXT_PUBLIC_FIREBASE_APP_ID!,
}

const app = getApps().length ? getApp() : initializeApp(firebaseConfig)
export const db = getFirestore(app)
'@

# ── FILE 8: src/lib/firebase-admin.ts ────────────────────────────────────────
Set-Content "$root\src\lib\firebase-admin.ts" -Encoding UTF8 -Value @'
import { initializeApp, getApps, cert, App } from 'firebase-admin/app'
import { getFirestore, Firestore } from 'firebase-admin/firestore'

let adminApp: App
let adminDb: Firestore

export function getAdminDb(): Firestore {
  if (!adminDb) {
    if (!getApps().length) {
      const serviceAccount = JSON.parse(
        process.env.FIREBASE_SERVICE_ACCOUNT || '{}'
      )
      adminApp = initializeApp({ credential: cert(serviceAccount) })
    }
    adminDb = getFirestore()
  }
  return adminDb
}
'@

# ── FILE 9: src/lib/cashfree.ts ───────────────────────────────────────────────
Set-Content "$root\src\lib\cashfree.ts" -Encoding UTF8 -Value @'
import { Cashfree } from 'cashfree-pg'

const isProduction = process.env.CASHFREE_ENV === 'production'

Cashfree.XClientId     = process.env.CASHFREE_APP_ID!
Cashfree.XClientSecret = process.env.CASHFREE_SECRET_KEY!
Cashfree.XEnvironment  = isProduction
  ? Cashfree.Environment.PRODUCTION
  : Cashfree.Environment.SANDBOX

export { Cashfree }
'@

# ── FILE 10: src/types/index.ts ───────────────────────────────────────────────
Set-Content "$root\src\types\index.ts" -Encoding UTF8 -Value @'
export interface Product {
  id: string
  name: string
  tagline: string
  size: string
  price: number
  image: string
  notes: string[]
  category: string
}

export interface CartItem extends Product {
  qty: number
}

export interface CustomerDetails {
  name: string
  phone: string
  email: string
  address: string
  city: string
  state: string
  pin: string
}

export type OrderStatus =
  | 'PENDING'
  | 'PAYMENT_INITIATED'
  | 'PAYMENT_SUCCESS'
  | 'PAYMENT_FAILED'
  | 'PAYMENT_CANCELLED'
  | 'PROCESSING'
  | 'SHIPPED'
  | 'DELIVERED'

export interface Order {
  orderId: string
  cashfreeOrderId?: string
  customer: CustomerDetails
  items: CartItem[]
  totalAmount: number
  status: OrderStatus
  paymentMethod: string
  createdAt: string
  updatedAt: string
}

export interface CashfreeOrderResponse {
  order_id: string
  payment_session_id: string
  order_status: string
}
'@

# ── FILE 11: src/data/products.ts ────────────────────────────────────────────
Set-Content "$root\src\data\products.ts" -Encoding UTF8 -Value @'
import type { Product } from '@/types'

export const PRODUCTS: Product[] = [
  {
    id: 'anora-caru',
    name: 'Anora — Caru',
    tagline: 'A radiant floral bouquet lifted by sun-drenched citrus',
    size: 'Eau de Parfum · 30ml',
    price: 499,
    image: 'https://res.cloudinary.com/dtips5xbg/image/upload/f_auto,q_auto/anora-1_afkq6k',
    notes: ['Rose', 'Jasmine', 'Bergamot', 'Musk'],
    category: 'Intense · Sweet · Refreshing',
  },
]
'@

# ── FILE 12: src/hooks/useCart.ts ─────────────────────────────────────────────
Set-Content "$root\src\hooks\useCart.ts" -Encoding UTF8 -Value @'
'use client'

import { useState, useEffect, useCallback } from 'react'
import type { CartItem, Product } from '@/types'

const CART_KEY = 'anora_cart'

export function useCart() {
  const [cart, setCart] = useState<CartItem[]>([])
  const [mounted, setMounted] = useState(false)

  useEffect(() => {
    setMounted(true)
    try {
      const stored = localStorage.getItem(CART_KEY)
      if (stored) setCart(JSON.parse(stored))
    } catch {}
  }, [])

  const persist = (items: CartItem[]) => {
    setCart(items)
    try { localStorage.setItem(CART_KEY, JSON.stringify(items)) } catch {}
  }

  const addToCart = useCallback((product: Product) => {
    setCart(prev => {
      const existing = prev.find(i => i.id === product.id)
      const next = existing
        ? prev.map(i => i.id === product.id ? { ...i, qty: Math.min(i.qty + 1, 10) } : i)
        : [...prev, { ...product, qty: 1 }]
      try { localStorage.setItem(CART_KEY, JSON.stringify(next)) } catch {}
      return next
    })
  }, [])

  const removeFromCart = useCallback((id: string) => {
    setCart(prev => {
      const next = prev.filter(i => i.id !== id)
      try { localStorage.setItem(CART_KEY, JSON.stringify(next)) } catch {}
      return next
    })
  }, [])

  const updateQty = useCallback((id: string, qty: number) => {
    setCart(prev => {
      const next = prev.map(i => i.id === id ? { ...i, qty: Math.max(1, Math.min(10, qty)) } : i)
      try { localStorage.setItem(CART_KEY, JSON.stringify(next)) } catch {}
      return next
    })
  }, [])

  const clearCart = useCallback(() => {
    setCart([])
    try { localStorage.removeItem(CART_KEY) } catch {}
  }, [])

  const total = cart.reduce((s, i) => s + i.price * i.qty, 0)
  const count = cart.reduce((s, i) => s + i.qty, 0)

  return { cart, total, count, mounted, addToCart, removeFromCart, updateQty, clearCart, persist }
}
'@

Write-Host "Files 1-12 done"

# ── FILE 13: src/app/layout.tsx ───────────────────────────────────────────────
Set-Content "$root\src\app\layout.tsx" -Encoding UTF8 -Value @'
import type { Metadata } from 'next'
import { Cormorant_Garamond, Jost } from 'next/font/google'
import './globals.css'

const cormorant = Cormorant_Garamond({
  subsets: ['latin'],
  weight: ['300', '400', '500', '600'],
  style: ['normal', 'italic'],
  variable: '--font-cormorant',
  display: 'swap',
})

const jost = Jost({
  subsets: ['latin'],
  weight: ['200', '300', '400'],
  variable: '--font-jost',
  display: 'swap',
})

export const metadata: Metadata = {
  title: 'ANORA — Luxury Fragrances',
  description: 'ANORA — Luxury niche fragrances crafted for those who leave a lasting impression.',
  keywords: ['ANORA', 'luxury perfume', 'niche fragrance', 'artisanal'],
}

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${cormorant.variable} ${jost.variable}`}>
      <body className="bg-anora-bg text-anora-vanilla font-sans antialiased">
        {children}
      </body>
    </html>
  )
}
'@

# ── FILE 14: src/app/globals.css ─────────────────────────────────────────────
Set-Content "$root\src\app\globals.css" -Encoding UTF8 -Value @'
@tailwind base;
@tailwind components;
@tailwind utilities;

@layer base {
  :root {
    --gold: #C8A46A;
    --gold-light: #dbb87a;
  }
  * { box-sizing: border-box; }
  html { scroll-behavior: smooth; }
  body { overflow-x: hidden; }
}

@layer utilities {
  .gold-gradient {
    background: linear-gradient(135deg, #C8A46A, #b8904a);
  }
  .gold-border {
    border-color: rgba(200, 164, 106, 0.25);
  }
  .text-gold-muted {
    color: rgba(200, 164, 106, 0.55);
  }
}
'@

# ── FILE 15: src/app/page.tsx ─────────────────────────────────────────────────
Set-Content "$root\src\app\page.tsx" -Encoding UTF8 -Value @'
import { PRODUCTS } from '@/data/products'
import { ProductCard } from '@/components/ProductCard'
import { Navbar } from '@/components/Navbar'

export default function Home() {
  return (
    <main className="min-h-screen bg-anora-bg">
      <Navbar />

      {/* Hero */}
      <section className="relative min-h-screen flex items-center justify-center overflow-hidden">
        <video
          className="absolute inset-0 w-full h-full object-cover"
          autoPlay muted loop playsInline
          src="https://res.cloudinary.com/dtips5xbg/video/upload/v1780985161/anora_compressed_pbygd9.mp4"
        />
        <div className="absolute inset-0 bg-black/55" />
        <div className="relative z-10 text-center px-4">
          <h1 className="font-serif text-5xl md:text-7xl text-gold-DEFAULT font-light tracking-widest mb-6">
            ANORA
          </h1>
          <p className="font-sans text-xs tracking-[0.3em] uppercase text-anora-vanilla/60 mb-10">
            The Art of Lasting Presence
          </p>
          <a
            href="#collection"
            className="inline-block gold-gradient text-anora-espresso text-xs tracking-[0.22em] uppercase font-normal px-10 py-4 transition-opacity hover:opacity-90"
          >
            Explore Collection
          </a>
        </div>
      </section>

      {/* Collection */}
      <section id="collection" className="py-28 px-4">
        <div className="max-w-5xl mx-auto">
          <div className="text-center mb-16">
            <p className="text-xs tracking-[0.3em] uppercase text-gold-DEFAULT mb-4">
              Signature Collection
            </p>
            <h2 className="font-serif text-4xl md:text-5xl text-gold-DEFAULT font-light">
              The Art of Scent
            </h2>
          </div>
          <div className="flex justify-center flex-wrap gap-8">
            {PRODUCTS.map(product => (
              <ProductCard key={product.id} product={product} />
            ))}
          </div>
        </div>
      </section>
    </main>
  )
}
'@

Write-Host "Files 13-15 done"

# ── FILE 16: src/components/Navbar.tsx ───────────────────────────────────────
Set-Content "$root\src\components\Navbar.tsx" -Encoding UTF8 -Value @'
'use client'

import { useState } from 'react'
import Link from 'next/link'
import { CartDrawer } from './CartDrawer'

export function Navbar() {
  const [cartOpen, setCartOpen] = useState(false)

  return (
    <>
      <header className="fixed top-0 inset-x-0 z-50 border-b border-gold-DEFAULT/15 bg-anora-bg/90 backdrop-blur-md">
        <nav className="max-w-7xl mx-auto px-6 h-16 flex items-center justify-between">
          <div className="flex items-center gap-8">
            <Link href="#collection" className="text-xs tracking-[0.2em] uppercase text-anora-vanilla/60 hover:text-gold-DEFAULT transition-colors">
              Collection
            </Link>
            <Link href="#heritage" className="text-xs tracking-[0.2em] uppercase text-anora-vanilla/60 hover:text-gold-DEFAULT transition-colors">
              Heritage
            </Link>
          </div>

          <Link href="/" className="font-serif text-xl tracking-[0.25em] text-gold-DEFAULT">
            ANORA
          </Link>

          <div className="flex items-center gap-6">
            <Link href="#contact" className="text-xs tracking-[0.2em] uppercase text-anora-vanilla/60 hover:text-gold-DEFAULT transition-colors">
              Contact
            </Link>
            <button
              onClick={() => setCartOpen(true)}
              className="text-xs tracking-[0.15em] uppercase text-gold-DEFAULT hover:text-gold-light transition-colors flex items-center gap-2"
              aria-label="Open cart"
            >
              <svg className="w-4 h-4" fill="none" stroke="currentColor" strokeWidth={1.5} viewBox="0 0 24 24">
                <path strokeLinecap="round" strokeLinejoin="round" d="M15.75 10.5V6a3.75 3.75 0 10-7.5 0v4.5m11.356-1.993l1.263 12c.07.665-.45 1.243-1.119 1.243H4.25a1.125 1.125 0 01-1.12-1.243l1.264-12A1.125 1.125 0 015.513 7.5h12.974c.576 0 1.059.435 1.119 1.007z" />
              </svg>
              Cart
            </button>
          </div>
        </nav>
      </header>
      <CartDrawer open={cartOpen} onClose={() => setCartOpen(false)} />
    </>
  )
}
'@

Write-Host "File 16 done"

# ── FILE 17: src/components/ProductCard.tsx ──────────────────────────────────
Set-Content "$root\src\components\ProductCard.tsx" -Encoding UTF8 -Value @'
'use client'

import Image from 'next/image'
import { useState } from 'react'
import { useCart } from '@/hooks/useCart'
import type { Product } from '@/types'
import { useRouter } from 'next/navigation'

interface Props { product: Product }

export function ProductCard({ product }: Props) {
  const { addToCart } = useCart()
  const router = useRouter()
  const [added, setAdded] = useState(false)

  const handleAdd = () => {
    addToCart(product)
    setAdded(true)
    setTimeout(() => setAdded(false), 1800)
  }

  const handleBuyNow = () => {
    addToCart(product)
    router.push('/checkout')
  }

  return (
    <article className="w-full max-w-sm bg-anora-card border border-gold-DEFAULT/20 hover:border-gold-DEFAULT/50 transition-all duration-500 hover:-translate-y-2 group">
      <div className="relative h-80 overflow-hidden">
        <Image
          src={product.image}
          alt={product.name}
          fill
          className="object-cover transition-transform duration-700 group-hover:scale-105"
          sizes="(max-width: 768px) 100vw, 384px"
        />
        <div className="absolute inset-0 bg-black/0 group-hover:bg-black/40 transition-all duration-500 flex items-end justify-center pb-6 opacity-0 group-hover:opacity-100">
          <div className="flex flex-col items-center gap-2 text-center px-4">
            <p className="text-anora-vanilla/80 text-sm">{product.tagline}</p>
            <p className="text-gold-DEFAULT/80 text-xs tracking-widest">{product.notes.join(' · ')}</p>
          </div>
        </div>
      </div>
      <div className="p-6">
        <p className="text-xs tracking-[0.15em] uppercase text-gold-muted mb-1">{product.category}</p>
        <h3 className="font-serif text-xl text-anora-vanilla mb-1">{product.name}</h3>
        <p className="text-xs text-anora-vanilla/40 tracking-wider mb-4">{product.size}</p>
        <div className="flex items-center justify-between">
          <span className="font-sans text-lg text-gold-DEFAULT font-light">
            {'\u20B9'}{product.price.toLocaleString('en-IN')}
          </span>
          <div className="flex gap-2">
            <button
              onClick={handleAdd}
              className={`text-xs tracking-[0.12em] uppercase px-4 py-2 border transition-all duration-200 ${
                added
                  ? 'bg-gold-DEFAULT text-anora-espresso border-gold-DEFAULT'
                  : 'border-gold-DEFAULT/35 text-gold-DEFAULT hover:bg-gold-DEFAULT/15'
              }`}
            >
              {added ? 'Added \u2736' : 'Add to Cart'}
            </button>
            <button
              onClick={handleBuyNow}
              className="text-xs tracking-[0.12em] uppercase px-4 py-2 gold-gradient text-anora-espresso hover:opacity-90 transition-opacity"
            >
              Buy Now
            </button>
          </div>
        </div>
      </div>
    </article>
  )
}
'@

Write-Host "File 17 done"

# ── FILE 18: src/components/CartDrawer.tsx ───────────────────────────────────
Set-Content "$root\src\components\CartDrawer.tsx" -Encoding UTF8 -Value @'
'use client'

import { useEffect } from 'react'
import Image from 'next/image'
import { useRouter } from 'next/navigation'
import { useCart } from '@/hooks/useCart'

interface Props {
  open: boolean
  onClose: () => void
}

export function CartDrawer({ open, onClose }: Props) {
  const { cart, total, count, removeFromCart, updateQty } = useCart()
  const router = useRouter()

  useEffect(() => {
    document.body.style.overflow = open ? 'hidden' : ''
    return () => { document.body.style.overflow = '' }
  }, [open])

  const handleCheckout = () => {
    onClose()
    router.push('/checkout')
  }

  return (
    <>
      {/* Backdrop */}
      <div
        className={`fixed inset-0 bg-black/70 backdrop-blur-sm z-40 transition-opacity duration-300 ${open ? 'opacity-100' : 'opacity-0 pointer-events-none'}`}
        onClick={onClose}
      />

      {/* Drawer */}
      <aside
        className={`fixed top-0 right-0 h-full w-full max-w-md bg-anora-card border-l border-gold-DEFAULT/18 z-50 flex flex-col transition-transform duration-400 ease-out ${open ? 'translate-x-0' : 'translate-x-full'}`}
        aria-modal="true"
        role="dialog"
        aria-label="Shopping cart"
      >
        {/* Header */}
        <div className="flex items-center justify-between px-7 py-5 border-b border-gold-DEFAULT/12">
          <div>
            <span className="font-serif text-lg text-gold-DEFAULT">Your Cart</span>
            <span className="ml-2 text-xs text-gold-muted">({count} item{count !== 1 ? 's' : ''})</span>
          </div>
          <button onClick={onClose} className="w-9 h-9 rounded-full border border-gold-DEFAULT/20 text-anora-vanilla/50 hover:text-gold-DEFAULT hover:border-gold-DEFAULT transition-all flex items-center justify-center text-sm">
            {'\u2715'}
          </button>
        </div>

        {/* Items */}
        {cart.length === 0 ? (
          <div className="flex-1 flex flex-col items-center justify-center gap-4 text-anora-vanilla/30">
            <svg className="w-12 h-12" fill="none" stroke="currentColor" strokeWidth={1} viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" d="M15.75 10.5V6a3.75 3.75 0 10-7.5 0v4.5m11.356-1.993l1.263 12c.07.665-.45 1.243-1.119 1.243H4.25a1.125 1.125 0 01-1.12-1.243l1.264-12A1.125 1.125 0 015.513 7.5h12.974c.576 0 1.059.435 1.119 1.007z" />
            </svg>
            <p className="font-serif text-lg text-gold-DEFAULT/40">Your cart is empty</p>
          </div>
        ) : (
          <div className="flex-1 overflow-y-auto px-7 py-5 space-y-5">
            {cart.map(item => (
              <div key={item.id} className="flex gap-4 pb-5 border-b border-gold-DEFAULT/08">
                <div className="relative w-16 h-20 flex-shrink-0 border border-gold-DEFAULT/12">
                  <Image src={item.image} alt={item.name} fill className="object-cover" sizes="64px" />
                </div>
                <div className="flex-1">
                  <p className="font-serif text-sm text-anora-vanilla/90">{item.name}</p>
                  <p className="text-xs text-anora-vanilla/35 tracking-wider mb-3">{item.size}</p>
                  <div className="flex items-center justify-between">
                    <div className="flex items-center gap-3 border border-gold-DEFAULT/20 rounded-full px-3 py-1">
                      <button onClick={() => item.qty > 1 ? updateQty(item.id, item.qty - 1) : removeFromCart(item.id)} className="text-gold-DEFAULT/70 hover:text-gold-DEFAULT transition-colors text-base leading-none">{'\u2212'}</button>
                      <span className="text-xs text-anora-vanilla min-w-[16px] text-center">{item.qty}</span>
                      <button onClick={() => updateQty(item.id, item.qty + 1)} className="text-gold-DEFAULT/70 hover:text-gold-DEFAULT transition-colors text-base leading-none">+</button>
                    </div>
                    <span className="text-gold-DEFAULT text-sm">{'\u20B9'}{(item.price * item.qty).toLocaleString('en-IN')}</span>
                  </div>
                  <button onClick={() => removeFromCart(item.id)} className="text-xs text-anora-vanilla/20 hover:text-red-400/70 transition-colors mt-2 tracking-wider uppercase">Remove</button>
                </div>
              </div>
            ))}
          </div>
        )}

        {/* Footer */}
        {cart.length > 0 && (
          <div className="border-t border-gold-DEFAULT/12 px-7 py-5 bg-anora-bg/60">
            <div className="flex justify-between mb-2">
              <span className="text-xs uppercase tracking-[0.18em] text-anora-vanilla/40">Subtotal</span>
              <span className="font-serif text-xl text-gold-DEFAULT">{'\u20B9'}{total.toLocaleString('en-IN')}</span>
            </div>
            <p className="text-xs text-anora-vanilla/25 mb-4 tracking-wide">Shipping calculated at checkout</p>
            <button onClick={handleCheckout} className="w-full gold-gradient text-anora-espresso text-xs tracking-[0.22em] uppercase font-normal py-4 hover:opacity-90 transition-opacity mb-2">
              Proceed to Checkout
            </button>
            <button onClick={onClose} className="w-full border border-gold-DEFAULT/20 text-anora-vanilla/40 text-xs tracking-[0.18em] uppercase py-3 hover:border-gold-DEFAULT/40 hover:text-anora-vanilla/65 transition-all">
              Continue Shopping
            </button>
          </div>
        )}
      </aside>
    </>
  )
}
'@

Write-Host "File 18 done"

# ── FILE 19: src/app/checkout/page.tsx ───────────────────────────────────────
Set-Content "$root\src\app\checkout\page.tsx" -Encoding UTF8 -Value @'
'use client'

import { useState, useEffect } from 'react'
import Image from 'next/image'
import Link from 'next/link'
import { useRouter } from 'next/navigation'
import { useCart } from '@/hooks/useCart'
import type { CustomerDetails } from '@/types'

export default function CheckoutPage() {
  const { cart, total, count, clearCart } = useCart()
  const router = useRouter()
  const [loading, setLoading] = useState(false)
  const [errors, setErrors] = useState<Partial<CustomerDetails>>({})
  const [form, setForm] = useState<CustomerDetails>({
    name: '', phone: '', email: '', address: '', city: '', state: '', pin: '',
  })

  useEffect(() => {
    if (count === 0 && !loading) {
      const t = setTimeout(() => router.replace('/'), 300)
      return () => clearTimeout(t)
    }
  }, [count, loading, router])

  const update = (field: keyof CustomerDetails, value: string) => {
    setForm(prev => ({ ...prev, [field]: value }))
    if (errors[field]) setErrors(prev => ({ ...prev, [field]: undefined }))
  }

  const validate = (): boolean => {
    const e: Partial<CustomerDetails> = {}
    if (!form.name.trim())    e.name    = 'Name is required'
    if (!form.phone.trim())   e.phone   = 'Phone is required'
    if (!form.address.trim()) e.address = 'Address is required'
    if (!form.city.trim())    e.city    = 'City is required'
    if (!form.state.trim())   e.state   = 'State is required'
    if (!/^\d{6}$/.test(form.pin.trim())) e.pin = 'Valid 6-digit PIN required'
    setErrors(e)
    return Object.keys(e).length === 0
  }

  const handleCheckout = async () => {
    if (!validate()) return
    setLoading(true)

    try {
      const res = await fetch('/api/cashfree/create-order', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ customer: form, items: cart, total }),
      })

      if (!res.ok) {
        const err = await res.json()
        throw new Error(err.error || 'Failed to create order')
      }

      const { payment_session_id } = await res.json()

      const script = document.createElement('script')
      script.src = 'https://sdk.cashfree.com/js/v3/cashfree.js'
      script.onload = () => {
        // @ts-ignore
        const cashfree = Cashfree({ mode: process.env.NEXT_PUBLIC_CASHFREE_ENV === 'production' ? 'production' : 'sandbox' })
        cashfree.checkout({
          paymentSessionId: payment_session_id,
          redirectTarget: '_self',
        })
      }
      document.head.appendChild(script)

    } catch (err: unknown) {
      console.error('[Checkout]', err)
      const message = err instanceof Error ? err.message : 'Something went wrong'
      setLoading(false)
      router.push(`/payment/failed?reason=${encodeURIComponent(message)}`)
    }
  }

  const Field = ({
    label, id, required, ...props
  }: { label: string; id: keyof CustomerDetails; required?: boolean } & React.InputHTMLAttributes<HTMLInputElement>) => (
    <div className="flex flex-col gap-1.5">
      <label htmlFor={id} className="text-[0.65rem] tracking-[0.15em] uppercase text-anora-vanilla/40">
        {label} {required && <span className="text-gold-DEFAULT">*</span>}
      </label>
      <input
        id={id}
        value={form[id]}
        onChange={e => update(id, e.target.value)}
        className={`bg-gold-DEFAULT/5 border rounded-sm px-3.5 py-2.5 text-sm text-anora-vanilla placeholder:text-anora-vanilla/20 outline-none transition-colors ${
          errors[id] ? 'border-red-500/60' : 'border-gold-DEFAULT/20 focus:border-gold-DEFAULT/50'
        }`}
        {...props}
      />
      {errors[id] && <span className="text-xs text-red-400/80">{errors[id]}</span>}
    </div>
  )

  if (count === 0 && !loading) {
    return (
      <main className="min-h-screen bg-anora-bg flex items-center justify-center">
        <div className="text-center">
          <p className="font-serif text-2xl text-gold-DEFAULT/50 mb-4">Your cart is empty</p>
          <Link href="/" className="text-xs tracking-[0.2em] uppercase text-gold-DEFAULT hover:text-gold-light transition-colors">
            Back to Shop {'\u2192'}
          </Link>
        </div>
      </main>
    )
  }

  return (
    <main className="min-h-screen bg-anora-bg">
      <header className="border-b border-gold-DEFAULT/12 bg-anora-bg/95 backdrop-blur-md sticky top-0 z-10">
        <div className="max-w-6xl mx-auto px-6 h-16 flex items-center justify-between">
          <Link href="/" className="font-serif text-lg tracking-[0.25em] text-gold-DEFAULT">ANORA</Link>
          <div className="flex items-center gap-3 text-xs tracking-[0.18em] uppercase text-anora-vanilla/35">
            <span className="text-gold-DEFAULT">Cart</span>
            <span className="text-gold-DEFAULT/20">{'\u2014'}</span>
            <span className="text-gold-DEFAULT">Details</span>
            <span className="text-gold-DEFAULT/20">{'\u2014'}</span>
            <span>Payment</span>
          </div>
        </div>
      </header>

      <div className="max-w-6xl mx-auto px-4 py-12">
        <div className="grid grid-cols-1 lg:grid-cols-[1fr_420px] gap-8 items-start">

          {/* Left */}
          <div className="space-y-6">
            <section className="bg-anora-card border border-gold-DEFAULT/15 p-7">
              <h2 className="font-serif text-lg text-gold-DEFAULT mb-5 pb-4 border-b border-gold-DEFAULT/12">
                Order Summary
              </h2>
              <div className="space-y-4 mb-5">
                {cart.map(item => (
                  <div key={item.id} className="flex gap-4 items-center">
                    <div className="relative w-14 h-20 flex-shrink-0 border border-gold-DEFAULT/12">
                      <Image src={item.image} alt={item.name} fill className="object-cover" sizes="56px" />
                    </div>
                    <div className="flex-1">
                      <p className="font-serif text-sm text-anora-vanilla/90">{item.name}</p>
                      <p className="text-xs text-anora-vanilla/35 mb-1">{item.size} {'\u00B7'} Qty {item.qty}</p>
                    </div>
                    <span className="text-gold-DEFAULT text-sm">{'\u20B9'}{(item.price * item.qty).toLocaleString('en-IN')}</span>
                  </div>
                ))}
              </div>
              <div className="border-t border-gold-DEFAULT/10 pt-4 space-y-2">
                <div className="flex justify-between text-xs text-anora-vanilla/40 uppercase tracking-wider">
                  <span>Subtotal</span>
                  <span className="text-anora-vanilla/70">{'\u20B9'}{total.toLocaleString('en-IN')}</span>
                </div>
                <div className="flex justify-between text-xs text-anora-vanilla/40 uppercase tracking-wider">
                  <span>Shipping</span>
                  <span className="text-green-400/70 text-xs">Free</span>
                </div>
                <div className="flex justify-between pt-1">
                  <span className="text-xs uppercase tracking-[0.18em] text-anora-vanilla/50">Total</span>
                  <span className="font-serif text-2xl text-gold-DEFAULT">{'\u20B9'}{total.toLocaleString('en-IN')}</span>
                </div>
              </div>
            </section>

            <section className="bg-anora-card border border-gold-DEFAULT/15 p-7">
              <h2 className="font-serif text-lg text-gold-DEFAULT mb-5 pb-4 border-b border-gold-DEFAULT/12">
                Your Details
              </h2>
              <div className="space-y-4">
                <Field label="Full Name" id="name" required placeholder="Your full name" autoComplete="name" />
                <div className="grid grid-cols-2 gap-4">
                  <Field label="Phone" id="phone" required placeholder="+91 XXXXX XXXXX" autoComplete="tel" inputMode="tel" />
                  <Field label="Email" id="email" placeholder="you@email.com" autoComplete="email" type="email" />
                </div>
                <Field label="Full Address" id="address" required placeholder="House no., Street, Landmark" autoComplete="street-address" />
                <div className="grid grid-cols-3 gap-4">
                  <Field label="City" id="city" required placeholder="City" />
                  <Field label="State" id="state" required placeholder="State" />
                  <Field label="PIN Code" id="pin" required placeholder="PIN" maxLength={6} inputMode="numeric" />
                </div>
              </div>
            </section>
          </div>

          {/* Right */}
          <div className="sticky top-24">
            <section className="bg-anora-card border border-gold-DEFAULT/15 p-7">
              <h2 className="font-serif text-lg text-gold-DEFAULT mb-5 pb-4 border-b border-gold-DEFAULT/12">
                Payment
              </h2>

              <div className="bg-gold-DEFAULT/5 border border-gold-DEFAULT/12 p-4 mb-6 flex items-start gap-3">
                <svg className="w-5 h-5 mt-0.5 flex-shrink-0 stroke-gold-DEFAULT/50" fill="none" strokeWidth={1.5} viewBox="0 0 24 24">
                  <rect x="1" y="4" width="22" height="16" rx="2" strokeLinecap="round" strokeLinejoin="round" />
                  <line x1="1" y1="10" x2="23" y2="10" strokeLinecap="round" />
                </svg>
                <p className="text-xs text-anora-vanilla/50 leading-relaxed">
                  Pay securely with Credit/Debit Card, UPI, Net Banking, or Wallets via Cashfree.
                </p>
              </div>

              <div className="text-center mb-6">
                <p className="text-[0.65rem] tracking-[0.18em] uppercase text-anora-vanilla/35 mb-1">Amount to Pay</p>
                <p className="font-serif text-4xl text-gold-DEFAULT font-light">{'\u20B9'}{total.toLocaleString('en-IN')}</p>
              </div>

              <button
                onClick={handleCheckout}
                disabled={loading}
                className="w-full gold-gradient text-anora-espresso text-xs tracking-[0.22em] uppercase font-medium py-4 hover:opacity-90 transition-opacity disabled:opacity-50 disabled:cursor-not-allowed flex items-center justify-center gap-3 mb-3"
              >
                {loading ? (
                  <>
                    <svg className="w-4 h-4 animate-spin" fill="none" viewBox="0 0 24 24">
                      <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
                      <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
                    </svg>
                    Initialising Payment{'\u2026'}
                  </>
                ) : (
                  `Pay \u20B9${total.toLocaleString('en-IN')} via Cashfree`
                )}
              </button>
              <p className="text-center text-[0.62rem] text-anora-vanilla/20 tracking-wide">
                {'\uD83D\uDD12'} 256-bit encrypted {'\u00B7'} PCI DSS compliant
              </p>
            </section>
          </div>
        </div>
      </div>
    </main>
  )
}
'@

Write-Host "File 19 done"

# ── FILE 20: src/app/api/cashfree/create-order/route.ts ──────────────────────
Set-Content "$root\src\app\api\cashfree\create-order\route.ts" -Encoding UTF8 -Value @'
import { NextRequest, NextResponse } from 'next/server'
import { Cashfree } from '@/lib/cashfree'
import { getAdminDb } from '@/lib/firebase-admin'
import { FieldValue } from 'firebase-admin/firestore'
import type { CustomerDetails, CartItem } from '@/types'

function generateOrderId(): string {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
  let id = 'ANORA-'
  for (let i = 0; i < 6; i++) id += chars[Math.floor(Math.random() * chars.length)]
  return id
}

export async function POST(req: NextRequest) {
  try {
    const body = await req.json()
    const { customer, items, total }: { customer: CustomerDetails; items: CartItem[]; total: number } = body

    if (!customer?.name || !customer?.phone || !items?.length || !total) {
      return NextResponse.json({ error: 'Missing required fields' }, { status: 400 })
    }

    const orderId = generateOrderId()
    const appUrl = process.env.NEXT_PUBLIC_APP_URL || 'https://your-site.vercel.app'

    const orderRequest = {
      order_id:       orderId,
      order_amount:   total,
      order_currency: 'INR',
      customer_details: {
        customer_id:    customer.phone.replace(/\D/g, '').slice(-10),
        customer_name:  customer.name,
        customer_email: customer.email || 'customer@anora.in',
        customer_phone: customer.phone.replace(/\D/g, '').slice(-10),
      },
      order_meta: {
        return_url: `${appUrl}/payment/result?order_id={order_id}`,
        notify_url: `${appUrl}/api/cashfree/webhook`,
      },
    }

    // @ts-ignore
    const response = await Cashfree.PGCreateOrder('2023-08-01', orderRequest)
    const data = response.data

    const db = getAdminDb()
    await db.collection('orders').add({
      orderId,
      cashfreeOrderId: orderId,
      customerName:    customer.name,
      phone:           customer.phone,
      email:           customer.email || '',
      address:         `${customer.address}, ${customer.city}, ${customer.state} - ${customer.pin}`,
      products:        items.map(i => ({ id: i.id, name: i.name, size: i.size, price: i.price, qty: i.qty })),
      totalAmount:     total,
      paymentMethod:   'Cashfree',
      orderStatus:     'PAYMENT_INITIATED',
      createdAt:       FieldValue.serverTimestamp(),
      updatedAt:       FieldValue.serverTimestamp(),
    })

    return NextResponse.json({
      order_id:           orderId,
      payment_session_id: data.payment_session_id,
      order_status:       data.order_status,
    })

  } catch (err: unknown) {
    console.error('[API create-order]', err)
    const message = err instanceof Error ? err.message : 'Internal server error'
    return NextResponse.json({ error: message }, { status: 500 })
  }
}
'@

# ── FILE 21: src/app/api/cashfree/verify-order/route.ts ──────────────────────
Set-Content "$root\src\app\api\cashfree\verify-order\route.ts" -Encoding UTF8 -Value @'
import { NextRequest, NextResponse } from 'next/server'
import { Cashfree } from '@/lib/cashfree'
import { getAdminDb } from '@/lib/firebase-admin'
import { FieldValue } from 'firebase-admin/firestore'

const STATUS_MAP: Record<string, string> = {
  PAID:         'PAYMENT_SUCCESS',
  ACTIVE:       'PAYMENT_INITIATED',
  EXPIRED:      'PAYMENT_FAILED',
  TERMINATION_REQUESTED: 'PAYMENT_CANCELLED',
}

export async function GET(req: NextRequest) {
  const orderId = req.nextUrl.searchParams.get('order_id')
  if (!orderId) return NextResponse.json({ error: 'order_id required' }, { status: 400 })

  try {
    // @ts-ignore
    const response = await Cashfree.PGFetchOrder('2023-08-01', orderId)
    const data = response.data

    const anoraStatus = STATUS_MAP[data.order_status] || data.order_status

    const db = getAdminDb()
    const snap = await db.collection('orders')
      .where('cashfreeOrderId', '==', orderId)
      .limit(1).get()

    if (!snap.empty) {
      await snap.docs[0].ref.update({
        orderStatus:    anoraStatus,
        cashfreeStatus: data.order_status,
        updatedAt:      FieldValue.serverTimestamp(),
      })
    }

    return NextResponse.json({
      order_id:      data.order_id,
      order_status:  data.order_status,
      order_amount:  data.order_amount,
      anora_status:  anoraStatus,
    })

  } catch (err: unknown) {
    console.error('[API verify-order]', err)
    return NextResponse.json({ error: 'Verification failed' }, { status: 500 })
  }
}
'@

Write-Host "Files 20-21 done"

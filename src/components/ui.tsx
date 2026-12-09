import { AlertTriangle, ChevronLeft, Loader2, X } from 'lucide-react'
import { useEffect, type ButtonHTMLAttributes, type InputHTMLAttributes, type ReactNode, type SelectHTMLAttributes, type TextareaHTMLAttributes } from 'react'
import { useNavigate } from 'react-router-dom'
import type { Tone } from '../lib/format'

const cx = (...c: (string | false | null | undefined)[]) => c.filter(Boolean).join(' ')
export { cx }

type Variant = 'primary' | 'accent' | 'secondary' | 'ghost' | 'danger' | 'whatsapp'
const VARIANT: Record<Variant, string> = {
  primary: 'bg-navy-900 text-white hover:bg-navy-800 disabled:bg-navy-200',
  accent: 'bg-teal-600 text-white hover:bg-teal-700 disabled:bg-teal-100',
  secondary: 'bg-white text-navy-900 border border-line hover:bg-navy-50',
  ghost: 'text-navy-700 hover:bg-navy-50',
  danger: 'bg-white text-red-700 border border-red-200 hover:bg-red-50',
  whatsapp: 'bg-[#1E8E4F] text-white hover:bg-[#187841]',
}

export function Button({ variant = 'primary', size = 'md', loading, className, children, ...p }:
  ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant; size?: 'sm' | 'md' | 'lg'; loading?: boolean }) {
  return (
    <button {...p} disabled={p.disabled || loading}
      className={cx('inline-flex items-center justify-center gap-2 rounded-xl font-semibold transition-colors disabled:cursor-not-allowed',
        size === 'sm' ? 'min-h-9 px-3 text-sm' : size === 'lg' ? 'min-h-13 px-5 text-base' : 'min-h-11 px-4 text-sm', VARIANT[variant], className)}>
      {loading && <Loader2 className="size-4 animate-spin" aria-hidden />}
      {children}
    </button>
  )
}

export function LinkButton({ variant = 'primary', className, children, ...p }: React.AnchorHTMLAttributes<HTMLAnchorElement> & { variant?: Variant }) {
  return <a {...p} className={cx('inline-flex min-h-11 items-center justify-center gap-2 rounded-xl px-4 text-sm font-semibold transition-colors', VARIANT[variant], className)}>{children}</a>
}

export function IconButton({ label, className, children, ...p }: ButtonHTMLAttributes<HTMLButtonElement> & { label: string }) {
  return <button {...p} aria-label={label} title={label} className={cx('inline-flex size-11 items-center justify-center rounded-full text-navy-900 hover:bg-navy-50', className)}>{children}</button>
}

export function Field({ label, hint, error, children, required }: { label: string; hint?: string; error?: string | null; children: ReactNode; required?: boolean }) {
  return (
    <label className="flex flex-col gap-1.5">
      <span className="text-sm font-medium text-ink">{label}{required && <span className="text-red-600"> *</span>}</span>
      {children}
      {hint && !error && <span className="text-xs text-muted">{hint}</span>}
      {error && <span className="text-xs font-medium text-red-700">{error}</span>}
    </label>
  )
}

const inputCls = 'min-h-12 w-full rounded-xl border border-line bg-white px-3.5 text-base text-ink placeholder:text-slate-400 focus:border-teal-500 focus:outline-none focus:ring-2 focus:ring-teal-100 disabled:bg-canvas'
export const Input = ({ className, ...p }: InputHTMLAttributes<HTMLInputElement>) => <input {...p} className={cx(inputCls, className)} />
export const Textarea = ({ className, ...p }: TextareaHTMLAttributes<HTMLTextAreaElement>) => <textarea {...p} className={cx(inputCls, 'py-3', className)} />
export const Select = ({ className, children, ...p }: SelectHTMLAttributes<HTMLSelectElement>) => <select {...p} className={cx(inputCls, 'pr-8', className)}>{children}</select>

export function Chip({ on, onClick, children, className }: { on?: boolean; onClick?: () => void; children: ReactNode; className?: string }) {
  return (
    <button type="button" onClick={onClick} aria-pressed={on}
      className={cx('inline-flex min-h-10 shrink-0 items-center gap-1.5 rounded-full border px-3.5 text-sm font-medium transition-colors',
        on ? 'border-navy-900 bg-navy-900 text-white' : 'border-line bg-white text-ink hover:border-navy-200', className)}>
      {children}
    </button>
  )
}

export function Toggle({ checked, onChange, label }: { checked: boolean; onChange: (v: boolean) => void; label: string }) {
  return (
    <label className="flex min-h-11 cursor-pointer items-center justify-between gap-3">
      <span className="text-sm text-ink">{label}</span>
      <input type="checkbox" className="peer sr-only" checked={checked} onChange={(e) => onChange(e.target.checked)} />
      <span className="relative h-6 w-11 shrink-0 rounded-full bg-slate-300 transition-colors after:absolute after:top-0.5 after:left-0.5 after:size-5 after:rounded-full after:bg-white after:shadow after:transition-transform peer-checked:bg-teal-600 peer-checked:after:translate-x-5 peer-focus-visible:ring-2 peer-focus-visible:ring-teal-300" />
    </label>
  )
}

const TONE: Record<Tone, string> = {
  gray: 'bg-slate-100 text-slate-700', green: 'bg-emerald-50 text-emerald-800', teal: 'bg-teal-50 text-teal-700',
  amber: 'bg-amber-50 text-amber-800', red: 'bg-red-50 text-red-700', blue: 'bg-sky-50 text-sky-800', navy: 'bg-navy-50 text-navy-800',
}
export const Badge = ({ tone = 'gray', children, className }: { tone?: Tone; children: ReactNode; className?: string }) =>
  <span className={cx('inline-flex items-center gap-1 rounded-md px-2 py-0.5 text-xs font-semibold whitespace-nowrap', TONE[tone], className)}>{children}</span>

export const Card = ({ className, children }: { className?: string; children: ReactNode }) =>
  <div className={cx('rounded-2xl border border-line bg-white shadow-card', className)}>{children}</div>

export const Skeleton = ({ className }: { className?: string }) => <div className={cx('skeleton rounded-lg', className)} />

export function EmptyState({ icon, title, body, action }: { icon?: ReactNode; title: string; body?: string; action?: ReactNode }) {
  return (
    <div className="flex flex-col items-center gap-3 px-6 py-12 text-center">
      {icon && <div className="flex size-14 items-center justify-center rounded-2xl bg-navy-50 text-navy-700">{icon}</div>}
      <h3 className="text-base font-semibold text-ink">{title}</h3>
      {body && <p className="max-w-xs text-sm text-muted">{body}</p>}
      {action}
    </div>
  )
}

export function ErrorState({ error, retry }: { error: unknown; retry?: () => void }) {
  const msg = (error as { message?: string })?.message ?? String(error)
  return (
    <div className="m-4 flex flex-col items-center gap-3 rounded-2xl border border-red-100 bg-red-50 p-5 text-center">
      <AlertTriangle className="size-6 text-red-700" aria-hidden />
      <p className="text-sm text-red-800">{msg.includes('Failed to fetch') ? 'No internet connection.' : msg}</p>
      {retry && <Button variant="secondary" size="sm" onClick={retry}>Try again</Button>}
    </div>
  )
}

export function Spinner({ className }: { className?: string }) {
  return <div className={cx('flex justify-center py-10', className)}><Loader2 className="size-6 animate-spin text-navy-500" aria-label="Loading" /></div>
}

export function Sheet({ open, onClose, title, children, footer }: { open: boolean; onClose: () => void; title: string; children: ReactNode; footer?: ReactNode }) {
  useEffect(() => {
    if (!open) return
    const k = (e: KeyboardEvent) => e.key === 'Escape' && onClose()
    document.addEventListener('keydown', k); document.body.style.overflow = 'hidden'
    return () => { document.removeEventListener('keydown', k); document.body.style.overflow = '' }
  }, [open, onClose])
  if (!open) return null
  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-navy-900/40 sm:items-center" onClick={onClose}>
      <div role="dialog" aria-modal="true" aria-label={title} onClick={(e) => e.stopPropagation()}
        className="flex max-h-[92vh] w-full max-w-lg flex-col rounded-t-3xl bg-white sm:rounded-3xl">
        <div className="flex items-center justify-between border-b border-line px-5 py-3">
          <h2 className="text-lg font-semibold">{title}</h2>
          <IconButton label="Close" onClick={onClose}><X className="size-5" /></IconButton>
        </div>
        <div className="flex-1 overflow-y-auto px-5 py-4">{children}</div>
        {footer && <div className="border-t border-line px-5 py-3 pb-safe">{footer}</div>}
      </div>
    </div>
  )
}

export function TopBar({ title, back = true, right, sub }: { title: string; back?: boolean; right?: ReactNode; sub?: string }) {
  const nav = useNavigate()
  return (
    <header className="pt-safe sticky top-0 z-30 border-b border-line bg-white/95 backdrop-blur">
      <div className="mx-auto flex min-h-14 max-w-3xl items-center gap-1 px-2">
        {back && <IconButton label="Back" onClick={() => (window.history.length > 1 ? nav(-1) : nav('/home'))}><ChevronLeft className="size-6" /></IconButton>}
        <div className={cx('min-w-0 flex-1', !back && 'pl-3')}>
          <h1 className="truncate text-base font-semibold">{title}</h1>
          {sub && <p className="truncate text-xs text-muted">{sub}</p>}
        </div>
        {right}
      </div>
    </header>
  )
}

export function Tabs<T extends string>({ value, onChange, items }: { value: T; onChange: (v: T) => void; items: { id: T; label: string; count?: number }[] }) {
  return (
    <div role="tablist" className="no-scrollbar flex gap-1 overflow-x-auto border-b border-line px-3">
      {items.map((i) => (
        <button key={i.id} role="tab" aria-selected={value === i.id} onClick={() => onChange(i.id)}
          className={cx('min-h-11 shrink-0 border-b-2 px-3 text-sm font-medium', value === i.id ? 'border-teal-600 text-navy-900' : 'border-transparent text-muted')}>
          {i.label}{i.count ? <span className="ml-1.5 rounded-full bg-navy-50 px-1.5 text-xs text-navy-700">{i.count}</span> : null}
        </button>
      ))}
    </div>
  )
}

export function Stat({ label, value, icon, tone = 'navy' }: { label: string; value: ReactNode; icon?: ReactNode; tone?: 'navy' | 'teal' | 'amber' }) {
  const c = tone === 'teal' ? 'bg-teal-50 text-teal-700' : tone === 'amber' ? 'bg-amber-50 text-amber-800' : 'bg-navy-50 text-navy-700'
  return (
    <Card className="flex items-center gap-3 p-4">
      {icon && <div className={cx('flex size-10 shrink-0 items-center justify-center rounded-xl', c)}>{icon}</div>}
      <div className="min-w-0"><div className="text-xl font-bold tabular-nums">{value}</div><div className="truncate text-xs text-muted">{label}</div></div>
    </Card>
  )
}

export function Section({ title, action, children, className }: { title: string; action?: ReactNode; children: ReactNode; className?: string }) {
  return (
    <section className={cx('flex flex-col gap-3', className)}>
      <div className="flex items-center justify-between gap-3 px-4"><h2 className="text-lg font-bold text-navy-900">{title}</h2>{action}</div>
      {children}
    </section>
  )
}

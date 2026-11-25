import { useEffect, type ReactNode } from "react"
import { createPortal } from "react-dom"
import { AnimatePresence, motion } from "motion/react"
import { clsx } from "clsx"
import Icon from "./Icon.tsx"

interface ModalProps {
    open: boolean
    onClose: () => void
    title: ReactNode
    children: ReactNode
    footer?: ReactNode
    width?: "sm" | "md" | "lg"
}

const WIDTH = { sm: "max-w-sm", md: "max-w-lg", lg: "max-w-3xl" }

function Modal({ open, onClose, title, children, footer, width = "md" }: ModalProps) {
    useEffect(() => {
        if (!open) return
        const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose()
        window.addEventListener("keydown", onKey)
        return () => window.removeEventListener("keydown", onKey)
    }, [open, onClose])

    return createPortal(
        <AnimatePresence>
            {open && (
                <motion.div
                    className="fixed inset-0 z-50 grid place-items-center p-4 bg-black/60 backdrop-blur-sm"
                    initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }}
                    transition={{ duration: 0.15 }}
                    onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
                    <motion.div
                        role="dialog" aria-modal="true"
                        className={clsx("w-full bg-paper border-subtle rounded-xl shadow-2xl shadow-black/60 flex flex-col max-h-[90vh]", WIDTH[width])}
                        initial={{ y: 16, scale: 0.98 }} animate={{ y: 0, scale: 1 }} exit={{ y: 8, scale: 0.98 }}
                        transition={{ duration: 0.18, ease: "easeOut" }}>
                        <header className="flex items-center justify-between px-5 py-4 border-b border-border">
                            <h2 className="text-base font-semibold">{title}</h2>
                            <button onClick={onClose} className="p-1 rounded-md text-foreground-muted hover:text-foreground hover:bg-elevated cursor-pointer" aria-label="Close">
                                <Icon name="x" size={18} />
                            </button>
                        </header>
                        <div className="px-5 py-4 overflow-y-auto">{children}</div>
                        {footer && <footer className="flex justify-end gap-2 px-5 py-3.5 border-t border-border">{footer}</footer>}
                    </motion.div>
                </motion.div>
            )}
        </AnimatePresence>,
        document.body,
    )
}

export default Modal

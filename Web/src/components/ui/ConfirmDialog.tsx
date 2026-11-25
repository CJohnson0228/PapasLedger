import type { ReactNode } from "react"
import Modal from "./Modal.tsx"
import Button from "../global/Button.tsx"

interface ConfirmDialogProps {
    open: boolean
    title: string
    message: ReactNode
    confirmLabel?: string
    danger?: boolean
    busy?: boolean
    error?: string | null
    onConfirm: () => void
    onClose: () => void
}

function ConfirmDialog({ open, title, message, confirmLabel = "Confirm", danger, busy, error, onConfirm, onClose }: ConfirmDialogProps) {
    return (
        <Modal open={open} onClose={onClose} title={title} width="sm"
            footer={<>
                <Button label="Cancel" onClick={onClose} />
                <Button label={confirmLabel} variant="filled" color={danger ? "red" : "blue"} loading={busy} onClick={onConfirm} />
            </>}>
            <div className="text-sm text-foreground-muted leading-relaxed">{message}</div>
            {error && <p className="mt-3 text-sm text-red">{error}</p>}
        </Modal>
    )
}

export default ConfirmDialog

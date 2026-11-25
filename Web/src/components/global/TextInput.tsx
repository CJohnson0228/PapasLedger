import type { ChangeEvent } from "react"

// ---- types ----

interface TextInputProps {
    label?: string;
    password?: boolean;
    email?: boolean;
    name?: string;
    value?: string;
    autoComplete?: string;
    required?: boolean;
    onChange?: (value: string) => void;
}

// ---- constants ----

const INPUT_STYLES = "peer w-full p-2.5 text-sm border-b-[1px] border-foreground-muted bg-transparent outline-none"
const LABEL_STYLES = "absolute top-0 left-0 text-sm text-foreground-muted/0 pointer-events-none transition-all duration-300 peer-focus:-top-5 peer-focus:text-xs peer-focus:text-blue peer-not-placeholder-shown:-top-5 peer-not-placeholder-shown:text-xs peer-not-placeholder-shown:text-foreground-muted"
const UNDERLINE_STYLES = "absolute bottom-0 left-0 h-[1px] w-0 bg-blue transition-all duration-300 peer-focus:w-full"

// ---- component ----

// Underlined, floating-label input used on the welcome/auth screens.
// (In-app forms use components/ui/Field.tsx.)
function TextInput ({
    label,
    email = false,
    password = false,
    name,
    value,
    autoComplete,
    required,
    onChange,
}: TextInputProps) {
    return(
        <div className="relative m-5">
            <input
                placeholder={label}
                name={name}
                value={value}
                required={required}
                autoComplete={autoComplete}
                onChange={onChange ? (e: ChangeEvent<HTMLInputElement>) => onChange(e.target.value) : undefined}
                type={password ? "password" : email ? "email" : "text"}
                className={INPUT_STYLES}/>
            <label className={LABEL_STYLES}>{label}</label>
            <span className={UNDERLINE_STYLES}></span>
        </div>
    )
}

export default TextInput;

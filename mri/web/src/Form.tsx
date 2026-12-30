import { cn } from '@mriqbox/ui-kit';

interface GroupProps {
  title?: string;
  footer?: string;
  children: React.ReactNode;
}

// Grouped list: small header outside the card, rows split by hairlines, optional footnote.
export const FormGroup: React.FC<GroupProps> = ({ title, footer, children }) => (
  <section className="space-y-1.5">
    {title && <h3 className="px-3 text-xs font-medium text-muted-foreground">{title}</h3>}
    <div className="mri-surface-card overflow-hidden rounded-lg border border-border/40 bg-card/40 divide-y divide-border/30">
      {children}
    </div>
    {footer && <p className="px-3 text-[11px] leading-snug text-muted-foreground">{footer}</p>}
  </section>
);

interface RowProps {
  label: string;
  description?: string;
  children?: React.ReactNode;
  stacked?: boolean;
  className?: string;
}

// One row: label on the left, control on the right (or below when stacked).
export const FormRow: React.FC<RowProps> = ({ label, description, children, stacked, className }) => (
  <div className={cn('flex min-h-[44px] gap-3 px-3 py-2', stacked ? 'flex-col' : 'items-center justify-between', className)}>
    <div className={cn('min-w-0', stacked ? '' : 'flex-1')}>
      <p className="text-sm font-medium text-foreground leading-tight">{label}</p>
      {description && <p className="mt-0.5 text-[11px] leading-snug text-muted-foreground">{description}</p>}
    </div>
    {children && <div className={cn('flex min-w-0 items-center gap-2', stacked ? 'w-full' : 'shrink-0 justify-end')}>{children}</div>}
  </div>
);

interface ButtonRowProps {
  label: string;
  icon?: React.ReactNode;
  destructive?: boolean;
  onClick: () => void;
}

// Action as a list row, like a settings screen, instead of another big button.
export const FormButtonRow: React.FC<ButtonRowProps> = ({ label, icon, destructive, onClick }) => (
  <button
    type="button"
    onClick={onClick}
    className={cn(
      'flex min-h-[44px] w-full items-center gap-2 px-3 py-2 text-left text-sm transition-colors hover:bg-muted/40',
      destructive ? 'text-error' : 'text-primary'
    )}
  >
    {icon}
    {label}
  </button>
);

// Segmented control sized for a row (the kit default text is 10px bold).
export const segmentedItem = 'text-xs font-medium py-1';

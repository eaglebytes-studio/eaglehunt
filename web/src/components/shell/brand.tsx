import Image from "next/image";

import { BRAND_ASSETS, PRODUCT_NAME } from "@/lib/brand";
import { cn } from "@/lib/utils";

const BADGE_BACKGROUND = "#586222";
const BADGE_INK = "#F5EDDE";
const BADGE_EH =
  "M142 148H218V202H198V240H258V294H198V356H142ZM218 148H292C374 148 420 192 420 256C420 320 374 364 292 364H218V310H292C339 310 362 292 362 256C362 220 339 202 292 202H218Z";
const BADGE_ACCENTS = "M266 148H320V202H266ZM266 310H320V364H266Z";

/**
 * The Eaglehunt EH badge. It is the product mark in the app shell and login surfaces.
 * Keep a clear space of a quarter of its width around it.
 */
export function BrandMark({ size = 24, className, title }: { size?: number; className?: string; title?: string }) {
  return (
    <svg
      viewBox="0 0 512 512"
      width={size}
      height={size}
      className={cn("shrink-0", className)}
      role={title ? "img" : undefined}
      aria-hidden={title ? undefined : true}
      aria-label={title}
    >
      {title ? <title>{title}</title> : null}
      <rect x="32" y="32" width="448" height="448" rx="96" fill={BADGE_BACKGROUND} />
      <path d={BADGE_EH} fill={BADGE_INK} />
      <path d={BADGE_ACCENTS} fill={BADGE_INK} />
    </svg>
  );
}

/**
 * Horizontal Eaglehunt lockup (the kit's masters, unmodified): the standard one (lime-ink D, ink
 * lettering) in light, the reverse one (flax) in dark. 24px high is the app's default; 28px is the
 * kit's screen minimum for marketing use. The swap follows the nearest [data-theme], so it is
 * right inside themed previews too.
 */
export function BrandLockup({ height = 28, className }: { height?: number; className?: string }) {
  const width = Math.round((741.363 / 142.753) * height);
  return (
    <span className={cn("inline-flex shrink-0", className)} style={{ height }}>
      <span className="light-only">
        <Image src={BRAND_ASSETS.lockup} alt={PRODUCT_NAME} width={width} height={height} priority />
      </span>
      <span className="dark-only">
        <Image src={BRAND_ASSETS.lockupReverse} alt={PRODUCT_NAME} width={width} height={height} priority />
      </span>
    </span>
  );
}

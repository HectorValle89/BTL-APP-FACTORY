---
name: premium-ux-ui
description: Create exceptional UX/UI designs with a focus on 3D, Mobile-First, and Accessibility. Use when designing new interfaces, components, or landing pages for the SaaS Factory.
license: MIT
---

# Premium UX/UI Skill

## Purpose
This skill empowers the agent to create modern, stunning, and accessible web interfaces. It leverages current trends like 3D immersion (Three.js), Mobile-First responsiveness, and WCAG-compliant accessibility.

## When to Use
- Designing new features or components in Next.js.
- Creating high-impact landing pages with 3D elements.
- Auditing existing interfaces for accessibility and mobile performance.
- Establishing a premium design system for a SaaS product.

## How to Use

### Step 1: 3D Immersion (Three.js)
To add 3D elements, follow the **React Three Fiber** (R3F) pattern:
1. Initialize a `Canvas` from `@react-three/fiber`.
2. Use `useGLTF` from `@react-three/drei` to load models from `/assets/models/`.
3. Apply `Float`, `PresentationControls`, or `ContactShadows` for a polished feel.
4. **Rule**: Ensure the 3D canvas is absolute-positioned or has a fixed aspect ratio to avoid layout shifts.

### Step 2: Mobile-First Strategy
1. Start with `sm:` (640px) as the default design.
2. Use `flex-col` for small screens and `md:flex-row` for larger ones.
3. Implement PWA-ready features: add a `manifest.json` and meta tags for "standalone" mode.
4. **Rule**: Touch targets must be at least 44x44px.

### Step 3: Accessibility (A11y)
1. Use semantic HTML (`<header>`, `<main>`, `<footer>`, `<section>`).
2. Ensure color contrast is at least 4.5:1 (use `verify_a11y.py` script).
3. Always include `aria-label` for icon buttons and `alt` text for images.
4. **Rule**: The entire interface must be navigable via keyboard (Tab and Arrow keys).

## Design Tokens (References)
- **Primary Color**: `#3b82f6` (Vibrant Blue)
- **Secondary Color**: `#10b981` (Emerald)
- **Typography**: Inter (Body), Outfit (Headings) - from Google Fonts.

## Reference Files
- [Design Trends Guide](file:///d:/IA/BTL/Tendencias Actuales en Diseño de Aplicaciones Web_ 3D, Móvil y Accesibilidad.pdf)
- [Design Tokens](references/design_system_tokens.md)

## Examples
- "Crea un Hero Section con un modelo 3D flotante usando Three.js y Tailwind."
- "Optimiza este formulario de login para que sea 100% accesible y mobile-first."

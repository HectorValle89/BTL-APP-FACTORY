# Design System Tokens & Best Practices

## Typography
Usa las siguientes fuentes de Google Fonts para un look premium:
- **Outfit**: Utilizada para encabezados (`h1`, `h2`, `h3`). Da un aire geométrico y moderno.
- **Inter**: Utilizada para el cuerpo del texto y elementos de UI. Altamente legible.

## Color Palette (Premium Blue)
- **Primary**: `#3b82f6` (Blue 500)
- **Primary Dark**: `#1d4ed8` (Blue 700)
- **Accent**: `#10b981` (Emerald 500)
- **Surface**: `#0f172a` (Slate 900 - Dark Mode)

## Spacing & Radius
- **Radius**: `rounded-2xl` (1rem) para un look suave estilo Apple.
- **Spacing**: Escala de 4 (4px, 8px, 16px, 32px) para consistencia.

## 3D Integration Guidelines
- Siempre usa un `Suspense` wrapper para cargar modelos.
- Mantén el canvas centrado o en el fondo para no interferir con el texto.
- Implementa `OrbitControls` pero con `enableZoom={false}` si no es necesario para la UX.

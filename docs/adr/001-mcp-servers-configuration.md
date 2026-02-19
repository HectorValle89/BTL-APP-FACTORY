# ADR 001: Configuración de Servidores MCP (Model Context Protocol)

## Status
Aceptado

## Contexto
Para maximizar la eficiencia del desarrollo asistido por IA en el proyecto Beteele SAAS, se requiere que el agente tenga acceso a herramientas externas que permitan:
- Realizar pruebas visuales y de integración (Playwright).
- Interactuar con la base de datos y autenticación (Supabase).
- Depurar el estado del frontend en tiempo real (Next DevTools).
- Acceder a información y automatizaciones externas (Brave Search, n8n).

## Decisión
Se decide sincronizar la configuración de servidores MCP desde `.claude/example.mcp.json` hacia el archivo `.mcp.json` raíz del proyecto. 

Se incluyen los siguientes servidores:
1. **Playwright**: Para testing E2E y bucle agéntico visual.
2. **Chrome DevTools & Next DevTools**: Para debugging profundo del frontend.
3. **Supabase**: Para gestión de la base de datos `bggklsusgopaasphdcsb`.
4. **Brave Search & Firecrawl**: Para búsqueda y extracción de datos web.
5. **n8n**: Para integración con orquestadores de tareas.
6. **Sequential Thinking**: Para mejorar el razonamiento complejo.
7. **NotebookLM**: Para interactuar con la herramienta de investigación de Google.

## Consecuencias
- **Positivas**: Mayor autonomía del agente para verificar cambios, menor necesidad de intervención manual para consultas de DB y mejor capacidad de debugging.
- **Negativas**: Requiere la gestión de múltiples claves de API y configuración manual en el cliente Claude Desktop por parte del usuario.

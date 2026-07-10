# AI Tools

Wrappers CLI para herramientas AI en `~/.local/bin/`.

| Comando | Descripción | Instalación |
|---------|-------------|-------------|
| `opencode` | OpenCode (pnpm dlx) | Script wrapper — ya incluido |
| `gemini` | Google Gemini CLI | Script wrapper — ya incluido |
| `copilot` | GitHub Copilot CLI | Script wrapper — ya incluido |
| `claude` | Claude Code (binary) | **Descargar manualmente** (~230 MB) |

## Instalar Claude Code

El binario es demasiado grande para GitHub. Descárgalo manualmente:

```bash
# Opción 1: desde npm
npm install -g @anthropic-ai/claude-code

# Opción 2: desde el script oficial
curl -sS https://tck.mn/claude-code-install | bash
```

Una vez instalado, copia el binario a `~/.local/bin/`:

```bash
which claude && cp "$(which claude)" ~/.local/bin/claude
```

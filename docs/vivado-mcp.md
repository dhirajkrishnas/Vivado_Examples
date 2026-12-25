# Using an AI agent with Vivado (optional)

Nothing in this course needs this page. It explains how to let an AI coding agent drive Vivado
through the Model Context Protocol (MCP).

The **Vivado MCP server** connects an AI coding agent to a live Vivado session
through the Model Context Protocol (MCP). The agent can start Vivado, execute
Tcl commands, inspect sessions and logs, launch simulation/synthesis/
implementation runs, and work with this repository's projects. The same MCP
setup is model- and provider-neutral: any MCP-capable client and model can use
it.

## How It Works

```text
AI client + model (any provider)
  Claude Code / Codex / Gemini CLI / OpenCode / Cursor / Copilot / ...
                  |
                  |  MCP (stdio or HTTP)
                  v
        vivado-mcp-server  (local process)
                  |
                  |  Tcl, process control
                  v
        Vivado 2025.2 session
        projects, XSim, synth/impl, logs, hardware
```

An optional remote MCP server, `amd-doc-search`, gives the agent search access
to AMD documentation and support articles:

- URL: `https://ross.amd.com/mcp/doc-search`
- No binary to install, no credential, no account needed for the MCP endpoint.

## Prerequisites

- **Vivado 2025.2** installed as described in [setup.md](setup.md), with a known launcher path.
- **One MCP client** (for example OpenCode, Claude Code, Codex, Cursor,
  VS Code with GitHub Copilot, Copilot CLI, or Gemini CLI).
- **One of the following ways to provide the Vivado MCP server** (use only
  one per client):
  - **Standalone `vivado-mcp-server` binary** (recommended for CLI clients):
    download from the AMD Ross Agentic AI downloads page.
  - **Vivado AI Extension VSIX** for VS Code or Cursor: bundles the Vivado MCP
    server and `amd-doc-search` and registers them automatically.
- A short project/workspace path without spaces. On Windows, avoid very long
  paths; a path such as `C:\work\vivado` is ideal.
- If you use the Ross plugin's MCP edition, Node.js must be on the client's
  `PATH`; the standalone binary does not need Node.js.

## 1. Get the MCP Server

Download the server from the AMD Ross Agentic AI downloads page:

<https://www.amd.com/en/support/downloads/ross-agentic-ai.html>

Use the file for your OS:

- Windows: `vivado-mcp-server-windows-amd64-<version>.exe`
- Linux: `vivado-mcp-server-linux-amd64-<version>` (then `chmod +x`)

Newer files have `-oms-` in the name, such as `vivado-mcp-server-oms-windows-amd64-2026.12.1.exe`, and the
same goes for the extension. The commands on this page use the older, shorter names: replace them with the
name of the file you have.

Put the binary in a permanent folder without spaces, for example:

- Windows: `C:\Users\you\amd-mcp\`
- Linux: `/home/you/amd-mcp/`

On Windows, if the downloaded executable is blocked, unblock it once from
PowerShell:

```powershell
Unblock-File "$env:USERPROFILE\amd-mcp\vivado-mcp-server-windows-amd64-<version>.exe"
```

Confirm the binary starts (replace `<version>` with the version you
downloaded):

```powershell
& "$env:USERPROFILE\amd-mcp\vivado-mcp-server-windows-amd64-<version>.exe" --version
& "$env:USERPROFILE\amd-mcp\vivado-mcp-server-windows-amd64-<version>.exe" --help
```

The Vivado MCP server is versioned separately from Vivado and works with
Vivado 2025.2. Keep the server binary current from the Ross downloads page;
updating the server does not change which Vivado it drives.

### Using the Vivado AI Extension instead (VS Code / Cursor)

If you prefer the extension:

1. Download the Vivado AI Extension `.vsix` from the same Ross downloads page.
2. Install it with **Extensions -> ... -> Install from VSIX...**, or from a
   terminal:

   ```powershell
   code --install-extension vivado-ai-extension-<version>.vsix
   # or
   cursor --install-extension vivado-ai-extension-<version>.vsix
   ```

3. Set `vivadoAI.vivadoPath` in the editor settings to the Vivado 2025.2
   launcher:

   ```json
   {
     "vivadoAI.vivadoPath": "C:\\AMDDesignTools\\2025.2\\Vivado\\bin\\vivado.bat"
   }
   ```

   On Linux use `/opt/Xilinx/2025.2/Vivado/bin/vivado`.

The extension registers `vivado-mcp-server` and `amd-doc-search` itself. Do
not also add manual entries for those two servers in that editor, or the tools
will appear twice.

## 2. Configure Your Client

The configuration is the same concept everywhere:

- **Command**: absolute path to `vivado-mcp-server-windows-amd64-<version>.exe`
  (Windows) or `vivado-mcp-server-linux-amd64-<version>` (Linux)
- **Arguments**: `--stdio` (default choice for desktop/CLI clients). Use
  `--stdio-bridge` when you need a shared background server, for example with
  some desktop GUI clients.
- **Environment**:
  - `VIVADO_PATH`: `C:\AMDDesignTools\2025.2\Vivado\bin\vivado.bat` on Windows,
    or `/opt/Xilinx/2025.2/Vivado/bin/vivado` on Linux
  - Optional: `VIVADO_ENV_SCRIPT` if Vivado needs an environment script,
    and `XILINXD_LICENSE_FILE` for a floating license
- **Entry name**: use `vivado-mcp-server`. Do not name the entry `vivado`; that
  name is used by some bundled plugin servers and causes duplicate tools.

Use **user-scope** configuration where possible so every project sees the
servers. The examples below use Windows paths; on Linux substitute
`/home/you/amd-mcp/vivado-mcp-server-linux-amd64-<version>` and
`/opt/Xilinx/2025.2/Vivado/bin/vivado`. In JSON, Windows backslashes must be
doubled (as shown) or written as forward slashes. In TOML, single-quoted paths
keep backslashes literal.

| Client | User-scope config file | Add / check commands | Reload / notes |
|--------|------------------------|----------------------|----------------|
| **OpenCode** | `~/.config/opencode/opencode.json` (Windows `%USERPROFILE%\.config\opencode\opencode.json`) | `opencode mcp add`, `opencode mcp list` | Restart; current versions use `mcp.servers` |
| **Claude Code / Genie** | `~/.claude.json` | `claude mcp add`, `claude mcp list` (`genie` in Genie) | Restart the CLI; `/mcp` in session |
| **Codex** (CLI/IDE) | `~/.codex/config.toml` | `codex mcp add`, `codex mcp list` | New session |
| **Cursor** | `~/.cursor/mcp.json` | Edit file or use extension | Settings > MCP toggle, or reload window |
| **VS Code + GitHub Copilot** | `%APPDATA%\Code\User\mcp.json` or `.vscode/mcp.json` | `code --add-mcp '<json>'` or **Start** in `mcp.json` | Reload window |
| **GitHub Copilot CLI** | `~/.copilot/mcp-config.json` | `copilot mcp add`, `copilot mcp list` | New session |
| **Gemini CLI** | `~/.gemini/settings.json` | `gemini mcp add -s user ...`, `gemini mcp list` | Restart; `/mcp` in session |

**OpenCode** (`~/.config/opencode/opencode.json`):

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "servers": {
      "vivado-mcp-server": {
        "type": "local",
        "command": [
          "C:\\Users\\you\\amd-mcp\\vivado-mcp-server-windows-amd64-<version>.exe",
          "--stdio"
        ],
        "environment": {
          "VIVADO_PATH": "C:\\AMDDesignTools\\2025.2\\Vivado\\bin\\vivado.bat"
        }
      },
      "amd-doc-search": {
        "type": "remote",
        "url": "https://ross.amd.com/mcp/doc-search"
      }
    }
  }
}
```

Older OpenCode releases place servers directly under `"mcp"` and may use
`"enabled": true`; use `opencode mcp add` if your version expects a different
shape, or match the format already in your config file.

**Claude Code** (and Genie with `genie` instead of `claude`):

```powershell
claude mcp add amd-doc-search --scope user --transport http https://ross.amd.com/mcp/doc-search
claude mcp add vivado-mcp-server --scope user --transport stdio `
  -e VIVADO_PATH=C:\AMDDesignTools\2025.2\Vivado\bin\vivado.bat `
  -- "C:\Users\you\amd-mcp\vivado-mcp-server-windows-amd64-<version>.exe" --stdio
claude mcp list
```

**Codex** (`~/.codex/config.toml`):

```toml
[mcp_servers.amd-doc-search]
url = "https://ross.amd.com/mcp/doc-search"

[mcp_servers.vivado-mcp-server]
command = 'C:\Users\you\amd-mcp\vivado-mcp-server-windows-amd64-<version>.exe'
args = ["--stdio"]
env = { VIVADO_PATH = 'C:\AMDDesignTools\2025.2\Vivado\bin\vivado.bat' }
startup_timeout_sec = 60
tool_timeout_sec = 7200
```

The long `tool_timeout_sec` prevents Codex from cutting off synthesis or
implementation commands. For the equivalent CLI setup:

```powershell
codex mcp add amd-doc-search --url https://ross.amd.com/mcp/doc-search
codex mcp add --env VIVADO_PATH=C:\AMDDesignTools\2025.2\Vivado\bin\vivado.bat vivado-mcp-server -- "C:\Users\you\amd-mcp\vivado-mcp-server-windows-amd64-<version>.exe" --stdio
codex mcp list
```

**Cursor** (`~/.cursor/mcp.json`; also the shape used by Claude Code's JSON
file):

```json
{
  "mcpServers": {
    "vivado-mcp-server": {
      "command": "C:\\Users\\you\\amd-mcp\\vivado-mcp-server-windows-amd64-<version>.exe",
      "args": ["--stdio"],
      "env": {
        "VIVADO_PATH": "C:\\AMDDesignTools\\2025.2\\Vivado\\bin\\vivado.bat"
      }
    },
    "amd-doc-search": {
      "url": "https://ross.amd.com/mcp/doc-search"
    }
  }
}
```

For Claude Code hand-edited JSON, the remote entry uses
`"type": "http"` with the same `url`. If you use the Vivado AI Extension in
Cursor, skip the `vivado-mcp-server` entry and use the extension instead.

**VS Code + GitHub Copilot** (`mcp.json`, either user scope or
`.vscode/mcp.json`). VS Code uses `servers` and requires a `type`:

```json
{
  "servers": {
    "vivado-mcp-server": {
      "type": "stdio",
      "command": "C:\\Users\\you\\amd-mcp\\vivado-mcp-server-windows-amd64-<version>.exe",
      "args": ["--stdio"],
      "env": {
        "VIVADO_PATH": "C:\\AMDDesignTools\\2025.2\\Vivado\\bin\\vivado.bat"
      }
    },
    "amd-doc-search": {
      "type": "http",
      "url": "https://ross.amd.com/mcp/doc-search"
    }
  }
}
```

Click **Start** above the entry in `mcp.json`, or reload the window. If the
Vivado AI Extension is installed, let it manage the Vivado entry instead of
adding the manual one.

**GitHub Copilot CLI** (`~/.copilot/mcp-config.json`) uses `type: "local"` for
stdio, `type: "http"` for remote, and a `tools` list:

```json
{
  "mcpServers": {
    "vivado-mcp-server": {
      "type": "local",
      "command": "C:\\Users\\you\\amd-mcp\\vivado-mcp-server-windows-amd64-<version>.exe",
      "args": ["--stdio"],
      "env": {
        "VIVADO_PATH": "C:\\AMDDesignTools\\2025.2\\Vivado\\bin\\vivado.bat"
      },
      "tools": ["*"]
    },
    "amd-doc-search": {
      "type": "http",
      "url": "https://ross.amd.com/mcp/doc-search",
      "tools": ["*"]
    }
  }
}
```

**Gemini CLI** (`~/.gemini/settings.json` uses the `mcpServers` shape, with
`httpUrl` for a remote server):

```powershell
gemini mcp add -s user --transport http amd-doc-search https://ross.amd.com/mcp/doc-search
gemini mcp add -s user -e "VIVADO_PATH=C:\AMDDesignTools\2025.2\Vivado\bin\vivado.bat" `
  vivado-mcp-server "C:\Users\you\amd-mcp\vivado-mcp-server-windows-amd64-<version>.exe" -- --stdio
gemini mcp list
```

If your client is not listed above, use the same neutral stdio entry
(`command`, `args: ["--stdio"]`, `env.VIVADO_PATH`) in that client's MCP
configuration format, or use its `mcp add` command. Claude Desktop, for
example, can use `--stdio-bridge`; its remote `amd-doc-search` connector is
added from **Settings -> Connectors -> Add custom connector**.

**Project-scope alternative:** workspace files such as `.mcp.json`,
`.vscode/mcp.json`, or `opencode.json` can be used when a team wants shared
settings, but these two servers need no credentials and user-scope config is
usually the cleaner choice. Do not commit personal paths, tokens, or license
secrets.

## 3. Verify the Connection

1. Reload or restart the client after changing its config.
2. Check that the client lists the server as connected. Inside a session, ask
   the agent to list its MCP tools; you should see `vivado_list_sessions`,
   `vivado_start`, `vivado_execute`, `vivado_status`, and related Vivado
   tools, plus `vivado_doc_search` if you configured `amd-doc-search`.
3. Run a lightweight test session. For example, ask the agent to run:

   ```text
   vivado_list_sessions()
   ```

   and then start a session in this repository:

   ```text
   vivado_start(working_dir="C:/Users/you/projects/Vivado_Examples", session_type="general")
   ```

   In that session, execute:

   ```tcl
   version -short
   puts [info nameofexecutable]
   ```

   The version and executable path should point to your Vivado 2025.2
   installation. Stop the session with `vivado_stop`. If the reported version
   is not 2025.2, check `VIVADO_PATH` and restart/reload the client so the MCP
   server picks up the new value.

## 4. Example Agent Workflow

Once the server is connected, you can ask for things like:

- "Open lesson 03, run its simulation and explain the waveform."
- "Run every testbench in Level 1 and summarise the results."
- "Build lesson 09 and explain its slowest path."
- "Add a test to lesson 05 for the moment when 99.99 turns into 00.00."

Try the planted bugs yourself before you ask an agent. Finding them is the exercise.

## Troubleshooting

| Symptom | What to check |
|---------|---------------|
| MCP tools do not appear in the client | Invalid JSON/TOML/JSONC, config in the wrong file or scope, client not reloaded, or server process failed to start. Check the client's MCP/server log. |
| Two copies of the Vivado tools | The Vivado AI Extension and a manual `vivado-mcp-server` entry are both registered, or a plugin's `vivado` entry exists. Keep only one. |
| Agent reports the wrong Vivado version | Set `VIVADO_PATH` explicitly to the 2025.2 launcher. On Windows point to `vivado.bat`, not an unrelated `vivado.exe`, and avoid paths with spaces. Restart the client after changing the environment. |
| Server will not start on Windows | Use a path without spaces; run `Unblock-File` on the `.exe`; verify with `--version` in PowerShell. |
| Commands cut off during synthesis/implementation | Increase the client's tool timeout. Codex: `tool_timeout_sec = 7200`; Gemini CLI: `"timeout": 600000`; OpenCode and other clients have their own timeout setting. |
| License error from Vivado | Vivado ML Standard 2025.2 needs no license. From 2026.1, even the free BASIC tier needs a license file ([setup](setup.md#if-you-have-20261-or-later)). For Enterprise or floating licenses, set `XILINXD_LICENSE_FILE` in the MCP server's `env` and restart the client. |
| Remote SSH / dev container problems | The MCP server and Vivado must run on the same machine as the client's MCP process. In a remote VS Code/Cursor window, install the extension and point `vivadoAI.vivadoPath` at the remote Vivado path. |
| Vivado reports "Project file moved" | Normal when the repository is copied or moved. The `.xpr` files use relative source paths and Vivado updates the project path on save. |
| AMD tool error or unclear message | Configure `amd-doc-search` and ask the agent to search the exact Vivado message ID, or consult UG973 for installation/licensing issues. |

## Safety and Permissions

`vivado_execute` can run arbitrary Tcl in a Vivado session, including file and
process operations. Keep the client's tool-approval prompts enabled, review
commands before approving them, and only auto-approve MCP tools in a trusted
workspace. None of the Vivado MCP or AMD doc-search servers require API keys,
tokens, or AMD account credentials in MCP configuration. Do not paste AMD
account passwords into chat or commit credentials to project config files.

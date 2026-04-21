# Project Name

## Quick start

1. Open **Docker Desktop** and wait for the green icon in the system tray
2. Open this folder in VS Code
3. Click **Reopen in Container** when prompted
4. Wait for the container to build — a few minutes the first time, much faster after that
5. Once the container is running, open the terminal and run:

```bash
gh auth login
```

Select **GitHub.com → HTTPS → Login with a web browser**, then follow the steps to authorize. You only need to do this once — your login is saved and persists across container rebuilds.

Git push and pull will work from this point on.

---

## Where your code lives

This project folder holds container configuration files only. **Do not store code or clone repositories here.**

All code lives in your repos folder on Windows, which is accessible inside the container at `/<repos-folder-name>/` (for example, `/repos/` or `/projects/`).
The terminal and workspace open there by default.

To clone and work with a repo:

```bash
git clone https://github.com/your-org/your-repo.git
cd your-repo
```

| Windows folder | Inside the container | Purpose |
|----------------|----------------------|---------|
| This project folder | `/workspaces/<project-name>/` | Configuration files only — do not store code here |
| Your repos folder (set during setup) | `/<repos-folder-name>/` | All your Git repositories and code |

Changes made inside the container appear on Windows immediately, and vice versa — no copying needed.

### If your repo is not visible in Explorer or Source Control

After cloning, open the repo folder in VS Code so it appears in Explorer and Source Control:

1. **File > Open Folder...** and choose `/<repos-folder-name>/<repo-name>`
2. Or **File > Add Folder to Workspace...** to keep multiple repos open at once

Source Control shows changes for repos that are opened in the current VS Code workspace.

### Nested repository discovery defaults

Generated `.devcontainer/devcontainer.json` files include Git discovery settings that help VS Code detect nested repositories under your mounted repos path:

- `git.autoRepositoryDetection`: `true`
- `git.openRepositoryInParentFolders`: `"always"`
- `git.ignoredRepositories`: `[]`
- `git.repositoryScanIgnoredFolders`: `[]`

If nested repos still do not appear in Source Control after reopening the container, run **Developer: Reload Window** in VS Code.

---

## Day-to-day operations

| Task | How |
|------|-----|
| **Start the container** | Open Docker Desktop, then open this folder in VS Code and click **Reopen in Container** |
| **Stop the container** | Close the VS Code window |
| **Rebuild the container** | `Ctrl+Shift+P` → **Rebuild Container** |
| **Clean rebuild** | `Ctrl+Shift+P` → **Rebuild Without Cache and Reopen in Container** |

> Use **Reopen in Container** to start an already-configured container. Use **Rebuild Container** after you change `.devcontainer/devcontainer.json` or `.devcontainer/setup.sh` — for example, when adding a new extension, feature, or Python package to `setup.sh`.

---

## Customizing this project

The files in this project folder are yours to edit. You do not need to re-run any setup script to make changes — just edit the files and rebuild the container.

### Adding VS Code extensions

1. Open `.devcontainer/devcontainer.json`
2. Find the `"extensions"` list inside `"customizations" > "vscode"`
3. Add the extension ID on a new line. You can find the ID on the VS Code Marketplace page or by right-clicking an extension in VS Code and choosing **Copy Extension ID**.
4. Save the file
5. Press `Ctrl+Shift+P` → **Rebuild Container**

Example — adding the Prettier formatter and the Docker extension:

```json
"extensions": [
  "ms-python.python",
  "ms-python.pylance",
  "GitHub.copilot",
  "eamodio.gitlens",
  "ms-python.black-formatter",
  "esbenp.prettier-vscode",
  "ms-azuretools.vscode-docker"
]
```

### Adding dev container features

Dev container features are pre-built tool installers. They are the easiest way to permanently add common tools like Node.js, Java, .NET, Terraform, and many more.

1. Open `.devcontainer/devcontainer.json`
2. Find the `"features"` section
3. Add a new entry for the feature you want
4. Save the file
5. Press `Ctrl+Shift+P` → **Rebuild Container**

Example — adding Node.js:

```json
"features": {
  "ghcr.io/devcontainers/features/common-utils:2": {
    "installZsh": false,
    "upgradePackages": true
  },
  "ghcr.io/devcontainers/features/github-cli:1": {},
  "ghcr.io/devcontainers/features/python:1": {
    "version": "3.12",
    "installTools": true
  },
  "ghcr.io/devcontainers/features/node:1": {
    "version": "lts"
  }
}
```

Browse all available features at [containers.dev/features](https://containers.dev/features).

### Adding Python packages — permanent (survives rebuilds)

1. Open `.devcontainer/setup.sh`
2. Add a new line with `python -m pip install <package-name>`
3. Save the file
4. Press `Ctrl+Shift+P` → **Rebuild Container**

Example — adding `requests` and `flask`:

```bash
python -m pip install requests flask
```

### Adding Python packages — quick install (current session only)

Run this in the container terminal:

```bash
pip install <package-name>
```

This lasts until the container is rebuilt. If you want the package to survive rebuilds, add it to `setup.sh` instead.

### Adding system tools — permanent (via features)

The recommended way to add system-level tools permanently is to use a dev container feature (see "Adding dev container features" above). Most common tools have a feature available.

### Adding system tools — quick install (current session only)

Run this in the container terminal:

```bash
sudo apt-get update && sudo apt-get install -y <tool-name>
```

This lasts until the container is rebuilt.

---

## Changing the repos folder after setup

To point the container to a different repos folder on Windows:

1. Open `.devcontainer/devcontainer.json`
2. Find the `mounts` section and update the `source=` value to the new Windows path. Update `target=` to match the new folder name.
   Example: `source=C:/Users/me/new-folder,target=/new-folder,type=bind`
3. Update `workspaceFolder` to match the new target: `"/new-folder"`
4. Update `terminal.integrated.cwd` in the settings section to match: `"/new-folder"`
5. Press `Ctrl+Shift+P` → **Rebuild Container**

All three values must use the same path. The rule is: take the last folder name from the Windows path and put `/` in front of it.

- `C:\Users\me\repos` → `/repos`
- `C:\Users\me\projects` → `/projects`
- `D:\client-work\team-a` → `/team-a`

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| "Reopen in Container" does not appear | Install the Dev Containers extension in VS Code: `ms-vscode-remote.remote-containers` |
| Container build fails | Check your internet connection. Try **Rebuild Container**, then **Rebuild Without Cache** if the problem persists. |
| Git asks for a username or password | Run `gh auth login` in the container terminal |
| Mounted repos path is empty or missing | Make sure Docker Desktop is running and that your repos folder still exists at the Windows path set during project setup |
| Container is slow | Docker Desktop → Settings → Resources → increase CPU and memory |
# Dev Container Setup

`devcontainer.ps1` is a one-time setup script. Run it once and it creates a fully configured development environment on your Windows machine — everything needed to write and run code inside a Docker container through VS Code, with no manual configuration required.

---

## What you need before running the script

Install the following before running the script for the first time:

| Requirement | What it does | Where to get it |
|-------------|--------------|-----------------|
| **Docker Desktop** | Runs the Linux container on your Windows machine | [docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop/) |
| **VS Code** | The code editor | [code.visualstudio.com](https://code.visualstudio.com/) |
| **Dev Containers extension** | Lets VS Code open a project inside a container | VS Code Extensions panel — search `ms-vscode-remote.remote-containers` |

> **Before running:** Docker Desktop must be open and show a green icon in the system tray.

---

## Two folders you need to decide on before running

The script asks for two folder paths. Know these before you open the popup:

| Folder | What it is | Example |
|--------|------------|---------|
| **Project folder** | Where the container configuration files are created. You open this folder in VS Code. | `C:\Projects\my-project` |
| **Repos folder** | Where all your Git repositories live on Windows. Inside the container, it is mounted as `/<repos-folder-name>/` (for example, `/repos/` or `/projects/`). | `C:\Users\me\repos` |

> The repos folder should already exist on your machine. The project folder will be created by the script if it does not exist.

---

## How to run the script

Open PowerShell in the `devcontainer-setup` folder and run:

```powershell
.\devcontainer.ps1
```

A popup form opens. Fill in all five fields and click **OK**.

| Field | What to enter |
|-------|---------------|
| **ProjectPath** | Full path to the project folder. Use the **Browse** button to pick or create one. |
| **ReposPath** | Full path to your repos folder. Use the **Browse** button to select it. |
| **GitName** | Your name as it will appear on Git commits — for example, `Jane Doe`. |
| **GitEmail** | Your email address for Git commits — for example, `jane@example.com`. |
| **Variant** | The type of environment to set up. Choose from the dropdown. See [Variants](#variants) below. |

---

## Variants

Variants let you choose the type of development environment. All variants include Python 3.12, GitHub Copilot, GitLens, and the Black formatter.

| Variant | What it adds |
|---------|--------------|
| **default** | Nothing extra. Good for general Python work. |
| **python-only** | Adds the Jupyter Notebook extension. |
| **data-science** | Adds the Jupyter Notebook and Data Wrangler extensions, plus pre-installed packages: `numpy`, `pandas`, `matplotlib`, and `jupyterlab`. |

If you are unsure, choose **default**. You can always add extensions and packages later.

---

## Saving defaults in a config file

After the script runs, it writes a `setup.config.json` file into your project folder containing the values you used. On any future re-run, pass `-ProjectPath` and the script reads those defaults automatically — pre-populating the dialog or skipping it entirely if all values are provided on the command line.

```powershell
# Re-run against an existing project — dialog opens pre-filled from setup.config.json
.\devcontainer.ps1 -ProjectPath "C:\Projects\my-project"
```

The file looks like this:

```json
{
  "ProjectPath": "C:\\Projects\\my-project",
  "GitName": "Jane Doe",
  "GitEmail": "jane@example.com",
  "ReposPath": "C:\\Users\\me\\repos",
  "Variant": "default"
}
```

You can edit it by hand. Command-line arguments always override values in the file.

> **Note:** `setup.config.json` contains personal details (name, email, paths). Add it to `.gitignore` if you push the project folder to a repository.

---

## Running without the popup (scripted use)

Pass all values directly as parameters to skip the popup. Useful for automation or repeatable setups:

```powershell
# Standard setup
.\devcontainer.ps1 -ProjectPath "C:\Projects\my-project" -GitName "Jane Doe" -GitEmail "jane@example.com" -ReposPath "C:\Users\me\repos"

# With a specific variant
.\devcontainer.ps1 -ProjectPath "C:\Projects\my-project" -GitName "Jane Doe" -GitEmail "jane@example.com" -ReposPath "C:\Users\me\repos" -Variant "data-science"

# Preview what devcontainer.json would look like without writing any files
.\devcontainer.ps1 -ProjectPath "C:\Projects\my-project" -GitName "Jane Doe" -GitEmail "jane@example.com" -ReposPath "C:\Users\me\repos" -PreviewDevcontainerJson
```

### All parameters

| Parameter | Required | Description |
|-----------|----------|-------------|
| **ProjectPath** | Yes | Full Windows path to the project folder. Created if it does not exist. |
| **ReposPath** | Yes | Full Windows path to your repos folder. Mounted inside the container as `/<repos-folder-name>/` using the Windows folder name. |
| **GitName** | Yes | Your name for Git commits. |
| **GitEmail** | Yes | Your email for Git commits. |
| **Variant** | No | Environment profile. Defaults to `default` if not provided. |
| **PreviewDevcontainerJson** | No | Prints the resulting `devcontainer.json` to the console and exits without creating any files. Useful for checking what a variant includes before creating a project. |

---

## What the script creates

After the script finishes, your project folder contains these files:

```
my-project/
├── .devcontainer/
│   ├── devcontainer.json   ← tells VS Code how to build and run the container
│   └── setup.sh            ← runs automatically the first time the container starts
├── .vscode/
│   └── settings.json       ← editor settings applied inside the container
├── .gitattributes           ← ensures consistent line endings across Windows and Linux
├── setup.config.json        ← saved setup values; pass -ProjectPath on re-runs to restore defaults
└── README.md               ← day-to-day reference guide for using the container
```

Your Git repositories live **separately** in the repos folder you provided (for example, `C:\Users\me\repos`).
Inside the container, that folder is available as `/<repos-folder-name>/` based on the folder name.

### What each file does

**`.devcontainer/devcontainer.json`**
The main container configuration. It specifies the base Linux image, the tools to install (Python 3.12, GitHub CLI, common utilities), which VS Code extensions to load, and how to mount your repos folder into the container.

**`.devcontainer/setup.sh`**
A startup script that runs automatically the first time the container is created. It sets your Git name and email, installs Python tools (`black`, `pylint`, `pytest`), and configures the GitHub CLI as the Git credential helper. The data-science variant also installs `numpy`, `pandas`, `matplotlib`, and `jupyterlab` here.

**`.gitattributes`**
Enforces Linux-style line endings (LF) for all text files so there are no conflicts between Windows and the container. Windows batch files (`.bat`, `.cmd`) are excluded and keep their Windows-style endings.

**`.vscode/settings.json`**
Project-level editor settings: auto-format on save using Black, LF line endings, and Black as the Python formatter.

**`README.md`**
A day-to-day reference guide copied into the project. It covers how to start and stop the container, work with repos, add packages, and troubleshoot common issues.

---

## Opening the project after setup

1. Open **Docker Desktop** and wait for the green icon in the system tray
2. Open VS Code — go to **File > Open Folder** and select your project folder (for example, `C:\Projects\my-project`)
3. VS Code will show a prompt in the bottom-right corner: **"Reopen folder to develop in a container"** — click **Reopen in Container**
4. Wait for the container to build. This takes a few minutes the first time and is much faster on subsequent opens.
5. Once the container is running, open the terminal inside VS Code and run:

```bash
gh auth login
```

Select **GitHub.com → HTTPS → Login with a web browser**, then copy and paste the one-time code when prompted. Your login is saved in a Docker volume and persists across container rebuilds — you only need to do this once.

---

## How files are shared between Windows and the container

Two folders on your Windows machine are mapped into the container:

| Windows folder | Inside the container | Purpose |
|----------------|----------------------|---------|
| Project folder (e.g. `C:\Projects\my-project`) | `/workspaces/my-project/` | Configuration files only — do not store code here |
| Repos folder (e.g. `C:\Users\me\repos`) | `/<repos-folder-name>/` (e.g. `/repos/` or `/projects/`) | Where all code lives — clone and work with repos here |

> **Important:** All code and Git repositories must go in the mounted repos path (`/<repos-folder-name>/`), not in the project folder. The terminal and workspace both open there by default.

To clone a repository inside the container:

```bash
git clone https://github.com/your-org/your-repo.git
cd your-repo
```

The cloned folder appears in your repos folder on Windows straight away.

### How to make a cloned repo appear in Explorer and Source Control

After cloning, open the repo folder in VS Code so it shows up in Explorer and Source Control:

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

### Starting the container

1. Open Docker Desktop and wait for the green icon in the system tray
2. Open the project folder in VS Code
3. Click **Reopen in Container** when prompted, or press `Ctrl+Shift+P` and type `Reopen in Container`

### Stopping the container

Close the VS Code window. The container stops automatically. Alternatively, press `Ctrl+Shift+P` and select **Close Remote Connection**.

### Rebuilding the container

Use this after you change `.devcontainer/devcontainer.json` or `.devcontainer/setup.sh` — for example, after adding an extension, a feature, or a Python package to `setup.sh`.

1. Press `Ctrl+Shift+P`
2. Select **Rebuild Container**

### Clean rebuild

If a normal rebuild does not fix the problem:

1. Press `Ctrl+Shift+P`
2. Select **Rebuild Without Cache and Reopen in Container**

This re-downloads everything from scratch and guarantees a clean state. It takes longer than a normal rebuild.

---

## Customizing a project after it has been created

The files created by the script are yours to edit. You do not need to re-run the script to make changes — just edit the files in the project folder and rebuild the container.

### Adding VS Code extensions

1. Open `.devcontainer/devcontainer.json`
2. Find the `"extensions"` list inside `"customizations" > "vscode"`
3. Add the extension ID on a new line. You can find the extension ID on the VS Code Marketplace page or by right-clicking an extension in VS Code and choosing **Copy Extension ID**.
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

1. Open `.devcontainer/devcontainer.json` in the project folder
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
| "Cannot connect to Docker daemon" | Open Docker Desktop from the Start menu and wait for the green system tray icon. If it is already open, wait 30–60 seconds and try again. |
| "Reopen in Container" does not appear | Install the Dev Containers extension in VS Code: `ms-vscode-remote.remote-containers` |
| Container build fails | Check your internet connection and try **Rebuild Container**. If that does not work, try **Rebuild Without Cache and Reopen in Container**. |
| Git asks for a username or password | Run `gh auth login` in the container terminal |
| `gh auth login` does not work | Make sure you are in the container terminal — the bottom-left corner of VS Code should show "Dev Container". If your browser does not open, copy the URL from the terminal and paste it in manually. |
| `postCreateCommand` fails at startup | Open the terminal output and look for which line in `setup.sh` failed. A common cause is Windows line endings in the file — check that `.gitattributes` is present in the project folder. |
| Mounted repos path is empty inside the container | Make sure Docker Desktop is running and that the repos folder still exists at the Windows path that was set during project setup. |
| Container is slow or unresponsive | Open Docker Desktop → Settings → Resources and increase the CPU and memory limits. |

---

## VS Code shortcuts reference

| Shortcut | What it does |
|----------|--------------|
| `Ctrl+Shift+P` | Opens the Command Palette |
| `Ctrl+Shift+P` → `Reopen in Container` | Opens the project inside the container |
| `Ctrl+Shift+P` → `Rebuild Container` | Rebuilds the container after configuration changes |
| `Ctrl+Shift+P` → `Rebuild Without Cache` | Full clean rebuild — re-downloads everything |
| `Ctrl+Shift+P` → `Close Remote Connection` | Exits the container and returns to local mode |
| `Ctrl+backtick` | Opens or closes the integrated terminal |
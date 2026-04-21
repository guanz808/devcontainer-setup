# Variants

A variant is a preset you choose when running the setup script. It decides which extra VS Code extensions and Python packages are included in the container.

All variants share the same base setup — Python 3.12, GitHub Copilot, GitLens, the Black formatter, and GitHub CLI are always included. A variant only adds to that base. It cannot remove anything from it.

---

## Built-in variants

| Variant | What it adds |
|---------|--------------|
| **default** | Nothing extra. Good for general Python work. |
| **python-only** | Jupyter Notebook extension. |
| **data-science** | Jupyter Notebook and Data Wrangler extensions, plus pre-installed packages: `numpy`, `pandas`, `matplotlib`, and `jupyterlab`. |

If you are unsure, choose **default**. You can always add extensions and packages later by editing the project files directly (see the project README for how).

The diagram below shows what each variant includes:

```mermaid
flowchart TB
    subgraph base["Base — included in every variant"]
        direction LR
        B1["Python 3.12"]
        B2["GitHub CLI"]
        B3["GitHub Copilot"]
        B4["GitLens"]
        B5["Black formatter"]
    end

    subgraph default["default"]
        D1["No extras"]
    end

    subgraph pythononly["python-only"]
        P1["+  Jupyter Notebook"]
    end

    subgraph datascience["data-science"]
        DS1["+  Jupyter Notebook"]
        DS2["+  Data Wrangler"]
        DS3["+  numpy, pandas,\nmatplotlib, jupyterlab"]
    end

    base --> default
    base --> pythononly
    base --> datascience
```

---

## How variants work behind the scenes

You do not need to understand this section to use variants. It is here for anyone who wants to modify or create new ones.

A variant is made up of two parts: a JSON file and a section in the script.

### Part 1 — The JSON file

Each variant has a file at `templates/variants/<variant-name>.json`. This file lists anything the variant adds beyond the base — extra VS Code extensions, tools, or settings.

If a variant adds nothing (like `default`), its file is just `{}` (empty curly braces).

When the script runs, it reads the base configuration and then merges the variant file on top of it. Extensions in the variant are added to the base list — they do not replace it.

```mermaid
flowchart LR
    A["Base config\ntemplates/devcontainer.base.json"]
    B["Variant additions\ntemplates/variants/\nyour-variant.json"]
    C(["Merge"])
    D["Final config\n.devcontainer/devcontainer.json\nwritten to your project"]

    A --> C
    B --> C
    C --> D
```

### Part 2 — Python packages

Python packages that get pre-installed via `pip` are defined inside the script (`devcontainer.ps1`), not in the JSON file. There is a section in the script that maps each variant name to a list of packages:

| Variant | Packages installed |
|---------|-------------------|
| **data-science** | `numpy`, `pandas`, `matplotlib`, `jupyterlab` |
| **everything else** | No extra packages |

If your custom variant needs Python packages pre-installed, you add an entry in the script (explained below).

### Summary — what goes where

```mermaid
flowchart LR
    subgraph jsonfile["Variant JSON file\ntemplates/variants/name.json"]
        J1["VS Code extensions"]
        J2["VS Code settings"]
        J3["Dev container features\n(Node.js, Azure CLI, etc.)"]
    end

    subgraph script["devcontainer.ps1"]
        S1["Variant name registration\n(makes it appear in the popup)"]
        S2["Python packages\n(pre-installed via pip)"]
    end

    jsonfile --> output["Your project's\ndevcontainer.json"]
    script --> output
```

| What you want to add | Where it goes |
|----------------------|---------------|
| VS Code extensions | Variant JSON file — `customizations.vscode.extensions` |
| VS Code editor settings | Variant JSON file — `customizations.vscode.settings` |
| Dev container features (tools like Node.js, Docker, etc.) | Variant JSON file — `features` |
| Python packages pre-installed via pip | `devcontainer.ps1` — the `Get-VariantPythonPackages` function |
| Variant name in the popup dropdown | `devcontainer.ps1` — the `$KnownVariants` list |

---

## Modifying an existing variant

### Adding a VS Code extension to a variant

1. Find the extension ID — open the Extensions panel in VS Code (`Ctrl+Shift+X`), click the extension, and look for the ID below the name (for example, `ms-toolsai.jupyter`)
2. Open `templates/variants/<variant-name>.json`
3. Add the extension ID to the `extensions` list

**Example — adding Rainbow CSV to the `python-only` variant:**

Before:

```json
{
  "customizations": {
    "vscode": {
      "extensions": [
        "ms-toolsai.jupyter"
      ]
    }
  }
}
```

After:

```json
{
  "customizations": {
    "vscode": {
      "extensions": [
        "ms-toolsai.jupyter",
        "mechatroner.rainbow-csv"
      ]
    }
  }
}
```

### Adding Python packages to a variant

1. Open `devcontainer.ps1`
2. Find the section that looks like this (search for `Get-VariantPythonPackages`):

```powershell
function Get-VariantPythonPackages {
  ...
  switch ($VariantName) {
    "data-science" {
      return @("numpy", "pandas", "matplotlib", "jupyterlab")
    }
    default {
      return @()
    }
  }
}
```

3. Add a new entry for your variant above the `default` line:

```powershell
"python-only" {
  return @("requests", "beautifulsoup4")
}
```

---

## Creating a new variant

Creating a new variant has two required steps and one optional step:

```mermaid
flowchart TD
    A(["Start"])
    B["Step 1\nCreate a JSON file\ntemplates/variants/your-name.json"]
    C["Step 2\nRegister the name\nin devcontainer.ps1"]
    D{"Does it need\npre-installed\nPython packages?"}
    E["Step 3\nAdd packages\nin devcontainer.ps1"]
    F["Test it\nRun with -PreviewDevcontainerJson"]
    G(["Done — your variant\nappears in the popup"])

    A --> B --> C --> D
    D -- Yes --> E --> F
    D -- No --> F
    F --> G
```

### Step 1 — Create the JSON file

Create a new file at `templates/variants/<your-variant-name>.json`.

The name should use only lowercase letters, numbers, and hyphens — for example, `web-scraping` or `ml-training`.

Use this as a starting point and add whatever the variant needs:

```json
{
  "customizations": {
    "vscode": {
      "extensions": [
        "extension-publisher.extension-name"
      ]
    }
  }
}
```

If you only want Python packages and no extra extensions, use an empty file:

```json
{}
```

### Step 2 — Register the variant name

1. Open `devcontainer.ps1`
2. Find this line near the top:

```powershell
$KnownVariants = @("default", "python-only", "data-science")
```

3. Add your new variant name to the list:

```powershell
$KnownVariants = @("default", "python-only", "data-science", "web-scraping")
```

The name must match the JSON file name exactly (without `.json`).

### Step 3 — Add Python packages (optional)

If your variant needs Python packages pre-installed, follow the [Adding Python packages to a variant](#adding-python-packages-to-a-variant) steps above.

### Step 4 — Test it

Run a preview to confirm the variant produces the right output, without creating any files:

```powershell
.\devcontainer.ps1 -ProjectPath "C:\Projects\test" -GitName "Jane Doe" -GitEmail "jane@example.com" -ReposPath "C:\Users\me\repos" -Variant "web-scraping" -PreviewDevcontainerJson
```

Check the output — your new extensions should appear in the `extensions` list.

---

## How to find extension IDs

1. Open VS Code
2. Go to the **Extensions** panel (`Ctrl+Shift+X`)
3. Search for the extension and click on it
4. The ID appears below the extension name — for example, `ms-python.python`

You can also find it on the [VS Code Marketplace](https://marketplace.visualstudio.com/vscode) — the ID is shown on the extension page under "More Info".

---

## How to find dev container feature names

Dev container features are pre-built tool installers (for example, Node.js, Azure CLI, Docker-in-Docker).

Browse all available features at [containers.dev/features](https://containers.dev/features).

Each feature has a name you use as a key in the `features` section. For example, adding Node.js:

```json
{
  "features": {
    "ghcr.io/devcontainers/features/node:1": {
      "version": "lts"
    }
  }
}
```

---

## Full example: Creating a web-scraping variant

This example creates a variant called `web-scraping` that includes Jupyter, pre-installs `requests` and `beautifulsoup4`, and adds the Rainbow CSV extension.

**Step 1 — Create `templates/variants/web-scraping.json`:**

```json
{
  "customizations": {
    "vscode": {
      "extensions": [
        "ms-toolsai.jupyter",
        "mechatroner.rainbow-csv"
      ]
    }
  }
}
```

**Step 2 — Add to `$KnownVariants` in `devcontainer.ps1`:**

```powershell
$KnownVariants = @("default", "python-only", "data-science", "web-scraping")
```

**Step 3 — Add to `Get-VariantPythonPackages` in `devcontainer.ps1`:**

```powershell
"web-scraping" {
  return @("requests", "beautifulsoup4")
}
```

**Step 4 — Test it:**

```powershell
.\devcontainer.ps1 -ProjectPath "C:\Projects\test" -GitName "Jane Doe" -GitEmail "jane@example.com" -ReposPath "C:\Users\me\repos" -Variant "web-scraping" -PreviewDevcontainerJson
```
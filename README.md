# 📁 FileSorter

A minimalist, zero-configuration file organization tool for Windows.

Stop dragging files around manually. Just write down your rules in plain text, open your terminal, and let FileSorter put everything in the right place.

## ✨ Features

- **Zero Configuration:** No complex setups. Just drop files in a folder and run one command.
- **Alias Normalization:** Not sure if a file is named "Source Code" or "Src"? Map multiple aliases to a single folder.
- **Conflict Detection:** If two rules overlap (e.g., both matching "apple"), FileSorter will intercept and warn you to prevent random misplacements.
- **One-Click Undo:** Made a mistake? Run `fs-undo` to instantly revert the exact files to their original locations.
- **Safe by Default:** Never overwrites existing files, and refuses to run in dangerous directories (like `C:\Windows` or `C:\Users`).

## 🚀 Quick Start

### 1. Install

1. Download or clone this repository to a permanent location (e.g., `C:\Tools\FileSorter`).
2. Right-click `install.ps1` and select **"Run with PowerShell"** (or run `.\install.ps1` in a terminal).
3. **Restart your terminal** for the environment variables to take effect.

### 2. Define Your Rules

Open the `list/` directory. Create or edit a `.yaml` file (e.g., `my-rules.yaml`).
The syntax is simple: `FolderName: alias1, alias2, alias3`. If no aliases are needed, just leave the right side empty.

```yaml
# Example: list/fruits.yaml
葡萄: 提子
橙子: 橙, 甜橙
西瓜:
柚子:
桃子: 桃, 水蜜桃
```

### 3. Organize

Open any messy folder (e.g., your Downloads folder) in a terminal and simply type:

```cmd
fs
```

_(Follow the interactive menu to select your rule file. The script will categorize files into the current directory.)_

### 4. Undo (If Needed)

If you aren't happy with the result, run:

```cmd
fs-undo
```

All files will be pulled out of the categorized folders and restored to their exact original paths. Empty created folders will be automatically cleaned up.

## 🛡️ How Conflict Detection Works

FileSorter uses strict pattern matching. If a keyword or alias is shared across different folders, the script will reject the configuration.

**❌ Invalid (Ambiguous):**

```yaml
香瓜: 瓜
哈密瓜: 瓜
```

_If a file is named "瓜果.txt", the script wouldn't know which folder it belongs to._

**✅ Valid:**

```yaml
香瓜: 香瓜, 甜瓜
哈密瓜: 哈密瓜, 网纹瓜
```

_(Note: Subsets are also detected. For example, `桃子: 桃, 水蜜桃` and `樱桃: 车厘子` will conflict because "桃" is a subset of "樱桃".)_

## ⚙️ Requirements

- Windows 10/11
- Windows PowerShell 5.1 or PowerShell 7+

## 🗑️ Uninstall

To completely remove the tool and its environment variables:

1. Right-click `uninstall.ps1` and select **"Run with PowerShell"**.
2. Delete the folder.

## 📄 License

[MIT](LICENSE)

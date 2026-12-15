# SCrawler Tools Update Script

A single PowerShell script that updates the two downloaders SCrawler relies on, **yt-dlp** and **gallery-dl**. It compares your installed versions with the latest official releases, asks before updating, and backs up the old version first.

## Requirements

- Windows PowerShell 5.1 or later (included with Windows 10 and 11)
- An internet connection
- Permission to write to SCrawler's `Environment` folder
- `yt-dlp.exe` and/or `gallery-dl.exe` already in that folder; the script updates existing tools and does not install missing ones

## Quick start

1. Download [Update-SCrawler-Tools.ps1](https://github.com/cjb900/Update-SCrawler-Tools/releases/latest/download/Update-SCrawler-Tools.ps1) from the [latest release](https://github.com/cjb900/Update-SCrawler-Tools/releases/latest).
2. Put it in your SCrawler folder, next to `SCrawler.exe`. The folder can have any name.

   ```
   YourSCrawlerFolder/
   ├── SCrawler.exe
   ├── Update-SCrawler-Tools.ps1
   └── Environment/
       ├── yt-dlp.exe
       └── gallery-dl.exe
   ```

3. Close SCrawler and any running downloads.
4. Open PowerShell or Command Prompt in that folder and run:

   ```
   powershell -ExecutionPolicy Bypass -File .\Update-SCrawler-Tools.ps1
   ```

5. Choose yt-dlp, gallery-dl or both from the menu, then answer `Y` to install an update.

`-ExecutionPolicy Bypass` applies only to that one run. If your system already allows local scripts, you can run `.\Update-SCrawler-Tools.ps1` directly in PowerShell.

You can also right-click the script and choose **Run with PowerShell**. The window stays open at the end so you can read the result.

## Options

| Option | What it does |
|--------|--------------|
| `-Tool <name>` | Skips the menu. Use `yt-dlp`, `gallery-dl` or `both`. |
| `-Force` | Installs available updates without asking. |
| `-Quiet` | Hides normal output. Use it with `-Force`, otherwise the script can wait for an answer to a question you can't see. Without `-Tool`, it only updates yt-dlp. |
| `-EnvironmentPath <path>` | Uses a specific `Environment` folder. |

Without `-EnvironmentPath`, the script uses the `Environment` folder next to it. If there isn't one, it searches your user folders, Program Files and drives C: to F: for a SCrawler installation.

```powershell
# Update only gallery-dl
.\Update-SCrawler-Tools.ps1 -Tool gallery-dl

# Update both without being asked
.\Update-SCrawler-Tools.ps1 -Tool both -Force

# Use a SCrawler installation somewhere else
.\Update-SCrawler-Tools.ps1 -EnvironmentPath "D:\SCrawler\Environment"
```

## Automation

For a scheduled task or batch file, use the full path to the script:

```
powershell -ExecutionPolicy Bypass -File "C:\Path\To\SCrawler\Update-SCrawler-Tools.ps1" -Tool both -Force -Quiet
```

| Exit code | Meaning |
|-----------|---------|
| `0` | Everything selected is up to date or was updated. |
| `1` | Something failed, a tool was not found, or an update was declined. |

## Updates and backups

For each tool, the script:

1. Compares the installed version with the latest release.
2. Downloads the new version to a temporary folder, checks it against the SHA-256 checksum published with the release, and then checks that it runs.
3. Backs up the current version in the `Environment` folder.
4. Installs the new version, retrying if a file is temporarily locked. If that fails, it keeps the old version and reports the error.

Backups include the version number, for example `yt-dlp_backup.2025_09_26.exe` or `gallery-dl_backup.1_30_9.exe`. They are never removed automatically, so delete old ones when you no longer need them.

To go back to an older version, close SCrawler, delete the current `yt-dlp.exe` or `gallery-dl.exe`, and rename the backup to that name.

## Troubleshooting

**"Running scripts is disabled on this system"**
Use the command in [Quick start](#quick-start), which includes `-ExecutionPolicy Bypass`.

**"SCrawler installation not found"**
Put the script next to `SCrawler.exe`, or use `-EnvironmentPath`.

**"The process cannot access the file because it is being used by another process"**
Close SCrawler and any running downloads, then run the script again.

**gallery-dl fails to download**
Make sure you have the current version of this script. gallery-dl moved from GitHub to Codeberg, so copies from before December 2026 can no longer download it.

**"Does not match the official checksum", or a checksum error**
Nothing was installed and your existing version is unchanged. Run the script again. If it keeps happening, don't install that file by hand; check the project's release page for news.

**Other download errors, or "not a valid executable"**
Check your connection and try again later. GitHub or Codeberg may be temporarily unavailable, or the download may have been incomplete.

## Download sources

| Tool | Project | Releases |
|------|---------|----------|
| yt-dlp | [GitHub](https://github.com/yt-dlp/yt-dlp) | [Latest release](https://github.com/yt-dlp/yt-dlp/releases/latest) |
| gallery-dl | [Codeberg](https://codeberg.org/mikf/gallery-dl) | [Latest release](https://codeberg.org/mikf/gallery-dl/releases/latest) |

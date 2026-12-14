# PersonalWorkspace — Premium Rainmeter Productivity Workspace

A minimalist, dark glassmorphism personal productivity and developer desktop workspace built natively for **Rainmeter 4.5+** on **Windows 11**.

---

## Project Structure

```text
C:\Users\dzikri\Rainmeter\Skins\PersonalWorkspace\
├── Main.ini                      # Top Header, Greeting, Daily Progress & Command Bar
├── @Resources\
│   └── Fonts\                    # Auto-loaded Inter variable font + SIL OFL license
├── Core\
│   ├── Settings.inc              # User configuration (paths, weather, Pomodoro, theme)
│   ├── Variables.inc             # Shared design tokens, layout grid, data file paths
│   ├── Styles.inc                # Reusable meter styles
│   ├── ThemeDark.inc             # Dark Glassmorphism palette (default)
│   └── ThemeLight.inc            # Light Glassmorphism palette (toggleable)
├── Widgets\
│   ├── Clock\Clock.ini              # Analog + digital clock (12H/24H, seconds, date)
│   ├── Weather\Weather.ini          # Auto-location / Bandung weather & 3-day forecast
│   ├── SystemMonitor\SystemMonitor.ini  # CPU, RAM, Disk, Network, Battery/AC, Uptime
│   ├── Activity\Activity.ini        # Uptime, Last Restart/Shutdown & Top 5 Apps Today
│   ├── Pomodoro\Pomodoro.ini        # Focus / Short / Long break timer + session counter
│   ├── Tasks\Tasks.ini              # Persistent To-Do manager (Today / Upcoming / Done)
│   ├── Developer\Developer.ini      # Quick app launch, projects, terminal & live Git branch
│   ├── Calendar\Calendar.ini        # Monthly calendar with navigation & local events
│   ├── Notes\Notes.ini              # Persistent quick notes with inline edit & pinning
│   └── GlassStudio\GlassStudio.ini  # Live css.glass Transparency, Outline, Sheen & Size studio
├── Scripts\                      # Pure Lua widget controllers + on-demand Win+V helper
├── Data\                         # Persistent local data (tasks, notes, events, sessions)
├── Assets\                       # Bundled font copies, icons, backgrounds
└── README.md
```

---

## Installation & Quick Start

1. **Rainmeter SkinPath** is already configured to:
   `C:\Users\dzikri\Rainmeter\Skins\`
   (Original `illustro` and `@Vault` skins were preserved and copied over; your original OneDrive folder was left untouched as a backup.)
2. Open **Rainmeter Manage** → expand `PersonalWorkspace` → load **`Main.ini`**.
3. Click **`Grid`** in the top-right header bar to activate all 8 independent widgets and snap them to the balanced desktop layout (optimized for `1536×960` with generous central breathing space).
4. Drag any widget anywhere on your desktop, or toggle individual widgets on/off anytime using the `CLK`, `WTH`, `SYS`, `POM`, `TSK`, `DEV`, `CAL`, `NOT` pills in the header bar or via Rainmeter Manage.

---

## Configuration Guide (`Core\Settings.inc`)

Click the **Settings gear icon** (`⚙`) on the right side of the top header bar (or click **Paths** on the Developer widget) to open `Core\Settings.inc`. Save the file and right-click any widget → **Refresh all** to apply changes.

### 1. Profile, Theme & Clock
```ini
UserName=Dzikri
Theme=Dark            ; Dark or Light (or click the Dark/Light pill in the header)
Clock24Hour=1         ; 1 = 24-hour, 0 = 12-hour (also toggleable directly on Clock)
ClockShowSeconds=0    ; 1 = show seconds, 0 = hide seconds
```

### 2. Weather Location & Optional API Key
By default, the Weather widget uses **Open-Meteo** — a free, legitimate public weather API that requires **no API key**:
```ini
WeatherProvider=OpenMeteo
WeatherAutoLocation=1 ; 1 = auto-detect current city via IP, 0 = lock to WeatherCity
WeatherCity=Bandung
WeatherLat=-6.9175
WeatherLon=107.6191
WeatherUnits=metric   ; metric (°C, km/h) or imperial (°F, mph)
```
To switch to **OpenWeatherMap**, set your own key (never commit credentials publicly):
```ini
WeatherProvider=OpenWeather
WeatherCity=Jakarta
OpenWeatherApiKey=YOUR_API_KEY_HERE
```

### 3. Developer Quick Launch & Project Directories
Customize the 6 quick-launch tiles and up to 5 static project folders in `Core\Settings.inc`:
```ini
DevApp1Name=Editor
DevApp1Path=C:\Users\dzikri\AppData\Local\Programs\cursor\resources\app\codeBin\code.cmd
DevApp2Name=Terminal
DevApp2Path=C:\Users\dzikri\AppData\Local\Microsoft\WindowsApps\wt.exe
DevApp3Name=Browser
DevApp3Path=C:\Program Files\Google\Chrome\Application\chrome.exe
DevApp4Name=Explorer
DevApp4Path=explorer.exe
DevApp5Name=GitHub
DevApp5Path=https://github.com
DevApp6Name=Localhost
DevApp6Path=http://localhost:3000

Project1Name=Rainmeter Workspace
Project1Path=C:\Users\dzikri\Rainmeter\Skins\PersonalWorkspace
```
You can also add projects directly from the widget by clicking **`+ Add`** (`Name | C:\Path\To\Project`). Recently opened projects automatically bubble to the top (`Data\recent_projects.tsv`), and Git repositories automatically display their live active branch by reading `.git\HEAD` directly in Lua with zero process overhead.

### 4. Pomodoro Durations
```ini
PomodoroFocusMin=25
PomodoroShortBreakMin=5
PomodoroLongBreakMin=15
PomodoroNotify=1      ; 1 = play native Windows notification chime on completion
```

---

## Implemented Features & Interactions

| Widget | Key Features & Click Interactions |
| --- | --- |
| **Header (`Main.ini`)** | Dynamic time-of-day greeting, live daily task progress badge, **Quick Search** (`query`, `gh repo`, `yt video`, URL, or local path), **Clipboard History** (`Win+V`), **Focus Mode** toggle, individual widget toggles (`CLK` `WTH` `SYS` `ACT` `POM` `TSK` `DEV` `CAL` `NOT`), **Grid** auto-arrange, **Glass** studio toggle (right-click cycles presets), **Dark/Light** theme switch, and quick Settings launcher. |
| **Clock** | Minimalist glassmorphism analog dial (12 ticks, smooth hour/minute/second hands) with digital readout & date below, 12H/24H and seconds toggles. Click to toggle Calendar. |
| **Weather** | Auto-Location via IP (`Auto`/`Pin` toggle, fallback to Bandung), real-time temperature, vector weather icon, condition, feels-like, humidity, wind speed, 3-day forecast, Sync button, graceful offline handling. |
| **System Monitor** | Native low-overhead CPU, RAM (GB + %), Disk C: (GB + %), Network Down/Up, Battery/AC status, and System Uptime with semantic progress bars. Click header/metrics for Task Manager; click Disk for This PC. |
| **System Activity** | Live Uptime, Last Restart & Last Shutdown from Windows Event Log (`Event ID 1074`/`6008`), and Top 5 Longest-Running Apps Today with persistent daily tracking. |
| **Glass & Size Studio** | Live `css.glass`-style configurator: `Clear / Frost / Smoke / Solid` presets, **Glass Opacity**, **Glass Outline**, **Glass Sheen**, **All Widgets Size** (`65%–125%`), and Dark/Light theme switcher. Every widget also supports right-click resizing (`60%–130%`). |
| **Pomodoro** | Customizable Focus / Short / Long modes, Start/Pause/Resume & Reset, progress bar, persistent daily session counter (`Data\pomodoro.dat`), native Windows chime notification. |
| **Tasks** | Add tasks inline (`+ Add`) with optional syntax (`!high`, `!med`, `!low`, `@tomorrow`, `@YYYY-MM-DD`), Today / Upcoming / Done tabs, click to complete, click priority dot to cycle priority, delete, daily progress sync with Header, persistent local storage (`Data\tasks.tsv`). |
| **Developer** | 6 customizable quick-launch tiles, project & Git repo list with automatic `.git\HEAD` branch detection, click row to open in Editor, `>_` to open Windows Terminal in that directory, `Dir` for File Explorer. |
| **Calendar** | Pure Lua monthly grid (Mon–Sun), highlights today & selected date, prev/next month navigation, click month header to jump to Today, add/delete persistent local events (`Data\events.tsv`) with visual date dots. |
| **Quick Notes** | Create (`Title | Note body` or plain text), click any note to edit inline with automatic persistence (`Data\notes.tsv`), pin/unpin notes to top, delete, pagination, or open raw file in Notepad. |

---

## Known Rainmeter Limitations & Lightweight Solutions

1. **Windows 11 True Acrylic/Mica Blur with Rounded Corners**: Rainmeter's legacy `Blur=1` only blurs sharp rectangles without rounded-corner clipping on Windows 11. Instead, this workspace uses layered native Direct2D `Meter=Shape` glassmorphism (translucent dark surface, soft elevation shadow, top specular sheen gradient, and subtle white hairline borders), delivering smooth `16px` rounded corners with zero external DLL dependencies.
2. **External Calendar Sync (Google/Outlook)**: Rainmeter cannot perform OAuth2 flows natively without running a heavy background sync daemon. The Calendar widget provides instant local persistent events (`Data\events.tsv`) with zero background overhead.
3. **Inline Text Input**: Rainmeter does not provide a multi-line WYSIWYG text editor meter natively. Tasks, Notes, Calendar Events, Projects, and Quick Search use Rainmeter's bundled `InputText.dll` plugin for fast inline creation/editing, plus a one-click `File` button on Quick Notes for longer multi-line editing in Notepad.
4. **Clipboard History (`Win+V`)**: Rainmeter has no built-in keystroke emitter, so clicking **Clip** invokes a lightweight one-shot script (`Scripts\open_clipboard.ps1`) purely on click (never polled in the background).
5. **WinINet HTTPS CRL Revocation**: If Windows WinINet reports a certificate revocation server error (`ErrorCode=12057`) for Open-Meteo's public endpoint, `weather.lua` automatically retries once over standard HTTP for Open-Meteo (which uses no credentials), while strictly enforcing HTTPS when an OpenWeatherMap API key is configured.

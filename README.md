# FFBot ACT

A damage meter overlay for streamers who run [FFBot](https://elbody.itch.io/ffbot), the free Final Fantasy idle game made by **Elbody** for Twitch, YouTube and Kick chat.

**FFBot exists thanks to Elbody. If your community enjoys it, support Elbody first: [Patreon](https://www.patreon.com/elbody)** · [Twitch](https://www.twitch.tv/elbody) · [FFBot Discord](https://discord.gg/8HsSpdeUY9)

![Three of the six themes](images/hero.webp)

- Live damage, healing and tanking for each viewer, then a summary at the end of the run, which stays on screen until the next one starts
- DPS or damage done: click on **DPS**, at the top right (in OBS: right-click on the source, **Interact**, then click)
- Every finished run is kept as a card: open `ffbot_act\runs.html` in your web browser
- Your own look: six themes, colors, font, bars, corners, one column, two columns, or compact with a legend that stays on screen
- It only reads the game: fights, saves and leaderboard are untouched, and nothing is sent online. It only asks GitHub whether a newer version exists
- One-click updates: the installer tells you when a new version is out, and replaces the meter only when you click **Update**. Your look is kept
- No OBS, or solo mode? The meter has its own window (see below)

## Install

1. Download [FFBot-ACT-Setup.exe](https://github.com/BakaBao/ffbot-act/raw/main/download/FFBot-ACT-Setup.exe) and open it.
2. Choose your FFBot folder, click **Install**, then close and reopen FFBot.
3. In OBS, add a **Browser** source, tick **Local file** and paste the path shown by the installer, with the width and height it gives.
4. Click **Look and colors** to make it yours.

![The Look and colors window](images/look-en.png)

Windows may show "Windows protected your PC" because the file has no paid signature: click **More info**, then **Run anyway**. You can compare the file with [SHA256.txt](download/SHA256.txt), or build it yourself (below).

If your antivirus blocks the file, leave it on and use the [manual version](https://github.com/BakaBao/ffbot-act/raw/main/download/FFBot-ACT-1.6-manual.zip), which has no .exe: unzip it next to `FFBot.exe`, then open `ffbot_act\guide.html` for the next steps.

## Solo mode, or without OBS

In solo mode, the meter **opens by itself in its own window at the first hit of the first fight**. Nothing shows before that: it is normal.

- **F9** hides it or brings it back. It also opens it outside solo mode
- **Right-click** on it to choose: always in front of everything, or only in front of the game
- Drag a corner to make it bigger. It remembers its place and size

If you prefer your web browser, open `ffbot_act\ffbot-act.html` with FFBot running, and keep the tab open.

The full guide, in English and French, opens from the installer. Tested with FFBot 9.36 on Windows. Not tested on Linux yet.

## En français

Un compteur de dégâts pour les streamers qui lancent [FFBot](https://elbody.itch.io/ffbot), le jeu gratuit d'**Elbody**. **S'il te plaît, soutiens d'abord Elbody sur [Patreon](https://www.patreon.com/elbody).**

Télécharge [FFBot-ACT-Setup.exe](https://github.com/BakaBao/ffbot-act/raw/main/download/FFBot-ACT-Setup.exe), choisis ton dossier FFBot, clique sur **Installer**, puis ferme et rouvre FFBot. Dans OBS, ajoute une source **Navigateur** avec le chemin et la taille donnés par l'outil. **Style et couleurs** te laisse choisir un thème, les couleurs, la police et la forme. L'outil est en français si ton Windows l'est, et le tuto complet s'ouvre depuis ses boutons. Quand une nouvelle version sort, l'outil te le dit : clique sur **Mettre à jour**, ton style est gardé. En mode solo, le compteur s'ouvre tout seul dans sa propre fenêtre, au premier coup du premier combat ; **F9** le cache ou le ramène (et l'ouvre aussi hors du mode solo), et un clic droit choisit entre toujours devant et devant le jeu seulement. Chaque partie finie est gardée sous forme de carte : ouvre `ffbot_act\runs.html` dans ton navigateur.

Si ton antivirus bloque le fichier, laisse-le allumé et prends la [version manuelle](https://github.com/BakaBao/ffbot-act/raw/main/download/FFBot-ACT-1.6-manual.zip), sans .exe : décompresse-la à côté de `FFBot.exe`, puis ouvre `ffbot_act\guide.html` pour la suite.

## What is in this repository

| Folder | Content |
| --- | --- |
| `ffbot_act` | What gets installed: Godot scripts that read the game, and the overlay page |
| `installer` | Source of the installer. `build.ps1` compiles it with the C# compiler included in Windows |
| `download` | The installer, the manual version and their SHA-256 |

The installer adds one marked block to `override.cfg`, next to `FFBot.exe`. **Uninstall** removes it.

## Credits

FFBot and its hero sprites: Elbody. Damage meter: [BakaBaoTV](https://www.twitch.tv/bakabaotv). It is free and stays free; if it helps your stream, there is a [Ko-fi](https://ko-fi.com/bakabaotv).

Fan project, not affiliated with Square Enix. Final Fantasy belongs to Square Enix.

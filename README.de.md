![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · [English](README.EN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt.md) · [Français](README.fr.md) · **Deutsch** · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# Godot mit einem KI-Assistenten steuern

**vberAI Godot MCP** verbindet deinen KI-Assistenten mit dem geöffneten Godot-Projekt. Lass ihn den Szenenbaum prüfen, eine Oberfläche erstellen oder ein Skript bearbeiten. Starte dann das Spiel und kontrolliere das Ergebnis anhand von Screenshots und Knoteneigenschaften.

**Godot 4.5+**　·　**28 Kategorien · 88 Werkzeuge · 559 Aktionen**

[Schnellstart](#start)　/　[Werkzeugverzeichnis](docs/TOOLS.md)　/　[Häufige Fragen](#faq)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[GitHub Issues ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **Alle Werkzeuge funktionieren offline.** Das Plugin nutzt natives GDScript. Es benötigt weder einen Build noch einen separaten Server. Das vberAI-Logo, **vberAI öffnen** und die Karte **Studio testen** öffnen [vberAI Studio](https://www.vberai.com/zh-CN/studio) im Browser.

## Weitere MCP-Plugins von vberAI

| GitHub-Repository | Engine-Version | Installation |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | Wähle im **Extension Manager** die Option **Import Extension Folder** und dann den entpackten Ordner, der `package.json` direkt enthält. |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | Schließe Creator, kopiere den entpackten Ordner `cocos2x-mcp-server` nach `packages/` im Projekt und öffne das Projekt erneut. |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | Wähle unter **Package Manager → +** die Option **Add / Install package from tarball** und öffne die `.tgz`-Datei, ohne sie zu entpacken. |

## vberAI Studio · Eine Lobby, zwei Welten

Ein neues Thema mit derselben Anordnung der Schaltflächen? Importiere eine PSD-Datei oder einen Figma-Entwurf in **vberAI Studio**. Gestalte Hintergrund, Symbole und Schaltflächen mit KI neu.

| Original · Altes Ägypten | Studio · Tropeninsel |
| :---: | :---: |
| [![Original · Altes Ägypten](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Studio · Tropeninsel](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[vberAI Studio mit deiner Spieloberfläche testen ↗](https://www.vberai.com/zh-CN/studio)**

1. **In Studio gestalten**　Bearbeite Ebenen, stelle Sprites frei und exportiere Hintergrund und Symbole. Du kannst auch Bildfolgen, Sprachaufnahmen und Soundeffekte erstellen.
2. **In Godot testen**　Importiere die Grafiken und tausche die Texturen in der Lobby aus. Lass Godot MCP die Knoten, Ressourcenverweise und Verbindungen der `pressed`-Signale prüfen.

> Welche Methoden sind mit den `pressed`-Signalen der Schaltflächen zum Beitreten und Erstellen eines Raums verbunden? Liste fehlende Ressourcen auf, starte die Lobby und mache einen Screenshot.

[vberAI für Cocos, Unity und Godot entdecken ↗](https://vberai.com/)

<a id="start"></a>

## Schnellstart

1. Kopiere [`addons/godot_mcp`](addons/godot_mcp) in dein Projekt und prüfe, ob `res://addons/godot_mcp/plugin.cfg` vorhanden ist. Deaktiviere vor einem Update das Plugin und ersetze den gesamten Ordner.
2. Aktiviere **vberAI Godot MCP Server** unter Projekt → Projekteinstellungen → Plugins. Öffne im Dock vberAI MCP die Seite **Server** und klicke auf **Server starten**.
3. Wähle unter **Schnellkonfig** deinen installierten Client und klicke auf **Auto-Konfig**. Stelle die Verbindung erneut her und probiere diese Anfrage aus.

> Liste den Wurzelknoten der aktuellen Szene, seine direkten Kinder und die jeweils angehängten Skripte auf. Ändere nichts am Projekt.

Die Standardadresse ist `http://127.0.0.1:2000/mcp`. Ist der Port belegt, prüft das Plugin die nächsten zehn Ports. Kopiere die tatsächlich angezeigte Adresse aus dem Dock.

Beim Öffnen prüft das Panel standardmäßig bei vberAI, ob ein Update vorliegt, und lädt gegebenenfalls die Versionshinweise in der gewählten Sprache. Konto, Gerätekennung und Projektdaten bleiben lokal. Im Server-Tab kannst du die automatische Prüfung ausschalten oder manuell nach Updates suchen. Die Downloadseite öffnet sich nur per Klick. Der lokale MCP-Server und alle Werkzeuge funktionieren auch offline. Schlägt die automatische Prüfung fehl, erscheint kein Dialog. Bei einer manuellen Prüfung kannst du **Erneut versuchen** wählen oder das Fenster schließen.

<p align="center">
  <img src="docs/assets/en-server.png" width="650" alt="vberAI · Godot MCP">
</p>

<details>
<summary>Client manuell einrichten</summary>

Die folgenden Clients lassen sich im Dock einrichten. Lege eine fehlende Konfigurationsdatei zuerst im Client an. Füge bei manueller Einrichtung den passenden Eintrag hinzu, ohne andere Server zu überschreiben. Für Claude, Codex und Gemini gibt es auch Terminalbefehle.

Cursor · Windsurf · Trae · VS Code · Kiro · Qoder · Codex · Devin

```json
{
  "mcpServers": {
    "godot-mcp": {
      "url": "http://127.0.0.1:2000/mcp"
    }
  }
}
```

**Codex · TOML**

```toml
[mcp_servers.godot-mcp]
url = "http://127.0.0.1:2000/mcp"
```

</details>

<details>
<summary>Verbindung im Terminal prüfen</summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

</details>

<details>
<summary>Werkzeuge und Einrichtung im Editor ansehen</summary>

<p align="center">
  <img src="docs/assets/en-tools.png" width="650" alt="Werkzeuge und Einrichtung im Editor ansehen">
</p>

<p align="center">
  <img src="docs/assets/en-config.png" width="650" alt="Werkzeuge und Einrichtung im Editor ansehen">
</p>

</details>

## Von der Szene zum laufenden Spiel

| Godot | MCP |
| --- | --- |
| Erstelle unter dem aktuellen Control ein Menü mit Titel, Startknopf und Einstellungen. Zeige mir eine Vorschau. | `builder_tree` · `composite_ui` · `scene_capture` |
| Suche nach ungültigen Knotenpfaden, fehlenden Skripten und Steuerelementen außerhalb des sichtbaren Bereichs. | `validate_scene` · `refactor_deps` |
| Starte das Spiel, drücke ui_accept und lasse die Taste wieder los. Vergleiche die Aufnahmen und beende das Spiel. | `game_run` · `runtime_input` · `runtime_capture` |

`scene_run` steuert die Wiedergabe im Editor. Um das laufende Spiel zu untersuchen, speichere die Szene, passe den Pfad an und übergib diese Argumente an `game_run`. Rufe am Ende `stop` auf.

```json
{"action":"play","scene":"res://main.tscn","bridge":true}
```

## Lokaler Zugriff und Daten

Der Server lauscht nur auf `127.0.0.1`. Andere Programme auf demselben Rechner können darauf zugreifen. Verbinde nur vertrauenswürdige Clients und deaktiviere nicht benötigte Werkzeuge unter **Tool-Verwaltung**. Manche Änderungen werden automatisch gespeichert. Sichere das Projekt vor größeren Eingriffen.

<a id="faq"></a>

## Häufige Fragen

**Keine Verbindung?** Prüfe, ob `/health` den Wert `status: ok` liefert. Vergleiche Port und Pfad `/mcp` und aktualisiere die Werkzeugliste im Client.

**Leeres Bild?** Screenshots erfordern eine grafische Umgebung. Ohne Anzeige liefert `scene_capture` im Modus `json` die Szenenstruktur.

## Voneinander lernen

Ich bin Aaron (李大仙). Schreib mir über WeChat oder per E-Mail, wie du KI in Godot einsetzt.

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [Kontakt-Tab ansehen](docs/assets/en-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## Entwicklung und Lizenz

Godot 4.5.1 / 4.6.2 / 4.7.1 · macOS · [Testbericht für alle 559 Aktionen](tests/ACTION_REPORT.md) · [Testanleitung](tests/README.md)

Gepflegt von vberAI und LiDaxian. Die [Lizenz für nicht kommerzielle Nutzung](LICENSE) setzt für eine kommerzielle Nutzung die vorherige schriftliche Zustimmung des Rechteinhabers voraus.

![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · [English](README.EN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt.md) · **Français** · [Deutsch](README.de.md) · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# Piloter Godot avec un assistant IA

**vberAI Godot MCP** relie votre assistant IA au projet ouvert dans Godot. Demandez-lui de parcourir l’arbre de scène, de créer une interface ou de modifier un script. Lancez ensuite le jeu pour contrôler le résultat à l’aide de captures et des propriétés des nœuds.

**Godot 4.5+**　·　**28 catégories · 88 outils · 559 actions**

[Démarrage rapide](#start)　/　[Catalogue des outils](docs/TOOLS.md)　/　[Questions fréquentes](#faq)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[GitHub Issues ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **Tous les outils fonctionnent hors ligne.** L’extension utilise le GDScript natif, sans compilation ni serveur distinct. Cliquez sur le logo vberAI, sur **Ouvrir vberAI** ou sur la carte **Essayer Studio** pour ouvrir [vberAI Studio](https://www.vberai.com/zh-CN/studio) dans le navigateur.

## Autres extensions MCP de vberAI

| Dépôt GitHub | Version du moteur | Installation |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | Dans **Extension Manager**, choisissez **Import Extension Folder**, puis le dossier décompressé qui contient `package.json` à sa racine. |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | Fermez Creator, copiez le dossier décompressé `cocos2x-mcp-server` dans le dossier `packages/` du projet, puis rouvrez le projet. |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | Dans **Package Manager → +**, choisissez **Add / Install package from tarball**, puis sélectionnez le fichier `.tgz` sans le décompresser. |

## vberAI Studio · Un même salon, deux univers

Envie de changer le décor sans déplacer les boutons ? Importez un PSD ou une maquette Figma dans **vberAI Studio**. Redessinez le fond, les icônes et les boutons avec l’IA.

| Original · Égypte antique | Avec Studio · Île tropicale |
| :---: | :---: |
| [![Original · Égypte antique](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Avec Studio · Île tropicale](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[Essayez vberAI Studio avec l’interface de votre jeu ↗](https://www.vberai.com/zh-CN/studio)**

1. **Créez dans Studio**　Retouchez les calques, détourez les sprites et exportez le nouveau fond et les icônes. Vous pouvez aussi créer des animations image par image, des voix et des effets sonores.
2. **Testez dans Godot**　Importez les ressources et remplacez les textures du salon. Demandez à Godot MCP de vérifier les nœuds, les références aux ressources et les connexions du signal `pressed` de chaque bouton.

> Identifie les méthodes reliées au signal `pressed` des boutons Rejoindre et Créer une salle. Liste les références manquantes, lance la scène du salon et prends une capture d’écran.

[Découvrir vberAI pour Cocos, Unity et Godot ↗](https://vberai.com/)

<a id="start"></a>

## Démarrage rapide

1. Copiez [`addons/godot_mcp`](addons/godot_mcp) dans votre projet et vérifiez la présence de `res://addons/godot_mcp/plugin.cfg`. Pour une mise à jour, désactivez l’extension avant de remplacer le dossier complet.
2. Activez **vberAI Godot MCP Server** dans Projet → Paramètres du projet → Extensions. Dans le panneau vberAI MCP, ouvrez **Serveur** et cliquez sur **Démarrer le serveur**.
3. Dans **Config rapide**, repérez le client installé et cliquez sur **Config auto**. Reconnectez le client et essayez la demande suivante.

> Liste le nœud racine de la scène active, ses enfants directs et les scripts associés à chaque nœud. Ne modifie pas le projet.

L’adresse par défaut est `http://127.0.0.1:2000/mcp`. Si le port est occupé, l’extension essaie les dix suivants. Copiez l’adresse affichée dans le panneau.

Par défaut, à l’ouverture du panneau, le plugin vérifie les mises à jour sur vberAI et demande les notes de version dans la langue du panneau. Il ne transmet ni compte, ni identifiant d’appareil, ni contenu du projet. L’onglet Serveur permet de désactiver la vérification automatique ou de la lancer manuellement. La page de téléchargement s’ouvre uniquement sur clic. Le serveur MCP local et tous ses outils fonctionnent hors ligne. Un échec de la vérification automatique n’ouvre aucune fenêtre. En cas d’échec de la vérification manuelle, cliquez sur **Réessayer** ou fermez la fenêtre.

<p align="center">
  <img src="docs/assets/en-server.png" width="650" alt="vberAI · Godot MCP">
</p>

<details>
<summary>Configurer un client manuellement</summary>

Les clients ci-dessous sont pris en charge. Si le fichier de configuration manque, créez-le dans le client. Pour la configuration manuelle, ajoutez l’entrée adaptée en conservant les autres serveurs. Des commandes sont aussi disponibles pour Claude, Codex et Gemini.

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
<summary>Tester la connexion dans un terminal</summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

</details>

<details>
<summary>Voir les panneaux des outils et de configuration</summary>

<p align="center">
  <img src="docs/assets/en-tools.png" width="650" alt="Voir les panneaux des outils et de configuration">
</p>

<p align="center">
  <img src="docs/assets/en-config.png" width="650" alt="Voir les panneaux des outils et de configuration">
</p>

</details>

## De la scène au jeu

| Godot | MCP |
| --- | --- |
| Sous le Control actif, crée un menu avec un titre et deux boutons pour jouer et ouvrir les réglages. Montre-moi un aperçu. | `builder_tree` · `composite_ui` · `scene_capture` |
| Repère les chemins de nœuds invalides, les scripts manquants et les contrôles hors écran. | `validate_scene` · `refactor_deps` |
| Lance le jeu, simule un appui puis un relâchement de ui_accept, compare les captures et arrête le jeu. | `game_run` · `runtime_input` · `runtime_capture` |

`scene_run` commande la lecture dans l’éditeur. Pour inspecter le jeu en cours, enregistrez la scène, adaptez le chemin et transmettez ces paramètres à `game_run`. À la fin, appelez `stop`.

```json
{"action":"play","scene":"res://main.tscn","bridge":true}
```

## Accès local et données

Le serveur écoute uniquement sur `127.0.0.1`. Les autres programmes de la machine peuvent y accéder. Connectez des clients de confiance et désactivez les outils inutiles dans **Gestion des outils**. Certaines opérations enregistrent automatiquement la scène. Sauvegardez le projet avant une modification en série.

<a id="faq"></a>

## Questions fréquentes

**La connexion échoue ?** Vérifiez la réponse `status: ok` sur `/health`, puis le port et le chemin `/mcp`. Actualisez la liste des outils du client.

**La capture est vide ?** Les images nécessitent un environnement graphique. Sans affichage, utilisez le mode `json` de `scene_capture` pour examiner la structure.

## Apprenons ensemble

Je m’appelle Aaron (李大仙). Contactez-moi sur WeChat ou par e-mail pour échanger sur vos projets Godot avec l’IA.

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [Voir l’onglet de contact](docs/assets/en-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## Développement et licence

Godot 4.5.1 / 4.6.2 / 4.7.1 · macOS · [Rapport sur les 559 actions](tests/ACTION_REPORT.md) · [Guide des tests](tests/README.md)

Projet maintenu par vberAI et LiDaxian. La [licence non commerciale](LICENSE) exige l’accord écrit préalable du titulaire des droits pour tout usage commercial.

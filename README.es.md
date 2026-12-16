![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · [English](README.EN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · **Español** · [Português](README.pt.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# Usa la IA en el editor de Godot

**vberAI Godot MCP** conecta tu asistente de IA al proyecto que tienes abierto. Pídele que recorra el árbol de escenas, monte una interfaz o edite un script. Después, ejecuta el juego y comprueba el resultado con capturas y propiedades de los nodos.

**Godot 4.5+**　·　**28 categorías · 88 herramientas · 559 acciones**

[Inicio rápido](#start)　/　[Catálogo de herramientas](docs/TOOLS.md)　/　[Preguntas frecuentes](#faq)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[GitHub Issues ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **Todas las herramientas funcionan sin conexión.** El complemento usa GDScript nativo y no necesita compilación ni otro servidor. Pulsa el logotipo de vberAI, **Abrir vberAI** o la tarjeta **Probar Studio** para abrir [vberAI Studio](https://www.vberai.com/zh-CN/studio) en el navegador.

## Otros plugins MCP de vberAI

| Repositorio de GitHub | Versión del motor | Instalación |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | En **Extension Manager**, elige **Import Extension Folder** y selecciona la carpeta descomprimida que contiene `package.json` en su raíz. |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | Cierra Creator, copia la carpeta descomprimida `cocos2x-mcp-server` en `packages/` dentro del proyecto y vuelve a abrirlo. |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | En **Package Manager → +**, elige **Add / Install package from tarball** y selecciona el archivo `.tgz` sin descomprimirlo. |

## vberAI Studio · Un vestíbulo, dos mundos

¿Quieres cambiar de tema sin mover los botones? Importa un PSD o un diseño de Figma en **vberAI Studio** y usa la IA para redibujar el fondo, los iconos y los botones.

| Original · Antiguo Egipto | Con Studio · Isla tropical |
| :---: | :---: |
| [![Original · Antiguo Egipto](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Con Studio · Isla tropical](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[Prueba vberAI Studio con la interfaz de tu juego ↗](https://www.vberai.com/zh-CN/studio)**

1. **Crea en Studio**　Edita las capas, recorta los sprites y exporta el fondo y los iconos nuevos. También puedes crear animaciones fotograma a fotograma, voces y efectos de sonido.
2. **Prueba en Godot**　Importa los recursos y cambia las texturas del vestíbulo. Pide a Godot MCP que revise los nodos, las referencias a recursos y las conexiones de la señal `pressed` de cada botón.

> Comprueba qué métodos reciben la señal `pressed` de los botones Unirse y Crear sala. Enumera las referencias rotas, ejecuta la escena del vestíbulo y toma una captura de pantalla.

[Descubre vberAI para Cocos, Unity y Godot ↗](https://vberai.com/)

<a id="start"></a>

## Inicio rápido

1. Copia [`addons/godot_mcp`](addons/godot_mcp) en tu proyecto y comprueba que exista `res://addons/godot_mcp/plugin.cfg`. Para actualizar, desactiva el complemento antes de sustituir toda la carpeta.
2. Activa **vberAI Godot MCP Server** en Proyecto → Ajustes del proyecto → Plugins. En el panel vberAI MCP abre **Servidor** y pulsa **Iniciar servidor**.
3. En **Config rápida** busca el cliente instalado y pulsa **Config auto**. Vuelve a conectar el cliente y prueba esta petición.

> Enumera el nodo raíz de la escena actual, sus hijos directos y el script de cada uno. No modifiques el proyecto.

La dirección predeterminada es `http://127.0.0.1:2000/mcp`. Si el puerto está ocupado, se prueban los diez siguientes. Copia la dirección que aparece en el panel.

Al abrir el panel, la extensión consulta por defecto si hay una nueva versión en vberAI y solicita sus notas en el idioma del panel. No envía datos de cuenta, identificadores de dispositivo ni contenido del proyecto. En Servidor puedes desactivar la consulta automática o buscar actualizaciones manualmente. La página de descarga solo se abre al hacer clic. El servidor MCP local y todas sus herramientas funcionan sin conexión. Si falla la consulta automática, no se abre ningún aviso. Si falla la consulta manual, puedes pulsar **Reintentar** o cerrar la ventana.

<p align="center">
  <img src="docs/assets/en-server.png" width="650" alt="vberAI · Godot MCP">
</p>

<details>
<summary>Configurar el cliente a mano</summary>

El panel admite los clientes que figuran abajo. Si falta el archivo de configuración, créalo desde el cliente. Para una instalación manual, añade la entrada que corresponda sin reemplazar otros servidores. También hay comandos para Claude, Codex y Gemini.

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
<summary>Comprobar la conexión en la terminal</summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

</details>

<details>
<summary>Ver los paneles de herramientas y configuración</summary>

<p align="center">
  <img src="docs/assets/en-tools.png" width="650" alt="Ver los paneles de herramientas y configuración">
</p>

<p align="center">
  <img src="docs/assets/en-config.png" width="650" alt="Ver los paneles de herramientas y configuración">
</p>

</details>

## Del editor al juego

| Godot | MCP |
| --- | --- |
| Crea un menú bajo el Control actual con título y botones de inicio y ajustes. Muéstrame una vista previa. | `builder_tree` · `composite_ui` · `scene_capture` |
| Busca rutas de nodo rotas, scripts ausentes y controles fuera de la pantalla. | `validate_scene` · `refactor_deps` |
| Ejecuta el juego, pulsa y suelta ui_accept, compara las capturas y detén el juego. | `game_run` · `runtime_input` · `runtime_capture` |

`scene_run` controla la reproducción en el editor. Para inspeccionar el juego en ejecución, guarda la escena, adapta la ruta y envía estos argumentos a `game_run`. Al terminar, usa `stop`.

```json
{"action":"play","scene":"res://main.tscn","bridge":true}
```

## Acceso local y datos

El servidor solo escucha en `127.0.0.1`. Otros programas del mismo equipo pueden acceder a él. Conecta solo clientes de confianza y desactiva en **Gestión de herramientas** las herramientas que no necesites. Algunas operaciones guardan la escena automáticamente. Haz una copia antes de editar en lote.

<a id="faq"></a>

## Preguntas frecuentes

**¿No se conecta?** Comprueba que `/health` devuelva `status: ok` y que el puerto y la ruta `/mcp` coincidan. Actualiza la lista de herramientas en el cliente.

**¿La captura está vacía?** Las imágenes requieren un entorno gráfico. En modo sin pantalla, usa `scene_capture` en modo `json` para consultar la estructura.

## Aprendamos juntos

Soy Aaron (李大仙). Escríbeme por WeChat o correo y cuéntame cómo usas la IA en Godot.

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [Ver la pestaña de contacto](docs/assets/en-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## Desarrollo y licencia

Godot 4.5.1 / 4.6.2 / 4.7.1 · macOS · [Informe de las 559 acciones](tests/ACTION_REPORT.md) · [Guía de pruebas](tests/README.md)

Mantenido por vberAI y LiDaxian. La [licencia de uso no comercial](LICENSE) exige autorización previa por escrito del titular de los derechos para cualquier uso comercial.

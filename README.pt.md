![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · [English](README.EN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · **Português** · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# Use IA no editor do Godot

**vberAI Godot MCP** conecta seu assistente de IA ao projeto aberto. Peça para inspecionar a árvore da cena, montar uma interface ou editar um script. Depois, execute o jogo e confira as mudanças nas capturas de tela e nas propriedades dos nós.

**Godot 4.5+**　·　**28 categorias · 88 ferramentas · 559 ações**

[Início rápido](#start)　/　[Catálogo de ferramentas](docs/TOOLS.md)　/　[Perguntas frequentes](#faq)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[GitHub Issues ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **Todas as ferramentas funcionam offline.** O plugin usa GDScript nativo, sem compilação ou servidor separado. Clique no logotipo do vberAI, em **Abrir vberAI** ou no cartão **Testar Studio** para abrir o [vberAI Studio](https://www.vberai.com/zh-CN/studio) no navegador.

## Outros plugins MCP da vberAI

| Repositório no GitHub | Versão do motor | Instalação |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | No **Extension Manager**, escolha **Import Extension Folder** e selecione a pasta extraída que contém `package.json` na raiz. |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | Feche o Creator, copie a pasta extraída `cocos2x-mcp-server` para `packages/` no projeto e abra o projeto novamente. |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | Em **Package Manager → +**, escolha **Add / Install package from tarball** e selecione o arquivo `.tgz` sem descompactá-lo. |

## vberAI Studio · Um lobby, dois mundos

Quer mudar o tema sem reposicionar os botões? Importe um PSD ou um layout do Figma no **vberAI Studio**. Use IA para redesenhar o fundo, os ícones e os botões.

| Original · Egito Antigo | Com Studio · Ilha tropical |
| :---: | :---: |
| [![Original · Egito Antigo](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Com Studio · Ilha tropical](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[Experimente o vberAI Studio com a interface do seu jogo ↗](https://www.vberai.com/zh-CN/studio)**

1. **Crie no Studio**　Edite as camadas, recorte os sprites e exporte o novo fundo e os ícones. Você também pode criar animações quadro a quadro, vozes e efeitos sonoros.
2. **Teste no Godot**　Importe os recursos e troque as texturas do lobby. Peça ao Godot MCP para verificar os nós, as referências a recursos e as conexões do sinal `pressed` de cada botão.

> Confira quais métodos recebem o sinal `pressed` dos botões Entrar e Criar sala. Liste as referências ausentes, execute a cena do lobby e capture a tela.

[Conheça o vberAI para Cocos, Unity e Godot ↗](https://vberai.com/)

<a id="start"></a>

## Início rápido

1. Copie [`addons/godot_mcp`](addons/godot_mcp) para o projeto e confirme que `res://addons/godot_mcp/plugin.cfg` existe. Ao atualizar, desative o plugin antes de substituir a pasta inteira.
2. Ative **vberAI Godot MCP Server** em Projeto → Configurações do projeto → Plugins. No painel vberAI MCP, abra **Servidor** e clique em **Iniciar servidor**.
3. Em **Config rápida**, encontre o cliente instalado e clique em **Config auto**. Reconecte o cliente e teste o pedido abaixo.

> Liste o nó raiz da cena atual, os filhos diretos e os scripts anexados a cada nó. Não altere o projeto.

O endereço padrão é `http://127.0.0.1:2000/mcp`. Se a porta estiver ocupada, o plugin tentará as dez seguintes. Copie o endereço exibido no painel.

Por padrão, ao abrir o painel, a extensão consulta a vberAI e solicita as notas de uma nova versão no idioma do painel. A extensão não envia informações de conta, ID do dispositivo nem conteúdo do projeto. Na aba Servidor, você pode desativar a verificação automática ou verificar manualmente. A página de download só abre com um clique. O servidor MCP local e todas as ferramentas funcionam offline. Se a verificação automática falhar, nenhuma janela será aberta. Se a verificação manual falhar, clique em **Tentar novamente** ou feche a janela.

<p align="center">
  <img src="docs/assets/en-server.png" width="650" alt="vberAI · Godot MCP">
</p>

<details>
<summary>Configurar o cliente manualmente</summary>

Os clientes abaixo têm configuração automática. Se o arquivo ainda não existir, crie-o no próprio cliente. Para configurar manualmente, adicione a entrada adequada sem substituir outros servidores. Há também comandos para Claude, Codex e Gemini.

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
<summary>Testar a conexão pelo terminal</summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

</details>

<details>
<summary>Ver os painéis de ferramentas e configuração</summary>

<p align="center">
  <img src="docs/assets/en-tools.png" width="650" alt="Ver os painéis de ferramentas e configuração">
</p>

<p align="center">
  <img src="docs/assets/en-config.png" width="650" alt="Ver os painéis de ferramentas e configuração">
</p>

</details>

## Da cena ao jogo em execução

| Godot | MCP |
| --- | --- |
| Crie um menu no Control atual com título e botões para iniciar e abrir as configurações. Mostre uma prévia. | `builder_tree` · `composite_ui` · `scene_capture` |
| Localize caminhos de nós inválidos, scripts ausentes e controles fora da área visível. | `validate_scene` · `refactor_deps` |
| Execute o jogo, pressione e solte ui_accept, compare as capturas e encerre o jogo. | `game_run` · `runtime_input` · `runtime_capture` |

`scene_run` controla a reprodução no editor. Para inspecionar o jogo em execução, salve a cena, ajuste o caminho e passe estes argumentos a `game_run`. Ao terminar, use `stop`.

```json
{"action":"play","scene":"res://main.tscn","bridge":true}
```

## Acesso local e dados

O servidor escuta apenas em `127.0.0.1`. Outros programas no computador podem acessá-lo. Conecte clientes confiáveis e desative ferramentas desnecessárias em **Gestão de ferramentas**. Algumas edições salvam a cena automaticamente. Faça um backup antes de alterações em lote.

<a id="faq"></a>

## Perguntas frequentes

**Falha na conexão?** Verifique se `/health` retorna `status: ok`. Confira a porta e o caminho `/mcp` e atualize a lista de ferramentas do cliente.

**Captura em branco?** As imagens exigem um ambiente gráfico. Sem interface gráfica, consulte a estrutura com `scene_capture` no modo `json`.

## Vamos aprender juntos

Sou Aaron (李大仙). Fale comigo pelo WeChat ou por e-mail e conte como você usa IA no Godot.

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [Ver a aba de contato](docs/assets/en-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## Desenvolvimento e licença

Godot 4.5.1 / 4.6.2 / 4.7.1 · macOS · [Relatório das 559 ações](tests/ACTION_REPORT.md) · [Guia de testes](tests/README.md)

Mantido por vberAI e LiDaxian. A [licença de uso não comercial](LICENSE) exige que o titular dos direitos autorais autorize previamente por escrito qualquer uso comercial.

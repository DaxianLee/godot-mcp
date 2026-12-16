![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · [English](README.EN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · **Tiếng Việt**

</div>

# Điều khiển trình biên tập Godot bằng AI

**vberAI Godot MCP** kết nối trợ lý AI với dự án đang mở. Bạn có thể yêu cầu trợ lý đọc cây cảnh, dựng giao diện hoặc chỉnh sửa mã. Sau đó, hãy chạy trò chơi và đối chiếu ảnh chụp màn hình với thuộc tính của các nút.

**Godot 4.5+**　·　**28 nhóm · 88 công cụ · 559 thao tác**

[Bắt đầu nhanh](#start)　/　[Danh sách công cụ](docs/TOOLS.md)　/　[Câu hỏi thường gặp](#faq)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[GitHub Issues ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **Mọi công cụ đều hoạt động ngoại tuyến.** Tiện ích dùng GDScript có sẵn trong Godot, không cần biên dịch hay chạy máy chủ riêng. Nhấn vào logo vberAI, nút **Mở vberAI** hoặc thẻ **Thử Studio** để mở [vberAI Studio](https://www.vberai.com/zh-CN/studio) trong trình duyệt.

## Các plugin MCP khác của vberAI

| Kho mã GitHub | Phiên bản engine | Cách cài đặt |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | Trong **Extension Manager**, chọn **Import Extension Folder** rồi chọn thư mục đã giải nén có tệp `package.json` ngay bên trong. |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | Đóng Creator, sao chép thư mục `cocos2x-mcp-server` đã giải nén vào `packages/` của dự án rồi mở lại dự án. |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | Trong **Package Manager → +**, chọn **Add / Install package from tarball** rồi chọn tệp `.tgz` mà không giải nén. |

## vberAI Studio · Một sảnh game, hai thế giới

Muốn đổi chủ đề mà vẫn giữ vị trí các nút? Nhập PSD hoặc thiết kế Figma vào **vberAI Studio** rồi dùng AI vẽ lại nền, biểu tượng và nút.

| Bản gốc · Ai Cập cổ đại | Qua Studio · Đảo nhiệt đới |
| :---: | :---: |
| [![Bản gốc · Ai Cập cổ đại](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Qua Studio · Đảo nhiệt đới](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[Thử vberAI Studio với giao diện game của bạn ↗](https://www.vberai.com/zh-CN/studio)**

1. **Sáng tạo trong Studio**　Chỉnh từng lớp, tách nền sprite rồi xuất nền và biểu tượng mới. Bạn cũng có thể tạo hoạt ảnh theo từng khung hình, lời thoại và hiệu ứng âm thanh.
2. **Kiểm tra trong Godot**　Nhập tài nguyên và thay các texture của sảnh. Nhờ Godot MCP kiểm tra các nút trong cây cảnh, tham chiếu tài nguyên và kết nối tín hiệu `pressed` của từng nút bấm.

> Kiểm tra phương thức nào nhận tín hiệu `pressed` của nút Vào phòng và Tạo phòng. Liệt kê tham chiếu bị thiếu, chạy cảnh sảnh rồi chụp màn hình.

[Khám phá vberAI cho Cocos, Unity và Godot ↗](https://vberai.com/)

<a id="start"></a>

## Bắt đầu nhanh

1. Sao chép [`addons/godot_mcp`](addons/godot_mcp) vào dự án và kiểm tra xem có tệp `res://addons/godot_mcp/plugin.cfg` hay chưa. Khi nâng cấp, hãy tắt tiện ích rồi thay toàn bộ thư mục.
2. Bật **vberAI Godot MCP Server** trong Dự án → Cài đặt dự án → Tiện ích. Trên bảng vberAI MCP, mở **Máy chủ** và nhấn **Khởi động máy chủ**.
3. Trong **Cấu hình nhanh**, tìm ứng dụng khách đã cài và nhấn **Cấu hình tự động**. Kết nối lại rồi thử yêu cầu bên dưới.

> Liệt kê nút gốc của cảnh hiện tại, các nút con trực tiếp và tập lệnh gắn với từng nút. Không thay đổi dự án.

Địa chỉ mặc định là `http://127.0.0.1:2000/mcp`. Nếu cổng đang bận, tiện ích sẽ lần lượt thử mười cổng tiếp theo. Hãy sao chép địa chỉ thực tế trên bảng điều khiển.

Theo mặc định, khi mở bảng điều khiển, tiện ích sẽ kiểm tra phiên bản trên vberAI và yêu cầu nhật ký thay đổi theo ngôn ngữ giao diện nếu có bản mới. Tiện ích không gửi tài khoản, mã thiết bị hay nội dung dự án. Trong thẻ máy chủ, bạn có thể tắt kiểm tra tự động hoặc kiểm tra thủ công. Trang tải xuống chỉ mở khi bạn nhấp vào. Máy chủ MCP cục bộ và tất cả công cụ vẫn hoạt động ngoại tuyến. Nếu kiểm tra tự động thất bại, tiện ích không mở hộp thoại. Nếu kiểm tra thủ công thất bại, bạn có thể chọn **Thử lại** hoặc đóng cửa sổ.

<p align="center">
  <img src="docs/assets/en-server.png" width="650" alt="vberAI · Godot MCP">
</p>

<details>
<summary>Cấu hình thủ công</summary>

Bảng điều khiển hỗ trợ các ứng dụng bên dưới. Nếu chưa có tệp cấu hình, hãy tạo tệp trong ứng dụng trước. Khi cấu hình thủ công, thêm mục phù hợp và giữ nguyên các máy chủ khác. Bạn cũng có thể sao chép lệnh dành cho Claude, Codex và Gemini.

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
<summary>Kiểm tra kết nối trong terminal</summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

</details>

<details>
<summary>Xem bảng công cụ và cấu hình</summary>

<p align="center">
  <img src="docs/assets/en-tools.png" width="650" alt="Xem bảng công cụ và cấu hình">
</p>

<p align="center">
  <img src="docs/assets/en-config.png" width="650" alt="Xem bảng công cụ và cấu hình">
</p>

</details>

## Từ cảnh đến trò chơi đang chạy

| Godot | MCP |
| --- | --- |
| Tạo menu dưới nút Control hiện tại, gồm tiêu đề, nút bắt đầu và nút cài đặt. Cho tôi xem ảnh xem trước. | `builder_tree` · `composite_ui` · `scene_capture` |
| Tìm các đường dẫn nút bị hỏng, tập lệnh bị thiếu và thành phần giao diện nằm ngoài màn hình. | `validate_scene` · `refactor_deps` |
| Chạy trò chơi, mô phỏng nhấn và thả ui_accept, so sánh ảnh trước và sau rồi dừng trò chơi. | `game_run` · `runtime_input` · `runtime_capture` |

`scene_run` điều khiển việc chạy cảnh trong trình biên tập. Để kiểm tra trò chơi đang chạy, lưu cảnh, thay đường dẫn bên dưới rồi truyền các đối số cho `game_run`. Khi hoàn tất, gọi `stop`.

```json
{"action":"play","scene":"res://main.tscn","bridge":true}
```

## Truy cập cục bộ và dữ liệu

Máy chủ chỉ lắng nghe trên `127.0.0.1`. Chương trình khác trên cùng máy có thể truy cập dịch vụ. Chỉ kết nối ứng dụng đáng tin cậy và tắt công cụ không cần thiết trong **Quản lý công cụ**. Một số thao tác tự động lưu cảnh. Hãy sao lưu trước khi chỉnh sửa hàng loạt.

<a id="faq"></a>

## Câu hỏi thường gặp

**Không kết nối được?** Kiểm tra xem `/health` có trả về `status: ok` hay không. Đối chiếu cổng và đường dẫn `/mcp` rồi làm mới danh sách công cụ trong ứng dụng.

**Ảnh chụp trống?** Tính năng chụp ảnh cần môi trường đồ họa. Khi chạy không có màn hình, hãy dùng `scene_capture` ở chế độ `json` để kiểm tra cấu trúc cảnh.

## Cùng nhau học hỏi

Tôi là Aaron (李大仙). Hãy quét mã WeChat hoặc gửi email để chia sẻ cách bạn dùng AI trong Godot.

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [Xem thẻ liên hệ](docs/assets/en-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## Phát triển và giấy phép

Godot 4.5.1 / 4.6.2 / 4.7.1 · macOS · [Báo cáo kiểm thử 559 thao tác](tests/ACTION_REPORT.md) · [Hướng dẫn kiểm thử](tests/README.md)

Dự án do vberAI và LiDaxian duy trì. Theo [giấy phép phi thương mại](LICENSE), việc sử dụng cho mục đích thương mại cần được chủ sở hữu quyền tác giả cho phép trước bằng văn bản.

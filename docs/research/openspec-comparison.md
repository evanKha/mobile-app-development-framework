# So sánh với OpenSpec: framework đang thiếu gì

Ngày: 2026-12-18 · So với OpenSpec bản 2.x (nhánh `main` trên GitHub và trang openspec.dev, truy cập 2026-12-18). Mọi nhận định về OpenSpec lấy từ các nguồn ở mục [Nguồn](#nguồn); chi tiết nào docs không nói rõ thì ghi "không rõ".

## 1. OpenSpec là gì (tóm tắt)

OpenSpec là framework **spec-driven development** gọn nhẹ, dùng chung cho nhiều trợ lý AI: người và AI thống nhất "làm gì" trước khi viết code. Nó không gắn với nền tảng hay lĩnh vực nào.

| Khái niệm | Cách OpenSpec làm |
|---|---|
| Nguồn sự thật | `openspec/specs/<domain>/spec.md`: mô tả hệ thống **đang** hoạt động thế nào, chia theo năng lực (capability) |
| Change | Mỗi thay đổi một thư mục `openspec/changes/<tên-kebab>/` gồm `proposal.md`, `design.md`, `tasks.md` và `specs/` chứa **delta** |
| Delta | Các mục ADDED / MODIFIED / REMOVED / RENAMED requirement. Khi archive, delta được gộp vào spec chính |
| Định dạng spec | `### Requirement:` viết bằng SHALL, mỗi requirement có ít nhất một `#### Scenario:` dạng WHEN / THEN |
| Archive | Change xong chuyển sang `changes/archive/YYYY-MM-DD-<tên>/`; spec chính được cập nhật |
| Luồng mặc định | explore → propose → apply → archive. Bản mở rộng có thêm new, continue, ff, verify, bulk-archive, onboard |
| Phụ thuộc artifact | proposal → (specs, design) → tasks. Phụ thuộc chỉ để **mở khoá** việc tiếp theo, không chặn: có thể bỏ design |
| CLI | `list`, `show`, `view` (dashboard), `validate --strict --json`, `status --json`, `instructions`, `archive`, `new change`, `schema fork`, `preset` |
| Validate | Requirement thiếu scenario là lỗi; tasks không có checkbox thì cảnh báo; chạy thử việc gộp delta trước khi archive |
| Tuỳ biến | `openspec/config.yaml`: `context`, `rules` theo từng artifact, `operations`, `lifecycle`, `schema`; có profile, preset dùng chung nhiều project, schema fork |
| Lifecycle actions | Gắn hành động vào các mốc của luồng (ví dụ chuyển issue sang In Progress), chế độ `auto` hoặc `suggest` |
| Làm việc nhóm | Mỗi change là một thư mục, một người phụ trách; change đi cùng code trong PR; chỉ xung đột khi hai change sửa cùng một requirement |
| App đang có | Không bắt viết spec cho toàn bộ code; spec lớn dần theo từng change. Có lệnh `onboard` hướng dẫn |
| Nhiều repo | Stores (beta): một repo planning dùng chung cho nhiều repo code, đọc chéo store khác ở chế độ chỉ đọc |
| Công cụ AI | Hơn 30 trợ lý qua skills (Claude Code, Codex, …) |

## 2. Hai triết lý khác nhau

| | OpenSpec | Framework này |
|---|---|---|
| Phạm vi | Chỉ lớp spec: đề xuất → spec → task → archive | Cả vòng đời app mobile: ý tưởng, PRD, thiết kế, kiến trúc, code, test, bảo mật, store, giám sát, bảo trì |
| Tính chất | Linh hoạt, phụ thuộc mở khoá chứ không chặn | Chặt: cổng duyệt GI, G1–G8, GS, GM, guard hook, yêu cầu bằng chứng |
| Đơn vị công việc | Change (delta so với spec hiện tại) | Feature `FEAT-NNN` / bug `BUG-NNN` (spec mới mỗi lần) |
| Kiến thức nền tảng | Không có | 5 adapter (Capacitor, React Native, iOS, Flutter, Android) |
| Công cụ | CLI Node.js, JSON cho agent | Plugin Claude Code + script bash |

Hai bên không thay thế nhau. OpenSpec mạnh ở **vòng đời của spec**; framework mạnh ở **vòng đời của app mobile và an toàn khi release**. Phần thiếu dưới đây là những gì framework nên học từ OpenSpec.

## 3. Những gì framework đang thiếu

Mức ảnh hưởng: **Cao** = ảnh hưởng chất lượng hoặc khả năng dùng thật; **Vừa** = rõ ràng có ích; **Thấp** = tiện ích.

| # | Năng lực của OpenSpec | Framework hiện tại | Khoảng trống | Ảnh hưởng |
|---|---|---|---|---|
| 1 | **Spec sống theo capability**: một nguồn sự thật mô tả hệ thống hiện tại | Mỗi FEAT có spec riêng, làm xong thì nằm yên; FEATURE-INVENTORY chỉ là bảng tóm tắt | Không trả lời được "đăng nhập hiện đang chạy thế nào" mà không đọc lần lượt mọi FEAT cũ, kể cả FEAT đã bị thay thế | Cao |
| 2 | **Delta ADDED / MODIFIED / REMOVED** cho thay đổi lên tính năng có sẵn | Change request lên tính năng cũ cũng thành một FEAT mới viết từ đầu | Không thấy rõ hành vi nào bị đổi hay bỏ; reviewer và tester khó khoanh vùng regression | Cao |
| 3 | **Validator cho spec của project** (`validate --strict`, JSON) | `validate.sh` chỉ kiểm tra chính framework; spec của app không có gì kiểm tra | AC thiếu Given/When/Then, task thiếu trạng thái, ID trùng… chỉ lộ ra khi AI hoặc người tự đọc | Cao |
| 4 | **Archive**: change xong được đóng lại, spec chính được cập nhật | Không có bước đóng; thư mục FEAT tồn tại mãi ở cùng chỗ | `specs/features/` phình theo thời gian, lẫn việc đang làm với việc đã xong | Vừa |
| 5 | **Song song và làm nhóm**: change độc lập, tên kebab, một người phụ trách | ID tuần tự FEAT/TASK-NNN, một CURRENT-FOCUS cho cả repo | Hai dev hoặc hai nhánh dễ cấp trùng ID và ghi đè CURRENT-FOCUS (case E28) | Cao |
| 6 | **Cấu hình project**: `context`, `rules` theo artifact, `operations` | Rule đặt cứng trong plugin; project chỉ có thể sửa `CLAUDE.md` | Không có chỗ chuẩn để nói "mọi task UI phải có test Maestro" hay "spec viết tiếng Việt" | Vừa |
| 7 | **Profile, schema, preset** (bật tắt luồng, đổi artifact, chuẩn dùng chung nhiều project) | Một bộ 27 skill cố định; template không ghi đè được theo project | Thay đổi nhỏ vẫn phải đi đủ luồng nặng; công ty khó chuẩn hoá cách làm cho nhiều app | Vừa |
| 8 | **Phụ thuộc chỉ mở khoá, không chặn** (bỏ design nếu không cần) | Mọi feature đi đủ 9 bước và cổng GS | Bug nhỏ hay chỉnh UI nhỏ tốn nhiều bước; người dùng dễ bỏ qua framework | Vừa |
| 9 | **CLI cho agent**: `status --json`, `instructions`, `show --diff`, `view` | `status.sh` chỉ in text cho người đọc | Không tích hợp được CI, dashboard hay agent khác | Vừa |
| 10 | **Lifecycle actions** (ví dụ cập nhật issue tracker) | Không tích hợp issue tracker | Trạng thái trên Jira/OpenProject/GitHub Issues lệch với `tracking/` | Vừa |
| 11 | **Stores**: planning dùng chung cho nhiều repo | Mỗi repo một bộ tracking | Sản phẩm có repo iOS, Android, backend riêng không có kế hoạch chung (case E11) | Vừa |
| 12 | **Bắt đầu nhẹ với app có sẵn**: spec lớn dần theo change, có `onboard` | Bắt buộc audit đủ 7 tài liệu baseline trước | Rào cản lớn với codebase lớn, dù audit cho nền tốt hơn | Thấp–Vừa |
| 13 | **Explore**: chế độ suy nghĩ cùng trước khi đề xuất | `/mobile:idea` và `/mobile:research` cho sản phẩm; cấp feature không có | Chỉ là tiện ích; impact analysis đã một phần thay thế | Thấp |
| 14 | **Hơn 30 trợ lý AI** | Chỉ Claude Code | Team dùng Codex/Cursor không dùng được skill (rule và docs vẫn đọc được) | Thấp |
| 15 | **Quy trình review PR** quanh change (proposal → delta → code) | `/mobile:code-review` so code với spec, chưa có mẫu PR | Reviewer người không có thứ tự đọc chuẩn | Thấp |

### Framework đã mạnh hơn OpenSpec ở đâu (nên giữ)

- Kiến thức nền tảng mobile và adapter có nguồn kèm ngày kiểm tra.
- Cổng duyệt cho mọi hành động khó đảo ngược (upload store, rollout, OTA), guard hook, yêu cầu bằng chứng PASSED / FAILED / NOT RUN.
- AC có cột bằng chứng và loại test; ma trận thiết bị và accessibility ngay trong spec.
- Vòng đời sau code: test, bảo mật MASVS, hiệu năng, release, monitor, maintain.
- Audit app có sẵn cho baseline đáng tin (OpenSpec cố ý không làm).

## 4. Đề xuất

Nguyên tắc: **học khái niệm, không phụ thuộc OpenSpec**. Đưa OpenSpec vào làm dependency sẽ tạo hai nguồn sự thật song song (FEAT spec và `openspec/specs`), hai luồng duyệt, và thêm Node.js 22.20+ vào mọi project. Thay vào đó, bổ sung các khái niệm còn thiếu vào cấu trúc sẵn có.

### Ưu tiên 1: nên làm trước 1.0

**Đ1. Spec sống theo capability và delta cho change (gap 1, 2, 4)** — ĐÃ LÀM 2026-12-18 (ADR-0008, `scripts/spec-archive.sh`)
- Thêm `specs/capabilities/<domain>/spec.md` vào cấu trúc project: hành vi hiện tại của app, mỗi requirement có ID ổn định, viết bằng "Requirement + Scenario Given/When/Then" (giữ cột bằng chứng của framework).
- `requirements.md` của FEAT có thêm mục "Capability changes" với ba nhóm ADDED / MODIFIED / REMOVED trỏ tới ID requirement. Change request lên tính năng cũ chỉ ghi delta.
- Bước 9 của `/mobile:feature` (và `/mobile:bugfix` khi hành vi đổi) **gộp delta vào capability spec**, rồi đánh dấu FEAT là ARCHIVED (giữ nguyên thư mục để còn lịch sử và liên kết; không di chuyển để link khỏi gãy).
- App có sẵn: capability spec lớn dần theo từng change, không bắt viết hết từ đầu; FEATURE-INVENTORY trỏ sang capability tương ứng.
- Tận dụng thêm: regression scope của AC lấy thẳng từ danh sách MODIFIED / REMOVED.

**Đ2. Validator cho spec của project (gap 3)** — ĐÃ LÀM 2026-12-18 (`scripts/validate-specs.sh`)
- Script mới `validate-specs.sh` chạy trên project: mỗi FEAT có đủ 4 file; AC có Given/When/Then và loại test; task có trạng thái hợp lệ và có trong BACKLOG; ID không trùng; delta MODIFIED / REMOVED trỏ tới requirement có thật; FEAT đã DONE thì có bằng chứng.
- Có `--strict` và `--json`. Chạy trước khi hỏi cổng GS, trong `/mobile:status full` và được phép gắn vào CI của project.

**Đ3. Làm việc song song và theo nhóm (gap 5)** — ĐÃ LÀM 2026-12-18 (ADR-0009: giữ `FEAT-NNN`, cấp số bằng `scripts/next-id.sh` quét mọi nhánh; `shared/team-workflow.md`)
- Cấp ID không trùng giữa các nhánh: dùng slug cho thư mục (`FEAT-<slug>` khi đang nháp) và gán số khi GS; hoặc thêm hậu tố người/nhánh. Cần chọn một cách bằng ADR.
- Mỗi FEAT có trường "Owner". CURRENT-FOCUS tách theo người (`tracking/focus/<người>.md`) và có file tổng hợp.
- Hướng dẫn xử lý xung đột merge trong `tracking/` và capability spec.

### Ưu tiên 2: nên làm sớm sau 1.0

**Đ4. Cấu hình project (gap 6)** — ĐÃ LÀM 2026-12-18 (`.claude/rules/project.md`, ADR-0009): một file project-owned (ví dụ `.mobile-framework/project-rules.md` hoặc YAML) với `context` chung và `rules` theo artifact (spec, task, test, release). Mọi skill đọc nó sau rule của framework; `/mobile:update` không bao giờ đụng vào.

**Đ5. Profile và luồng nhẹ (gap 7, 8)** — ĐÃ LÀM 2026-12-18 (ADR-0010: `/mobile:feature quick`, `scripts/profile.sh`, `init.sh --preset`)
- Luồng "quick change" cho thay đổi nhỏ: một file spec gọn (delta + AC), vẫn có GS nhưng bỏ technical-design nếu người dùng chọn; cổng release G4–G8 **không** đổi.
- Profile cài đặt: chỉ bật nhóm skill cần dùng (ví dụ team không tự phát hành store).
- Preset của công ty: template và rule dùng chung nhiều app.

**Đ6. Output máy đọc được (gap 9)** — ĐÃ LÀM 2026-12-18 (`status.sh --json`, `--dashboard`): `status.sh --json` (task, milestone, knowledge gap), `validate-specs.sh --json`, và chế độ dashboard một màn hình.

### Ưu tiên 3: theo nhu cầu

**Đ7. Lifecycle actions và issue tracker (gap 10)**: hook ở các mốc (GS duyệt, task IN_PROGRESS, DONE, release) ở chế độ **suggest** mặc định; bật auto từng hành động. Phù hợp OpenProject, Jira, GitHub Issues.

**Đ8. Planning nhiều repo (gap 11)**: repo planning chung cho repo iOS, Android, backend; các repo code đọc ở chế độ chỉ đọc. Nên chờ OpenSpec Stores ra khỏi beta để học tiếp.

**Đ9. Onboard nhẹ cho app có sẵn (gap 12)**: tuỳ chọn `audit` tối thiểu (stack, lệnh build/test, CODEBASE-MAP) rồi mở rộng dần theo change; giữ audit đầy đủ là mặc định cho app sắp release.

**Đ10. Khác (gap 13–15)**: chế độ explore cho feature; mẫu PR (thứ tự đọc: requirements → delta → AC → code); xuất rule sang `AGENTS.md` để agent khác đọc được.

### Lộ trình gợi ý

| Bước | Nội dung | Ghi chú |
|---|---|---|
| 1 | Đ1 + Đ2 | XONG 2026-12-18: template spec, 2 script, bước 9 của feature/bugfix; `test-specs.sh` 42 assertion |
| 2 | Đ3 | XONG 2026-12-18: ADR-0009 chọn quét mọi nhánh thay vì đổi định dạng ID |
| 3 | Đ4 + Đ6 | XONG 2026-12-18 (Đ4 dạng Markdown; Đ6 JSON + dashboard) |
| 4 | Đ5 | XONG 2026-12-18: bảng điều kiện được kiểm tra bằng script; cổng release không đổi |
| 5 | Đ7–Đ10 | Theo nhu cầu thực tế sau pilot |

## Nguồn

Truy cập 2026-12-18:
- README: https://github.com/Fission-AI/OpenSpec/
- CLI: https://openspec.dev/docs/cli
- Tuỳ biến: https://openspec.dev/docs/customize
- Cấu hình project: https://openspec.dev/docs/project-config
- Stores: https://openspec.dev/docs/stores
- Khái niệm (docs cũ trong repo, có thể đã lỗi thời): https://github.com/Fission-AI/OpenSpec/blob/main/docs/concepts.md
- App có sẵn: https://github.com/Fission-AI/OpenSpec/blob/main/docs/existing-projects.md
- Làm việc nhóm: https://github.com/Fission-AI/OpenSpec/blob/main/docs/team-workflow.md

Không rõ từ nguồn: ngữ nghĩa chính xác của RENAMED; OpenSpec có kiểm tra từ khoá SHALL/MUST hay không; danh sách khoá đầy đủ của profile.

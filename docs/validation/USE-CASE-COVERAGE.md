# Đánh giá độ phủ use case và mức sẵn sàng release

Ngày: 2026-12-18 · Framework 0.1.0 (nhánh `phase-2-core-framework`, commit 2943d8c). Cập nhật cùng ngày sau khi sửa blocker B2–B4: điểm đã chấm lại, xem [mục D](#d-kết-luận-mức-sẵn-sàng-release).

Mục tiêu: giả định 50 tình huống thực tế cho **app đang có** (brownfield) và 50 tình huống cho **app mới** (greenfield), đối chiếu từng tình huống với skill, workflow, agent, adapter và template của framework, rồi kết luận mức sẵn sàng release.

## Phương pháp

1. Đọc mô tả và argument-hint của toàn bộ skill, các workflow `existing-app` và `new-app`, reference của `project-init`, tiêu đề mục của mọi adapter.
2. Grep có kiểm soát (theo từ khoá chính xác, loại bỏ kết quả trùng ngẫu nhiên) cho từng chủ đề của 100 tình huống.
3. Chạy thật `scripts/detect-platform.sh` trên 5 repo mẫu tự tạo ngoài repo (Expo managed, KMP, Ionic/Cordova, .NET MAUI, monorepo).
4. Chạy `scripts/validate.sh --no-claude` và `tests/run.sh` (kết quả ở mục [Kiểm tra tự động](#kiểm-tra-tự-động)).

**Thang chấm**

| Ký hiệu | Nghĩa | Điểm |
|---|---|---|
| ✅ Đủ | Có lệnh/luồng rõ ràng **và** hướng dẫn chuyên biệt (adapter, reference, checklist) | 1 |
| 🟡 Một phần | Luồng chung (`/mobile:feature`, `/mobile:bugfix`…) chạy được nhưng chỉ nhắc tên chủ đề hoặc thiếu hướng dẫn chuyên biệt; chất lượng phụ thuộc kiến thức sẵn có của model | 0,5 |
| ❌ Thiếu | Không có luồng, hoặc framework nhận diện sai / chặn luồng | 0 |

Lưu ý quan trọng: **mọi ✅ ở đây là "đủ trên giấy"**. Chưa có skill `/mobile:*` nào được chạy trong một phiên Claude Code thật (xem `docs/validation/VALIDATION-REPORT.md`).

## A. 50 tình huống cho app đang có (brownfield)

### A1. Tiếp nhận và khảo sát app

| # | Tình huống | Đường đi trong framework | Mức | Ghi chú |
|---|---|---|---|---|
| E01 | Tiếp nhận app Capacitor đang chạy production | `/mobile:project-init brownfield` → `/mobile:audit full` | ✅ | Adapter Tier 1, fixture có test |
| E02 | Tiếp nhận app React Native bare | như trên | ✅ | |
| E03 | App Expo managed, không commit thư mục `ios/` `android/` (CNG) | detect ra `react-native` + `expo` | 🟡 | Detector không báo native folder là sinh ra hay được commit (đã ghi trong Known open items #6) |
| E04 | App iOS native trộn SwiftUI và UIKit | adapter ios-native, mục UIKit interop | ✅ | |
| E05 | App Flutter | adapter flutter | 🟡 | Tier 2: thiếu native-integration, performance, troubleshooting, upgrades |
| E06 | App Android native Kotlin/Compose | adapter android-native | 🟡 | Tier 2, cùng lý do như E05 |
| E07 | Monorepo Nx/Turborepo nhiều app | detect báo `monorepo: yes` và liệt kê app ứng viên → chạy lại với `--target` | ✅ | Đã sửa (B2); fixture `monorepo-app` |
| E08 | App Kotlin Multiplatform (shared + androidApp + iosApp) | detect ra `ios-native android-native` + `unsupported: kotlin-multiplatform` | 🟡 | Đã sửa phần nhận diện (B2). Native host dùng adapter; module `shared` vẫn chưa có hướng dẫn |
| E09 | App Ionic/Cordova cũ | detect báo `unsupported: cordova` → `/mobile:migrate cordova-to-capacitor` | ✅ | Đã sửa (B2); fixture `cordova-app` |
| E10 | App Xamarin / .NET MAUI | detect báo `unsupported: dotnet-maui`, chỉ dùng lớp quy trình | ❌ | Không còn bị nhận nhầm là greenfield (B2), nhưng vẫn ngoài phạm vi: không có adapter |
| E11 | Một sản phẩm, 2 repo riêng iOS và Android | init từng repo | 🟡 | Không có cách theo dõi chung release, version, FEAT-ID giữa 2 repo |
| E12 | Repo đã có `CLAUDE.md`/`AGENTS.md` và cấu trúc docs riêng | `init.sh` create-only, import `@AGENTS.md`, PROPOSE | ✅ | Có test tự động |

### A2. Phát triển và sửa lỗi

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| E13 | Thêm tính năng cần quyền mới (camera, ảnh) | `/mobile:feature` + impact analysis (permissions, store declarations) | ✅ | |
| E14 | Thêm push notification vào app có sẵn | `/mobile:feature` | 🟡 | Chi tiết cho iOS native (APNs); Capacitor/RN/Android chỉ hướng dẫn chung |
| E15 | Sửa crash production từ log Crashlytics/Sentry | `/mobile:bugfix` + symbolication trong `/mobile:monitor` | ✅ | |
| E16 | ANR Android / hang iOS | `/mobile:performance-audit`, `/mobile:monitor vitals` | ✅ | |
| E17 | Lỗi phát sinh sau khi lên iOS/Android bản mới | `/mobile:maintain platform-policy` + `/mobile:bugfix` | 🟡 | Không có quy trình test với OS beta trước ngày phát hành |
| E18 | Lỗi xung đột đồng bộ offline | `/mobile:database-design` (conflict resolution) + bugfix | ✅ | |
| E19 | Universal link / App Links hỏng | test cases deep link, adapter có apple-app-site-association/assetlinks | ✅ | |
| E20 | Backend đổi API, cần ép cập nhật app cũ | `/mobile:api-design versioning` (minimum supported app version) | ✅ | |
| E21 | Thay đổi gói subscription / IAP | `/mobile:feature` | 🟡 | StoreKit 2 ở mức "high level", Play Billing chỉ được nhắc tên |
| E22 | Thêm ngôn ngữ mới, hỗ trợ RTL | checklist PRD/architect/test có nhắc | 🟡 | Không có hướng dẫn triển khai i18n theo stack |
| E23 | Làm lại design system, thêm dark mode cho app cũ | `/mobile:design system` / `review` | 🟡 | Không có bước trích xuất design system từ UI đang có |
| E24 | Thêm analytics, xử lý ATT / consent | security + PRIVACY-DECLARATIONS | 🟡 | ATT có ở iOS security; thiếu hướng dẫn consent SDK |
| E25 | Bật tính năng qua feature flag / remote config | impact analysis có nhắc | 🟡 | Chỉ nhắc tên |
| E26 | Review một Pull Request | `/mobile:code-review PR <n>` | ✅ | |
| E27 | Làm tiếp việc dang dở qua nhiều phiên | `/mobile:handoff`, `/mobile:status`, resume trong feature | ✅ | |
| E28 | Nhiều dev cùng dùng framework song song trên một repo | `shared/team-workflow.md`, `scripts/next-id.sh` (ADR-0009) | ✅ | Bổ sung 2026-12-18: chế độ nhóm, focus theo người, ID quét mọi nhánh, hướng dẫn merge. Nhánh chưa push vẫn có thể trùng ID; validator phát hiện và có quy trình đánh lại số |

### A3. Nâng cấp và hiện đại hoá

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| E29 | Nâng Capacitor major | `/mobile:migrate capacitor-9` | ✅ | |
| E30 | Nâng React Native, bật New Architecture | `/mobile:migrate` + adapter upgrades | ✅ | |
| E31 | Nâng Expo SDK | `/mobile:migrate expo-sdk-NN` | ✅ | |
| E32 | CocoaPods sang Swift Package Manager | `/mobile:migrate cocoapods-to-spm` | ✅ | |
| E33 | Bật Swift 6 language mode | `/mobile:migrate swift-6` | ✅ | |
| E34 | Cordova sang Capacitor | `/mobile:migrate cordova-to-capacitor` | ✅ | Riêng phần nhận diện bị lỗi, xem E09 |
| E35 | UIKit→SwiftUI, XML→Compose, Java→Kotlin | "architecture modernisation" chung | 🟡 | Phía Android không có hướng dẫn |
| E36 | Hạn chót nâng targetSdk của Google Play | `/mobile:maintain platform-policy` | ✅ | |
| E37 | Yêu cầu Xcode/SDK tối thiểu khi upload App Store | như trên | ✅ | |
| E38 | Certificate / provisioning profile sắp hết hạn | `/mobile:maintain expiry` | ✅ | |
| E39 | Nâng phiên bản plugin framework trong project | `/mobile:update` (dry run, backup, rollback) | ✅ | Có test tự động |

### A4. Chất lượng và bảo mật

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| E40 | Audit bảo mật trước pentest (MASVS) | `/mobile:security full` | ✅ | |
| E41 | Phát hiện secret bị commit | audit/security: ghi vị trí, khuyến nghị rotate, không in giá trị | ✅ | |
| E42 | Thêm SDK, phải cập nhật privacy manifest / Data safety | `/mobile:app-store-preparation privacy` | ✅ | |
| E43 | Bổ sung xoá tài khoản theo quy định store | database-design + app-store-preparation compliance | ✅ | |
| E44 | Khởi động chậm, app quá nặng | `/mobile:performance-audit startup` / `size` | ✅ | Flutter/Android thiếu file performance riêng |
| E45 | Khắc phục accessibility | `/mobile:design review` + test accessibility | ✅ | |
| E46 | Bổ sung test cho codebase cũ chưa có test | `/mobile:test strategy` | ✅ | |
| E47 | Dựng CI/CD (GitHub Actions, fastlane, EAS Build, Xcode Cloud) | không có | ❌ | Framework chỉ **đọc** file CI, không có skill thiết kế/viết pipeline |

### A5. Release và vận hành

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| E48 | Hotfix gấp, staged rollout, dừng khi crash tăng | `/mobile:release hotfix`, `/mobile:deploy halt`, `/mobile:monitor` | ✅ | |
| E49 | Hotfix qua OTA (EAS Update, Capacitor live update) | `/mobile:deploy ota publish/rollout/rollback` (G8), reference `ota.md` | ✅ | Đã sửa (B3). Lệnh EAS đã kiểm trên docs Expo; lệnh của dịch vụ live update cho Capacitor phải đọc docs của dịch vụ đó vào ngày release |
| E50 | App bị App Review từ chối / Play báo vi phạm chính sách | deploy ghi blocker, chuyển sang bugfix hoặc store-prep | 🟡 | Không có quy trình trả lời Resolution Center, appeal, hay xử lý policy strike |

**Tổng app đang có:** ✅ 34 · 🟡 14 · ❌ 2 → **41 / 50 = 82%** (sau B2–B4: 33 · 14 · 3 → 80%; trước B2–B4: 30 · 15 · 5 → 75%)

## B. 50 tình huống cho app mới (greenfield)

### B1. Ý tưởng, sản phẩm, thiết kế

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| N01 | Thẩm định ý tưởng, quyết định làm hay dừng | `/mobile:idea` | ✅ | |
| N02 | Nghiên cứu thị trường, đối thủ | `/mobile:research market` / `competitors` | ✅ | Cần quyền truy cập web |
| N03 | Viết PRD, cắt MVP để kịp deadline | `/mobile:prd mvp` | ✅ | |
| N04 | Chọn stack: Capacitor, RN, Flutter hay native | `/mobile:architect select` (ma trận trọng số) | ✅ | Dữ liệu Flutter/Android mỏng hơn (Tier 2) |
| N05 | Đã có web app, muốn bọc thành mobile bằng Capacitor | không có luồng riêng | 🟡 | Repo web chưa có Capacitor sẽ được coi là brownfield không platform |
| N06 | Đi trọn từ ý tưởng đến lên store | workflow `idea-to-mvp` | ✅ | Chưa từng chạy hết luồng thật |
| N07 | Sinh khung code dự án (create-expo-app, cap init, Xcode) | greenfield phase 8: chỉ "xin phép, kiểm lệnh trên docs" | 🟡 | Không có lệnh/khuôn khởi tạo theo stack |
| N08 | Xây design system từ đầu | `/mobile:design system` | ✅ | |
| N09 | Thiết kế có sẵn trên Figma, cần chuyển thành UI spec và code | không có | ❌ | Wireframe chỉ ở dạng text/Mermaid, không có bước nhập Figma |
| N10 | App ưu tiên accessibility (WCAG 2.2) | design + accessibility reference | ✅ | |
| N11 | Hỗ trợ iPad, tablet, màn hình gập | platform-ui reference | 🟡 | Chỉ yêu cầu ghi quyết định layout |
| N12 | Đa ngôn ngữ, RTL ngay từ đầu | checklist PRD/architect | 🟡 | Như E22 |

### B2. Kiến trúc, backend, tính năng phổ biến

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| N13 | Thiết kế API contract cho backend riêng | `/mobile:api-design` | ✅ | |
| N14 | Dùng Firebase/Supabase làm backend | backend-specialist (so sánh trade-off) | 🟡 | Không có hướng dẫn thiết lập, security rules |
| N15 | Đăng nhập OIDC/PKCE, Sign in with Apple, Google | api-design auth, rule 4.8 | ✅ | |
| N16 | App offline-first cho nhân viên hiện trường | database-design (offline sync, conflict) | ✅ | |
| N17 | Chat realtime (WebSocket) | luồng feature chung | 🟡 | Không có hướng dẫn kết nối nền, reconnect |
| N18 | Push notification | luồng feature | 🟡 | Như E14 |
| N19 | Thanh toán hàng vật lý (Stripe, Apple Pay, Google Pay) | luồng feature | 🟡 | Không có hướng dẫn nào |
| N20 | Subscription bằng IAP | luồng feature | 🟡 | Như E21 |
| N21 | Định vị nền, geofencing | research feasibility có nhắc | 🟡 | |
| N22 | Camera, xử lý media, ML on-device | luồng feature | 🟡 | |
| N23 | App đi kèm thiết bị BLE/IoT | research feasibility có nhắc | 🟡 | |
| N24 | Tính năng AI/LLM | luồng feature + security (không nhúng key) | 🟡 | Không có hướng dẫn proxy key, chính sách nội dung AI của store |
| N25 | Widget, Apple Watch, Wear OS | iOS extensions/widgets | 🟡 | Không có Wear OS |
| N26 | Đồng bộ nền định kỳ | agent có nhắc background work | 🟡 | |
| N27 | Phát audio/video chạy nền | luồng feature | 🟡 | |
| N28 | Deep link / universal link | adapter + test cases | ✅ | |
| N29 | Gắn analytics và crash reporting từ đầu | monitor chỉ đọc SDK có sẵn | 🟡 | Không có hướng dẫn tích hợp, upload symbol |
| N30 | Feature flag / remote config | chỉ nhắc tên | 🟡 | |

### B3. Ngành đặc thù và tuân thủ

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| N31 | Fintech bảo mật cao (MASVS-L2, chống jailbreak/root) | `/mobile:security` + MASVS-RESILIENCE | ✅ | |
| N32 | App sức khoẻ (HealthKit, Health Connect, HIPAA) | chỉ nhắc tên | 🟡 | |
| N33 | App cho trẻ em (COPPA, Kids category, Families policy) | PRD đánh dấu rủi ro, chuyển research | 🟡 | |
| N34 | GDPR, consent, chính sách quyền riêng tư | masvs privacy | 🟡 | |
| N35 | App nội bộ doanh nghiệp (MDM, Apple Business Manager, managed Google Play) | không có | ❌ | Deploy chỉ phục vụ store công khai |
| N36 | Phân phối ngoài store chính (Huawei AppGallery, marketplace EU/DMA) | không có | ❌ | |

### B4. Theo stack

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| N37 | Chỉ iOS, SwiftUI | adapter ios-native Tier 1 | ✅ | |
| N38 | Chỉ Android, Compose | adapter android-native Tier 2 | 🟡 | |
| N39 | Flutter | adapter flutter Tier 2 | 🟡 | |
| N40 | Expo managed + EAS Build/Submit | adapter RN, `eas submit` trong deploy | ✅ | |
| N41 | Kotlin/Compose Multiplatform | không có | ❌ | |
| N42 | Monorepo chia sẻ code web và mobile | RN adapter có mục monorepo | 🟡 | Như E07 |
| N43 | White-label nhiều thương hiệu (flavors, schemes) | flavors/schemes được nhắc | 🟡 | Không có quy trình release N biến thể |

### B5. Chất lượng và phát hành lần đầu

| # | Tình huống | Đường đi | Mức | Ghi chú |
|---|---|---|---|---|
| N44 | Chiến lược test + E2E (Detox, Maestro, XCUITest) | `/mobile:test strategy` | ✅ | |
| N45 | Đặt performance budget từ sớm | PRD NFR + performance-audit | ✅ | |
| N46 | Dựng CI/CD từ đầu | không có | ❌ | Như E47 |
| N47 | Lần đầu lên App Store (tài khoản mới, tạo app record, signing, listing) | `/mobile:app-store-preparation` + `/mobile:ios-deployment` | 🟡 | Listing/privacy rất tốt; thiếu bước thiết lập lần đầu (developer account, app record, upload key/certificate) |
| N48 | Tài khoản Google Play cá nhân mới (closed test bắt buộc) | android-deployment: closed-test requirement | ✅ | |
| N49 | Phát beta qua TestFlight | `/mobile:deploy beta ios` | ✅ | |
| N50 | Theo dõi sau launch, ra bản 1.1 | `/mobile:monitor` → `/mobile:release plan` | ✅ | |

**Tổng app mới:** ✅ 19 · 🟡 26 · ❌ 5 → **32 / 50 = 64%**

## C. Kiểm tra tự động

| Kiểm tra | Lệnh | Kết quả |
|---|---|---|
| Cấu trúc + docs | `scripts/validate.sh --no-claude` | PASSED, kể cả 2 check mới `.gitignore` và artefact bị track (shellcheck NOT RUN: chưa cài) |
| Bộ test | `tests/run.sh` | PASSED: 7 file, 253 assertion, 0 lỗi (trước khi sửa: 218) |
| Nhận diện stack | `scripts/detect-platform.sh --target <repo mẫu>` | Trước khi sửa: Expo đúng · KMP thiếu shared · Ionic `none` · MAUI **greenfield (sai)** · monorepo root `none`. Sau khi sửa: Cordova, MAUI, KMP, monorepo đều đúng, có fixture và test |
| Vệ sinh repo | `git ls-files`, `git status` | Trước khi sửa: không có `.gitignore`, `.build/` bị commit, `.DS_Store` ở 8 thư mục. Sau khi sửa: có `.gitignore`, `.build/` đã gỡ khỏi git |

## D. Kết luận mức sẵn sàng release

**Điểm phủ tổng: 73 / 100** sau khi sửa B2–B4 và Đ3 (sau B2–B4: 72; trước đó 69,5). Brownfield 82%, greenfield 64%.

**Đánh giá: CHƯA sẵn sàng release chính thức (1.0). Đủ để chạy pilot nội bộ (0.x beta)** với điều kiện giới hạn phạm vi vào 3 stack Tier 1 (Capacitor, React Native, iOS native). Đã sửa B2–B4; còn B1 và B5.

Điểm mạnh thật sự:
- Bộ khung quy trình rất chặt: cổng duyệt (GI, G1–G8, GS, GM), create-only, dry run, backup/rollback, guard chặn upload/submit/cài package.
- Brownfield an toàn: không sửa file có sẵn, giữ `CLAUDE.md`/`AGENTS.md`, đã có test tự động.
- Release/vận hành và nâng cấp (migrate, maintain) là phần đầy đủ nhất.

Điểm yếu mang tính hệ thống:
- **Chưa từng chạy thật.** Cả 100 tình huống chỉ đúng trên giấy; đây là rủi ro lớn nhất.
- Phần "tính năng phổ biến" (push, IAP, thanh toán, i18n, analytics, realtime, background) chủ yếu dựa vào luồng chung, nên greenfield có nhiều 🟡.
- Flutter và Android native mới ở Tier 2.

### Blocker trước khi pilot

| # | Vấn đề | Bằng chứng | Hướng sửa | Trạng thái |
|---|---|---|---|---|
| B1 | Chưa chạy skill nào trong phiên Claude Code thật | VALIDATION-REPORT mục "Not validated" | Chạy smoke test 10 tình huống: E01, E12, E13, E15, E29, E40, E48, N01, N04, N06 | Còn mở |
| B2 | Nhận diện sai stack không hỗ trợ | MAUI → greenfield; Cordova → `none` | Thêm bước nhận diện "unsupported/legacy"; có source code thì không bao giờ gợi ý greenfield | **Đã sửa**: khoá `unsupported:` và `monorepo:`, 4 fixture mới, `test-detect-platform.sh` 57/57 |
| B3 | Luồng OTA bị kẹt | adapter RN ghi "chỉ qua deploy" nhưng deploy không có lệnh OTA (guard chỉ hỏi xác nhận `eas update`, không chặn: nhận định "guard chặn" ở bản trước là sai) | Thêm `ota` vào `/mobile:deploy` với gate G8 | **Đã sửa**: `/mobile:deploy ota`, reference `ota.md`, bảng OTA trong RELEASE-STATUS/HISTORY, bước OTA trong hotfix, mục live update cho Capacitor, 4 test guard mới |
| B4 | Vệ sinh repo | không có `.gitignore`, `.build/` đã commit | Thêm `.gitignore`, bỏ track `.build/`; thêm kiểm tra vào `validate.sh` | **Đã sửa** |
| B5 | Không cài được qua marketplace | README dùng `<owner>` | Chốt GitHub owner | Còn mở (cần bạn quyết định) |

### Nên làm trước 1.0

1. Skill CI/CD mới (ví dụ tên `ci`) thiết kế pipeline (GitHub Actions, fastlane, EAS Build, Xcode Cloud) theo safety rule, secret chỉ ghi tên (E47, N46).
2. Hướng dẫn làm việc nhóm: cấp ID không trùng, quy ước merge `tracking/` (E28).
3. Nâng Flutter và Android native lên Tier 1 (E05, E06, N38, N39).
4. Thiết lập phát hành lần đầu: developer account, app record, upload key/certificate (N47).
5. Playbook tính năng phổ biến: push, IAP/subscription, thanh toán, i18n, analytics/crash, feature flag (khoảng 15 ô 🟡).
6. Đầu vào thiết kế từ Figma (N09).
7. Phân phối doanh nghiệp và store thay thế (N35, N36); ghi rõ KMP/MAUI nằm ngoài phạm vi (E08, E10, N41). Detector đã báo chúng là `unsupported`.
8. Chạy shellcheck và test trên Linux.

Nếu xong B1, B5 và mục 1–5, ước tính điểm phủ lên khoảng 85%; khi đó có thể cân nhắc 1.0.

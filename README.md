# hyperos-push-fix

Bộ script adb để chẩn đoán và sửa lỗi **mất thông báo hoặc thông báo đến chậm** trên điện thoại Xiaomi, Redmi, POCO chạy **HyperOS hoặc MIUI bản Trung Quốc** (ROM CN). Không cần root.

Đã thử trên Redmi Note 13 5G, HyperOS 3.0 (Android 15), ROM CN có cài Google Play Services.

## Vì sao ROM Trung Quốc hay mất thông báo

Các app như Messenger, Telegram, MoMo, app ngân hàng nhận thông báo qua **Firebase Cloud Messaging (FCM)** của Google. Khi có tin mới, Google Play Services nhận push rồi "đánh thức" app để app hiện thông báo. Trên ROM CN, bước đánh thức này bị chặn ở nhiều tầng:

| Tầng chặn | Dấu hiệu trong log | Script có sửa được không |
|---|---|---|
| **Tự khởi chạy (Autostart)** của MIUI, appop `10008` | `Unable to launch app ... process is not permitted to auto start` | Có |
| **Greezer**, cơ chế đóng băng app của HyperOS | `Greezer Denial ... c2dm.intent.RECEIVE ... need cached broadcast` | Một phần (xem bên dưới) |
| **Hạn chế chạy nền** của Android, appop `RUN_ANY_IN_BACKGROUND` | app bị chặn khi ở nền | Có |
| **Doze** khi tắt màn hình lâu | push ưu tiên NORMAL bị giữ lại | Có (whitelist) |
| **lmkd** tắt app vì thiếu RAM | `killinfo: [pid,<package>,...]` ngay sau khi push khởi động app | Không (xem phần Hạn chế) |
| **Không có Google Play Services** | `diagnose.sh` báo GMS NOT installed | Không, phải cài GMS |

## Yêu cầu

1. Máy tính có `adb`. Trên macOS: `brew install --cask android-platform-tools`
2. Trên điện thoại: bật **Tùy chọn nhà phát triển**, bật **USB debugging**. Nên bật thêm **USB debugging (Security settings)** (cần tài khoản Mi và SIM).
3. Cắm cáp truyền dữ liệu, chọn chế độ **Truyền tệp**, bấm **Cho phép** khi máy hỏi.
4. Kiểm tra: `adb devices` phải hiện thiết bị ở trạng thái `device`.

## Cách dùng

```sh
git clone <repo-url> && cd hyperos-push-fix

# 1. Chẩn đoán: xem push có về không, app nào bị chặn, bị chặn ở tầng nào
./diagnose.sh                        # dùng danh sách trong apps.txt
./diagnose.sh com.facebook.orca      # hoặc chỉ định app

# 2. Sửa: cho phép tự khởi chạy, chạy nền, whitelist Doze
./fix.sh                             # áp dụng cho apps.txt
./fix.sh com.zing.zalo org.telegram.messenger

# 3. Hoàn tác về mặc định của ROM
./fix.sh --revert com.zing.zalo
```

Sửa `apps.txt` để chọn app của bạn. Lấy tên package bằng `adb shell pm list packages -3`.

### Chỉ nhận thông báo giao dịch, tắt khuyến mãi

Nhiều app ngân hàng chia thông báo thành các kênh (notification channel) riêng, ví dụ "OTT Tài chính" và "OTT Khuyến mãi". Có thể tắt kênh khuyến mãi mà vẫn nhận thông báo chuyển khoản.

```sh
./channels.sh com.VCB               # liệt kê kênh và trạng thái bật/tắt
./channels.sh --open com.VCB        # mở trang Thông báo của app trên điện thoại
```

Android không cho adb tắt kênh của app khác, nên bạn phải tự gạt công tắc sau khi trang được mở.

Kênh đã thấy trên một số app phổ biến ở Việt Nam (có thể thay đổi theo phiên bản app):

| App | Nên tắt | Giữ bật |
|---|---|---|
| VCB Digibank, VNPay | `promotion2` (OTT Khuyến mãi) | `finance` (OTT Tài chính) |
| TPBank | `Insider Default Channel` (marketing) | `sound_channel` |
| Grab | `Offers From Grab`, `Feedback` | `Transaction`, chat, chuyến đi |
| Xanh SM | `fcm_fallback_notification_channel`, `ct_fallback...` | `gsm.user.channel*` (đơn hàng) |
| MoMo, MB Bank | Chỉ có 1 kênh, không tách được. Tắt khuyến mãi trong cài đặt của app | |

## Hạn chế đã biết

1. **Greezer vẫn đóng băng app.** Lệnh `cmd greezer unmonitor <uid>` **không** ngăn được việc đóng băng (đã kiểm chứng: app vẫn bị `FZ` sau khi chạy lệnh). Thông báo vẫn đến được trong đa số trường hợp vì Greezer tự rã đông app khi có push (`THAW ... reason: broadcast`), và vì Autostart đã bật nên app đã chết sẽ được khởi động lại.
2. **lmkd tắt app ngay sau khi push khởi động nó.** Trên máy ít RAM trống, app nặng như Messenger có thể bị tắt trong vòng 1 giây sau khi được đánh thức. Thông báo khi đó chỉ hiện lúc bạn mở màn hình. Cách giảm: **khóa app trong màn hình Đa nhiệm** (mở Đa nhiệm, nhấn giữ thẻ app, chọn biểu tượng khóa), đóng bớt app nặng, hoặc dùng bản Lite.
3. **HyperOS có thể tự đặt lại cài đặt.** Đã gặp trường hợp `RUN_ANY_IN_BACKGROUND` của một app bị hệ thống đổi lại thành `ignore`. Chạy `./diagnose.sh` định kỳ, thấy cột nào khác `allow` thì chạy lại `./fix.sh`.
4. **Standby bucket** có thể bị hệ thống đổi lại sau một thời gian. Autostart, chạy nền và whitelist Doze vẫn giữ sau khi khởi động lại máy.
5. Chưa kiểm chứng trong Doze sâu (tắt màn hình qua đêm).

## Script làm gì trên máy

`device/unfreeze-notify.sh` chạy trên điện thoại qua `adb shell` và chỉ dùng lệnh shell công khai của Android:

```sh
appops set <pkg> 10008 allow                  # MIUI autostart
appops set <pkg> RUN_ANY_IN_BACKGROUND allow
appops set <pkg> RUN_IN_BACKGROUND allow
dumpsys deviceidle whitelist +<pkg>
am set-standby-bucket <pkg> active
```

`device/revert-notify.sh` chỉ hoàn tác đúng các mục trên: tắt Autostart (mặc định của MIUI), trả quyền chạy nền về mặc định, xóa khỏi whitelist Doze. Các quyền khác của app được giữ nguyên.

## Lưu ý pháp lý và an toàn

1. Dự án không liên kết với Xiaomi, Google hay bất kỳ ngân hàng hoặc ví điện tử nào. Tên app chỉ dùng để mô tả.
2. Script **không** root máy, không mở khóa bootloader, không can thiệp hay vượt qua cơ chế bảo mật của app ngân hàng. Script chỉ đổi cài đặt pin và quyền chạy nền mà người dùng vốn tự chỉnh được trong Cài đặt.
3. Cho app chạy nền nhiều hơn sẽ **tốn pin hơn**. Chỉ thêm app thật sự cần thông báo tức thời.
4. Một số app ngân hàng có thể từ chối chạy khi đang bật Tùy chọn nhà phát triển hoặc USB debugging. Tắt đi sau khi chạy xong script nếu gặp trường hợp này. Các cài đặt đã áp dụng vẫn giữ.
5. Dùng trên thiết bị của chính bạn. Tự chịu trách nhiệm khi sử dụng.

## Giấy phép

MIT

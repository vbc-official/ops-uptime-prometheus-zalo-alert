---
name: ops-uptime-prometheus-zalo-alert
description: >-
  Kích hoạt khi: Website sập hoặc ổ cứng VPS đầy nhưng đội kỹ thuật chỉ biết khi khách hàng gọi điện phản ánh. Xây dựng hệ thống giám sát toàn diện cho hạ tầng VPS và ứng dụng web: theo dõi CPU, RAM, ổ đĩa bằng Node Exporter + Prometheus + Grafana, giám sát Uptime từ bên ngoài bằng Uptime Kuma/Blackbox Exporter và bắn cảnh báo tức thì về Telegram hoặc Zalo. Đầu ra: Uptime Kuma đang theo dõi toàn bộ tên miền/API chính và đã kết nối Telegram/Zalo.
---

# Thiết lập giám sát Uptime, Prometheus/Grafana và cảnh báo về Zalo/Telegram

> **Nhóm chuyên môn:** Hạ tầng Cloud, VPS, DevOps & SecOps | **Repository:** `vbc-official/ops-uptime-prometheus-zalo-alert`

## 1. Khi nào kích hoạt
- Website sập hoặc ổ cứng VPS đầy nhưng đội kỹ thuật chỉ biết khi khách hàng gọi điện phản ánh.
- Cần biểu đồ trực quan theo dõi xu hướng tiêu thụ RAM, CPU, băng thông và thời gian phản hồi API theo ngày/tháng.
- Muốn nhận cảnh báo tự động về nhóm Telegram hoặc Zalo OA/Webhook ngay khi dịch vụ gặp sự cố hoặc sắp hết dung lượng đĩa.

## 2. Căn cứ pháp lý & Chuẩn nghiệp vụ
- Google SRE Book (Monitoring Distributed Systems & Practical Alerting): phân biệt triệu chứng (Symptom - web chậm/lỗi) và nguyên nhân (Cause - đầy đĩa/CPU cao).
- Four Golden Signals trong giám sát hệ thống: Latency (độ trễ), Traffic (lưu lượng), Errors (tỷ lệ lỗi), Saturation (mức bão hòa tài nguyên).
- Nguyên tắc Alert Fatigue Prevention: chỉ cảnh báo những sự cố cần hành động ngay, có ngưỡng thời gian duy trì (for: 2m) để tránh báo giả.

## 3. Dữ liệu đầu vào cần thu thập
| Thông tin cần có | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Danh sách máy chủ & Endpoint cần giám sát** | IP các VPS cần cài Node Exporter và danh sách URL HTTP/HTTPS cần kiểm tra Uptime. |
| **Ngưỡng cảnh báo tài nguyên** | Ví dụ CPU > 85% trong 5 phút, RAM > 90%, Disk > 80%, HTTP trả khác 200 hoặc độ trễ > 2000ms. |
| **Kênh nhận thông báo** | Telegram Bot Token + Chat ID của nhóm trực sự cố, hoặc Zalo OA/Webhook cầu nối. |
| **Máy chủ đặt hệ thống giám sát** | Khuyến nghị đặt trên một VPS độc lập nhỏ để khi VPS chính sập vẫn gửi được cảnh báo. |

## 4. Quy trình thực hiện từng bước
### Bước 1: Triển khai Uptime Kuma kiểm tra sức khỏe từ bên ngoài
  - Chạy Uptime Kuma bằng Docker trên một node riêng biệt (hoặc dùng thêm dịch vụ bên ngoài) để kiểm tra HTTP(s), TCP port và từ khóa trên trang web mỗi 60 giây.
  - Kết nối trực tiếp Uptime Kuma với Telegram Bot hoặc Webhook gửi sang Zalo để báo ngay khi dịch vụ Down/Up.

### Bước 2: Cài đặt Node Exporter trên các VPS mục tiêu
  - Cài đặt prometheus-node-exporter (hoặc container prom/node-exporter) lắng nghe trên cổng 9100.
  - Chỉ mở cổng 9100 cho IP của máy chủ Prometheus (hoặc qua mạng nội bộ WireGuard/Tailscale), tuyệt đối không mở công khai ra Internet.

### Bước 3: Cấu hình Prometheus, Alertmanager và Grafana
  - Cấu hình prometheus.yml để thu thập (scrape) dữ liệu từ Node Exporter mỗi 15-30 giây với thời gian lưu trữ (--storage.tsdb.retention.time=30d).
  - Nhập Dashboard chuẩn (như ID 1860 - Node Exporter Full) vào Grafana và bảo vệ Grafana sau Reverse Proxy HTTPS.

### Bước 4: Thiết lập quy tắc cảnh báo (Alert Rules) và định tuyến Zalo/Telegram
  - Viết file alert.rules.yml cho các điều kiện quan trọng: InstanceDown (for: 1m), DiskSpaceLow > 80% (for: 5m), HighMemoryUsage > 90% (for: 5m).
  - Cấu hình Alertmanager gửi trực tiếp tới Telegram Bot API hoặc qua một webhook bridge nhỏ để chuyển tiếp nội dung cảnh báo tới Zalo.

### Bước 5: Kiểm thử cảnh báo giả lập (Alert Firing Test)
  - Tạm dừng một tiến trình thử nghiệm hoặc tạo file kiểm tra ngưỡng để xác nhận Alertmanager chuyển trạng thái sang FIRING.
  - Kiểm tra tin nhắn đổ về đúng nhóm Telegram/Zalo với đầy đủ tên server, mức độ nghiêm trọng và trạng thái RESOLVED khi khôi phục.

## 5. Công thức & Quy tắc kiểm soát
- Quy tắc Độc lập Giám sát: Hệ thống giám sát và cảnh báo KHÔNG nên nằm chung trên duy nhất một VPS đang chạy ứng dụng chính.
- Công thức chống báo giả: luôn gắn điều kiện duy trì thời gian (for: 2m đến 5m) cho các cảnh báo CPU/RAM tăng đột biến ngắn hạn.
- Không công khai cổng 9100 (Node Exporter) và 9090 (Prometheus) ra 0.0.0.0.

## 6. Lỗi thường gặp & Checklist nghiệm thu
### Lỗi thực tế cần tránh
- [!] Đặt hệ thống gửi cảnh báo trên chính VPS chạy web; khi VPS đó bị treo cứng hoặc mất mạng, không có cảnh báo nào được gửi đi.
- [!] Cài quá nhiều cảnh báo nhạy cảm (ví dụ CPU > 70% trong 10 giây) khiến nhóm chat bị spam hàng trăm tin nhắn mỗi ngày và kỹ sư bỏ qua cảnh báo thật.
- [!] Để lộ cổng Prometheus/Node Exporter ra Internet làm lộ thông tin cấu hình hệ thống.

### Checklist đầu ra bắt buộc
- [ ] Uptime Kuma đang theo dõi toàn bộ tên miền/API chính và đã kết nối Telegram/Zalo.
- [ ] Prometheus + Alertmanager + Grafana hoạt động ổn định với Dashboard Node Exporter.
- [ ] Bộ quy tắc cảnh báo (Disk, RAM, CPU, InstanceDown) đã kiểm thử FIRING và RESOLVED thành công.
- [ ] Cổng 9100/9090 được bảo vệ chỉ cho phép IP giám sát hoặc mạng VPN.

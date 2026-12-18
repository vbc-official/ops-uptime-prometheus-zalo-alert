#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="434"
SKILL_SLUG="ops-uptime-prometheus-zalo-alert"
REPO_URL="https://github.com/vbc-official/ops-uptime-prometheus-zalo-alert.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Danh sách máy chủ & Endpoint cần giám sát" "IP các VPS cần cài Node Exporter và danh sách URL HTTP/HTTPS cần kiểm tra Uptime."
  printf '  - %s: %s\n' "Ngưỡng cảnh báo tài nguyên" "Ví dụ CPU > 85% trong 5 phút, RAM > 90%, Disk > 80%, HTTP trả khác 200 hoặc độ trễ > 2000ms."
  printf '  - %s: %s\n' "Kênh nhận thông báo" "Telegram Bot Token + Chat ID của nhóm trực sự cố, hoặc Zalo OA/Webhook cầu nối."
  printf '  - %s: %s\n' "Máy chủ đặt hệ thống giám sát" "Khuyến nghị đặt trên một VPS độc lập nhỏ để khi VPS chính sập vẫn gửi được cảnh báo."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Uptime Kuma đang theo dõi toàn bộ tên miền/API chính và đã kết nối Telegram/Zalo."
  printf '%s\n' "2. [ ] Prometheus + Alertmanager + Grafana hoạt động ổn định với Dashboard Node Exporter."
  printf '%s\n' "3. [ ] Bộ quy tắc cảnh báo (Disk, RAM, CPU, InstanceDown) đã kiểm thử FIRING và RESOLVED thành công."
  printf '%s\n' "4. [ ] Cổng 9100/9090 được bảo vệ chỉ cho phép IP giám sát hoặc mạng VPN."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Triển khai Uptime Kuma kiểm tra sức khỏe từ bên ngoài"
  printf '   - %s\n' "Chạy Uptime Kuma bằng Docker trên một node riêng biệt (hoặc dùng thêm dịch vụ bên ngoài) để kiểm tra HTTP(s), TCP port và từ khóa trên trang web mỗi 60 giây."
  printf '   - %s\n' "Kết nối trực tiếp Uptime Kuma với Telegram Bot hoặc Webhook gửi sang Zalo để báo ngay khi dịch vụ Down/Up."
  printf '%s\n' "2. Cài đặt Node Exporter trên các VPS mục tiêu"
  printf '   - %s\n' "Cài đặt prometheus-node-exporter (hoặc container prom/node-exporter) lắng nghe trên cổng 9100."
  printf '   - %s\n' "Chỉ mở cổng 9100 cho IP của máy chủ Prometheus (hoặc qua mạng nội bộ WireGuard/Tailscale), tuyệt đối không mở công khai ra Internet."
  printf '%s\n' "3. Cấu hình Prometheus, Alertmanager và Grafana"
  printf '   - %s\n' "Cấu hình prometheus.yml để thu thập (scrape) dữ liệu từ Node Exporter mỗi 15-30 giây với thời gian lưu trữ (--storage.tsdb.retention.time=30d)."
  printf '   - %s\n' "Nhập Dashboard chuẩn (như ID 1860 - Node Exporter Full) vào Grafana và bảo vệ Grafana sau Reverse Proxy HTTPS."
  printf '%s\n' "4. Thiết lập quy tắc cảnh báo (Alert Rules) và định tuyến Zalo/Telegram"
  printf '   - %s\n' "Viết file alert.rules.yml cho các điều kiện quan trọng: InstanceDown (for: 1m), DiskSpaceLow > 80% (for: 5m), HighMemoryUsage > 90% (for: 5m)."
  printf '   - %s\n' "Cấu hình Alertmanager gửi trực tiếp tới Telegram Bot API hoặc qua một webhook bridge nhỏ để chuyển tiếp nội dung cảnh báo tới Zalo."
  printf '%s\n' "5. Kiểm thử cảnh báo giả lập (Alert Firing Test)"
  printf '   - %s\n' "Tạm dừng một tiến trình thử nghiệm hoặc tạo file kiểm tra ngưỡng để xác nhận Alertmanager chuyển trạng thái sang FIRING."
  printf '   - %s\n' "Kiểm tra tin nhắn đổ về đúng nhóm Telegram/Zalo với đầy đủ tên server, mức độ nghiêm trọng và trạng thái RESOLVED khi khôi phục."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Quy tắc Độc lập Giám sát: Hệ thống giám sát và cảnh báo KHÔNG nên nằm chung trên duy nhất một VPS đang chạy ứng dụng chính."
  printf '  * %s\n' "Công thức chống báo giả: luôn gắn điều kiện duy trì thời gian (for: 2m đến 5m) cho các cảnh báo CPU/RAM tăng đột biến ngắn hạn."
  printf '  * %s\n' "Không công khai cổng 9100 (Node Exporter) và 9090 (Prometheus) ra 0.0.0.0."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac

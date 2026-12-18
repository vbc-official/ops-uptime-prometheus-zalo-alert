#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
  "id": "434",
  "slug": "ops-uptime-prometheus-zalo-alert",
  "title": "Thiết lập giám sát Uptime, Prometheus/Grafana và cảnh báo về Zalo/Telegram",
  "description": "Xây dựng hệ thống giám sát toàn diện cho hạ tầng VPS và ứng dụng web: theo dõi CPU, RAM, ổ đĩa bằng Node Exporter + Prometheus + Grafana, giám sát Uptime từ bên ngoài bằng Uptime Kuma/Blackbox Exporter và bắn cảnh báo tức thì về Telegram hoặc Zalo.",
  "category": "Hạ tầng Cloud, VPS, DevOps & SecOps",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Danh sách máy chủ & Endpoint cần giám sát",
      "detail": "IP các VPS cần cài Node Exporter và danh sách URL HTTP/HTTPS cần kiểm tra Uptime."
    },
    {
      "field": "Ngưỡng cảnh báo tài nguyên",
      "detail": "Ví dụ CPU > 85% trong 5 phút, RAM > 90%, Disk > 80%, HTTP trả khác 200 hoặc độ trễ > 2000ms."
    },
    {
      "field": "Kênh nhận thông báo",
      "detail": "Telegram Bot Token + Chat ID của nhóm trực sự cố, hoặc Zalo OA/Webhook cầu nối."
    },
    {
      "field": "Máy chủ đặt hệ thống giám sát",
      "detail": "Khuyến nghị đặt trên một VPS độc lập nhỏ để khi VPS chính sập vẫn gửi được cảnh báo."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Triển khai Uptime Kuma kiểm tra sức khỏe từ bên ngoài",
      "actions": [
        "Chạy Uptime Kuma bằng Docker trên một node riêng biệt (hoặc dùng thêm dịch vụ bên ngoài) để kiểm tra HTTP(s), TCP port và từ khóa trên trang web mỗi 60 giây.",
        "Kết nối trực tiếp Uptime Kuma với Telegram Bot hoặc Webhook gửi sang Zalo để báo ngay khi dịch vụ Down/Up."
      ]
    },
    {
      "stepTitle": "Cài đặt Node Exporter trên các VPS mục tiêu",
      "actions": [
        "Cài đặt prometheus-node-exporter (hoặc container prom/node-exporter) lắng nghe trên cổng 9100.",
        "Chỉ mở cổng 9100 cho IP của máy chủ Prometheus (hoặc qua mạng nội bộ WireGuard/Tailscale), tuyệt đối không mở công khai ra Internet."
      ]
    },
    {
      "stepTitle": "Cấu hình Prometheus, Alertmanager và Grafana",
      "actions": [
        "Cấu hình prometheus.yml để thu thập (scrape) dữ liệu từ Node Exporter mỗi 15-30 giây với thời gian lưu trữ (--storage.tsdb.retention.time=30d).",
        "Nhập Dashboard chuẩn (như ID 1860 - Node Exporter Full) vào Grafana và bảo vệ Grafana sau Reverse Proxy HTTPS."
      ]
    },
    {
      "stepTitle": "Thiết lập quy tắc cảnh báo (Alert Rules) và định tuyến Zalo/Telegram",
      "actions": [
        "Viết file alert.rules.yml cho các điều kiện quan trọng: InstanceDown (for: 1m), DiskSpaceLow > 80% (for: 5m), HighMemoryUsage > 90% (for: 5m).",
        "Cấu hình Alertmanager gửi trực tiếp tới Telegram Bot API hoặc qua một webhook bridge nhỏ để chuyển tiếp nội dung cảnh báo tới Zalo."
      ]
    },
    {
      "stepTitle": "Kiểm thử cảnh báo giả lập (Alert Firing Test)",
      "actions": [
        "Tạm dừng một tiến trình thử nghiệm hoặc tạo file kiểm tra ngưỡng để xác nhận Alertmanager chuyển trạng thái sang FIRING.",
        "Kiểm tra tin nhắn đổ về đúng nhóm Telegram/Zalo với đầy đủ tên server, mức độ nghiêm trọng và trạng thái RESOLVED khi khôi phục."
      ]
    }
  ],
  "rules": [
    "Quy tắc Độc lập Giám sát: Hệ thống giám sát và cảnh báo KHÔNG nên nằm chung trên duy nhất một VPS đang chạy ứng dụng chính.",
    "Công thức chống báo giả: luôn gắn điều kiện duy trì thời gian (for: 2m đến 5m) cho các cảnh báo CPU/RAM tăng đột biến ngắn hạn.",
    "Không công khai cổng 9100 (Node Exporter) và 9090 (Prometheus) ra 0.0.0.0."
  ],
  "pitfalls": [
    "Đặt hệ thống gửi cảnh báo trên chính VPS chạy web; khi VPS đó bị treo cứng hoặc mất mạng, không có cảnh báo nào được gửi đi.",
    "Cài quá nhiều cảnh báo nhạy cảm (ví dụ CPU > 70% trong 10 giây) khiến nhóm chat bị spam hàng trăm tin nhắn mỗi ngày và kỹ sư bỏ qua cảnh báo thật.",
    "Để lộ cổng Prometheus/Node Exporter ra Internet làm lộ thông tin cấu hình hệ thống."
  ],
  "checklist": [
    "Uptime Kuma đang theo dõi toàn bộ tên miền/API chính và đã kết nối Telegram/Zalo.",
    "Prometheus + Alertmanager + Grafana hoạt động ổn định với Dashboard Node Exporter.",
    "Bộ quy tắc cảnh báo (Disk, RAM, CPU, InstanceDown) đã kiểm thử FIRING và RESOLVED thành công.",
    "Cổng 9100/9090 được bảo vệ chỉ cho phép IP giám sát hoặc mạng VPN."
  ]
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };

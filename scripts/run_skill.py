#!/usr/bin/env python3
"""Python runner and input validator for ops-uptime-prometheus-zalo-alert."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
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
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())

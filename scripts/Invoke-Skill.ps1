<#
.SYNOPSIS
PowerShell runner for standalone skill repository ops-uptime-prometheus-zalo-alert.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/ops-uptime-prometheus-zalo-alert'
)

$ErrorActionPreference = 'Stop'
$SkillId = '434'
$SkillSlug = 'ops-uptime-prometheus-zalo-alert'
$RepoUrl = 'https://github.com/vbc-official/ops-uptime-prometheus-zalo-alert.git'

$RequiredInputs = @(
    @{ Field = 'Danh sách máy chủ & Endpoint cần giám sát'; Detail = 'IP các VPS cần cài Node Exporter và danh sách URL HTTP/HTTPS cần kiểm tra Uptime.' },
    @{ Field = 'Ngưỡng cảnh báo tài nguyên'; Detail = 'Ví dụ CPU > 85% trong 5 phút, RAM > 90%, Disk > 80%, HTTP trả khác 200 hoặc độ trễ > 2000ms.' },
    @{ Field = 'Kênh nhận thông báo'; Detail = 'Telegram Bot Token + Chat ID của nhóm trực sự cố, hoặc Zalo OA/Webhook cầu nối.' },
    @{ Field = 'Máy chủ đặt hệ thống giám sát'; Detail = 'Khuyến nghị đặt trên một VPS độc lập nhỏ để khi VPS chính sập vẫn gửi được cảnh báo.' }
)
$Checklist = @(
    'Uptime Kuma đang theo dõi toàn bộ tên miền/API chính và đã kết nối Telegram/Zalo.',
    'Prometheus + Alertmanager + Grafana hoạt động ổn định với Dashboard Node Exporter.',
    'Bộ quy tắc cảnh báo (Disk, RAM, CPU, InstanceDown) đã kiểm thử FIRING và RESOLVED thành công.',
    'Cổng 9100/9090 được bảo vệ chỉ cho phép IP giám sát hoặc mạng VPN.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Thiết lập giám sát Uptime, Prometheus/Grafana và cảnh báo về Zalo/Telegram'
            Category = 'Hạ tầng Cloud, VPS, DevOps & SecOps'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}

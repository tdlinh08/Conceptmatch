# Chạy app trên điện thoại/máy ảo Android mà không cần biết IP máy tính.
# Cách dùng (trong thư mục mobile_app):  .\run_app.ps1
# Truyền thêm tham số cho flutter run nếu cần, ví dụ: .\run_app.ps1 -d emulator-5554

$adb = "adb"
if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
    $adb = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
}

& $adb reverse tcp:3000 tcp:3000
if ($LASTEXITCODE -ne 0) {
    Write-Host "Không chạy được adb reverse. Kiểm tra điện thoại đã cắm USB và bật Gỡ lỗi USB chưa." -ForegroundColor Red
    exit 1
}
Write-Host "Đã chuyển localhost:3000 trên điện thoại -> máy tính" -ForegroundColor Green

flutter run @args
# Скрипт для экспорта политик безопасности
# Требует запуска от имени администратора

$OutputFile = "secpol.txt"

Write-Host "`nЭкспорт политик безопасности..." -ForegroundColor Cyan

# Экспорт политик
secedit /export /cfg secpol.cfg | Out-Null

# Чтение содержимого
$content = Get-Content secpol.cfg -Encoding Unicode

# Создание отчета
$report = "ОТЧЕТ О ПОЛИТИКАХ БЕЗОПАСНОСТИ`n"
$report += "=" * 50 + "`n"
$report += "Компьютер: $env:COMPUTERNAME`n"
$report += "Дата: $(Get-Date -Format 'dd.MM.yyyy HH:mm:ss')`n"
$report += "Пользователь: $env:USERNAME`n"
$report += "=" * 50 + "`n`n"

# Политики паролей
$report += "ПОЛИТИКИ ПАРОЛЕЙ:`n`n"
foreach ($line in $content) {
    if ($line -match 'MinimumPasswordLength|PasswordComplexity|MaximumPasswordAge|MinimumPasswordAge|PasswordHistorySize') {
        $report += "$line`n"
    }
}

# Полная конфигурация
$report += "`n`nПОЛНАЯ КОНФИГУРАЦИЯ:`n`n"
$report += $content -join "`n"

# Сохранение
$report | Out-File -FilePath $OutputFile -Encoding UTF8

# Удаление временного файла
Remove-Item secpol.cfg -Force

Write-Host "Успешно! Результаты в файле: $OutputFile" -ForegroundColor Green

# Показать основные политики
Write-Host "`nОсновные политики:" -ForegroundColor Yellow
net accounts

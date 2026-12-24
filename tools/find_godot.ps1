# Returns the path of the installed Godot 4 console executable. Override with $env:GODOT.
if ($env:GODOT) { return $env:GODOT }
$found = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "GodotEngine*" -Directory -ErrorAction SilentlyContinue |
    ForEach-Object { Get-ChildItem $_.FullName -Recurse -Filter "*_console.exe" } | Sort-Object Name -Descending | Select-Object -First 1
if (-not $found) { throw "Godot 4.7 not found. Install it or set GODOT to the executable path." }
return $found.FullName

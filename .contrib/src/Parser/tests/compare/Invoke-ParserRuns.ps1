#Requires -Version 7.4
<#
.SYNOPSIS
Build both Windows x64 Parsers, then parse one release flavor twice per runtime and mode.
.DESCRIPTION
Use a full checkout and a new output directory. Each process gets its own copy
of the data and an empty db. The returned trees can be merged by flavor for the
Lua 5.1 checks. No release packaging or updates to the bundled tools take place.
#>
[CmdletBinding()]
param(
	[Parameter(Mandatory)][string] $Flavor,
	[Parameter(Mandatory)][string] $OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64') {
	throw 'Run the comparison in Windows x64 PowerShell 7.'
}

# The keys are output directories, not the display names used by Release.yml.
$configs = @{
	Standard = 'standard/.config/retail/retail.config'
	Vanilla = 'standard/.config/classic/01 - Classic Era.config'
	VanillaSOD = 'season of discovery/.config/season of discovery.config'
	TBC = 'standard/.config/classic/02 - TBC.config'
	Wrath = 'standard/.config/classic/03 - Wrath.config'
	Cata = 'standard/.config/classic/04 - Cataclysm.config'
	Mists = 'standard/.config/classic/05 - Mists of Pandaria.config'
	Camelot = 'forever/.config/forever.config'
}
if ($Flavor -cnotin $configs.Keys) { throw "Unknown release flavor: $Flavor" }
$root = (Resolve-Path "$PSScriptRoot/../../../../..").ProviderPath
# A manual Windows run must be traceable to the same checkout as a CI run.
$commit = git -C $root rev-parse HEAD
if ($LASTEXITCODE -ne 0 -or ($env:GITHUB_SHA -and $commit -cne $env:GITHUB_SHA)) {
	throw 'Expected a checkout of the commit under test.'
}
$source = Join-Path $root '.contrib/.db'
$project = Join-Path $root '.contrib/src/Parser/Parser.csproj'
$result = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
if (Test-Path -LiteralPath $result) { throw "Use a fresh output directory: $result" }
$config = 'config=../.db/' + $configs[$Flavor]
$simplify = 'baseconfig=../.db/standard/.config/options/simplify.config'
$release = [IO.File]::ReadAllText((Join-Path $root '.github/workflows/Release.yml'))
if (!$release.Contains($config) -or !$release.Contains($simplify)) {
	throw 'The comparison arguments no longer match Release.yml.'
}

# Hash actual input bytes, including ignored files created during a parse.
# Parser can write shared ID assignments as well as its normal db output.
function Get-InputHashes([string] $Directory) {
	$files = @{}
	foreach ($file in [IO.Directory]::EnumerateFiles($Directory, '*', 'AllDirectories')) {
		$key = [IO.Path]::GetRelativePath($Directory, $file).Replace('\', '/')
		$stream = [IO.File]::OpenRead($file)
		try { $files[$key] = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream)) }
		finally { $stream.Dispose() }
	}
	return $files
}

# Start the selected executable by absolute path so each loads its own DLLs.
# The working directory controls ../.db and ../../db independently of the EXE.
function Invoke-Parse([string] $Runtime, [string] $Mode, [int] $Attempt) {
	$exe = Join-Path $tools[$Runtime] 'Parser.exe'
	$target = Join-Path $result "$Mode/$Runtime-$Attempt"
	$report = Join-Path $target 'reports'
	[void][IO.Directory]::CreateDirectory($report)
	$work = [IO.Directory]::CreateTempSubdirectory('att-parse-').FullName
	$process = $null
	try {
		$cwd = [IO.Directory]::CreateDirectory("$work/.contrib/.tools").FullName
		$data = Join-Path $work '.contrib/.db'
		Copy-Item -LiteralPath $source -Destination $data -Recurse -Force
		$start = [Diagnostics.ProcessStartInfo]::new($exe)
		$start.UseShellExecute = $false
		$start.WorkingDirectory = $cwd
		$start.RedirectStandardOutput = $true
		$start.RedirectStandardError = $true
		$start.ArgumentList.Add('auto')
		if ($Mode -eq 'simplify') { $start.ArgumentList.Add($simplify) }
		$start.ArgumentList.Add($config)
		Write-Host "Parsing $Flavor / $Mode / $Runtime / $Attempt"
		$started = [DateTime]::UtcNow
		$clock = [Diagnostics.Stopwatch]::StartNew()
		$process = [Diagnostics.Process]::Start($start)
		$stdout = $process.StandardOutput.ReadToEndAsync()
		$stderr = $process.StandardError.ReadToEndAsync()
		$peak = 0L
		# Match the per-flavor Release timeout. Sample the high-water mark
		# while the process still exists. Memory is diagnostic only.
		while (!$process.WaitForExit(500)) {
			if ($clock.Elapsed.TotalMinutes -ge 5) {
				$process.Kill($true)
				$process.WaitForExit()
				break
			}
			$process.Refresh()
			try { $peak = [Math]::Max($peak, $process.PeakWorkingSet64) }
			catch [InvalidOperationException] { if (!$process.HasExited) { throw } }
		}
		$clock.Stop()
		$log = $stdout.GetAwaiter().GetResult()
		$errors = $stderr.GetAwaiter().GetResult()
		[IO.File]::WriteAllText("$report/$Flavor.log", $log)
		[IO.File]::WriteAllText("$report/$Flavor.stderr", $errors)
		$marker = if ($Mode -eq 'simplify') { 'Simplification with SimplifyStructures' } else { 'Simplification is SKIPPED' }
		if ($clock.Elapsed.TotalMinutes -ge 5 -or $process.ExitCode -ne 0 -or
			!$log.Contains("Using config: $($config.Substring(7))") -or !$log.Contains($marker) -or
			!$log.Contains('FinalLogging...') -or $log -match '(?m)^(ERROR:|==== EXCEPTION ====)' -or
			(Test-Path -LiteralPath "$cwd/ATT-ERROR-FILE.txt")) {
			Write-Host ($log.Substring([Math]::Max(0, $log.Length - 1600)))
			Write-Host $errors
			throw "Incomplete $Runtime parse (exit $($process.ExitCode), $($clock.Elapsed)). See $Flavor.log."
		}
		# Keep only fresh output. A wrong config must never borrow a checked-in file.
		if (!(Test-Path -LiteralPath "$work/db/$Flavor/Database.xml" -PathType Leaf)) {
			throw "No $Flavor/Database.xml produced by $Runtime."
		}
		# The system temp directory and Actions artifact staging can be on different drives.
		Copy-Item -LiteralPath "$work/db" -Destination "$target/db" -Recurse -Force
		$after = Get-InputHashes $data
		$changes = @{}
		foreach ($key in $original.Keys + $after.Keys) {
			if ($changes.ContainsKey($key) -or $original[$key] -ceq $after[$key]) { continue }
			$changes[$key] = $after[$key]
			# Keep rewritten files alongside the hashes so a changed header map
			# can be inspected after disposal. Deletions only have a null hash.
			if ($after.ContainsKey($key)) {
				$copy = Join-Path $report "$Flavor-inputs/$key"
				[void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($copy))
				Copy-Item -LiteralPath (Join-Path $data $key) -Destination $copy
			}
		}
		@{
			commit = $commit
			sdk = $sdk
			os = [Environment]::OSVersion.VersionString
			timeZone = [TimeZoneInfo]::Local.Id
			culture = [Globalization.CultureInfo]::CurrentCulture.Name
			processors = [Environment]::ProcessorCount
			startedUtc = $started.ToString('o')
			arguments = @($start.ArgumentList)
			seconds = $clock.Elapsed.TotalSeconds
			peakWorkingSet = $peak
			exitCode = $process.ExitCode
			assemblyHash = (Get-FileHash -LiteralPath $assemblies[$Runtime]).Hash
			inputChanges = $changes
		} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$report/$Flavor.json" -Encoding utf8
		Write-Host "Completed in $($clock.Elapsed), $($changes.Count) changed input files."
	}
	finally {
		if ($process) {
			if (!$process.HasExited) { $process.Kill($true) }
			$process.Dispose()
		}
		[IO.Directory]::Delete($work, $true)
	}
}

# Keep the SDK selection and both restore graphs outside the checkout.
$build = [IO.Directory]::CreateTempSubdirectory('att-build-').FullName
$tools = @{ shipped = (Join-Path $root '.contrib/.tools') }
$assemblies = @{ shipped = (Join-Path $tools.shipped 'Parser.exe') }
Push-Location -LiteralPath $build
try {
	'{"sdk":{"version":"10.0.100","rollForward":"latestMinor","allowPrerelease":false}}' |
		Set-Content -LiteralPath "$build/global.json" -Encoding utf8
	$sdk = dotnet --version
	if ($LASTEXITCODE -ne 0 -or $sdk -notmatch '^10\.\d+\.\d+$') { throw "Expected stable .NET 10 SDK, got $sdk" }
	foreach ($runtime in 'net481', 'net10') {
		$tools[$runtime] = Join-Path $build $runtime
		$modern = $runtime -eq 'net10'
		$params = @(
			$project, '--configuration', 'Release', '-p:Platform=x64', '-p:AttJsonBackend=MiniJson'
			"-p:ParserNet10=$modern", "-p:BaseIntermediateOutputPath=$build/obj/$runtime/"
			'--output', $tools[$runtime], '--nologo'
		)
		& dotnet build @params
		if ($LASTEXITCODE -ne 0) { throw "Build failed for $runtime." }
	}
	$assemblies.net481 = Join-Path $tools.net481 'Parser.exe'
	$assemblies.net10 = Join-Path $tools.net10 'Parser.dll'
	# Catch an ignored target override or a missing managed assembly before parsing.
	$modernConfig = Get-Content "$build/net10/Parser.runtimeconfig.json" -Raw | ConvertFrom-Json
	if ($modernConfig.runtimeOptions.tfm -cne 'net10.0' -or
		![IO.File]::ReadAllText("$build/net481/Parser.exe.config").Contains('.NETFramework,Version=v4.8.1')) {
		throw 'Expected a .NET Framework 4.8.1 executable and a .NET 10 apphost.'
	}
	if ($modernConfig.runtimeOptions.configProperties.'System.Globalization.UseNls' -ne $true) {
		throw 'Expected .NET 10 to use the same Windows sorting rules as Framework.'
	}
	$original = Get-InputHashes $source
	# Reverse the second pass to keep pairs close in time around calendar boundaries.
	foreach ($mode in 'check', 'simplify') {
		foreach ($runtime in 'shipped', 'net481', 'net10') { Invoke-Parse $runtime $mode 1 }
		foreach ($runtime in 'net10', 'net481', 'shipped') { Invoke-Parse $runtime $mode 2 }
	}
}
finally {
	Pop-Location
	[IO.Directory]::Delete($build, $true)
}

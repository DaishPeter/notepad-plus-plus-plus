try {
	$binDir = '..\..\Bin'
	$pluginsDir = $binDir + '\plugins'
	$pluginsSaveDir = $binDir + '\plugins_save'

	# The LuaScript plugin binaries are no longer stored in the repository.
	# Download them from the official release if they are not present.
	$luaScriptDir = '.\plugins\LuaScript'
	$luaScriptDll = $luaScriptDir + '\LuaScript.dll'
	$luaDll = $luaScriptDir + '\Lua.dll'
	$downloaded = $false
	if (-not ((Test-Path -Path $luaScriptDll -PathType Leaf) -and (Test-Path -Path $luaDll -PathType Leaf)))
	{
		"Downloading LuaScript plugin ..."
		$luaScriptRelease = 'v0.12'
		$assetName = 'LuaScript_v0.12.zip'						# x86 build
		if ($env:PLATFORM -and $env:PLATFORM.ToUpper() -eq 'X64')
		{
			$assetName = 'LuaScript_v0.12_x64.zip'				# x64 build
		}
		$assetUrl = 'https://github.com/dail8859/LuaScript/releases/download/' + $luaScriptRelease + '/' + $assetName
		$assetZip = Join-Path $env:TEMP $assetName
		[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
		Invoke-WebRequest -Uri $assetUrl -OutFile $assetZip -UseBasicParsing
		Add-Type -AssemblyName System.IO.Compression.FileSystem
		$pluginZip = [System.IO.Compression.ZipFile]::OpenRead($assetZip)
		New-Item -ItemType Directory -Force -Path $luaScriptDir | Out-Null
		foreach ($dllName in @('LuaScript.dll', 'Lua.dll'))
		{
			$dllEntry = $pluginZip.Entries | Where-Object { $_.Name -eq $dllName } | Select-Object -First 1
			if ($null -eq $dllEntry)
			{
				throw ($dllName + ' not found in ' + $assetName)
			}
			[System.IO.Compression.ZipFileExtensions]::ExtractToFile($dllEntry, (Join-Path $luaScriptDir $dllName), $true)
		}
		$pluginZip.Dispose()
		Remove-Item -Path $assetZip -Force
		$downloaded = $true
	}

	if (Test-Path -Path $pluginsDir -PathType Container)
	{
		if (Test-Path -Path $pluginsSaveDir -PathType Container)
		{
			"Backup for plugins directory already exists"
			exit -1
		}
		"Backing up plugin directory ..."
		Move-Item $pluginsDir $pluginsSaveDir
	}
	"Installing Lua plugin for testing ..."
	Copy-Item -Path .\plugins -Destination $binDir -Recurse

	"Testing ..."
	Invoke-Expression ($binDir + "\notepad++.exe | Out-Null")

	if (Test-Path -Path $pluginsSaveDir -PathType Container)
	{
		"Removing Lua plugin ..."
		Remove-Item -Path $pluginsDir -Recurse -Force
		"Restoring plugin directory ..."
		Move-Item $pluginsSaveDir $pluginsDir
	}

	if ($downloaded)
	{
		"Removing downloaded LuaScript plugin binaries ..."
		Remove-Item -Path $luaScriptDll -Force -ErrorAction SilentlyContinue
		Remove-Item -Path $luaDll -Force -ErrorAction SilentlyContinue
	}

	$expectedRes = Get-Content .\verifyUrlDetection_1a.expected.result
	$generatedRes = Get-Content .\verifyUrlDetection_1a.result

	if (Compare-Object -ReferenceObject $expectedRes -DifferenceObject $generatedRes)
	{
		"Unexpected test results for verifyUrlDetection_1a"
		exit -1
	}
	else
	{
		Remove-Item .\verifyUrlDetection_1a.result
		$expectedRes = Get-Content .\verifyUrlDetection_1b.expected.result
		$generatedRes = Get-Content .\verifyUrlDetection_1b.result
		if (Compare-Object -ReferenceObject $expectedRes -DifferenceObject $generatedRes)
		{
			"Unexpected test results for verifyUrlDetection_1b"
			exit -1
		}
		else
		{
			Remove-Item .\verifyUrlDetection_1b.result
			"URL detection test OK"
			exit 0
		}
	}
}
catch
{
	"Unexpected behavior while URL detection test"
	exit -1
}


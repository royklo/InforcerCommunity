#!/bin/sh
# macOS: installs PowerShell 7 when it is missing (Microsoft's own signed package), then InforcerCommunity.
#   sh setup-mac.sh [--check] [--module-path <folder>]
set -eu
check=0; module_path=''
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check=1 ;;
    --module-path) [ $# -ge 2 ] || { echo '--module-path needs a folder' >&2; exit 2; }; module_path=$2; shift ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done
here=$(cd "$(dirname "$0")" && pwd)

find_pwsh() {
  for p in "$(command -v pwsh 2>/dev/null || true)" ${PWSH_LOCATIONS-/usr/local/bin/pwsh /opt/homebrew/bin/pwsh /usr/local/microsoft/powershell/7/pwsh}; do
    [ -n "$p" ] && [ -x "$p" ] || continue
    major=$("$p" -NoProfile -NonInteractive -Command '$PSVersionTable.PSVersion.Major' 2>/dev/null || true)
    case "$major" in ''|*[!0-9]*) continue ;; esac
    if [ "$major" -ge 7 ]; then echo "$p"; return 0; fi
  done
  return 1
}

if pwsh_path=$(find_pwsh); then echo "PowerShell 7: found ($pwsh_path)"
elif [ "$check" = 1 ]; then echo 'PowerShell 7: missing'; exit 1
else
  case "$(uname -m)" in arm64) arch=arm64 ;; *) arch=x64 ;; esac
  # The link to the newest release redirects to its page, whose address ends in the version: .../tag/v7.x.y
  version=$(curl -fsSLI -o /dev/null -w '%{url_effective}' 'https://github.com/PowerShell/PowerShell/releases/latest' | sed -n 's#.*/tag/v\([0-9][0-9.]*\)$#\1#p')
  [ -n "$version" ] || { echo 'Could not find the newest PowerShell version. Install it from https://github.com/PowerShell/PowerShell/releases/latest and run this again.' >&2; exit 1; }
  work=$(mktemp -d); pkg="$work/powershell-$version-osx-$arch.pkg"
  echo "Downloading PowerShell $version ($arch)..."
  curl -fL --progress-bar -o "$pkg" "https://github.com/PowerShell/PowerShell/releases/download/v$version/powershell-$version-osx-$arch.pkg"
  signature=$(pkgutil --check-signature "$pkg") || signature=''   # fails when macOS does not trust the certificate
  case "$signature" in
    *'Developer ID Installer: Microsoft Corporation'*) echo 'Signature: Microsoft Corporation' ;;
    *) echo 'The package is not signed by Microsoft, so it was not installed.' >&2; rm -r "$work"; exit 1 ;;
  esac
  [ -z "${DOWNLOAD_ONLY-}" ] || { echo "Downloaded to $pkg"; exit 0; }
  if [ -t 0 ]; then
    echo 'macOS asks for your password to install it.'
    sudo installer -pkg "$pkg" -target /; rm -r "$work"
  else
    open "$pkg"; echo 'The installer is open. Finish it and run this script again.'; exit 1
  fi
  pwsh_path=$(find_pwsh) || { echo 'PowerShell was not found after installing. Open a new Terminal window and run this again.' >&2; exit 1; }
fi

if [ "$check" = 1 ]; then "$pwsh_path" -NoProfile -File "$here/Install-Module.ps1" -CheckOnly; exit $?; fi
if [ -n "$module_path" ]; then "$pwsh_path" -NoProfile -File "$here/Install-Module.ps1" -ModulePath "$module_path"
else "$pwsh_path" -NoProfile -File "$here/Install-Module.ps1"; fi
echo 'Ready. Start PowerShell 7 with: pwsh'

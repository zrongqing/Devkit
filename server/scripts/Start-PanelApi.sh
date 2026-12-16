#!/bin/bash
set -euo pipefail
umask 027
case "$(id -un)" in
    devkit-application) app=Application; config=application; port=12512 ;;
    devkit-files)       app=FileStorage; config=files; port=12513 ;;
    devkit-business)    app=Business; config=business; port=12511 ;;
    *) echo 'Unexpected API account' >&2; exit 1 ;;
esac

export HOME="/var/lib/devkit-$config" STATE_DIRECTORY="/var/lib/devkit-$config"
export ASPNETCORE_ENVIRONMENT=Production ASPNETCORE_FORWARDEDHEADERS_ENABLED=true
export ASPNETCORE_URLS="http://127.0.0.1:$port"
export DEVKIT_DATABASE_CONFIG_FILE=/etc/devkit/api/database.json
# Read literal KEY=value lines without evaluating shell syntax or exposing secrets in argv.
while IFS= read -r line || [[ -n $line ]]; do
    [[ -z $line || $line == '#'* ]] && continue
    [[ $line =~ ^[a-zA-Z_][a-zA-Z0-9_]*= ]] || exit 1
    export "$line"
done < "/etc/devkit/api/$config.env"

cd "/opt/devkit/current/$app"
exec /usr/bin/setpriv --no-new-privs /opt/devkit/runtime/10.0.16/dotnet "$PWD/Devkit.$app.Api.dll"

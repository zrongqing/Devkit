"""Run with the local BaoTa Python environment on the ECS host."""
import os
import pwd
import sys
import time
from pathlib import Path
from urllib.request import ProxyHandler, build_opener

panel = Path('/www/server/panel')
# The panel changes the effective user and primary group, but inherits supplementary groups.
os.setgroups([])
os.chdir(panel)
sys.path[:0] = [str(panel), str(panel / 'class')]
import public
from projectModel import netModel

projects = {
    'Application': ('devkit-application', 12512),
    'FileStorage': ('devkit-files', 12513),
    'Business': ('devkit-business', 12511),
}
command = '/usr/bin/env -i PATH=/usr/bin:/bin LANG=C.UTF-8 /opt/devkit/tools/Start-PanelApi.sh'
opener = build_opener(ProxyHandler({}))


def verify_process(name, user, app, check_release):
    pid_file = Path('/var/tmp/net_project') / (name + '.pid')
    if not pid_file.exists():
        return False
    pid = int(pid_file.read_text().strip())
    proc = Path('/proc') / str(pid)
    if not proc.exists():
        return False
    if (proc.stat().st_uid != pwd.getpwnam(user).pw_uid or
            (proc / 'exe').resolve().name != 'dotnet' or
            (proc / 'cwd').resolve().name != app):
        raise RuntimeError('Unexpected PID for ' + name)
    return not check_release or (proc / 'cwd').resolve() == (Path('/opt/devkit/current') / app).resolve()


def manage(app, action):
    user, port = projects[app]
    name = 'Devkit_' + app
    directory = '/opt/devkit/projects/' + app
    args = public.dict_obj()
    args.project_name = name
    model = netModel.main()
    row = model.get_project_find(name)
    if action == 'register':
        if row:
            raise RuntimeError(name + ' already exists')
        args.project_path = directory
        args.project_ps = 'Devkit ' + app + ' API'
        args.project_cmd = command
        args.run_user = user
        args.port = port
        args.dotnet_version = ''
        args.is_power_on = 1
        args.bind_extranet = 0
        args.release_firewall = 0
        result = model.create_project(args)
        row = model.get_project_find(name)
        if not row or not isinstance(result, dict) or not result.get('status'):
            raise RuntimeError('BaoTa registration failed for ' + name)
    if not row:
        raise RuntimeError('Missing BaoTa project ' + name)
    config = row['project_config']
    if (row['path'] != directory or config['run_user'] != user or
            config['project_cmd'] != command or int(config['port']) != port):
        raise RuntimeError('Unexpected BaoTa configuration for ' + name)
    if action == 'restart':
        verify_process(name, user, app, False)
        result = model.restart_project(args)
        if not isinstance(result, dict) or not result.get('status'):
            raise RuntimeError('BaoTa restart failed for ' + name)
    deadline = time.monotonic() + 35
    while time.monotonic() < deadline:
        if verify_process(name, user, app, True):
            try:
                with opener.open(f'http://127.0.0.1:{port}/health/ready', timeout=3) as response:
                    if response.status == 200:
                        print(name, port, 'ready', flush=True)
                        return
            except OSError:
                pass
        time.sleep(1)
    raise RuntimeError(name + ' did not become ready')


if __name__ == '__main__':
    if len(sys.argv) == 3 and sys.argv[1] == 'register':
        manage(sys.argv[2], 'register')
    elif len(sys.argv) == 2 and sys.argv[1] in ('restart', 'check'):
        for project in projects:
            manage(project, sys.argv[1])
    else:
        sys.exit('Expected check, restart or register <Application|FileStorage|Business>')

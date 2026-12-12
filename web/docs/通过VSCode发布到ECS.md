# 通过 VS Code 发布 Devkit Web 到 ECS

## 首次配置

本机使用 Windows、Node.js 和 OpenSSH。服务器使用 Alibaba Cloud Linux 3 或 Ubuntu，由 Nginx 提供站点服务。建议在本机的 `%USERPROFILE%\.ssh\config` 添加 ECS 别名，便于指定端口和密钥。将下例的地址和用户替换为 ECS 实际值。

```ssh-config
Host devkit-ecs
    HostName 203.0.113.10
    User ubuntu
    Port 22
```

用 `ssh devkit-ecs` 或 VS Code 的 **Remote-SSH: Connect to Host** 登录，核对服务器主机指纹。发布任务使用非交互 SSH，带口令的密钥可先通过 SSH Agent 解锁。

在 ECS 上安装 Nginx。Alibaba Cloud Linux 3 使用 `sudo dnf install -y nginx`。Ubuntu 使用 `sudo apt-get update` 和 `sudo apt-get install -y nginx`。随后用部署账号创建发布目录。

```bash
sudo install -d -m 755 -o "$(id -un)" /var/www/devkit /var/www/devkit/releases
```

Alibaba Cloud Linux 3 通常将站点配置保存到 `/etc/nginx/conf.d/devkit.conf`，以当前 Nginx 配置的 `include` 为准。Ubuntu 可将配置保存到 `/etc/nginx/sites-available/devkit`，再链接到 `sites-enabled`。将 `server_name` 改为实际域名或公网 IP。下例的 API 上游为本机 Devkit Compose 网关，使用其他网关时填写其实际地址。

```nginx
server {
    listen 80;
    server_name 203.0.113.10;

    root /var/www/devkit/current;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location ^~ /api/ {
        proxy_pass http://127.0.0.1:8081;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        client_max_body_size 25m;
        proxy_read_timeout 900s;
    }
}
```

```bash
# Ubuntu 的 sites-available 布局需要启用站点
# sudo ln -s /etc/nginx/sites-available/devkit /etc/nginx/sites-enabled/devkit
sudo nginx -t && sudo systemctl enable --now nginx && sudo systemctl reload nginx
```

在 ECS 安全组中按需放通网站端口和 SSH。公开登录前为站点配置 HTTPS。API 的部署方式见 [统一网关与 Docker 维护](../../server/docs/统一网关与Docker维护.md)。

如果 ECS 使用宝塔管理 Nginx，检查该站点的 `server_name`、站点目录及站点扩展配置的 `include`。可在宝塔现有的站点配置中将根目录设为 `/var/www/devkit/current`，再通过该站点的扩展配置加入上述 `location`。用当前运行的 Nginx 程序检查配置并重新加载。

## 发布新版本

在 `web/.vscode/devkit-deploy.local.json` 写入本机使用的 SSH 别名和对外首页地址。可通过 `RemoteRoot` 指定服务器上的发布目录，Nginx 的站点根目录应指向该目录下的 `current`。该配置文件由仓库的 `.gitignore` 排除。

```json
{
  "SshTarget": "devkit-ecs",
  "SiteUrl": "https://devkit.example.com/",
  "RemoteRoot": "/var/www/devkit"
}
```

在本机 VS Code 打开 `web.code-workspace`，运行 **Tasks: Run Task → 发布 Devkit Web**。也可在 `web` 目录通过 PowerShell 直接执行。

```powershell
.\scripts\Publish-Web.ps1 -SshTarget devkit-ecs -SiteUrl https://devkit.example.com/ -RemoteRoot /var/www/devkit
```

任务安装锁定依赖并构建 `dist`，上传压缩包，完整解压后将 `current` 切换到新版本，再请求对外首页并核对构建内容。发布仅需部署账号写入站点目录。旧版本保存在 `releases` 下，站点无需为发布而重载 Nginx。

首页检查成功后，可访问 `/api/v1/auth/me` 验证认证转发。未登录时预期为 `401`。如果首页检查失败，查看任务输出并核对 Nginx 配置、域名解析和缓存，切换后的版本目录仍可在服务器上检查。

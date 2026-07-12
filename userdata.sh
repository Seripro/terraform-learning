#!/bin/bash

# 1. 実行ログをファイルに出力（起動エラー時のデバッグ用）
exec > >(tee /var/log/user-data.log|logger -t user-data -s 2>/dev/console) 2>&1

# 2. パッケージの更新とインストール
dnf update -y
dnf install -y docker git nginx

# 3. Dockerの起動と自動起動設定
systemctl start docker
systemctl enable docker
usermod -aG docker ec2-user

# 4. Docker Composeのインストール (システム全体で利用できるようにパスを設定)
DOCKER_CLI_DIR=/usr/libexec/docker/cli-plugins
mkdir -p $DOCKER_CLI_DIR
curl -SL https://github.com/docker/compose/releases/download/v2.4.1/docker-compose-linux-x86_64 -o $DOCKER_CLI_DIR/docker-compose
chmod +x $DOCKER_CLI_DIR/docker-compose

# 5. 作業ディレクトリをec2-userのホームディレクトリに移動
cd /home/ec2-user

# 6. リポジトリのクローン (※SSHではなくHTTPSを使用)
git clone https://github.com/Seripro/study-record-app5.git

# クローンしたディレクトリの所有者をec2-userに変更しておく
chown -R ec2-user:ec2-user study-record-app5

# 7. アプリケーションの起動
cd study-record-app5
chmod 666 /var/run/docker.sock
docker compose up -d

# 8. Nginxの起動と自動起動設定
systemctl start nginx
systemctl enable nginx

# 9. Nginx設定ファイルの作成 (※ 'EOF' とシングルクォートで囲むことで変数の消失を防ぐ)
cat << 'EOF' > /etc/nginx/nginx.conf
user nginx;
worker_processes auto;
error_log /var/log/nginx/error.log notice;
pid /run/nginx.pid;

include /usr/share/nginx/modules/*.conf;

events {
    worker_connections 1024;
}

http {
    log_format  main  '$remote_addr - $remote_user [$time_local] "$request" '
                      '$status $body_bytes_sent "$http_referer" '
                      '"$http_user_agent" "$http_x_forwarded_for"';

    access_log  /var/log/nginx/access.log  main;

    sendfile            on;
    tcp_nopush          on;
    keepalive_timeout   65;
    types_hash_max_size 4096;

    include             /etc/nginx/mime.types;
    default_type        application/octet-stream;

    include /etc/nginx/conf.d/*.conf;

    server {
        listen       80;
        listen       [::]:80;
        server_name  _;

        include /etc/nginx/default.d/*.conf;

        location /records {
            proxy_pass http://localhost:3000/records;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }

        location / {
            proxy_pass http://localhost:5173;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;

            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
        }

        error_page 404 /404.html;
        location = /404.html {
        }

        error_page 500 502 503 504 /50x.html;
        location = /50x.html {
        }
    }
}
EOF

# 10. Nginxの再起動で設定を反映
systemctl restart nginx
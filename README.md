# ESCREEN Ubuntu

一个供应用开发和 RK3506 固件编译共用的 Ubuntu 22.04 LTS 工具镜像。目标平台为 Linux x86-64，默认用户为 `builder`（UID 10001）。没有预装 SDK、EScreen 工程或开发者密钥。

## 使用

```sh
docker pull ghcr.io/phagestudioescreen/escreen-ubuntu:22.04
docker run --rm -it ghcr.io/phagestudioescreen/escreen-ubuntu:22.04 bash
```

以上是临时终端。固件工作区要保留源码、下载和增量编译结果，首次运行：

```sh
docker run -d --name escreen-ubuntu --init --cap-drop ALL --security-opt no-new-privileges \
  --mount type=volume,src=escreen-home,dst=/home/builder -w /home/builder/rk3506 \
  ghcr.io/phagestudioescreen/escreen-ubuntu:22.04 sleep infinity
```

日常使用 `docker start escreen-ubuntu` 和 `docker exec -it escreen-ubuntu bash`。在工作区内按需获取 [SDK](https://github.com/PhageStudioEscreen/sdk) 和同级 [EScreen](https://github.com/PhageStudioEscreen/escreen) 工程。不要删除工作卷。应用开发可由 [BoardDuet](https://github.com/PhageStudioEscreen/BoardDuet) 独立准备应用 SDK，不要求构建系统固件。

## 构建与发布

```sh
docker build --platform linux/amd64 -t escreen-candidate - < Dockerfile
bash verify.sh escreen-candidate
```

推送到 main、提交 PR 或手动运行 Actions 会构建并验证镜像。推送新的 `v主.次.修订` 标签（例如 `v1.0.0`）会在验证通过后将同一镜像推送至 GHCR，生成版本标签并更新 `22.04` 别名。每次发布使用新版本号。正式客户端按构建摘要固定版本，不自动跟随别名。

检查覆盖基础系统、编译工具、SDL 虚拟显示、空工程目录和家目录跨容器保留，不代替完整固件构建或实机验收。

## BoardDuet 资源

本仓库维护 [Dockerfile](Dockerfile)、[构建上下文排除规则](.dockerignore)、[固件工作区](firmware/compose.yaml) 和[匿名拉取验收](scripts/verify_dev_image.py)。镜像不含工程或 SDK。手动使用 Compose 时，先将 `BOARDDUET_IMAGE` 设为已在本机验收的镜像 ID，然后运行 `docker compose -f firmware/compose.yaml up -d --no-build --pull never --no-recreate`。项目名与家目录卷保持不变。

发布镜像后，在有本机 Docker 的环境执行 `python3 scripts/verify_dev_image.py X.Y.Z sha256:摘要`。通过后在 [SDK 仓库](https://github.com/PhageStudioEscreen/sdk) 更新配套开发资源清单，锁定镜像、配方和工作区文件的提交及摘要。工作区使用 JSON 形式的 Compose，不接受主机绑定、外部配置文件、构建指令或特权设置。修改工作区无需重建镜像。

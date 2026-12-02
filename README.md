# iso-installer-action

把 OpenWrt / ImmortalWrt（或任意同类 x86-64）固件镜像封装成可启动的 **Debian Live 安装器 ISO**。Composite GitHub Action，别的项目在 workflow 里一行 `uses` 即可引用。

封装链路：固件 `*.img.gz` → 解压合成 Debian Live chroot → 打 squashfs → GRUB/syslinux 双引导 → 输出安装器 ISO。ISO 启动后进 Live 命令行，输入 `ddd` 即全自动：自动识别可写物理硬盘（单块直选、多块取容量最大），跳过手选盘与确认，直接写入固件镜像。

## 前置要求

- 运行 runner 自带 Docker（`ubuntu-22.04` / `ubuntu-24.04` 自带），封装步骤以 `--privileged` 跑 `debian:buster` 容器；
- 封装时需联网拉取 `debian:buster` 镜像，并在容器内 apt 安装 debootstrap / squashfs-tools / xorriso / grub / syslinux 等工具。

## 输入参数

| 参数 | 必填 | 默认值 | 说明 |
|---|---|---|---|
| `firmware_img` | 是 | — | 固件镜像路径（相对工作区或绝对路径），支持 `.img.gz` / `.img` / `.zip` / `.img.xz` |
| `iso_name` | 否 | `custom-installer-x86_64.iso` | 输出 ISO 文件名 |
| `volume_id` | 否 | `DEBIAN_CUSTOM` | ISO 卷标 / 根标记文件名 |
| `menu_title` | 否 | `Custom OpenWrt Installer` | 启动菜单标题（GRUB / syslinux） |
| `upload_artifact` | 否 | `true` | 是否把 ISO 上传为 Actions artifact（`installer-iso`） |

## 使用示例

```yaml
name: Build installer ISO

on:
  workflow_dispatch:

jobs:
  iso:
    runs-on: ubuntu-22.04
    steps:
      - name: Checkout 固件产物所在仓库（或先编译/下载固件 img.gz）
        uses: actions/checkout@v4

      # 这里省略：编译固件 或 下载现成 *.img.gz 到工作区

      - name: 封装安装器 ISO
        uses: 18110512616/iso-installer-action@v1
        with:
          firmware_img: ./openwrt-x86-64-generic-squashfs-combined-efi.img.gz
          iso_name: my-installer-x86_64.iso
          menu_title: "My OpenWrt Installer"

      # ISO 已作为 artifact `installer-iso` 上传；如需发 Release 再单独接发布步骤。
```

固定版本建议引用 tag（如 `@v1`），避免上游改动直接影响你的构建。

## 产物

- ISO 落在 Action 目录的 `output/<iso_name>`；
- `upload_artifact=true` 时同时上传为 artifact `installer-iso`。

## 目录结构

```
.
├── action.yml                      # Composite Action 入口与参数定义
├── autobuild/autobuild.sh          # 入参校验、解压固件、拉起 docker 封装
├── supportFiles/
│   ├── installChroot.sh             # chroot 内装内核/网络/SSH/工具
│   ├── sources.list                 # buster 源
│   ├── 99-dhcp-en.network          # Live 环境 DHCP 网络
│   ├── override.conf                # root 自动登录
│   ├── grub-standalone.cfg
│   └── custom/
│       ├── build.sh                 # 容器内合成 ISO 主流程（读环境变量参数化）
│       ├── ddd                      # Live 内全自动识别目标盘并写入固件（免手选/免确认）
│       ├── grub.cfg
│       └── isolinux.cfg
└── LICENSE
```

## 许可

本项目裁剪自 [wukongdaily/img-installer](https://github.com/wukongdaily/img-installer)，**MIT License**，Copyright (c) 2021 Daniel William Powers，许可声明见 `LICENSE`。

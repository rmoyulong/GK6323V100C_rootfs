#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

    source /tmp/patch/base64_heredoc.sh
    mkdir -p /etc/apt
    # 第一轮 chroot 中，原来是这样：
    #base64_heredoc list_src_apt | base64 -d | tee /etc/apt/sources.list > /dev/null
    #改为
    # 先彻底清掉基础镜像自带的源配置，避免 backports 等失效源残留
    rm -f /etc/apt/sources.list.d/*.list
    rm -f /etc/apt/sources.list.d/*.sources
    base64_heredoc list_src_apt | base64 -d | tee /etc/apt/sources.list > /dev/null

    sed -i '/bullseye-backports/d' /etc/apt/sources.list
    for f in /etc/apt/sources.list.d/*; do
      [ -f "$f" ] && sed -i '/bullseye-backports/d' "$f"
    done

    if grep -rq 'bullseye-backports' /etc/apt/ 2>/dev/null; then
        echo "警告：仍存在 backports 源"
        grep -rn 'bullseye-backports' /etc/apt/
        exit 1
    else
        echo "backports 源已全部清除"
    fi

    # 2. 更新索引
    apt-get update

    # 3. 先收尾上次遗留的半完成事务
    dpkg --configure -a || true
    apt-get -f install -y || true
    
    # 4. 安装目标包
    apt-get install -y wget dos2unix net-tools cifs-utils ethtool screen alsa-utils alsa-tools sudo file mtools ffmpeg || {
        echo "=== install 失败，当前非 ii 状态的包 ==="
        dpkg -l | awk '$1!="ii"{print}'
        echo "=== 尝试 dpkg --configure -a 看具体报错 ==="
        dpkg --configure -a
        exit 1
    }

    # 5. 安装后再收尾一次
    dpkg --configure -a || true
    apt-get -f install -y || true

    # 6. 验证 13 个包是否全部到位  ← 写在这里
    for p in wget dos2unix net-tools cifs-utils ethtool screen alsa-utils alsa-tools sudo file mtools ffmpeg; do
        dpkg -l "$p" 2>/dev/null | awk -v p="$p" '$1=="ii"{ok=1} END{if(ok) print p" OK"; else print p" MISSING"}'
    done

    # 关键修改：清理 apt 缓存，释放空间给后续 LMS 安装
    apt-get clean
    rm -rf /var/cache/apt/archives/*.deb

    #################### 必要的设置开始 ######################
    mkdir -p /mnt/{aliyundrive,boot,rootfs,music,sd,usb,NAS}

    mkdir -p /etc/update-motd.d
    cp /tmp/patch/cats_banner /etc/cats_banner
    base64_heredoc list_src_banner | base64 -d | tee /etc/update-motd.d/95-cats-banner > /dev/null
    chmod +x /etc/update-motd.d/95-cats-banner

    rm -rf /etc/localtime
    ln -s /usr/share/zoneinfo/Asia/Shanghai /etc/localtime

    mkdir -p /etc/default
    cp /tmp/patch/locale.conf /etc/default/locale
    cp /tmp/patch/locale.gen /etc/locale.gen
    cp /tmp/patch/locale.conf /etc/locale.conf
    
    apt-get install -y locales

    base64_heredoc list_src_zarm | base64 -d | tee /etc/default/armbian-zram-config > /dev/null
    base64_heredoc list_src_zram_opt | base64 -d | tee /etc/sysctl.d/97-zram-opt.conf > /dev/null

    mkdir -p /etc/sysctl.d
    base64_heredoc list_src_LMS_network | base64 -d | tee /etc/sysctl.d/99-lms-network.conf > /dev/null
    echo '----- 99-lms-network.conf -----'
    cat /etc/sysctl.d/99-lms-network.conf

    cp /tmp/patch/.bashrc /root/.bashrc
    chmod 0644 /root/.bashrc
    #################### 必要的设置结束 ######################

    #################建立启动后运行一次的脚本-开始################################################
    mkdir -p /etc/systemd/system
    base64_heredoc list_src_resize_once | base64 -d | tee /etc/systemd/system/resize-once.service > /dev/null
    base64_heredoc list_src_resize_sh noecho | base64 -d | tee /etc/resize.sh > /dev/null
    chmod +x /etc/resize.sh
    #################建立启动后运行一次的脚本-结束################################################

    base64_heredoc list_src_mount_NAS | base64 -d | tee /etc/systemd/system/mnt-NAS.mount > /dev/null
    systemctl daemon-reload
    systemctl enable mnt-NAS.mount
    systemctl start mnt-NAS.mount
    systemctl enable NetworkManager-wait-online.service

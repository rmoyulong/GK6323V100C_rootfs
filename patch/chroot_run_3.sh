#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

  #################### 必要的设置开始 ######################
  mkdir -p /mnt/{aliyundrive,boot,rootfs,music,sd,usb,NAS}
  mkdir -p /usr/local/bin
  #cp /tmp/patch/squeezelite_arm64 /usr/local/bin/squeezelite
  #chmod 0755 /usr/local/bin/squeezelite
  #test -x /usr/local/bin/squeezelite || { echo "错误：squeezelite 未正确复制"; exit 1; }
  #file /usr/local/bin/squeezelite
  
  # 1. 安装必要的下载工具（如果 chroot 里已有可跳过）
	#apt-get update
	#apt-get install -y wget ca-certificates

	# 2. 定义下载目标目录和文件名
	#TARGET_DIR="/usr/local/bin"
	# 修改为一个确认存在的新版本，例如：
	#TARBALL="squeezelite-ffmpeg-2.0.0.1612-aarch64.tar.gz" 
	# SourceForge 项目 lmsclients 的文件存放路径模式
	#DOWNLOAD_URL="https://sourceforge.net/projects/lmsclients/files/squeezelite/linux/${TARBALL}/download"

	#cd /tmp

	# 3. 尝试下载
	#echo "正在尝试下载 ${TARBALL} ..."
	#if wget --content-disposition -O "${TARBALL}" "${DOWNLOAD_URL}"; then
		#echo "下载成功。"
	#else
		#echo "直接下载失败，请检查网络或手动从 SourceForge 项目页获取。"
		#echo "项目地址: https://sourceforge.net/projects/lmsclients/files/squeezelite/linux/"
		#exit 1
	#fi

	# 4. 校验文件类型并解压
	#file "${TARBALL}"
	#mkdir -p squeezelite_extract
	#tar -xzf "${TARBALL}" -C squeezelite_extract

	# 5. 查找解压出的二进制文件并部署
	# 该压缩包解压后通常包含一个名为 squeezelite 的可执行文件
	#BINARY=$(find squeezelite_extract -type f -name "squeezelite" -executable | head -n 1)
	#if [ -z "$BINARY" ]; then
		#echo "未在压缩包中找到 squeezelite 二进制文件。"
		#ls -la squeezelite_extract/
		#exit 1
	#fi

	#echo "找到二进制文件: $BINARY"
	#install -m 755 "$BINARY" "${TARGET_DIR}/squeezelite"
	#echo "已部署到 ${TARGET_DIR}/squeezelite"

	# 6. 简单验证（检查文件架构）
	#file "${TARGET_DIR}/squeezelite"              

  apt update
  #apt remove squeezelite -y
  apt install build-essential git libasound2-dev libflac-dev libmad0-dev libvorbis-dev libopus-dev libsoxr-dev libavformat-dev libavcodec-dev libavutil-dev libmpg123-dev libfaad-dev libssl-dev libopusfile-dev liblirc-dev -y 

  git clone https://github.com/ralph-irving/squeezelite.git
  cd squeezelite

  make clean
  make CFLAGS="-I/usr/include/opus" OPTS="-DDSD -DFFMPEG -DRESAMPLE -DVISEXPORT -DLINKALL -DIR -DUSE_SSL -DOPUS"
  # 复制到本地二进制目录
  cp squeezelite /usr/local/bin/

  # 检查系统里是否还有旧版（通常由 apt 安装在 /usr/bin/）
  which -a squeezelite
  echo "列出编译成功后的文件"
  ls /usr/local/bin/squeezelite
  chmod -Rf 755 /usr/local/bin/squeezelite
  cd ..
  rm -rf squeezelite

  apt remove build-essential git libasound2-dev libflac-dev libmad0-dev libvorbis-dev libopus-dev libsoxr-dev libavformat-dev libavcodec-dev libavutil-dev libmpg123-dev libfaad-dev libssl-dev libopusfile-dev liblirc-dev -y 

  apt-get clean
  rm -rf /var/lib/apt/lists/*
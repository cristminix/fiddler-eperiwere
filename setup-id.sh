#!/bin/bash

# Skrip Setup Fiddler Everywhere untuk Ubuntu Linux
# Berdasarkan instruksi dari README.md
USE_VERSION=7.0.0
USE_YUI_VERSION=113
YUI_PATCH_FILE_113="cache/yui-libfiddler-linux-x86_64-v1.1.3.so"
YUI_PATCH_FILE_112="cache/yukihana-libfiddler-linux-x86_64-v1.1.2.so"

YUI_PATCH_URL_113="https://github.com/project-yui/Yui-patch/releases/download/v1.1.3/$YUI_PATCH_FILE_113"
YUI_PATCH_URL_112="https://github.com/project-yui/Yui-patch/releases/download/v1.1.2/$YUI_PATCH_FILE_112"

if [ "$USE_YUI_VERSION" = "112" ]; then
  YUI_PATCH_FILE=$YUI_PATCH_FILE_112
  YUI_PATCH_URL=$YUI_PATCH_URL_112
else
  YUI_PATCH_FILE=$YUI_PATCH_FILE_113
  YUI_PATCH_URL=$YUI_PATCH_URL_113
fi

# Fungsi untuk membersihkan instalasi
clean_installation() {
    if [ -d "FiddlerEverywhere" ]; then
        echo "Menghapus direktori FiddlerEverywhere..."
        rm -rf "FiddlerEverywhere"
        echo "Direktori FiddlerEverywhere telah dihapus."
    else
        echo "Direktori FiddlerEverywhere tidak ditemukan."
    fi
    
    echo "Pembersihan selesai."
}

# Cek apakah argumen pertama adalah "clean"
if [ "$1" = "clean" ]; then
    echo "Menjalankan mode pembersihan..."
    clean_installation
    exit 0
fi

set -e  # Keluar saat terjadi error

echo "Skrip Setup Fiddler Everywhere untuk Ubuntu Linux"
echo "==============================================="

# Periksa apakah berjalan sebagai root
if [ "$EUID" -eq 0 ]; then
  echo "Mohon jangan dijalankan sebagai root"
  exit 1
fi

# Periksa apakah instalasi fiddler ada
FIDDLER_PATH="$PWD/FiddlerEverywhere"

# Jika direktori FiddlerEverywhere tidak ada, unduh dan ekstrak
if [ ! -d "$FIDDLER_PATH" ]; then
    echo "Instalasi Fiddler Everywhere tidak ditemukan!"
    echo "Mengunduh dan mengekstrak Fiddler Everywhere terbaru..."
    
    # Membuat direktori cache jika belum ada
    mkdir -p cache
    
    # Mengunduh AppImage terbaru
    echo "Mengunduh Fiddler Everywhere terbaru..."
    
    # Periksa apakah file AppImage sudah ada
    if [ -f "cache/fe.AppImage" ]; then
        echo "File AppImage sudah ada, melewati proses pengunduhan..."
    else
        # Membuat direktori cache jika belum ada
        mkdir -p cache
        # Dapatkan versi terbaru dari API
        
        # Format URL dengan versi yang didapat
        DOWNLOAD_URL="https://downloads.getfiddler.com/linux/fiddler-everywhere-$USE_VERSION.AppImage"
        echo "Mengunduh versi: $USE_VERSION"
        
        if command -v wget &> /dev/null; then
            wget -O cache/fe.AppImage.tmp "$DOWNLOAD_URL"
        elif command -v curl &> /dev/null; then
            curl -L -o cache/fe.AppImage.tmp "$DOWNLOAD_URL"
        else
            echo "Perintah wget atau curl tidak ditemukan. Silakan instal salah satunya."
            exit 1
        fi
        
        # Ganti nama file yang diunduh
        mv cache/fe.AppImage.tmp cache/fe.AppImage
    fi
    
    # Beri izin eksekusi pada file AppImage
    chmod +x cache/fe.AppImage
    
    
    echo "Mengekstrak AppImage..."
    # Ekstrak AppImage
    ./cache/fe.AppImage --appimage-extract
    
    # Hapus direktori FiddlerEverywhere lama jika ada
    rm -rf FiddlerEverywhere
    
    # Ganti nama direktori hasil ekstraksi
    mv squashfs-root FiddlerEverywhere
    
    echo "Fiddler Everywhere berhasil diunduh dan diekstrak ke direktori FiddlerEverywhere"
fi

echo "Menemukan instalasi Fiddler di: $FIDDLER_PATH"
# Periksa apakah resources/app/out/main.js ada
MAIN_JS_PATH="$FIDDLER_PATH/resources/app/out/main.js"
if [ ! -f "$MAIN_JS_PATH" ]; then
  echo "main.js tidak ditemukan di $MAIN_JS_PATH"
  exit 1
fi

# Buat cadangan main.js
echo "Membuat cadangan main.js..."
# Buat cadangan main.js sebagai main.original.js hanya jika belum ada
if [ ! -f "$FIDDLER_PATH/resources/app/out/main.original.js" ]; then
  cp "$MAIN_JS_PATH" "$FIDDLER_PATH/resources/app/out/main.original.js"
fi
ls -l "$FIDDLER_PATH/resources/app/out/main.original.js"
# Tambahkan konten server/index.js ke main.js
echo "Memodifikasi main.js..."
if [ -f "server/index.js" ]; then
  # Gunakan file main.original.js sebagai dasar dan tambahkan server/index.js
  cat "$FIDDLER_PATH/resources/app/out/main.original.js" >> "$FIDDLER_PATH/resources/app/out/main.tmp.js"
  echo >> "$FIDDLER_PATH/resources/app/out/main.tmp.js"
  echo >> "$FIDDLER_PATH/resources/app/out/main.tmp.js"
  cat "server/index.js" >> "$FIDDLER_PATH/resources/app/out/main.tmp.js"
  mv "$FIDDLER_PATH/resources/app/out/main.tmp.js" "$MAIN_JS_PATH"
  echo "Berhasil menambahkan server/index.js ke main.js"
else
  echo "server/index.js tidak ditemukan di direktori saat ini"
  exit 1
fi
# exit

# Salin file dari server/file ke sumber daya Fiddler
echo "Menyalin file server..."
if [ -d "server/file" ]; then
  mkdir -p "$FIDDLER_PATH/resources/app/out/file"
  cp -r server/file/* "$FIDDLER_PATH/resources/app/out/file/"
  echo "Berhasil menyalin file server"
else
  echo "Direktori server/file tidak ditemukan"
  exit 1
fi

# Periksa libfiddler.so dan tangani patching
LIB_FIDDLER_PATH="$FIDDLER_PATH/libfiddler.so"
if [ -f "$LIB_FIDDLER_PATH" ]; then
  echo "Menemukan libfiddler.so, membuat cadangan..."
  cp "$LIB_FIDDLER_PATH" "$LIB_FIDDLER_PATH.backup"
  
  # Unduh file patch YUI jika belum ada
  
  if [ ! -f "$YUI_PATCH_FILE" ]; then
    echo "Mengunduh file patch YUI..."
    mkdir -p cache
    
    if command -v wget &> /dev/null; then
        wget -O "$YUI_PATCH_FILE" "$YUI_PATCH_URL"
    elif command -v curl &> /dev/null; then
        curl -L -o "$YUI_PATCH_FILE" "$YUI_PATCH_URL"
    else
        echo "Perintah wget atau curl tidak ditemukan. Silakan instal salah satunya."
        exit 1
    fi
    
    echo "File patch YUI berhasil diunduh ke $YUI_PATCH_FILE"
  else
    echo "File patch YUI sudah ada, melewati proses pengunduhan..."
  fi
  echo "copy $YUI_PATCH_FILE --> $FIDDLER_PATH/libfiddler.so"
  cp $YUI_PATCH_FILE $FIDDLER_PATH/libfiddler.so
else
  echo "libfiddler.so tidak ditemukan di direktori instalasi Fiddler"
  echo "Ini mungkin normal tergantung versi Fiddler Anda"
fi



echo "Setup selesai!"
echo ""
echo "Untuk mengganti Nama Depan, Nama Belakang & Email bawaan:"
echo "Edit $FIDDLER_PATH/resources/app/out/file/identity.getfiddler.com/oauth/token.json"
echo "dengan nilai yang Anda inginkan (catatan: mengganti email akan membuat Fiddler memperlakukan Anda sebagai pengguna baru)"
echo ""
echo "Untuk mengembalikan main.js asli, Anda dapat menggunakan:"
echo "cp $MAIN_JS_PATH.backup $MAIN_JS_PATH"
echo ""
echo "Jalankan Fiddler Everywhere dengan: $FIDDLER_PATH/fiddler"
$FIDDLER_PATH/AppRun
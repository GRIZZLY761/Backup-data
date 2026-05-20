#!/data/data/com.termux/files/usr/bin/bash

CONFIG="$HOME/.cloud_config"

if [ ! -f "$CONFIG" ]; then

    clear

    figlet -f slant "SETUP" | lolcat

    gum style \
    --foreground "#00ffff" \
    --border double \
    --border-foreground "#ff00ff" \
    --padding "1 2" \
    "Telegram API Configuration"

    TOKEN=$(gum input \
    --placeholder "Masukkan Token Bot Telegram")

    CHAT_ID=$(gum input \
    --placeholder "Masukkan Chat ID Telegram")

    echo
    echo "Menyimpan Config..." | lolcat

    cat > "$CONFIG" << EOF
TOKEN="$TOKEN"
CHAT_ID="$CHAT_ID"
EOF

    echo

    gum style \
    --foreground "#00ff99" \
    --border rounded \
    --border-foreground "#00ffff" \
    --padding "1 2" \
    "✓ Config berhasil disimpan"

    sleep 2
fi

source "$CONFIG"

LOG_FILE="$HOME/.backup_log"

for pkg in curl jq gum lolcat cowsay fortune boxes figlet tar
do
    command -v $pkg >/dev/null 2>&1 || {
        echo "[!] Package $pkg belum terinstall tolol😂"
        exit 1
    }
done

clear

figlet -f slant "CLOUD" | lolcat
echo "by Grizz" | lolcat

gum style \
--foreground "#00ffff" \
--border double \
--border-foreground "#ff00ff" \
--padding "1 2" \
"Telegram Cloud Backup System"

typewriter() {
    text="$1"

    for ((i=0; i<${#text}; i++)); do
        printf "${text:$i:1}"
        sleep 0.03
    done

    echo
}

MENU=$(gum choose \
--cursor.foreground="#00ffcc" \
--selected.foreground="#ff00ff" \
--header.foreground="#00ffff" \
--height=10 \
"📦 Backup Folder" \
"📜 List Backup" \
"♻️  Restore Backup" \
"❌ Exit")

case "$MENU" in

"📦 Backup Folder")

    FOLDER=$(find "$HOME/hack/Backup" -maxdepth 1 -type d | \
    sed '1d;s|.*/||' | \
    gum choose \
    --cursor.foreground="#00ffff" \
    --selected.foreground="#ff00ff")

    if [ -z "$FOLDER" ]; then
        echo "[!] Folder tidak dipilih" | boxes -d critical
        exit 1
    fi

    BACKUP_ID=$(date +%Y%m%d%H%M%S)
    ARCHIVE="${FOLDER}_${BACKUP_ID}.tar.gz"

    echo
    typewriter "[+] Membuat archive..."

    tar -czf "$ARCHIVE" -C "$HOME" "$FOLDER"

    if [ ! -f "$ARCHIVE" ]; then
        echo "[!] Gagal membuat archive" | boxes -d critical
        exit 1
    fi

    echo

    gum spin \
    --spinner dot \
    --title "Uploading To Telegram..." \
    -- sleep 3

    RESPONSE=$(curl -s \
    -F chat_id="$CHAT_ID" \
    -F document=@"$ARCHIVE" \
    "https://api.telegram.org/bot$TOKEN/sendDocument")

    FILE_ID=$(echo "$RESPONSE" | jq -r '.result.document.file_id')

    if [ "$FILE_ID" = "null" ] || [ -z "$FILE_ID" ]; then
        fortune | cowsay -f dragon "[!] Upload gagal" | lolcat
        echo "$RESPONSE"
        rm -f "$ARCHIVE"
        exit 1
    fi

    echo "$BACKUP_ID|$FOLDER|$FILE_ID|$(date '+%Y-%m-%d_%H:%M')" >> "$LOG_FILE"

    rm -f "$ARCHIVE"

    echo

    gum style \
    --foreground "#00ff99" \
    --border rounded \
    --border-foreground "#00ffff" \
    --padding "1 2" \
    "✓ Backup Berhasil

ID Backup : $BACKUP_ID"

    ;;

"📜 List Backup")

    clear

    figlet -f slant "BACKUP" | lolcat

    if [ ! -f "$LOG_FILE" ]; then
        gum style \
        --foreground "#ff5555" \
        "[!] Belum ada backup"
        exit 0
    fi

    while IFS="|" read -r ID NAME FILEID TIME
    do
        gum style \
        --border normal \
        --border-foreground "#ff00ff" \
        --foreground "#00ffff" \
        --padding "1 2" \
"ID      : $ID
Folder  : $NAME
Waktu   : $TIME"

    done < "$LOG_FILE"

    ;;

"♻ Restore Backup")

    clear

    figlet -f slant "RESTORE" | lolcat

    BACKUP_DATA=$(cat "$LOG_FILE" 2>/dev/null)

    if [ -z "$BACKUP_DATA" ]; then
        gum style \
        --foreground "#ff5555" \
        "[!] Tidak ada backup tersedia"
        exit 1
    fi

    SELECTED=$(cat "$LOG_FILE" | \
    awk -F'|' '{print "🗂 ID: "$1" | Folder: "$2" | Time: "$4}' | \
    gum choose \
    --height=15 \
    --cursor.foreground="#00ffff" \
    --selected.foreground="#ff00ff" \
    --header.foreground="#00ffcc" \
    --header=" Select Backup ")

    BACKUP_ID=$(echo "$SELECTED" | awk '{print $3}')

    FILE_ID=$(grep "^$BACKUP_ID|" "$LOG_FILE" | cut -d'|' -f3)

    gum spin \
    --spinner dot \
    --title "Downloading Archive..." \
    -- sleep 3

    FILE_INFO=$(curl -s \
    "https://api.telegram.org/bot$TOKEN/getFile?file_id=$FILE_ID")

    FILE_PATH=$(echo "$FILE_INFO" | jq -r '.result.file_path')

    if [ "$FILE_PATH" = "null" ] || [ -z "$FILE_PATH" ]; then
        echo "[!] Gagal mendapatkan file path" | boxes -d critical
        exit 1
    fi

    DOWNLOAD_URL="https://api.telegram.org/file/bot$TOKEN/$FILE_PATH"

    ARCHIVE="restore_${BACKUP_ID}.tar.gz"

    curl -s -o "$ARCHIVE" "$DOWNLOAD_URL"

    if [ ! -f "$ARCHIVE" ]; then
        echo "[!] Download gagal" | boxes -d critical
        exit 1
    fi

    typewriter "[+] Extracting archive..."

    tar -xzf "$ARCHIVE" -C "$HOME"

    rm -f "$ARCHIVE"

    echo

    gum style \
    --foreground "#00ff99" \
    --border rounded \
    --border-foreground "#00ffff" \
    --padding "1 2" \
    "✓ Restore Berhasil"

    ;;

"❌ Exit")
    echo "bye" | lolcat
    exit
    ;;
esac

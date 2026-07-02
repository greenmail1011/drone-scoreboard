#!/bin/bash
# 無人機足球計分板 — 一鍵部署腳本

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "📋 複製計分板.html → public/index.html ..."
cp "計分板.html" "public/index.html"

echo "🚀 部署網頁到 Firebase Hosting (drone-scoreboard-5231d) ..."
# ⚠️ 重要：一定要用 --project 強制指定 drone-scoreboard-5231d，
#     否則會誤傳到 firebase use 目前選中的其他專案（例如 hsinchu-vegan-map）。
# 註：資料庫規則已在 Firebase Console 設定為永久規則（games/*/ 允許讀寫），
#     不需透過 CLI 部署（CLI 對新加坡區 RTDB 實例的規則部署有已知偵測問題）。
firebase deploy --only hosting --project drone-scoreboard-5231d
DEPLOY_RESULT=$?

echo ""
if [ $DEPLOY_RESULT -eq 0 ]; then
  echo "✅ 完成！網址：https://drone-scoreboard-5231d.web.app"
  echo "👉 請確認上方 Hosting URL 是 drone-scoreboard-5231d.web.app（不是別的專案）"
  echo "📱 兩台裝置開「同一個分享連結 / QR」進同一房間即可即時同步比分。"
else
  echo "❌ 部署失敗（exit code $DEPLOY_RESULT）— 請看上方紅字錯誤，把整段貼給協助者即可。"
fi

#!/usr/bin/env bash
# Giả lập một nhân viên đi thẳng về phía bắc trên máy ảo Android, để thử ghi km khi chạy đơn.
# Dùng: scripts/emulator-route.sh [số mét, mặc định 2000] [bước mét, mặc định 50] [giây mỗi bước, mặc định 3]
#        EMULATOR=emulator-5554 START_LAT=10.7769 START_LNG=106.7009 scripts/emulator-route.sh 2000
# Tốc độ mặc định 50 m / 3 giây ≈ 60 km/h, dưới ngưỡng bỏ điểm 120 km/h của app.
set -euo pipefail

meters=${1:-2000}
step=${2:-50}
pause=${3:-3}
device=${EMULATOR:-emulator-5554}
lat=${START_LAT:-10.7769}
lng=${START_LNG:-106.7009}
adb=${ADB:-adb}

# Một độ vĩ ≈ 111 195 m.
steps=$(( meters / step ))
for ((i = 0; i <= steps; i++)); do
  current=$(awk -v base="$lat" -v i="$i" -v step="$step" 'BEGIN { printf "%.6f", base + i * step / 111195 }')
  # geo fix nhận kinh độ trước, vĩ độ sau.
  "$adb" -s "$device" emu geo fix "$lng" "$current" >/dev/null
  echo "điểm $i/$steps: $current, $lng"
  sleep "$pause"
done
echo "Đã đi khoảng $(( steps * step )) m."
